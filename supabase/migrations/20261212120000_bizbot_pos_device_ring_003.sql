-- BIZBOT-POS-DEVICE-RING-003 / D-076
-- No branch is opted in by this migration. A device consent uses the existing
-- V2 transport, installation fence, private status credential and revoke queue.
begin;

-- An old policy writer always rotates revision. It cannot inherit device mode.
alter table app.pos_shift_alert_policies add column device_mode_revision uuid;
alter table app.pos_shift_alert_consents
  add column device_mode boolean not null default false,
  alter column shift_id drop not null,
  add constraint pos_alert_consent_scope check (
    device_mode = (shift_id is null)
    and (not device_mode or deadline = timestamptz '2099-01-01 00:00:00+00')
  );

-- The cap still belongs only to an enabled shift policy. A device-mode row has
-- enabled=false, so an older shift client cannot issue a shift grant for it.
create function app.get_pos_branch_ring(p_branch_id uuid)
returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare
  base jsonb := app.get_pos_cashier_shift_ring(p_branch_id);
  device boolean;
begin
  if base->'ok' is distinct from 'true'::jsonb then return base; end if;
  select not enabled and device_mode_revision=revision into device
    from app.pos_shift_alert_policies where branch_id=p_branch_id;
  return base || jsonb_build_object('mode',case when device then 'device'
    when base->'enabled'='true'::jsonb then 'shift' else 'temporary' end);
end $$;

create function app.set_pos_branch_ring(p_branch_id uuid,p_expected_revision uuid,
  p_mode text,p_initial_cap_minutes integer default null)
returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare
  prior jsonb;
  result jsonb;
  cap integer;
  pol app.pos_shift_alert_policies;
begin
  if not app.lock_pos_order_alert_writes() then
    return jsonb_build_object('ok',false,'error','unavailable');
  end if;
  -- Takes live, scoped owner and AAL2 proof before disclosing any state.
  prior := app.get_pos_branch_ring(p_branch_id);
  if prior->'ok' is distinct from 'true'::jsonb then return prior; end if;
  if (prior->>'revision')::uuid is distinct from p_expected_revision then
    return jsonb_build_object('ok',false,'error','stale_policy');
  end if;
  if p_mode is null or p_mode not in ('temporary','shift','device')
     or (p_initial_cap_minutes is not null and (p_mode<>'shift' or p_initial_cap_minutes<=0
         or prior->>'cap_minutes' is not null)) then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  if prior->>'mode'=p_mode then return prior; end if;
  if p_mode='shift' then
    cap := coalesce((prior->>'cap_minutes')::integer,p_initial_cap_minutes);
    if cap is null then return jsonb_build_object('ok',false,'error','invalid_request'); end if;
  end if;
  -- The existing owner writer rotates the revision and ends both pending
  -- and active consents. An OFF/ON race cannot resurrect an old activation.
  result := app.set_pos_shift_alert_policy(p_branch_id,(prior->>'policy_revision')::uuid,
    to_jsonb(p_mode='shift'),cap);
  if result->'ok' is distinct from 'true'::jsonb then return result; end if;
  update app.pos_shift_alert_policies
    set device_mode_revision=case when p_mode='device' then revision end,
        cashier_mode_revision=case when p_mode='shift' then gen_random_uuid() end,
        cashier_mode_policy_revision=case when p_mode='shift' then revision end,
        cashier_activation_owner=case when p_mode='shift' then changed_by end
    where branch_id=p_branch_id and revision=(result->>'policy_revision')::uuid
    returning * into strict pol;
  perform app.management_audit(pol.organization_id,pol.restaurant_id,p_branch_id,
    'pos_alert.branch_ring_mode_changed',null,jsonb_build_object(
      'mode',p_mode,'previous_mode',prior->>'mode','revision',pol.revision));
  return app.get_pos_branch_ring(p_branch_id);
end $$;

-- Preserve the staff authority predicate in full. Device authority checks
-- exactly the paired tenant and installation on every status, refresh, claim
-- and acknowledgement. The finite date is a stable V2 protocol ceiling only.
-- Anonymous background activity cannot renew a pairing or a cashier session.
alter function app.pos_order_alert_authority(app.pos_order_alert_registrations)
  rename to pos_staff_order_alert_authority;
