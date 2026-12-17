-- BIZBOT-ADMIN-ROSTER-002. Preserve the two existing private invoker
-- functions and their access lists. No new operation or public grant.
begin;

create or replace function owner_console.remove_staff_member(
  org uuid, restaurant uuid, branch uuid, employee uuid
) returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  staff record;
  sh record;
  auto_only boolean;
  result jsonb := jsonb_build_object('ok',true,'employee_profile_id',employee);
begin
  select ep.membership_id, ep.deleted_at, ep.employment_status, m.status, m.deleted_at as membership_deleted
    into staff
    from public.employee_profiles ep
    join public.memberships m on (m.id,m.app_user_id,m.organization_id,m.restaurant_id,m.branch_id)
      =(ep.membership_id,ep.app_user_id,ep.organization_id,ep.restaurant_id,ep.branch_id)
    join public.app_users u on u.id=ep.app_user_id
   where (ep.organization_id,ep.restaurant_id,ep.branch_id,ep.id)=(org,restaurant,branch,employee)
     and m.role in ('manager','cashier','kitchen_staff')
     and u.id<>app.current_app_user_id() and u.is_active and u.auth_user_id is null
     and u.email ~ '^staff-[a-f0-9]{32}@pin[.]restoflow[.]invalid$'
     and not exists(select 1 from public.platform_admin_grants g where g.app_user_id=u.id)
     and not exists(select 1 from public.employee_profiles other
       where other.membership_id=m.id and other.id<>ep.id and other.deleted_at is null)
     for update of ep,m for share of u;
  if not found then raise insufficient_privilege; end if;
  if staff.deleted_at is not null and staff.employment_status='terminated' and staff.status='revoked' then
    return result || '{"idempotent_replay":true}'::jsonb;
  end if;
  if staff.deleted_at is not null or staff.membership_deleted is not null
     or staff.status<>'active' or staff.employment_status not in ('active','suspended') then
    raise insufficient_privilege;
  end if;

  -- RF-113 hides manual reconciliation, not the automatic per-terminal
  -- accounting shift. Ending PIN access must not close or transfer that shift.
  select b.pos_shift_close_enabled is false into auto_only
    from public.branches b
   where (b.organization_id,b.restaurant_id,b.id)=(org,restaurant,branch)
     and b.status='active' and b.deleted_at is null for share;
  if not found then raise insufficient_privilege; end if;
  for sh in
    select s.* from public.shifts s
     where s.opened_by_employee_profile_id=employee and s.deleted_at is null
       and s.status in ('opening','open','closing')
     order by s.id for share
  loop
    if not auto_only or sh.status <> 'open' or sh.closed_at is not null or sh.counted_total_minor is not null
       or (sh.organization_id,sh.restaurant_id,sh.branch_id) is distinct from (org,restaurant,branch)
       or not exists (
         select 1 from public.cash_drawer_sessions cd
          where (cd.organization_id,cd.restaurant_id,cd.branch_id,cd.device_id,cd.shift_id)
              =(org,restaurant,branch,sh.device_id,sh.id)
            and cd.deleted_at is null and cd.status='active'
            and cd.counted_total_minor is null and cd.closed_at is null
          for share
       ) then
      return '{"ok":false,"error":"open_shift"}'::jsonb;
    end if;
  end loop;
  update public.employee_profiles
     set employment_status='terminated', pin_credential_ref=null, deleted_at=now()
   where id=employee;
  update public.memberships set status='revoked' where id=staff.membership_id;
  update public.pin_sessions set is_active=false, ended_at=coalesce(ended_at,now())
   where employee_profile_id=employee and (is_active or ended_at is null);
  perform app.management_audit(org,restaurant,branch,'staff.removed',null,
    jsonb_build_object('employee_profile_id',employee));
  return result;
end;
$$;

create or replace function owner_console.remove_revoked_device(
  org uuid, restaurant uuid, branch uuid, device uuid
) returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  removed_at timestamptz;
  pairing record;
  sh record;
  result jsonb := jsonb_build_object('ok',true,'device_id',device);
begin
  select d.deleted_at into removed_at from public.devices d
    where (d.organization_id,d.restaurant_id,d.branch_id,d.id)=(org,restaurant,branch,device)
      and d.device_type in ('pos','kds','kiosk') and not d.is_active for update;
  if not found then raise insufficient_privilege; end if;
  -- Use the same pairing order as list_devices. A historical revocation
  -- cannot authorize removing a device with a newer enrollment.
  select p.status,p.revoked_at into pairing from public.device_pairings p
   where (p.organization_id,p.restaurant_id,p.branch_id,p.device_id)=(org,restaurant,branch,device)
     and p.deleted_at is null order by p.created_at desc,p.id desc limit 1 for update;
  if not found or pairing.status is distinct from 'revoked'
    or exists(select 1 from public.device_pairings p where p.device_id=device
         and p.deleted_at is null and p.status not in ('revoked','rejected','code_expired'))
    or exists(select 1 from public.device_sessions ds where ds.device_id=device
         and (ds.is_active or ds.revoked_at is null)) then
    raise insufficient_privilege;
  end if;
  if removed_at is not null then return result || '{"idempotent_replay":true}'::jsonb; end if;
  -- A revoked device cannot resume its drawer. Only archive its roster
  -- entry when the shift predates revocation and no count is in progress.
  -- Keep the shift queryable for reporting and subsequent reconciliation.
  for sh in
    select s.* from public.shifts s
     where s.device_id=device and s.deleted_at is null
       and s.status in ('opening','open','closing')
     order by s.id for share
  loop
    if pairing.revoked_at is null or sh.opened_at>pairing.revoked_at
       or sh.status <> 'open' or sh.closed_at is not null or sh.counted_total_minor is not null
       or (sh.organization_id,sh.restaurant_id,sh.branch_id) is distinct from (org,restaurant,branch)
       or not exists (
         select 1 from public.cash_drawer_sessions cd
          where (cd.organization_id,cd.restaurant_id,cd.branch_id,cd.device_id,cd.shift_id)
              =(org,restaurant,branch,sh.device_id,sh.id)
            and cd.deleted_at is null and cd.status='active'
            and cd.counted_total_minor is null and cd.closed_at is null
          for share
       ) then
      return '{"ok":false,"error":"open_shift"}'::jsonb;
    end if;
  end loop;
  update public.devices set deleted_at=now() where id=device;
  perform app.management_audit(org,restaurant,branch,'device.removed',null,
    jsonb_build_object('device_id',device));
  return result;
end;
$$;

revoke all on function owner_console.remove_staff_member(uuid,uuid,uuid,uuid),
  owner_console.remove_revoked_device(uuid,uuid,uuid,uuid)
  from public,anon,authenticated,service_role;

commit;
