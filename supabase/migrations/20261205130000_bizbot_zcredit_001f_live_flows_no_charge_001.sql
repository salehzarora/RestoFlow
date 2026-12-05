-- BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: the anomaly / no-charge gap (command-room decision
-- LIVE-ENGINEERING-EXECUTION-036 section 3; DECISION D-074, PROPOSED).
--
-- STATUS: PROPOSAL. Decision 036 section 3: "Any new financial resolution contract or hosted migration requires
-- specific review and approval before publication or application." This file is validated locally only, inside
-- rolled-back transactions; it is never applied to the hosted project without that review and approval.
--
-- The gap (readiness package 035 section 2.1): a LIVE attempt whose provider reply could not be read is the
-- out_of_contract anomaly (charge_may_exist = true). The manager free of API_CONTRACT section 4.55.6 refuses it
-- (charge_may_exist), and the operator resolution of section 4.55.7 knows only provider_voided and
-- provider_refunded. When the provider documents that NO charge exists, nothing can free the order, and
-- app.card_shift_close_blocked keeps that till's shift from closing.
--
-- Forward-only. It re-emits exactly two functions with CREATE OR REPLACE and their unchanged signatures, return
-- types, languages, volatility, SECURITY DEFINER and empty search_path, so each keeps its OID, owner and ACL:
-- 1. app.card_attempt_free_order (the public wrapper is untouched). The manager free also accepts a LIVE unknown
--    or released attempt whose ONLY open charge doubt is the out_of_contract anomaly (the "no-charge free"),
--    when all of these hold:
--    - no stored provider fact reports an authorization, a voucher or a deposit (approval_number, voucher_number
--      and deposit_id are NULL), the stored return code is not the provider's success code 0 (an absent or
--      unreadable code is no such fact), and the last provider class is not approved, pending, duplicate or
--      phone_authorization;
--    - the start window is over (start_deadline_at <= now): the terminal can no longer start a charge;
--    - a provider lookup ran at or after the row left sent (last_lookup_at >= finished_at);
--    - the documented provider evidence of section 4.55.6 (source, reference and reason), with a reference that
--      no other attempt of the organization carries (case-insensitive; serialized by a transaction advisory lock
--      on card-free-reference/v1:<organization>:<lower reference>).
--    The free then clears charge_may_exist in the same write as the free stamp. The anomaly code stays as
--    history, and the tenant audit row card_attempt.order_freed also carries anomaly_code (the owner projection
--    app.audit_safe_detail still shows attempt_state and confirmation_source only). Every other anomaly code is
--    refused charge_may_exist as before: amount_mismatch, currency_mismatch and preauthorization report a
--    transaction; voided, refunded and partial_refund are the operator's provider_voided / provider_refunded.
--    The in-progress free (no anomaly) is unchanged.
-- 2. app.card_attempts_guard (the trigger is untouched). charge_may_exist may be cleared by the manager free stamp
--    only when the same predicate holds on the old row; otherwise the write raises 42501 as any broken free
--    predicate does. Every other clearing outside an exact approved / declined result stays a silent no-op.
-- Unchanged: every table, constraint, index, policy and grant; every other function; the Edge function and its
-- request, envelope and refusal vocabularies; the close predicate; resolve_orphan. A later exact approval of a
-- freed attempt is orphan_approved (reason order_freed), never recorded in-app, and blocks the close of its
-- frozen shift until the operator resolves it (section 4.55.7, unchanged). No row is written by this migration.
-- The body of each function below is the 20261104141959 body plus only the blocks marked D-074.

create or replace function app.card_attempt_free_order(
  p_pin_session_id uuid, p_device_id uuid, p_device_session_token text, p_attempt_id text,
  p_reason text, p_confirmation_source text, p_confirmation_reference text, p_caller_auth_user_id uuid)
  returns jsonb
  language plpgsql
  volatile
  security definer
  set search_path = ''
as $$
declare
  v_proof jsonb;
  v_resolved jsonb;
  a app.card_provider_attempts;
  v_reason text;
  v_reference text;
  v_detail text;
  v_emp uuid;
  v_device uuid;
  v_denial text;
  v_no_charge boolean;
