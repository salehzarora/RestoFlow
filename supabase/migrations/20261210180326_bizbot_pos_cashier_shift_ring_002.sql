-- BIZBOT-POS-SHIFT-RING-002. A branch owner may delegate shift notification
-- enrollment to the cashier already operating each paired POS in that branch.
begin;

alter table app.pos_shift_alert_policies
  add column cashier_mode_policy_revision uuid,
  add column cashier_mode_revision uuid,
  add column cashier_activation_owner uuid references public.app_users(id),
  add constraint pos_shift_alert_cashier_policy_complete
    check ((cashier_mode_revision is null) = (cashier_mode_policy_revision is null)
      and (cashier_activation_owner is null or cashier_mode_revision is not null));

-- Mark the provenance of each end. A manual owner approval always takes
-- precedence and is never overwritten by a cashier.
alter table app.pos_shift_alert_approvals
  add column derived_from_cashier_policy boolean not null default false;


create function app.get_pos_cashier_shift_ring(p_branch_id uuid)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  policy app.pos_shift_alert_policies;
begin
  if app.pos_shift_alert_owner(p_branch_id) is null then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  select * into policy from app.pos_shift_alert_policies where branch_id = p_branch_id;
  return jsonb_build_object(
    'ok',true,'configured',policy.branch_id is not null,
    'policy_enabled',coalesce(policy.enabled,false),'cap_minutes',policy.cap_minutes,
    'enabled',coalesce(policy.enabled and policy.cashier_mode_policy_revision = policy.revision
        and policy.cashier_activation_owner is not null,false),
    'revision',case when policy.cashier_mode_policy_revision = policy.revision
                   then policy.cashier_mode_revision else policy.revision end,
    'policy_revision',policy.revision);
end $$;

create function public.get_pos_cashier_shift_ring(p_branch_id uuid)
returns jsonb language sql volatile security invoker set search_path = '' as $$
  select app.get_pos_cashier_shift_ring(p_branch_id);
$$;
revoke all on function app.get_pos_cashier_shift_ring(uuid),public.get_pos_cashier_shift_ring(uuid)
  from public,anon,authenticated,service_role;
grant execute on function app.get_pos_cashier_shift_ring(uuid),public.get_pos_cashier_shift_ring(uuid)
  to authenticated;

create function app.set_pos_cashier_shift_ring(
  p_branch_id uuid, p_expected_revision uuid, p_enabled boolean,
  p_initial_cap_minutes integer default null
) returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  policy app.pos_shift_alert_policies;
  actor uuid;
  result jsonb;
begin
  if not app.lock_pos_order_alert_writes() then
    return jsonb_build_object('ok',false,'error','unavailable');
  end if;
  actor := app.pos_shift_alert_owner(p_branch_id);
  if actor is null then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  if p_enabled is null then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  select * into policy from app.pos_shift_alert_policies where branch_id = p_branch_id for update;
  if (case when policy.cashier_mode_policy_revision = policy.revision
       then policy.cashier_mode_revision else policy.revision end) is distinct from p_expected_revision then
    return jsonb_build_object('ok',false,'error','stale_policy');
  end if;
  if policy.branch_id is null then
    if not p_enabled or p_initial_cap_minutes is null or p_initial_cap_minutes <= 0 then
      return jsonb_build_object('ok',false,'error','invalid_request');
    end if;
    result := app.set_pos_shift_alert_policy(p_branch_id, null, 'true'::jsonb, p_initial_cap_minutes);
    if result->'ok' is distinct from 'true'::jsonb then return result; end if;
    select * into strict policy from app.pos_shift_alert_policies where branch_id = p_branch_id for update;
  elsif p_initial_cap_minutes is not null or (p_enabled and not policy.enabled) then
    -- Cap changes and explicit policy disables remain with the policy owner.
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  if coalesce(policy.cashier_mode_policy_revision = policy.revision and policy.cashier_activation_owner is not null,false) is distinct from p_enabled then
    update app.pos_shift_alert_policies
       set cashier_mode_policy_revision = revision, cashier_mode_revision = gen_random_uuid(),
           cashier_activation_owner = case when p_enabled then actor end
     where branch_id = p_branch_id;
    if not p_enabled then
      -- Any outstanding preview and grant issued under this delegation ends.
      -- Retain the approval row for history and foreign keys.
      update app.pos_shift_alert_consents c set state = 'ended'
        from app.pos_shift_alert_approvals a
       where c.branch_id = p_branch_id and a.shift_id = c.shift_id
         and a.derived_from_cashier_policy and c.state <> 'ended';
      update app.pos_shift_alert_approvals a
         set approved_until = least(a.approved_until,clock_timestamp())
        from public.shifts sh
       where a.shift_id = sh.id and sh.branch_id = p_branch_id and a.derived_from_cashier_policy;
    end if;
    perform app.management_audit(policy.organization_id,policy.restaurant_id,p_branch_id,
      'pos_alert.cashier_shift_ring_policy_changed',null,
      jsonb_build_object('enabled',p_enabled,'policy_revision',policy.revision));
  end if;
  return app.get_pos_cashier_shift_ring(p_branch_id);