revoke all on function app.pos_staff_order_alert_authority(app.pos_order_alert_registrations)
  from public,anon,authenticated,service_role;

create function app.pos_order_alert_authority(p_registration app.pos_order_alert_registrations)
returns timestamptz language plpgsql stable security definer set search_path='' as $$
declare v_deadline timestamptz;
begin
  if p_registration.duty_consent_id is null or not exists(
    select 1 from app.pos_shift_alert_consents
    where id=p_registration.duty_consent_id and device_mode
  ) then
    return app.pos_staff_order_alert_authority(p_registration);
  end if;
  select c.deadline into v_deadline
    from app.pos_shift_alert_consents c
    join app.pos_shift_alert_policies p on p.branch_id=c.branch_id
      and p.revision=c.policy_revision and p.device_mode_revision=p.revision and not p.enabled
    join app.pos_order_alert_settings g on g.revision=c.gate_revision
      and g.enabled and g.revision=(select max(revision) from app.pos_order_alert_settings)
    join app.pos_order_alert_installation_owners own on own.installation_id=c.installation_id
      and own.device_id=c.device_id and own.branch_id=p.branch_id
      and own.restaurant_id=p.restaurant_id and own.organization_id=p.organization_id
    join public.device_sessions ds on ds.id=c.device_session_id and ds.device_id=c.device_id
      and ds.organization_id=p.organization_id and ds.restaurant_id=p.restaurant_id and ds.branch_id=p.branch_id
    join public.devices d on d.id=ds.device_id and d.organization_id=ds.organization_id
      and d.restaurant_id=ds.restaurant_id and d.branch_id=ds.branch_id
    join public.device_pairings dp on dp.id=ds.device_pairing_id and dp.device_id=d.id
      and dp.organization_id=ds.organization_id and dp.restaurant_id=ds.restaurant_id and dp.branch_id=ds.branch_id
    join public.organizations o on o.id=ds.organization_id
    join public.restaurants r on r.id=ds.restaurant_id and r.organization_id=o.id
    join public.branches b on b.id=ds.branch_id and b.restaurant_id=r.id and b.organization_id=o.id
    join app.online_order_settings cfg on cfg.organization_id=ds.organization_id
      and cfg.restaurant_id=ds.restaurant_id and cfg.branch_id=ds.branch_id and cfg.alerts_enabled
   where c.id=p_registration.duty_consent_id and c.device_mode and c.state='active'
     and c.deadline>statement_timestamp()
     and p_registration.enabled and p_registration.retired_at is null
     and c.gate_revision=p_registration.setting_revision
     and c.installation_id=p_registration.installation_id
     and c.device_id=p_registration.device_id and c.device_session_id=p_registration.device_session_id
     and c.pin_session_id=p_registration.pin_session_id and c.membership_id=p_registration.resolved_membership_id
     and c.employee_id=p_registration.employee_profile_id and c.enrollment_status_hash=p_registration.status_secret_hash
     and p.organization_id=p_registration.organization_id and p.restaurant_id=p_registration.restaurant_id
     and p.branch_id=p_registration.branch_id
     and ds.is_active and ds.revoked_at is null and ds.expires_at>statement_timestamp()
     and d.device_type='pos' and d.is_active and d.deleted_at is null
     and dp.status='active' and dp.revoked_at is null and dp.deleted_at is null
     and o.status='active' and o.deleted_at is null and r.status='active' and r.deleted_at is null
     and b.status='active' and b.deleted_at is null;
  return v_deadline;
end $$;
revoke all on function app.pos_order_alert_authority(app.pos_order_alert_registrations)
  from public,anon,authenticated,service_role;

