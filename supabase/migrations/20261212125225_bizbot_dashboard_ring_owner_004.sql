-- BIZBOT-DASHBOARD-RING-OWNER-004
-- Only the Dashboard branch-mode RPCs accept a signed-in owner at AAL1.
-- Preserve the existing grants and the stronger checks on all shift APIs.
begin;

create or replace function app.get_pos_branch_ring(p_branch_id uuid)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  policy app.pos_shift_alert_policies;
  delegated boolean;
  shift_enabled boolean;
begin
  -- Take the same live ownership locks as the shift owner check. A dashboard
  -- session may read this setting without a second authentication challenge.
  if auth.uid() is null or coalesce(app.current_auth_assurance_level(), '') not in ('aal1','aal2')
     or coalesce(auth.jwt()->>'is_anonymous', 'false') <> 'false' then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  perform 1
    from public.branches b
    join public.restaurants r on r.id=b.restaurant_id and r.organization_id=b.organization_id
    join public.organizations o on o.id=b.organization_id
    join public.memberships m on m.organization_id=b.organization_id
    join public.app_users u on u.id=m.app_user_id
   where b.id=p_branch_id and b.status='active' and b.deleted_at is null
     and r.status='active' and r.deleted_at is null and o.status='active' and o.deleted_at is null
     and u.id=app.current_app_user_id() and u.is_active and u.auth_user_id=auth.uid()
     and m.role in ('org_owner','restaurant_owner') and m.status='active' and m.deleted_at is null
     and (m.restaurant_id is null or m.restaurant_id=b.restaurant_id)
     and (m.branch_id is null or m.branch_id=b.id)
   for share of b,r,o,m,u;
  if not found then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;

  select * into policy from app.pos_shift_alert_policies where branch_id=p_branch_id;
  delegated := coalesce(policy.cashier_mode_policy_revision=policy.revision,false);
  shift_enabled := delegated and policy.enabled and policy.cashier_activation_owner is not null;
  return jsonb_build_object(
    'ok',true,'configured',policy.branch_id is not null,
    'policy_enabled',coalesce(policy.enabled,false),'cap_minutes',policy.cap_minutes,
    'enabled',shift_enabled,
    'revision',case when delegated then policy.cashier_mode_revision else policy.revision end,
    'policy_revision',policy.revision,
    'mode',case when not policy.enabled and policy.device_mode_revision=policy.revision then 'device'
                when shift_enabled then 'shift' else 'temporary' end);
end $$;

create or replace function app.set_pos_branch_ring(p_branch_id uuid,p_expected_revision uuid,
  p_mode text,p_initial_cap_minutes integer default null)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  prior jsonb;
  cap integer;
  pol app.pos_shift_alert_policies;
  new_revision uuid := gen_random_uuid();
begin
  if not app.lock_pos_order_alert_writes() then
    return jsonb_build_object('ok',false,'error','unavailable');
  end if;
  -- The read verifies the authenticated owner and holds the tenant and
  -- membership locks for this transaction, including through both audit writes.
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

  -- Write only a validated mode transition. The independent shift-policy
  -- RPC retains its AAL2 requirement, including for manual cap changes.
  insert into app.pos_shift_alert_policies as current_policy
    (branch_id,organization_id,restaurant_id,revision,enabled,cap_minutes,changed_by,
     device_mode_revision,cashier_mode_policy_revision,cashier_mode_revision,cashier_activation_owner)
  select b.id,b.organization_id,b.restaurant_id,new_revision,p_mode='shift',cap,app.current_app_user_id(),
         case when p_mode='device' then new_revision end,
         case when p_mode='shift' then new_revision end,
         case when p_mode='shift' then gen_random_uuid() end,
         case when p_mode='shift' then app.current_app_user_id() end
    from public.branches b where b.id=p_branch_id
  on conflict (branch_id) do update set
    revision=excluded.revision,enabled=excluded.enabled,cap_minutes=excluded.cap_minutes,
    changed_by=excluded.changed_by,device_mode_revision=excluded.device_mode_revision,
    cashier_mode_policy_revision=excluded.cashier_mode_policy_revision,
    cashier_mode_revision=excluded.cashier_mode_revision,cashier_activation_owner=excluded.cashier_activation_owner
  where current_policy.revision=(prior->>'policy_revision')::uuid
    and (case when current_policy.cashier_mode_policy_revision=current_policy.revision
              then current_policy.cashier_mode_revision else current_policy.revision end)=p_expected_revision
  returning * into pol;
  if not found then return jsonb_build_object('ok',false,'error','stale_policy'); end if;

  update app.pos_shift_alert_consents set state='ended' where branch_id=p_branch_id and state<>'ended';
  perform app.management_audit(pol.organization_id,pol.restaurant_id,p_branch_id,
    'pos_alert.shift_policy_changed',null,jsonb_build_object(
      'enabled',pol.enabled,'cap_minutes',pol.cap_minutes,'revision',pol.revision));
  perform app.management_audit(pol.organization_id,pol.restaurant_id,p_branch_id,
    'pos_alert.branch_ring_mode_changed',null,jsonb_build_object(
      'mode',p_mode,'previous_mode',prior->>'mode','revision',pol.revision));
  return app.get_pos_branch_ring(p_branch_id);
end $$;

commit;
