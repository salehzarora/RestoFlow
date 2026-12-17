-- BIZBOT-ADMIN-ROSTER-001. Branch PIN operators and terminal devices only.
-- Never delete identity, pairing, shift, order, accounting or audit history.
begin;

-- Private implementation shared by the two separately authorized entry points.
-- The platform binding never becomes a tenant membership or an RLS exception.
create function owner_console.remove_staff_member(
  org uuid, restaurant uuid, branch uuid, employee uuid
) returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  staff record;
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

  if exists(select 1 from public.shifts sh
     where sh.opened_by_employee_profile_id=employee and sh.deleted_at is null
       and sh.status in ('opening','open','closing')) then
    return '{"ok":false,"error":"open_shift"}'::jsonb;
  end if;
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

-- Concurrent PIN verification may have read an active employee before removal.
-- Serialize session creation against the same profile, including on another POS.
create function owner_console.guard_removed_staff() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_table_name='pin_sessions' then
    perform 1 from public.employee_profiles ep
     where ep.id=new.employee_profile_id and ep.deleted_at is null
       and ep.employment_status='active' for share;
    if not found then raise insufficient_privilege; end if;
  elsif tg_table_name='shifts' then
    -- A login checked just before removal could otherwise finish opening a
    -- new shift after the open-shift check. Never alter or settle a shift.
    perform 1 from public.employee_profiles ep, public.devices d
     where ep.id=new.opened_by_employee_profile_id and d.id=new.device_id
       and ep.deleted_at is null and d.deleted_at is null for share of ep,d;
    if not found then raise insufficient_privilege; end if;
  elsif new.deleted_at is not null and new.employment_status='terminated'
        and new.pin_credential_ref is not null then
    raise insufficient_privilege;
  end if;
  return new;
end;
$$;
create trigger guard_removed_staff_login before insert on public.pin_sessions
  for each row when (new.is_active) execute function owner_console.guard_removed_staff();
create trigger guard_removed_shift_operator before insert on public.shifts
  for each row when (new.status in ('opening','open'))
  execute function owner_console.guard_removed_staff();
create trigger guard_removed_staff_pin before update of pin_credential_ref on public.employee_profiles
  for each row execute function owner_console.guard_removed_staff();

-- The restaurant endpoint has no device operation, no role selector and no
-- platform mode. Authorize and lock the caller's covering owner membership.
create function app.remove_staff_member(
  p_organization_id uuid,p_restaurant_id uuid,p_branch_id uuid,p_employee_profile_id uuid
) returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  perform 1 from public.memberships m
    join public.app_users actor on actor.id=m.app_user_id and actor.is_active
      and actor.auth_user_id=auth.uid()
    join public.branches b on (b.organization_id,b.restaurant_id,b.id)
       =(p_organization_id,p_restaurant_id,p_branch_id)
    join public.restaurants r on (r.organization_id,r.id)=(b.organization_id,b.restaurant_id)
    join public.organizations o on o.id=r.organization_id
   where m.app_user_id=app.current_app_user_id() and m.organization_id=p_organization_id
     and ((m.role='org_owner' and (m.restaurant_id is null or m.restaurant_id=p_restaurant_id))
       or (m.role='restaurant_owner' and m.restaurant_id=p_restaurant_id))
     and (m.branch_id is null or m.branch_id=p_branch_id)
     and m.status='active' and m.deleted_at is null
     and b.deleted_at is null and b.status='active' and r.deleted_at is null and r.status='active'
     and o.deleted_at is null and o.status='active' for share of m,b,r,o,actor;
  if not found then raise insufficient_privilege; end if;
  return owner_console.remove_staff_member(p_organization_id,p_restaurant_id,p_branch_id,p_employee_profile_id);
end;
$$;
create function public.remove_staff_member(
  p_organization_id uuid,p_restaurant_id uuid,p_branch_id uuid,p_employee_profile_id uuid
) returns jsonb language sql security invoker set search_path = '' as $$
  select app.remove_staff_member($1,$2,$3,$4)
$$;