-- An unconfirmed preview remains bound to the original active cashier. Once
-- confirmed, PIN lock, logout, switching employees and closing a shift cannot
-- end a device grant. Administrative revocations remain fail-closed.
create or replace function app.end_pos_shift_alert_bindings() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 if TG_TABLE_NAME='shifts' then
   update app.pos_shift_alert_consents set state='ended' where shift_id=old.id and state<>'ended';
 elsif TG_TABLE_NAME='memberships' then
   update app.pos_shift_alert_consents set state='ended' where membership_id=old.id and state<>'ended';
 elsif TG_TABLE_NAME='employee_profiles' then
   update app.pos_shift_alert_consents set state='ended' where employee_id=old.id and state<>'ended';
 elsif TG_TABLE_NAME='pin_sessions' then
   update app.pos_shift_alert_consents set state='ended' where pin_session_id=old.id
    and state<>'ended' and (not device_mode or state='pending');
 elsif TG_TABLE_NAME='devices' then
   update app.pos_shift_alert_consents set state='ended' where device_id=old.id and state<>'ended';
 elsif TG_TABLE_NAME='device_sessions' then
   update app.pos_shift_alert_consents set state='ended' where device_session_id=old.id and state<>'ended';
 elsif TG_TABLE_NAME='device_pairings' then
   update app.pos_shift_alert_consents c set state='ended' from public.device_sessions ds
    where c.device_session_id=ds.id and ds.device_pairing_id=old.id and c.state<>'ended';
 elsif TG_TABLE_NAME='online_order_settings' then
   update app.pos_shift_alert_consents set state='ended' where branch_id=old.branch_id and state<>'ended';
 elsif TG_TABLE_NAME='app_users' then
   update app.pos_shift_alert_consents c set state='ended' from public.memberships m
    where m.app_user_id=old.id and c.membership_id=m.id and c.state<>'ended';
 elsif TG_TABLE_NAME='branches' then
   update app.pos_shift_alert_consents set state='ended' where branch_id=old.id and state<>'ended';
 elsif TG_TABLE_NAME='restaurants' then
   update app.pos_shift_alert_consents c set state='ended' from app.pos_shift_alert_policies p
    where p.restaurant_id=old.id and c.branch_id=p.branch_id and c.state<>'ended';
 elsif TG_TABLE_NAME='organizations' then
   update app.pos_shift_alert_consents c set state='ended' from app.pos_shift_alert_policies p
    where p.organization_id=old.id and c.branch_id=p.branch_id and c.state<>'ended';
 end if;
 return null;
end $$;

-- Scope changes cannot make a device grant valid again by moving back later.
create trigger end_ring_on_device_scope after update of organization_id,restaurant_id,branch_id on public.devices
  for each row when ((old.organization_id,old.restaurant_id,old.branch_id)
    is distinct from (new.organization_id,new.restaurant_id,new.branch_id))
  execute function app.end_pos_shift_alert_bindings();
create trigger end_ring_on_session_scope after update of organization_id,restaurant_id,branch_id,device_id,session_token_ref on public.device_sessions
  for each row when ((old.organization_id,old.restaurant_id,old.branch_id,old.device_id,old.session_token_ref)
    is distinct from (new.organization_id,new.restaurant_id,new.branch_id,new.device_id,new.session_token_ref))
  execute function app.end_pos_shift_alert_bindings();
create trigger end_ring_on_pairing_scope after update of organization_id,restaurant_id,branch_id on public.device_pairings
  for each row when ((old.organization_id,old.restaurant_id,old.branch_id)
    is distinct from (new.organization_id,new.restaurant_id,new.branch_id))
  execute function app.end_pos_shift_alert_bindings();

-- An invalid FCM token disables its registration. A fresh foreground consent
-- must then be possible without waiting for an artificial expiry.
create function app.end_disabled_pos_device_ring() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  update app.pos_shift_alert_consents set state='ended'
    where id=old.duty_consent_id and device_mode and state='active';
  return null;
end $$;
revoke all on function app.end_disabled_pos_device_ring() from public,anon,authenticated,service_role;
create trigger end_disabled_pos_device_ring after update of enabled on app.pos_order_alert_registrations
  for each row when (old.enabled and not new.enabled and old.duty_consent_id is not null)
  execute function app.end_disabled_pos_device_ring();

-- Only the enrolled branch's current policy selects device mode. Older POS
-- versions cannot accidentally activate this mode via the original shift RPC.
create function app.pos_preview_cashier_order_alert(
  p_installation_id uuid,p_device_id uuid,p_pin_session_id uuid,
  p_device_session_token text,p_consent_id uuid,p_revoke_hash text
) returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare
  ctx jsonb;
  pol app.pos_shift_alert_policies;
  gate app.pos_order_alert_settings;
  c app.pos_shift_alert_consents;
  v_now timestamptz;
