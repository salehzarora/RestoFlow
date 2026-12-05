-- BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: the anomaly / no-charge gap (command-room decisions
-- LIVE-ENGINEERING-EXECUTION-036 section 3 and LIVE-PUBLICATION-AND-ATTEMPT-CAP-037 section 3; DECISION D-074).
--
-- STATUS: the narrow D-074 direction is accepted by decision 037 section 3, which also says "do not apply it yet".
-- This file is validated locally and in CI only. It is applied to the hosted project only under its own exact
-- hosted-application approval, and the POS changes that depend on it merge only after that application.
--
-- The gap (readiness package 035 section 2.1): a LIVE attempt whose provider reply could not be read is the
-- out_of_contract anomaly (charge_may_exist = true). The manager free of API_CONTRACT section 4.55.6 refuses it
-- (charge_may_exist), and the operator resolution of section 4.55.7 knows only provider_voided and
-- provider_refunded. When the provider documents that NO charge exists, nothing can free the order, and
-- app.card_shift_close_blocked keeps that till's shift from closing.
--
-- Forward-only. One nullable column, and three functions re-emitted with CREATE OR REPLACE and their unchanged
-- signatures, return types, languages, volatility, SECURITY DEFINER and empty search_path, so each keeps its OID,
-- owner and ACL:
-- 0. app.card_provider_attempts.charge_evidence_at (timestamptz; no default, no backfill): the database time at which
--    the ledger first held provider evidence that contradicts "no charge" - a stored authorization, voucher or
--    deposit, the provider's success return code 0, an approved / pending / duplicate / phone_authorization class,
--    or an anomaly code other than out_of_contract. A later lookup overwrites the stored return code, class and
--    anomaly code, so the current values alone cannot show that such evidence was never stored; this marker can.
--    The two ledger guards below own it: the insert guard marks a LIVE row inserted with such evidence, and the
--    update guard marks the first accepted write of a LIVE attempt whose old or new values hold it; both then keep
--    it. Whatever a writer supplies is replaced, so no writer can set, move or clear it, and it stays NULL on TEST.
--    A row written before this column carries its earlier evidence only in its current values, so both predicates
--    below check the marker AND the current values (the hosted project holds no LIVE attempt; the application's
--    PRE check confirms it).
-- 1. app.card_attempt_free_order (the public wrapper is untouched):
--    - One provider confirmation binds one attempt, on EVERY manager free. A LIVE free with a reference takes a
--      transaction advisory lock on card-free-reference/v1:<organization>:<lower reference>, and a reference that
--      another attempt of the organization carries (compared case-insensitively) is refused confirmation_required.
--      The in-progress free (no anomaly) and the no-charge free below share that lock and that check, so neither
--      path can write a reference the other path wrote, concurrently or later.
--    - The manager free also accepts a LIVE unknown or released attempt whose ONLY open charge doubt is the
--      out_of_contract anomaly (the "no-charge free"), when all of these hold:
--      - no provider evidence of a charge was ever stored: charge_evidence_at is NULL; approval_number,
--        voucher_number and deposit_id are NULL; the stored return code is not the provider's success code 0 (an
--        absent or unreadable code is no such fact); the last provider class is not approved, pending, duplicate
--        or phone_authorization;
--      - the start deadline has passed (start_deadline_at <= now), AND a provider lookup was recorded at or after
--        both that deadline and the row's leaving sent (last_lookup_at >= greatest(coalesce(finished_at,
--        started_at), start_deadline_at)). The deadline alone is never taken as proof that the provider cannot
--        still complete an earlier request: the free rests on that later lookup and on the manager's documented
--        provider confirmation, specific to this transaction, that no charge exists and no commit remains pending;
--        a later exact approval still reaches the orphan path;
--      - the documented provider evidence of section 4.55.6 (source, reference and reason) under the reference
--        rule above.
--    The free then clears charge_may_exist in the same write as the free stamp. The anomaly code stays as
--    history, and the tenant audit row card_attempt.order_freed also carries anomaly_code (the owner projection
--    app.audit_safe_detail still shows attempt_state and confirmation_source only). Every other anomaly code is
--    refused charge_may_exist as before: amount_mismatch, currency_mismatch and preauthorization report a
--    transaction; voided, refunded and partial_refund are the operator's provider_voided / provider_refunded.
-- 2. app.card_attempts_guard (the trigger is untouched). charge_may_exist may be cleared by the manager free stamp
--    only when the same no-charge predicate holds on the old row and that same write stores no provider evidence
--    of a charge (no authorization, voucher or deposit, no success return code 0, no approved / pending /
--    duplicate / phone_authorization class, the anomaly code unchanged); otherwise the write raises 42501 as any
--    broken free predicate does. Every other clearing outside an exact approved / declined result stays a silent
--    no-op. The guard keeps the charge_evidence_at marker (point 0), and it is the final boundary of the reference
--    rule: any write of a confirmation reference takes the same advisory lock and raises 23514 when another attempt
--    of the organization carries that reference. lookup_reserved_at stays mutable, as before.
-- 3. app.card_attempts_insert_guard (the trigger is untouched): the marker of point 0 at the insert - set on a LIVE
--    row inserted with such evidence, NULL otherwise (TEST always), whatever the insert supplies.
-- Unchanged: every other table, column, constraint, index, policy and grant; every other function; the Edge
-- function and its request, envelope and refusal vocabularies; the close predicate; resolve_orphan. A later exact
-- approval of a freed attempt is orphan_approved (reason order_freed), never recorded in-app and never paid again
-- automatically, and it blocks the close of its frozen shift until the operator resolves it (section 4.55.7,
-- unchanged). No row is written by this migration. The body of each function below is the 20261104141959 body plus
-- only the blocks marked D-074.