-- This private function has no tenant-facing entry point. Revocation and
-- removal are separate decisions. Never auto-revoke a working installation.
create function owner_console.remove_revoked_device(
  org uuid, restaurant uuid, branch uuid, device uuid
) returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  removed_at timestamptz;
  result jsonb := jsonb_build_object('ok',true,'device_id',device);
begin
  select d.deleted_at into removed_at from public.devices d
    where (d.organization_id,d.restaurant_id,d.branch_id,d.id)=(org,restaurant,branch,device)
      and d.device_type in ('pos','kds','kiosk') and not d.is_active for update;
  if not found then raise insufficient_privilege; end if;
  -- Use the same pairing order as list_devices. A historical revocation
  -- cannot authorize removing a device with a newer enrollment.
  if (select p.status from public.device_pairings p
       where (p.organization_id,p.restaurant_id,p.branch_id,p.device_id)=(org,restaurant,branch,device)
         and p.deleted_at is null order by p.created_at desc,p.id desc limit 1 for update)
       is distinct from 'revoked'
    or exists(select 1 from public.device_pairings p where p.device_id=device
         and p.deleted_at is null and p.status not in ('revoked','rejected','code_expired'))
    or exists(select 1 from public.device_sessions ds where ds.device_id=device
         and (ds.is_active or ds.revoked_at is null)) then
    raise insufficient_privilege;
  end if;
  if removed_at is not null then return result || '{"idempotent_replay":true}'::jsonb; end if;
  if exists(select 1 from public.shifts sh where sh.device_id=device and sh.deleted_at is null
     and sh.status in ('opening','open','closing')) then
    return '{"ok":false,"error":"open_shift"}'::jsonb;
  end if;
  update public.devices set deleted_at=now() where id=device;
  perform app.management_audit(org,restaurant,branch,'device.removed',null,
    jsonb_build_object('device_id',device));
  return result;
end;
$$;

-- Restore the restaurant's seven cashier switches in the private owner copy.
-- Refuse to compile an unreviewed routine. The tenant implementation, its
-- callers and all permissions to execute payment actions remain unchanged.
do $copy$
declare
  ddl text;
  dependency text;
begin
  select replace(pg_get_functiondef(p.oid),chr(13),'') into strict ddl
    from pg_proc p join owner_console.management_contract c on c.routine=p.proname
   where p.oid='app.set_staff_capabilities(uuid,uuid,boolean,boolean,boolean,boolean,boolean,boolean,boolean)'::regprocedure
     and md5(replace(p.prosrc,chr(13),''))=c.body_hash
     and c.body_hash='b6cfaf559c11fe3809b4783941f3b968'
     and md5(pg_get_function_arguments(p.oid)||' -> '||pg_get_function_result(p.oid))=c.signature_hash
     and p.proconfig=array['search_path=""'] and p.proowner='postgres'::regrole;
  ddl:=replace(ddl,'app.actor_rank_in_scope(','owner_console.scope_rank(');
  for dependency in select routine from owner_console.management_contract loop
    ddl:=replace(ddl,'app.'||dependency||'(', 'owner_console.'||dependency||'(');
  end loop;
  if not starts_with(ddl,'CREATE OR REPLACE FUNCTION owner_console.set_staff_capabilities(')
     or strpos(ddl,'owner_console.scope_rank(')=0 then
    raise exception 'Unexpected staff capability function';
  end if;
  execute ddl;
end;
$copy$;

-- Extend only the reviewed management dispatcher. Preserve its MFA, singleton
-- binding, active visit, edit lock, dependency guards and redacted audit.
-- The PIN path still uses the reviewed set_employee_pin with strict outrank.
do $patch$
declare
  ddl text;
  first_pos integer;
  next_pos integer;