begin
  if p_consent_id is null or p_installation_id is null or p_revoke_hash is null or p_revoke_hash !~ '^[0-9a-f]{64}$' then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  if not app.lock_pos_order_alert_writes() then return jsonb_build_object('ok',false,'error','unavailable'); end if;
  if not app.pos_shift_alert_human(p_pin_session_id,p_device_id,p_device_session_token) then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  select p.* into pol from app.pos_shift_alert_policies p
    join public.devices d on d.branch_id=p.branch_id and d.restaurant_id=p.restaurant_id
     and d.organization_id=p.organization_id
    where d.id=p_device_id and p.device_mode_revision=p.revision and not p.enabled for share of p;
  if not found then
    return app.pos_preview_shift_order_alert(p_installation_id,p_device_id,p_pin_session_id,
      p_device_session_token,p_consent_id,p_revoke_hash);
  end if;
  ctx:=app.pos_web_order_context(p_pin_session_id,p_device_id,p_device_session_token);
  if ctx->'ok' is distinct from 'true'::jsonb or ctx->>'pin_expires_at' is null
     or ((ctx->>'branch_id')::uuid,(ctx->>'restaurant_id')::uuid,(ctx->>'organization_id')::uuid)
       is distinct from (pol.branch_id,pol.restaurant_id,pol.organization_id)
     or exists(select 1 from app.pos_order_alert_installation_owners own
         where own.installation_id=p_installation_id and (own.device_id,own.branch_id,own.restaurant_id,own.organization_id)
           is distinct from (p_device_id,pol.branch_id,pol.restaurant_id,pol.organization_id)) then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  select * into gate from app.pos_order_alert_settings order by revision desc limit 1 for share;
  perform 1 from app.online_order_settings where branch_id=pol.branch_id and restaurant_id=pol.restaurant_id
    and organization_id=pol.organization_id and alerts_enabled for share;
  if not found or gate.enabled is distinct from true then
    return jsonb_build_object('ok',false,'error','disabled');
  end if;
  v_now:=clock_timestamp();
  if (ctx->>'pin_expires_at')::timestamptz<=v_now or (ctx->>'session_expires_at')::timestamptz<=v_now then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  update app.pos_shift_alert_consents set state='ended' where device_id=p_device_id and branch_id=pol.branch_id
    and state<>'ended' and (deadline<=v_now or (state='pending' and reserve_until<=v_now)
      or gate_revision<>gate.revision or policy_revision<>pol.revision);
  select * into c from app.pos_shift_alert_consents where id=p_consent_id for update;
  if found then
    if not c.device_mode or c.state<>'pending'
       or (c.installation_id,c.device_id,c.device_session_id,c.pin_session_id,c.policy_revision,c.gate_revision,c.revoke_hash)
         is distinct from (p_installation_id,p_device_id,(ctx->>'device_session_id')::uuid,p_pin_session_id,
            pol.revision,gate.revision,p_revoke_hash)
    then return jsonb_build_object('ok',false,'error','stale_consent'); end if;
  else
    if exists(select 1 from app.pos_shift_alert_consents where state<>'ended'
         and (device_id=p_device_id or installation_id=p_installation_id))
       or exists(select 1 from app.pos_shift_alert_consents
         where installation_id=p_installation_id and revoke_hash=p_revoke_hash)
       or (select count(*) from (select 1 from app.pos_shift_alert_consents
         where device_id=p_device_id and issued_at>v_now-interval '24 hours' limit 24) recent)>=24
    then return jsonb_build_object('ok',false,'error','busy'); end if;
    insert into app.pos_shift_alert_consents(id,installation_id,device_id,device_session_id,pin_session_id,
      employee_id,membership_id,device_mode,branch_id,policy_revision,gate_revision,deadline,issued_at,
      reserve_until,revoke_hash,state)
    values(p_consent_id,p_installation_id,p_device_id,(ctx->>'device_session_id')::uuid,p_pin_session_id,
      (ctx->>'employee_profile_id')::uuid,(ctx->>'resolved_membership_id')::uuid,true,pol.branch_id,pol.revision,
      gate.revision,timestamptz '2099-01-01 00:00:00+00',v_now,v_now+interval '5 minutes',p_revoke_hash,'pending')
    returning * into c;
  end if;
  return jsonb_build_object('ok',true,'mode','device','device_id',c.device_id,'consent_id',c.id,
    'policy_revision',c.policy_revision,'authority_expires_at',c.deadline,'server_time',v_now);
end $$;