alter table app.card_provider_attempts add column charge_evidence_at timestamptz;

comment on column app.card_provider_attempts.charge_evidence_at is
  'BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001 (D-074; decision 037 section 3): the database time at which the ledger first held provider evidence that contradicts "no charge" (a stored authorization, voucher or deposit, the success return code 0, an approved / pending / duplicate / phone_authorization class, or an anomaly code other than out_of_contract). LIVE attempts only (always NULL on TEST). Set and kept by the ledger guards only (app.card_attempts_insert_guard at the insert, app.card_attempts_guard at each update); whatever a writer supplies is replaced, so it is never set, moved or cleared by a writer. NULL = no such evidence since this column exists. The no-charge free of app.card_attempt_free_order requires it NULL.';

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
  -- D-074: the no-charge free. Its ONLY open charge doubt is the out_of_contract anomaly (a provider reply that
  -- could not be read); no provider evidence of a charge was ever stored (the charge_evidence_at marker, and the
  -- current values: no authorization, voucher or deposit, no success return code 0, no approved / pending /
  -- duplicate / phone_authorization class); and the start deadline has passed. The deadline is a precondition,
  -- never proof that the provider cannot still complete an earlier request: the lookup rule below and the manager's
  -- transaction-specific provider confirmation carry the free. Every other anomaly stays charge_may_exist.
  v_no_charge := a.mode = 'live' and a.state in ('unknown', 'released') and a.resolution is null
                 and a.charge_may_exist and a.provider_anomaly_code = 'out_of_contract'
                 and a.charge_evidence_at is null
                 and a.approval_number is null and a.voucher_number is null and a.deposit_id is null
                 and a.provider_return_code is distinct from 0
                 and coalesce(a.provider_return_class, 'unclassified')
                       not in ('approved', 'pending', 'duplicate', 'phone_authorization')
                 and a.start_deadline_at <= clock_timestamp();
  -- D-074 (decision 037 section 3): one provider confirmation binds one attempt, on EVERY manager free - the
  -- reference check below is serialized per organization and reference (case-insensitive) for the in-progress free
  -- and the no-charge free alike, so neither path can write a reference the other path wrote.
  if a.mode = 'live' and v_reference is not null then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
      'card-free-reference/v1:' || a.organization_id::text || ':' || pg_catalog.lower(v_reference), 0));
  end if;
  v_detail := case
    when a.mode = 'test' or a.state not in ('unknown', 'released') or a.resolution is not null then 'attempt_not_freeable'
    when a.charge_may_exist and not v_no_charge then 'charge_may_exist'
    when a.last_lookup_at is null or p_confirmation_source is null
         or p_confirmation_source not in ('provider_report', 'provider_back_office')
         or v_reference is null or v_reason is null then 'confirmation_required'
    -- D-074: a reference that another attempt of the organization carries, on every free ...
    when exists (select 1 from app.card_provider_attempts x
                  where x.organization_id = a.organization_id and x.id <> a.id
                    and pg_catalog.lower(x.confirmation_reference) = pg_catalog.lower(v_reference))
      then 'confirmation_required'
    -- ... and, for the no-charge free, no provider lookup recorded at or after both the start deadline and the
    -- row's leaving sent.
    when v_no_charge
         and a.last_lookup_at < greatest(coalesce(a.finished_at, a.started_at), a.start_deadline_at)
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
  -- D-074: the ledger guard enforces the same predicates; a skipped write is never reported as a free.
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
  -- D-074, the manager's no-charge free, whose predicate is enforced below and
  -- raises when broken; a final row's anomaly history never changes (disallowed
  -- changes are no-ops).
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
      -- D-074: with charge_may_exist set, only the no-charge free of
      -- app.card_attempt_free_order (the out_of_contract anomaly; no provider
      -- evidence of a charge, ever - the marker, the current values and the
      -- values this same write stores; the start deadline passed and a lookup
      -- recorded at or after it and after the row left sent) clears it here.
      if not (old.mode = 'live' and old.state in ('unknown', 'released') and new.state = old.state
              and not new.charge_may_exist and old.last_lookup_at is not null
              and new.provider_anomaly_code is not distinct from old.provider_anomaly_code
              and (not old.charge_may_exist
                   or (old.provider_anomaly_code = 'out_of_contract'
                       and old.charge_evidence_at is null
                       and old.approval_number is null and old.voucher_number is null and old.deposit_id is null
                       and old.provider_return_code is distinct from 0
                       and coalesce(old.provider_return_class, 'unclassified')
                             not in ('approved', 'pending', 'duplicate', 'phone_authorization')
                       and new.approval_number is null and new.voucher_number is null and new.deposit_id is null
                       and new.provider_return_code is distinct from 0
                       and coalesce(new.provider_return_class, 'unclassified')
                             not in ('approved', 'pending', 'duplicate', 'phone_authorization')
                       and old.start_deadline_at <= clock_timestamp()
                       and old.last_lookup_at >= greatest(coalesce(old.finished_at, old.started_at),
                                                          old.start_deadline_at)))
              and new.confirmation_source in ('provider_report', 'provider_back_office')
              and coalesce(btrim(new.confirmation_reference), '') <> '' and new.resolution is null) then
        raise exception 'card_provider_attempts: the manager free predicate does not hold' using errcode = '42501';
      end if;
      -- D-074 (decision 037 section 3): one provider confirmation binds one
      -- attempt - the final boundary for every write of a reference, serialized
      -- on the lock app.card_attempt_free_order takes.
      perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
        'card-free-reference/v1:' || new.organization_id::text || ':'
          || pg_catalog.lower(new.confirmation_reference), 0));
      if exists (select 1 from app.card_provider_attempts x
                  where x.organization_id = new.organization_id and x.id <> new.id
                    and pg_catalog.lower(x.confirmation_reference) = pg_catalog.lower(new.confirmation_reference)) then
        raise exception 'card_provider_attempts: a provider confirmation reference binds one attempt'
          using errcode = '23514';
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
  -- D-074 (decision 037 section 3): the contradicting-evidence marker of a LIVE
  -- attempt (always NULL on TEST). Set at the first accepted write whose old or
  -- new values hold provider evidence of a charge, then kept; whatever a writer
  -- puts in the column is replaced here.
  if old.charge_evidence_at is not null then
    new.charge_evidence_at := old.charge_evidence_at;
  elsif old.mode = 'live'
        and (new.approval_number is not null or new.voucher_number is not null or new.deposit_id is not null
             or new.provider_return_code = 0
             or new.provider_return_class in ('approved', 'pending', 'duplicate', 'phone_authorization')
             or coalesce(new.provider_anomaly_code, 'out_of_contract') <> 'out_of_contract'
             or old.approval_number is not null or old.voucher_number is not null or old.deposit_id is not null
             or old.provider_return_code = 0
             or old.provider_return_class in ('approved', 'pending', 'duplicate', 'phone_authorization')
             or coalesce(old.provider_anomaly_code, 'out_of_contract') <> 'out_of_contract') then
    new.charge_evidence_at := clock_timestamp();
  else
    new.charge_evidence_at := null;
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