begin
  select replace(pg_get_functiondef(p.oid),chr(13),'') into strict ddl from pg_proc p
    where p.oid='app.platform_owner_manage(uuid,uuid,text,jsonb)'::regprocedure
      and md5(replace(p.prosrc,chr(13),''))='1af4afb8b149a875b1027f186948a842';
  ddl:=replace(ddl,$old$if p_operation='prepare_menu_image_upload' then access_type:='edit';$old$,
    $new$if p_operation in ('prepare_menu_image_upload','remove_staff_member','remove_revoked_device')
    then access_type:='edit';$new$);

  -- Provision through the same strictly validated PIN-operator contract as
  -- the restaurant, including its default capabilities and allowed overrides.
  first_pos:=strpos(ddl,$old$if p_operation='create_staff_member' then$old$);
  next_pos:=strpos(ddl,$old$elsif p_operation in ('set_employee_pin','set_staff_capabilities') then$old$);
  if first_pos=0 or next_pos<=first_pos then raise exception 'Unexpected staff creation'; end if;
  ddl:=overlay(ddl placing $new$if p_operation='create_staff_member' then
    if coalesce(args->>'p_role','') not in ('cashier','kitchen_staff','manager')
       or (args ? 'p_capabilities' and jsonb_typeof(args->'p_capabilities') is distinct from 'object') then
      raise insufficient_privilege;
    end if;
  $new$ from first_pos for next_pos-first_pos);

  first_pos:=strpos(ddl,$old$and m.role in ('cashier','kitchen_staff')
        and (p_operation<>'set_employee_pin'$old$);
  next_pos:=strpos(ddl,$old$and u.is_active and u.auth_user_id is null$old$);
  if first_pos=0 or next_pos<=first_pos then raise exception 'Unexpected staff policy'; end if;
  ddl:=overlay(ddl placing $new$and (m.role in ('cashier','kitchen_staff')
             or (m.role='manager' and p_operation='set_employee_pin'))
        $new$ from first_pos for next_pos-first_pos);

  -- Reject incomplete or coerced updates before JSON-to-record conversion.
  first_pos:=strpos(ddl,$old$and (p_operation='set_employee_pin' or ($old$);
  next_pos:=strpos(ddl,$old$for update of ep,m for share of u;$old$);
  if first_pos=0 or next_pos<=first_pos then raise exception 'Unexpected capability policy'; end if;
  ddl:=overlay(ddl placing $new$and (p_operation='set_employee_pin' or (
          m.role='cashier' and jsonb_typeof(m.permissions)='object'
          and not exists (select 1 from unnest(array['p_apply_discount','p_void_order',
            'p_close_shift','p_apply_full_comp','p_open_cash_drawer',
            'p_manage_table_operations','p_manage_menu_availability']) k(name)
            where jsonb_typeof(args->k.name) is distinct from 'boolean')))
      $new$ from first_pos for next_pos-first_pos);

  ddl:=replace(ddl,$old$if p_operation='prepare_menu_image_upload' then
    result:=$old$,
    $new$if p_operation='remove_staff_member' then
    if (args-'p_employee_profile_id') <> '{}'::jsonb then
      raise insufficient_privilege;
    end if;
    result:=owner_console.remove_staff_member(org,restaurant,p_branch_id,(args->>'p_employee_profile_id')::uuid);
  elsif p_operation='remove_revoked_device' then
    if (args-'p_device_id') <> '{}'::jsonb then raise insufficient_privilege; end if;
    result:=owner_console.remove_revoked_device(org,restaurant,p_branch_id,(args->>'p_device_id')::uuid);
  elsif p_operation='prepare_menu_image_upload' then
    result:=$new$);
  if strpos(ddl,'owner_console.remove_staff_member(')=0 or strpos(ddl,'owner_console.remove_revoked_device(')=0
     or strpos(ddl,$marker$'remove_staff_member','remove_revoked_device'$marker$)=0 then
    raise exception 'Unexpected management dispatcher';
  end if;
  execute ddl;
end;
$patch$;

revoke all on function owner_console.set_staff_capabilities(uuid,uuid,boolean,boolean,boolean,boolean,boolean,boolean,boolean),
  owner_console.remove_staff_member(uuid,uuid,uuid,uuid),
  owner_console.guard_removed_staff(),owner_console.remove_revoked_device(uuid,uuid,uuid,uuid),
  app.remove_staff_member(uuid,uuid,uuid,uuid),public.remove_staff_member(uuid,uuid,uuid,uuid)
  from public,anon,authenticated,service_role;
grant execute on function app.remove_staff_member(uuid,uuid,uuid,uuid),
  public.remove_staff_member(uuid,uuid,uuid,uuid) to authenticated;

commit;