create function app.pos_register_device_order_alert(
  p_installation_id uuid,p_device_id uuid,p_pin_session_id uuid,p_device_session_token text,p_consent_id uuid,
  p_policy_revision uuid,p_expected_deadline timestamptz,p_status_secret text,p_fcm_token text,p_consent jsonb
) returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare
  c app.pos_shift_alert_consents;
  r app.pos_order_alert_registrations;
  ctx jsonb;
  reg jsonb;
  v_now timestamptz;
  v_token_hash text;
  v_status_hash text;
begin
  if p_consent is distinct from 'true'::jsonb or p_status_secret is null or p_status_secret !~ '^[0-9a-f]{64}$'
     or p_fcm_token is null or length(p_fcm_token) not between 20 and 4096 or p_fcm_token~'[[:space:][:cntrl:]]' then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  if not app.lock_pos_order_alert_writes() then return jsonb_build_object('ok',false,'error','unavailable'); end if;
  if not app.pos_shift_alert_human(p_pin_session_id,p_device_id,p_device_session_token) then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  ctx:=app.pos_web_order_context(p_pin_session_id,p_device_id,p_device_session_token);
  if ctx->'ok' is distinct from 'true'::jsonb or ctx->>'pin_expires_at' is null then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  perform 1 from app.pos_shift_alert_policies p
    join app.online_order_settings cfg on cfg.organization_id=p.organization_id
      and cfg.restaurant_id=p.restaurant_id and cfg.branch_id=p.branch_id and cfg.alerts_enabled
    where p.organization_id=(ctx->>'organization_id')::uuid and p.restaurant_id=(ctx->>'restaurant_id')::uuid
      and p.branch_id=(ctx->>'branch_id')::uuid and p.revision=p_policy_revision
      and p.device_mode_revision=p.revision and not p.enabled for share of p,cfg;
  if not found then return jsonb_build_object('ok',false,'error','stale_consent'); end if;
  v_token_hash:=encode(sha256(convert_to(p_fcm_token,'UTF8')),'hex');
  v_status_hash:=encode(sha256(convert_to(p_status_secret,'UTF8')),'hex');
  select * into c from app.pos_shift_alert_consents where id=p_consent_id for update;
  v_now:=clock_timestamp();
  if not found or not c.device_mode or c.state='ended' or (c.state='pending' and c.reserve_until<=v_now)
     or c.deadline<=v_now or (ctx->>'pin_expires_at')::timestamptz<=v_now or (ctx->>'session_expires_at')::timestamptz<=v_now
     or (c.installation_id,c.device_id,c.pin_session_id,c.device_session_id,c.branch_id,c.employee_id,
         c.membership_id,c.policy_revision,c.deadline) is distinct from
        (p_installation_id,p_device_id,p_pin_session_id,(ctx->>'device_session_id')::uuid,(ctx->>'branch_id')::uuid,
         (ctx->>'employee_profile_id')::uuid,(ctx->>'resolved_membership_id')::uuid,p_policy_revision,p_expected_deadline)
     or c.gate_revision is distinct from (select revision from app.pos_order_alert_settings order by revision desc limit 1)
     or c.revoke_hash=v_status_hash then
    return jsonb_build_object('ok',false,'error','stale_consent');
  end if;
  if c.state='active' then
    select * into r from app.pos_order_alert_registrations where duty_consent_id=c.id and enabled and retired_at is null;
    if not found or c.enrollment_status_hash is distinct from v_status_hash or c.enrollment_token_hash is distinct from v_token_hash
       or app.pos_order_alert_authority(r) is null then
      return jsonb_build_object('ok',false,'error','stale_consent');
    end if;
  else
    if exists(select 1 from app.pos_shift_alert_consents where installation_id=p_installation_id
         and enrollment_status_hash=v_status_hash)
       or exists(select 1 from app.pos_order_alert_registrations where installation_id=p_installation_id
         and status_secret_hash=v_status_hash) then
      return jsonb_build_object('ok',false,'error','invalid_request');
    end if;
    -- Only a foreground cashier can perform registration. Delegate installation
    -- ownership, transport uniqueness and recording to the existing RPC core.
    reg:=app.pos_register_order_alert_core(p_installation_id,p_fcm_token,p_status_secret,
      p_device_id,p_pin_session_id,p_device_session_token);
    if reg->'ok' is distinct from 'true'::jsonb then return jsonb_build_object('ok',false,'error','unavailable'); end if;
    if c.reserve_until<=clock_timestamp() or (ctx->>'pin_expires_at')::timestamptz<=clock_timestamp() then
      raise exception 'stale enrollment';
    end if;
    update app.pos_order_alert_registrations set duty_consent_id=c.id,registered_at=refreshed_at
      where id=(reg->>'registration_id')::uuid returning * into strict r;
    update app.pos_shift_alert_consents set state='active',enrollment_status_hash=v_status_hash,
      enrollment_token_hash=v_token_hash where id=c.id and state='pending';
    if not found or app.pos_order_alert_authority(r) is null then raise exception 'stale enrollment'; end if;
  end if;
  return jsonb_build_object('ok',true,'mode','device','device_id',c.device_id,'consent_id',c.id,
    'policy_revision',c.policy_revision,'authority_expires_at',c.deadline,'server_time',clock_timestamp(),
    'registration_id',r.id,'generation',r.generation);