begin
  if p_attempt_id is null
     or p_attempt_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$' then
    return jsonb_build_object('ok', false, 'error', 'invalid_request', 'server_ts', clock_timestamp());
  end if;
  -- D-060 point 2, early: the original caller's binding.
  v_denial := app.card_caller_binding_denial(p_caller_auth_user_id);
  if v_denial is not null then
    return jsonb_build_object('ok', false, 'error', v_denial, 'server_ts', clock_timestamp());
  end if;
  v_proof := app.card_attempt_proof(p_pin_session_id, p_device_id, p_device_session_token, false);
  if (v_proof ->> 'ok') is distinct from 'true' then
    return jsonb_build_object('ok', false, 'error', coalesce(v_proof ->> 'error', 'invalid_session'),
                              'server_ts', clock_timestamp());
  end if;
  -- D-060 point 2: again after the proof's lock waits, before any attempt lookup.
  v_denial := app.card_caller_binding_denial(p_caller_auth_user_id);
  if v_denial is not null then
    return jsonb_build_object('ok', false, 'error', v_denial, 'server_ts', clock_timestamp());
  end if;
  if v_proof ->> 'role' not in ('manager', 'restaurant_owner', 'org_owner') then
    return jsonb_build_object('ok', false, 'error', 'permission_denied', 'server_ts', clock_timestamp());
  end if;
  v_emp := (v_proof ->> 'employee_profile_id')::uuid;
  v_device := (v_proof ->> 'device_id')::uuid;
  if (not app.card_text_absent(p_reason) and not app.card_safe_text_ok(p_reason, 'reason'))
     or (not app.card_text_absent(p_confirmation_reference)
         and not app.card_safe_text_ok(p_confirmation_reference, 'confirmation_reference')) then
    return jsonb_build_object('ok', false, 'error', 'precondition_failed', 'detail', 'out_of_contract',
                              'server_ts', clock_timestamp());
  end if;
  v_reason := case when p_reason is null then null else app.card_text_canonical(p_reason) end;
  v_reference := case when p_confirmation_reference is null then null
                      else app.card_text_canonical(p_confirmation_reference) end;
  v_resolved := app.card_attempt_resolve(v_proof, p_attempt_id);
  if not (v_resolved ->> 'ok')::boolean then
    return jsonb_build_object('ok', false, 'error', v_resolved ->> 'error', 'server_ts', clock_timestamp());
  end if;
  select * into a from app.card_provider_attempts x where x.id = (v_resolved ->> 'attempt_row_id')::uuid;
  if a.mode = 'live' then
    perform 1 from public.orders o where o.organization_id = a.organization_id and o.id = a.order_id for update;
  end if;
  select * into a from app.card_provider_attempts x where x.id = a.id for update;
  -- D-060 point 2, final: after the orders -> attempt row locks, before the envelope, the
  -- evidence and the free.
  v_denial := app.card_caller_binding_denial(p_caller_auth_user_id);
  if v_denial is not null then
    return jsonb_build_object('ok', false, 'error', v_denial, 'server_ts', clock_timestamp());
  end if;
  if a.order_freed_at is not null then
    return app.card_attempt_envelope(a);
  end if;
  -- D-074 (PROPOSED): the no-charge free. Its ONLY open charge doubt is the out_of_contract anomaly (a provider
  -- reply that could not be read); no stored provider fact reports an authorization, a voucher or a deposit, the
  -- stored return code is not the provider's success code 0, and the last provider class is not approved /
  -- pending / duplicate / phone_authorization; the start window has passed, so the terminal can no longer start
  -- a charge. Every other anomaly stays charge_may_exist.
  v_no_charge := a.mode = 'live' and a.state in ('unknown', 'released') and a.resolution is null
                 and a.charge_may_exist and a.provider_anomaly_code = 'out_of_contract'
                 and a.approval_number is null and a.voucher_number is null and a.deposit_id is null
                 and a.provider_return_code is distinct from 0
                 and coalesce(a.provider_return_class, 'unclassified')
                       not in ('approved', 'pending', 'duplicate', 'phone_authorization')
                 and a.start_deadline_at <= clock_timestamp();
  -- D-074: one provider confirmation binds one attempt - the reference check below is serialized per
  -- organization and reference (case-insensitive).
  if v_no_charge and v_reference is not null then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
      'card-free-reference/v1:' || a.organization_id::text || ':' || pg_catalog.lower(v_reference), 0));
  end if;
  v_detail := case
    when a.mode = 'test' or a.state not in ('unknown', 'released') or a.resolution is not null then 'attempt_not_freeable'
    when a.charge_may_exist and not v_no_charge then 'charge_may_exist'
    when a.last_lookup_at is null or p_confirmation_source is null
         or p_confirmation_source not in ('provider_report', 'provider_back_office')
         or v_reference is null or v_reason is null then 'confirmation_required'
    -- D-074: the no-charge free also needs a provider lookup at or after the row left sent, and a reference that
    -- no other attempt of the organization carries.
    when v_no_charge
         and (a.last_lookup_at < coalesce(a.finished_at, a.started_at)
              or exists (select 1 from app.card_provider_attempts x
                          where x.organization_id = a.organization_id and x.id <> a.id
                            and pg_catalog.lower(x.confirmation_reference) = pg_catalog.lower(v_reference)))
      then 'confirmation_required'
  end;
  if v_detail is not null then
    perform app.card_denial_evidence(a.mode, a.organization_id, a.restaurant_id, a.branch_id, v_emp, v_device,
      a.id, 'free_order', v_detail);
    return jsonb_build_object('ok', false, 'error', 'precondition_failed', 'detail', v_detail,
                              'attempt_id', a.local_operation_id, 'attempt_state', a.state,
                              'server_ts', clock_timestamp());
  end if;
  update app.card_provider_attempts x
    set order_freed_at = clock_timestamp(), order_freed_reason = 'manager_confirmed',
        confirmation_source = p_confirmation_source, confirmation_reference = v_reference,
        order_freed_note = v_reason, charge_may_exist = false
    where x.id = a.id
    returning x.* into a;
  -- D-074: the ledger guard enforces the same predicate; a skipped write is never reported as a free.
  if not found then
    raise exception 'card_attempt_free_order: the ledger guard did not accept the free' using errcode = '42501';
  end if;
  perform app.card_audit_write(a.organization_id, a.restaurant_id, a.branch_id, v_emp, v_device,
    'card_attempt.order_freed', jsonb_build_object('attempt_state', a.state,
                                                   'confirmation_source', a.confirmation_source)
      || case when v_no_charge then jsonb_build_object('anomaly_code', a.provider_anomaly_code)
              else '{}'::jsonb end);
  return app.card_attempt_envelope(a);