end $$;

create function public.set_pos_cashier_shift_ring(
  p_branch_id uuid, p_expected_revision uuid, p_enabled boolean,
  p_initial_cap_minutes integer default null
) returns jsonb language sql volatile security invoker set search_path = '' as $$
  select app.set_pos_cashier_shift_ring(p_branch_id,p_expected_revision,p_enabled,p_initial_cap_minutes);
$$;
revoke all on function app.set_pos_cashier_shift_ring(uuid,uuid,boolean,integer),
  public.set_pos_cashier_shift_ring(uuid,uuid,boolean,integer) from public,anon,authenticated,service_role;
grant execute on function app.set_pos_cashier_shift_ring(uuid,uuid,boolean,integer),
  public.set_pos_cashier_shift_ring(uuid,uuid,boolean,integer) to authenticated;

create or replace function app.approve_pos_shift_alert_end(p_shift_id uuid,p_policy_revision uuid,p_approved_until timestamptz)
returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare sh public.shifts;actor uuid;pol app.pos_shift_alert_policies;
begin
 if not app.lock_pos_order_alert_writes() then return jsonb_build_object('ok',false,'error','unavailable');end if;
 select * into sh from public.shifts where id=p_shift_id;
 actor:=app.pos_shift_alert_owner(sh.branch_id);
 if actor is null then return jsonb_build_object('ok',false,'error','unauthorized');end if;
 select * into sh from public.shifts where id=p_shift_id for share;
 if app.pos_shift_alert_owner(sh.branch_id) is distinct from actor then return jsonb_build_object('ok',false,'error','unauthorized');end if;
 select * into pol from app.pos_shift_alert_policies where branch_id=sh.branch_id for share;
 if pol.revision is distinct from p_policy_revision or pol.enabled is distinct from true or sh.status<>'open'
 or sh.deleted_at is not null or sh.closed_at is not null or p_approved_until is null or not isfinite(p_approved_until)
 or p_approved_until<=greatest(clock_timestamp(),sh.opened_at) then return jsonb_build_object('ok',false,'error','no_approved_duty');end if;
 insert into app.pos_shift_alert_approvals(shift_id,policy_revision,approved_until,approved_by,derived_from_cashier_policy) values(sh.id,pol.revision,p_approved_until,actor,false)
 on conflict(shift_id) do update set approved_until=excluded.approved_until,policy_revision=excluded.policy_revision,approved_by=actor,derived_from_cashier_policy=false
 where pos_shift_alert_approvals.derived_from_cashier_policy or (pos_shift_alert_approvals.approved_until,pos_shift_alert_approvals.policy_revision)
 is distinct from (excluded.approved_until,excluded.policy_revision);
 if found then
   update app.pos_shift_alert_consents set state='ended' where shift_id=sh.id and state<>'ended';
   perform app.management_audit(sh.organization_id,sh.restaurant_id,sh.branch_id,'pos_alert.shift_end_approved',null,
     jsonb_build_object('shift_id',sh.id,'approved_until',p_approved_until,'revision',pol.revision));
 end if;
 return jsonb_build_object('ok',true,'shift_id',sh.id,'policy_revision',pol.revision,'approved_until',p_approved_until);