exception when others or query_canceled then
  -- Roll back even a successful core registration if binding was interrupted.
  return jsonb_build_object('ok',false,'error','unavailable');
end $$;

create function public.get_pos_branch_ring(p_branch_id uuid)
returns jsonb language sql volatile security invoker set search_path='' as $$
  select app.get_pos_branch_ring(p_branch_id);
$$;

create function public.set_pos_branch_ring(p_branch_id uuid,p_expected_revision uuid,
  p_mode text,p_initial_cap_minutes integer default null)
returns jsonb language sql volatile security invoker set search_path='' as $$
  select app.set_pos_branch_ring(p_branch_id,p_expected_revision,p_mode,p_initial_cap_minutes);
$$;

create function public.pos_preview_cashier_order_alert(
  p_installation_id uuid,p_device_id uuid,p_pin_session_id uuid,
  p_device_session_token text,p_consent_id uuid,p_revoke_hash text
) returns jsonb language sql volatile security invoker set search_path='' as $$
  select app.pos_preview_cashier_order_alert(p_installation_id,p_device_id,p_pin_session_id,
    p_device_session_token,p_consent_id,p_revoke_hash);
$$;

create function public.pos_register_device_order_alert(
  p_installation_id uuid,p_device_id uuid,p_pin_session_id uuid,p_device_session_token text,p_consent_id uuid,
  p_policy_revision uuid,p_expected_deadline timestamptz,p_status_secret text,p_fcm_token text,p_consent jsonb
) returns jsonb language sql volatile security invoker set search_path='' as $$
  select app.pos_register_device_order_alert(p_installation_id,p_device_id,p_pin_session_id,p_device_session_token,
    p_consent_id,p_policy_revision,p_expected_deadline,p_status_secret,p_fcm_token,p_consent);
$$;

revoke all on function public.get_pos_branch_ring(uuid),app.get_pos_branch_ring(uuid),
  public.set_pos_branch_ring(uuid,uuid,text,integer),app.set_pos_branch_ring(uuid,uuid,text,integer),
  public.pos_preview_cashier_order_alert(uuid,uuid,uuid,text,uuid,text),
  app.pos_preview_cashier_order_alert(uuid,uuid,uuid,text,uuid,text),
  public.pos_register_device_order_alert(uuid,uuid,uuid,text,uuid,uuid,timestamptz,text,text,jsonb),
  app.pos_register_device_order_alert(uuid,uuid,uuid,text,uuid,uuid,timestamptz,text,text,jsonb)
  from public,anon,authenticated,service_role;
grant execute on function public.get_pos_branch_ring(uuid),app.get_pos_branch_ring(uuid),
  public.set_pos_branch_ring(uuid,uuid,text,integer),app.set_pos_branch_ring(uuid,uuid,text,integer),
  public.pos_preview_cashier_order_alert(uuid,uuid,uuid,text,uuid,text),
  app.pos_preview_cashier_order_alert(uuid,uuid,uuid,text,uuid,text),
  public.pos_register_device_order_alert(uuid,uuid,uuid,text,uuid,uuid,timestamptz,text,text,jsonb),
  app.pos_register_device_order_alert(uuid,uuid,uuid,text,uuid,uuid,timestamptz,text,text,jsonb)
  to authenticated;
commit;