end;
$$;

create or replace function app.card_attempts_guard()
  returns trigger
  language plpgsql
  security definer
  set search_path = ''
as $$
declare
  v_old_class text;
  v_mutable_changed boolean;
begin
  if tg_op = 'DELETE' then
    if old.mode = 'test' and old.retention_until <= clock_timestamp() and old.incident_hold_at is null then
      return old;
    end if;
    raise exception 'card_provider_attempts: only an expired, unheld TEST attempt may be purged' using errcode = '42501';
  end if;
  if (new.id, new.organization_id, new.restaurant_id, new.branch_id, new.device_id, new.local_operation_id,
      new.order_id, new.shift_id, new.cash_drawer_session_id, new.initiated_by_employee_profile_id,
      new.initiated_by_membership_id, new.mode, new.amount_minor, new.currency_code, new.expected_revision,
      new.terminal_ref, new.credential_ref, new.provider_status_digest, new.provider_duplicate_digest,
      new.provider_key_format_version, new.provider_query_key, new.provider_duplicate_key,
      new.start_deadline_at, new.started_at, new.created_at, new.retention_until)
     is distinct from
     (old.id, old.organization_id, old.restaurant_id, old.branch_id, old.device_id, old.local_operation_id,
      old.order_id, old.shift_id, old.cash_drawer_session_id, old.initiated_by_employee_profile_id,
      old.initiated_by_membership_id, old.mode, old.amount_minor, old.currency_code, old.expected_revision,
      old.terminal_ref, old.credential_ref, old.provider_status_digest, old.provider_duplicate_digest,
      old.provider_key_format_version, old.provider_query_key, old.provider_duplicate_key,
      old.start_deadline_at, old.started_at, old.created_at, old.retention_until) then
    raise exception 'card_provider_attempts: the frozen attempt facts are immutable' using errcode = '23514';
  end if;
  -- A resolved attempt is final: only the TEST hold metadata may still change.
  if old.resolution is not null then
    v_mutable_changed := (to_jsonb(new) - 'incident_hold_at' - 'incident_hold_reference' - 'updated_at')
                         is distinct from (to_jsonb(old) - 'incident_hold_at' - 'incident_hold_reference' - 'updated_at');
    if v_mutable_changed then
      return null;
    end if;
    new.claim_signal_at := old.claim_signal_at;
    new.updated_at := clock_timestamp();
    return new;
  end if;
  -- State machine: sent -> approved|declined|unknown|released; unknown|released
  -- -> approved|declined; nothing leaves approved or declined.
  if new.state <> old.state
     and not ((old.state = 'sent' and new.state in ('approved', 'declined', 'unknown', 'released'))
              or (old.state in ('unknown', 'released') and new.state in ('approved', 'declined'))) then
    return null;
  end if;
  if old.provider_anomaly_code is not null and new.provider_anomaly_code is null then
    raise exception 'card_provider_attempts: the anomaly code is kept as history' using errcode = '23514';
  end if;
  -- Only a later exact approved / declined result clears charge_may_exist - or,
  -- D-074 (PROPOSED), the manager's no-charge free, whose predicate is enforced
  -- below and raises when broken; a final row's anomaly history never changes
  -- (disallowed changes are no-ops).
  if old.charge_may_exist and not new.charge_may_exist
     and not (old.state in ('unknown', 'released') and new.state in ('approved', 'declined'))
     and not (old.order_freed_at is null and new.order_freed_at is not null
              and new.order_freed_reason = 'manager_confirmed') then
    return null;
  end if;
  if old.state in ('approved', 'declined')
     and new.provider_anomaly_code is distinct from old.provider_anomaly_code then
    return null;
  end if;
  -- The free stamp: set once, never re-stamped (§4.55.6 / §4.55.7 predicates).
  if old.order_freed_at is not null
     and (new.order_freed_at is distinct from old.order_freed_at
          or new.order_freed_reason is distinct from old.order_freed_reason) then
    raise exception 'card_provider_attempts: order_freed_at is never re-stamped' using errcode = '23514';
  end if;
  if (old.confirmation_source, old.confirmation_reference, old.order_freed_note)
     is distinct from (new.confirmation_source, new.confirmation_reference, new.order_freed_note)
     and not (old.order_freed_at is null and new.order_freed_at is not null
              and new.order_freed_reason = 'manager_confirmed') then
    raise exception 'card_provider_attempts: the free confirmation is written only with the manager free'
      using errcode = '23514';
  end if;
  if old.order_freed_at is null and new.order_freed_at is not null then
    if new.order_freed_reason = 'manager_confirmed' then
      -- D-074 (PROPOSED): with charge_may_exist set, only the no-charge free of
      -- app.card_attempt_free_order (the out_of_contract anomaly, no stored
      -- authorization / voucher / deposit, no success return code, no approving
      -- or open class, the start window over, a lookup at or after the row left
      -- sent) clears it here.
      if not (old.mode = 'live' and old.state in ('unknown', 'released') and new.state = old.state
              and not new.charge_may_exist and old.last_lookup_at is not null
              and new.provider_anomaly_code is not distinct from old.provider_anomaly_code
              and (not old.charge_may_exist
                   or (old.provider_anomaly_code = 'out_of_contract'
                       and old.approval_number is null and old.voucher_number is null and old.deposit_id is null
                       and old.provider_return_code is distinct from 0
                       and coalesce(old.provider_return_class, 'unclassified')
                             not in ('approved', 'pending', 'duplicate', 'phone_authorization')
                       and old.start_deadline_at <= clock_timestamp()
                       and old.last_lookup_at >= coalesce(old.finished_at, old.started_at)))
              and new.confirmation_source in ('provider_report', 'provider_back_office')
              and coalesce(btrim(new.confirmation_reference), '') <> '' and new.resolution is null) then
        raise exception 'card_provider_attempts: the manager free predicate does not hold' using errcode = '42501';
      end if;
    elsif new.order_freed_reason = 'orphan_resolved' then
      if new.resolution is null or new.resolution not in ('provider_voided', 'provider_refunded') then
        raise exception 'card_provider_attempts: an orphan free needs a provider void or refund' using errcode = '42501';
      end if;
    else
      raise exception 'card_provider_attempts: unknown free reason' using errcode = '23514';
    end if;
  end if;
  -- The resolution: set once, only on the rows the operator RPC may resolve.
  if new.resolution is not null then
    if old.mode = 'live' then
      v_old_class := app.card_attempt_derive(old) ->> 'classification';
      if not (new.resolution in ('provider_voided', 'provider_refunded')
              and (v_old_class = 'orphan_approved'
                   or (old.state in ('unknown', 'released') and old.charge_may_exist))
              and new.state = old.state) then
        raise exception 'card_provider_attempts: this LIVE attempt cannot be resolved' using errcode = '42501';
      end if;
    else
      if not (new.resolution = 'test_closed'
              and ((old.state = 'sent' and old.start_deadline_at <= clock_timestamp())
                   or old.state in ('unknown', 'released'))) then
        raise exception 'card_provider_attempts: this TEST attempt cannot be closed' using errcode = '42501';
      end if;
    end if;
  end if;
  -- D-059 point 1: the claim signal advances only when the active-claim facts can
  -- change - the state (at most two transitions), the manager free or the
  -- resolution (each once); every other write keeps it, so it terminates.
  if new.state is distinct from old.state or new.order_freed_at is distinct from old.order_freed_at
     or new.resolution is distinct from old.resolution then
    new.claim_signal_at := clock_timestamp();
  else
    new.claim_signal_at := old.claim_signal_at;
  end if;
  new.updated_at := clock_timestamp();
  return new;
end;
$$;