end $$;

create or replace function app.pos_preview_shift_order_alert(p_installation_id uuid,p_device_id uuid,p_pin_session_id uuid,
 p_device_session_token text,p_consent_id uuid,p_revoke_hash text)
returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare ctx jsonb;c app.pos_shift_alert_consents;before_expiry timestamptz;v_now timestamptz;gate app.pos_order_alert_settings;
 sh public.shifts;pol app.pos_shift_alert_policies;a app.pos_shift_alert_approvals;
begin
 if p_consent_id is null or p_installation_id is null or p_revoke_hash is null or p_revoke_hash !~ '^[0-9a-f]{64}$' then
   return jsonb_build_object('ok',false,'error','invalid_request'); end if;
 if not app.lock_pos_order_alert_writes() then return jsonb_build_object('ok',false,'error','unavailable');end if;
 -- Pin the existing session limit before normal foreground proof can refresh its idle window.
 select ds.expires_at into before_expiry from public.pin_sessions ps join public.device_sessions ds on ds.id=ps.device_session_id
 where ps.id=p_pin_session_id and ds.device_id=p_device_id;
 if not app.pos_shift_alert_human(p_pin_session_id,p_device_id,p_device_session_token) then
  return jsonb_build_object('ok',false,'error','unauthorized');end if;
 ctx:=app.pos_web_order_context(p_pin_session_id,p_device_id,p_device_session_token);
 if ctx->'ok' is distinct from 'true'::jsonb or ctx->>'pin_expires_at' is null or before_expiry is null then
  return jsonb_build_object('ok',false,'error','unauthorized'); end if;
 if exists(select 1 from app.pos_order_alert_installation_owners where installation_id=p_installation_id and device_id<>p_device_id)
 then return jsonb_build_object('ok',false,'error','unauthorized'); end if;
 select * into sh from public.shifts where device_id=p_device_id and branch_id=(ctx->>'branch_id')::uuid
 and organization_id=(ctx->>'organization_id')::uuid and restaurant_id=(ctx->>'restaurant_id')::uuid
 and opened_by_employee_profile_id=(ctx->>'employee_profile_id')::uuid and resolved_membership_id=(ctx->>'resolved_membership_id')::uuid
 and status='open' and closed_at is null and deleted_at is null for share;
 select * into pol from app.pos_shift_alert_policies where branch_id=sh.branch_id and enabled for share;
 select * into a from app.pos_shift_alert_approvals where shift_id=sh.id and policy_revision=pol.revision for share;
 select * into gate from app.pos_order_alert_settings order by revision desc limit 1 for share;
 v_now:=clock_timestamp();
 -- The current owner-selected revision enables only this employee's own
 -- open shift on this paired device. The server owns both the shift and cap.
 if sh.id is not null and pol.cashier_mode_policy_revision = pol.revision and pol.cashier_activation_owner is not null
    and gate.enabled and before_expiry > v_now
    and sh.opened_at + make_interval(mins => pol.cap_minutes) > v_now
    and exists (select 1 from app.online_order_settings cfg where cfg.branch_id = sh.branch_id
      and cfg.restaurant_id = sh.restaurant_id and cfg.organization_id = sh.organization_id and cfg.alerts_enabled)
    and (a.shift_id is null or a.derived_from_cashier_policy) then
   insert into app.pos_shift_alert_approvals(shift_id,policy_revision,approved_until,approved_by,derived_from_cashier_policy)
   values (sh.id,pol.revision,sh.opened_at + make_interval(mins => pol.cap_minutes),pol.cashier_activation_owner,true)
   on conflict (shift_id) do update
     set policy_revision = excluded.policy_revision, approved_until = excluded.approved_until, approved_by = excluded.approved_by
     where pos_shift_alert_approvals.derived_from_cashier_policy
       and (pos_shift_alert_approvals.policy_revision,pos_shift_alert_approvals.approved_until)
           is distinct from (excluded.policy_revision,excluded.approved_until);
   select * into a from app.pos_shift_alert_approvals where shift_id = sh.id and policy_revision = pol.revision;
 end if;
 if a.shift_id is null or least(a.approved_until,sh.opened_at+make_interval(mins=>pol.cap_minutes),before_expiry)<=v_now
 or not exists(select 1 from app.online_order_settings where branch_id=sh.branch_id and alerts_enabled)
 or gate.enabled is distinct from true then
   return jsonb_build_object('ok',false,'error','no_approved_duty'); end if;
 update app.pos_shift_alert_consents set state='ended' where (device_id=p_device_id or installation_id=p_installation_id)
   and state<>'ended' and (deadline<=v_now or(state='pending' and reserve_until<=v_now));
 select * into c from app.pos_shift_alert_consents where id=p_consent_id;
 if found then
   if c.state<>'pending' or c.installation_id<>p_installation_id or c.device_id<>p_device_id or c.shift_id<>sh.id
      or c.pin_session_id<>p_pin_session_id or c.policy_revision<>pol.revision or c.gate_revision<>gate.revision or c.revoke_hash<>p_revoke_hash then
     return jsonb_build_object('ok',false,'error','stale_consent'); end if;
 else
   if exists(select 1 from app.pos_shift_alert_consents where state<>'ended' and (device_id=p_device_id or installation_id=p_installation_id))
     or exists(select 1 from app.pos_shift_alert_consents where installation_id=p_installation_id and revoke_hash=p_revoke_hash)
     or (select count(*) from (select 1 from app.pos_shift_alert_consents where device_id=p_device_id and issued_at>v_now-interval '24 hours' limit 24) recent)>=24
     then return jsonb_build_object('ok',false,'error','busy');end if;
   insert into app.pos_shift_alert_consents(id,installation_id,device_id,device_session_id,pin_session_id,employee_id,membership_id,shift_id,
     branch_id,policy_revision,gate_revision,deadline,issued_at,reserve_until,revoke_hash,state)
   values(p_consent_id,p_installation_id,p_device_id,(ctx->>'device_session_id')::uuid,p_pin_session_id,sh.opened_by_employee_profile_id,
     sh.resolved_membership_id,sh.id,sh.branch_id,pol.revision,gate.revision,least(a.approved_until,sh.opened_at+make_interval(mins=>pol.cap_minutes),before_expiry),
     v_now,v_now+interval '5 minutes',p_revoke_hash,'pending') returning * into c;
 end if;
 return jsonb_build_object('ok',true,'mode','shift','consent_id',c.id,'shift_id',c.shift_id,'policy_revision',c.policy_revision,
   'authority_expires_at',c.deadline,'server_time',v_now);