-- §8.4 ledger insert: a fresh row is sent, unresolved, unfreed; a LIVE drawer
-- session belongs to the frozen shift; D-074: the guard sets the marker.
create or replace function app.card_attempts_insert_guard()
  returns trigger
  language plpgsql
  security definer
  set search_path = ''
as $$
begin
  if new.state <> 'sent' or new.resolution is not null or new.order_freed_at is not null
     or new.charge_may_exist or new.recording_resume_count <> 0 or new.refusal_code is not null then
    raise exception 'card_provider_attempts: a fresh attempt is an unresolved sent claim' using errcode = '23514';
  end if;
  if new.mode = 'live' and not exists (
       select 1 from public.cash_drawer_sessions c
        where c.organization_id = new.organization_id and c.id = new.cash_drawer_session_id
          and c.shift_id = new.shift_id) then
    raise exception 'card_provider_attempts: the drawer session must belong to the frozen shift' using errcode = '23514';
  end if;
  new.created_at := clock_timestamp();
  new.updated_at := new.created_at;
  new.claim_signal_at := new.created_at;
  if new.mode = 'test' then
    new.retention_until := new.created_at + interval '90 days';
  end if;
  -- D-074 (decision 037 section 3): the contradicting-evidence marker at the
  -- insert. A LIVE row inserted with provider evidence of a charge is marked
  -- now; every other row (TEST always) starts NULL, whatever the insert supplies.
  if new.mode = 'live'
     and (new.approval_number is not null or new.voucher_number is not null or new.deposit_id is not null
          or new.provider_return_code = 0
          or new.provider_return_class in ('approved', 'pending', 'duplicate', 'phone_authorization')
          or coalesce(new.provider_anomaly_code, 'out_of_contract') <> 'out_of_contract') then
    new.charge_evidence_at := new.created_at;
  else
    new.charge_evidence_at := null;
  end if;
  return new;
end;
$$;
