-- BIZBOT-ADMIN-ROSTER-003. Temporary device exclusion of branch PIN operators.
-- Reuse the existing employment status and device login checks. Membership,
-- credentials, permissions, pairings and accounting history are not rewritten.
begin;

create function owner_console.set_staff_suspended(
  org uuid, restaurant uuid, branch uuid, employee uuid, suspended boolean
) returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  prior_status text;
  wanted text := case when suspended then 'suspended' else 'active' end;
  result jsonb := jsonb_build_object('ok',true,'employee_profile_id',employee,'employment_status',wanted);
begin
  if suspended is null then raise invalid_parameter_value; end if;

  -- Share the roster removal lock. guard_removed_staff_login also takes a
  -- row lock, so a concurrent PIN login either ends here or fails its insert.
  select ep.employment_status into prior_status
    from public.employee_profiles ep
    join public.memberships m on (m.id,m.app_user_id,m.organization_id,m.restaurant_id,m.branch_id)
      =(ep.membership_id,ep.app_user_id,ep.organization_id,ep.restaurant_id,ep.branch_id)
    join public.app_users u on u.id=ep.app_user_id
   where (ep.organization_id,ep.restaurant_id,ep.branch_id,ep.id)=(org,restaurant,branch,employee)
     and ep.deleted_at is null and ep.employment_status in ('active','suspended')
     and m.status='active' and m.deleted_at is null
     and m.role in ('manager','cashier','kitchen_staff')
     and u.id<>app.current_app_user_id() and u.is_active and u.auth_user_id is null
     and u.email ~ '^staff-[a-f0-9]{32}@pin[.]restoflow[.]invalid$'
     and not exists(select 1 from public.platform_admin_grants g where g.app_user_id=u.id)
     and not exists(select 1 from public.employee_profiles other
       where other.membership_id=m.id and other.id<>ep.id and other.deleted_at is null)
   for update of ep,m for share of u;
  if not found then raise insufficient_privilege; end if;
  if prior_status=wanted then
    return result || '{"idempotent_replay":true}'::jsonb;
  end if;

  update public.employee_profiles set employment_status=wanted where id=employee;
  if suspended then
    update public.pin_sessions set is_active=false, ended_at=coalesce(ended_at,now())
     where employee_profile_id=employee and (is_active or ended_at is null);
  end if;
  -- Resumption requires a fresh login. Never revive prior PIN sessions,
  -- reset the failed-attempt counter or opt a device back into alerts.
  perform app.management_audit(org,restaurant,branch,
    case when suspended then 'staff.suspended' else 'staff.reactivated' end,
    jsonb_build_object('employment_status',prior_status),
    jsonb_build_object('employee_profile_id',employee,'employment_status',wanted));
  return result;
end;
$$;

-- Same owner and live branch checks as remove_staff_member. No delegated
-- access via a restaurant manager or a device credential.
create function app.set_staff_suspended(
  p_organization_id uuid,p_restaurant_id uuid,p_branch_id uuid,p_employee_profile_id uuid,p_suspended boolean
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
  return owner_console.set_staff_suspended(
    p_organization_id,p_restaurant_id,p_branch_id,p_employee_profile_id,p_suspended);
end;
$$;

create function public.set_staff_suspended(
  p_organization_id uuid,p_restaurant_id uuid,p_branch_id uuid,p_employee_profile_id uuid,p_suspended boolean
) returns jsonb language sql security invoker set search_path = '' as $$
  select app.set_staff_suspended($1,$2,$3,$4,$5)
$$;

revoke all on function owner_console.set_staff_suspended(uuid,uuid,uuid,uuid,boolean),
  app.set_staff_suspended(uuid,uuid,uuid,uuid,boolean),
  public.set_staff_suspended(uuid,uuid,uuid,uuid,boolean)
  from public,anon,authenticated,service_role;
grant execute on function app.set_staff_suspended(uuid,uuid,uuid,uuid,boolean),
  public.set_staff_suspended(uuid,uuid,uuid,uuid,boolean) to authenticated;

-- Add a single edit operation to the reviewed owner gateway. Reuse its
-- MFA, owner binding, locked visit, branch validation and platform audit.
do $patch$
declare
  ddl text;
begin
  -- A POS might have passed its PIN check just before the operator was
  -- suspended. Recheck under the existing profile lock at shift insertion.
  -- Do not touch existing shifts, drawers, or the shift-closing path.
  select replace(pg_get_functiondef(p.oid),chr(13),'') into strict ddl from pg_proc p
    where p.oid='owner_console.guard_removed_staff()'::regprocedure
      and md5(replace(p.prosrc,chr(13),''))='993f127a05a2e97b2bc7c9910eab0679';
  ddl:=replace(ddl,
    $old$and ep.deleted_at is null and d.deleted_at is null for share of ep,d;$old$,
    $new$and ep.deleted_at is null and ep.employment_status='active'
       and d.deleted_at is null for share of ep,d;$new$);
  if strpos(ddl,$marker$ep.deleted_at is null and ep.employment_status='active'$marker$)=0 then
    raise exception 'Unexpected shift insertion guard';
  end if;
  execute ddl;

  select replace(pg_get_functiondef(p.oid),chr(13),'') into strict ddl from pg_proc p
    where p.oid='app.platform_owner_manage(uuid,uuid,text,jsonb)'::regprocedure
      and md5(replace(p.prosrc,chr(13),''))='420263e67baee6aeaf6d52ae489a9d4b';
  ddl:=replace(ddl,
    $old$'prepare_menu_image_upload','remove_staff_member','remove_revoked_device'$old$,
    $new$'prepare_menu_image_upload','remove_staff_member','remove_revoked_device','set_staff_suspended'$new$);
  ddl:=replace(ddl,$old$if p_operation='remove_staff_member' then$old$,
    $new$if p_operation='set_staff_suspended' then
    if (args-array['p_employee_profile_id','p_suspended']) <> '{}'::jsonb
       or jsonb_typeof(args->'p_employee_profile_id') is distinct from 'string'
       or jsonb_typeof(args->'p_suspended') is distinct from 'boolean' then
      raise insufficient_privilege;
    end if;
    result:=owner_console.set_staff_suspended(org,restaurant,p_branch_id,
      (args->>'p_employee_profile_id')::uuid,(args->>'p_suspended')::boolean);
  elsif p_operation='remove_staff_member' then$new$);
  if strpos(ddl,'owner_console.set_staff_suspended(')=0
     or strpos(ddl,$marker$'remove_revoked_device','set_staff_suspended'$marker$)=0 then
    raise exception 'Unexpected management dispatcher';
  end if;
  execute ddl;
end;
$patch$;

commit;