end $$;

-- BIZBOT-POS-SHIFT-RING-002: additive fields on scoped inbox discovery only.
create or replace function app.pos_web_order_inbox(
  p_pin_session_id uuid,p_device_id uuid,p_device_session_token text,
  p_request_id uuid default null,p_before_created_at timestamptz default null,
  p_before_id uuid default null,p_limit integer default 50
) returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  v_context jsonb;
  v_request public.web_order_requests;
  v_now timestamptz;
  v_rows jsonb;
  v_count integer;
  v_has_more boolean;
  v_cursor jsonb;
  v_ordering_open boolean := false;
  v_alerts_enabled boolean := false;
begin
  v_context:=app.pos_web_order_context(p_pin_session_id,p_device_id,p_device_session_token);
  if (v_context->>'ok') is distinct from 'true' then
    return jsonb_build_object('ok',false,'error',v_context->>'error','entity','web_order_request');
  end if;
  if p_limit is null or p_limit not between 1 and 50
     or (p_before_created_at is null)<>(p_before_id is null)
     or (p_before_created_at is not null and not isfinite(p_before_created_at))
     or (p_request_id is not null and p_before_id is not null) then
    return jsonb_build_object('ok',false,'error','invalid_request','entity','web_order_request');
  end if;
  if p_request_id is not null then
    -- A terminal reconciliation read must wait for an in-flight decision and
    -- read the committed row, rather than reporting its old pending snapshot.
    select * into v_request from public.web_order_requests w
      where w.id=p_request_id and w.organization_id=(v_context->>'organization_id')::uuid
        and w.restaurant_id=(v_context->>'restaurant_id')::uuid
        and w.branch_id=(v_context->>'branch_id')::uuid for share;
    if not found then
      return jsonb_build_object('ok',false,'error','not_found','entity','web_order_request');
    end if;
    v_now:=clock_timestamp();
    if (v_context->>'pin_expires_at')::timestamptz<=v_now
       or (v_context->>'session_expires_at')::timestamptz<=v_now then
      return jsonb_build_object('ok',false,'error','invalid_session','entity','web_order_request');
    end if;
    return jsonb_build_object('ok',true,'server_time',v_now,
      'requests',jsonb_build_array(app.pos_web_order_view(v_request,v_now)),
      'has_more',false,'next_cursor',null);
  end if;
  v_now:=clock_timestamp();
  select coalesce(jsonb_agg(app.pos_web_order_view(q.r,v_now)
           order by (q.r).created_at desc,(q.r).id desc),'[]'::jsonb),count(*)::integer
    into v_rows,v_count
    from (
      select w as r from public.web_order_requests w
      where w.organization_id=(v_context->>'organization_id')::uuid
        and w.restaurant_id=(v_context->>'restaurant_id')::uuid
        and w.branch_id=(v_context->>'branch_id')::uuid
        and w.status='pending' and w.expires_at>v_now
        and (p_before_created_at is null or (w.created_at,w.id)<(p_before_created_at,p_before_id))
      order by w.created_at desc,w.id desc limit p_limit+1
    ) q;
  v_has_more:=v_count>p_limit;
  if v_has_more then
    v_rows:=v_rows-p_limit;
    v_cursor:=jsonb_build_object('created_at',v_rows->(p_limit-1)->'created_at',
      'id',v_rows->(p_limit-1)->'request_id');
  end if;
  -- Read the current Dashboard policy and the same published pickup, pause,
  -- branch-hours and platform admission gates used by the Storefront. Do not
  -- render the entire public menu for each till's discovery poll.
  begin
    select cfg.alerts_enabled,
      coalesce(cfg.ordering_enabled and app.online_ordering_open(s.slug)
        and coalesce(r.currency_override,o.default_currency)='ILS'
        and (not b.tax_enabled or b.tax_mode='exclusive')
        and (select h.open_now from app.storefront_service_window(
          s.opening_hours,coalesce(b.timezone,r.timezone),v_now) h),false)
      into v_alerts_enabled,v_ordering_open
      from app.online_order_settings cfg
      join public.organizations o on o.id=cfg.organization_id
      join public.restaurants r on (r.organization_id,r.id)=(cfg.organization_id,cfg.restaurant_id)
      join public.branches b on (b.organization_id,b.restaurant_id,b.id)=(cfg.organization_id,cfg.restaurant_id,cfg.branch_id)
      left join public.restaurant_storefront_profiles s
        on (s.organization_id,s.restaurant_id,s.storefront_branch_id)=(cfg.organization_id,cfg.restaurant_id,cfg.branch_id)
        and s.deleted_at is null
      where (cfg.organization_id,cfg.restaurant_id,cfg.branch_id)=
        ((v_context->>'organization_id')::uuid,(v_context->>'restaurant_id')::uuid,(v_context->>'branch_id')::uuid);
  exception when invalid_parameter_value or invalid_datetime_format then
    -- A bad storefront timezone closes pickup but cannot hide pending orders.
    v_ordering_open:=false;
  end;
  return jsonb_build_object('ok',true,'server_time',v_now,'requests',v_rows,
    'has_more',v_has_more,'next_cursor',v_cursor,'ordering_open',coalesce(v_ordering_open,false),
    'branch_alerts_enabled',coalesce(v_alerts_enabled,false));
end;
$$;

commit;
