-- BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001: one newly created LIVE attempt per explicitly bounded
-- pilot revision (command-room decision LIVE-PUBLICATION-AND-ATTEMPT-CAP-037 section 4; DECISION D-075).
--
-- STATUS: validated locally and in CI only. This file is applied to the hosted project only under its own exact
-- hosted-application approval, after 20261205130000 (D-074).
--
-- Decision 037 section 4: "The operational restriction alone is NOT accepted." The server enforces, atomically within
-- the claim transaction, a maximum of one newly created LIVE attempt per explicitly bounded pilot revision. Additive
-- and forward-only:
-- 0. app.card_payments_pilot_revisions.max_live_attempts (integer, nullable, no default): NULL = no attempt cap
--    (every revision written before this column and every revision of app.set_card_payments_pilot - an unbounded
--    LIVE revision stays possible for regular operations); 1 = an explicitly bounded LIVE revision. The CHECK
--    card_pilot_revisions_live_attempts admits only 1, and only on an enabled LIVE revision with a LIVE amount cap.
--    The store stays append-only.
-- 1. app.card_provider_attempts.pilot_revision (bigint) and pilot_live_attempt_bounded (boolean), both nullable with
--    no default: the revision a LIVE claim admitted the attempt under (its explicit identity, never inferred from the
--    order revision or a timestamp) and whether that revision was bounded. NULL on TEST and on every row written
--    before these columns. The partial unique index card_attempts_one_live_per_bounded_revision (pilot_revision)
--    WHERE pilot_live_attempt_bounded admits ONE attempt per bounded revision whatever its state: a decline, an
--    unknown, an anomaly, a free or a resolution never replenishes the allowance (LIVE rows are never deleted).
-- 2. app.card_attempts_pilot_revision_guard (new trigger function; BEFORE INSERT OR UPDATE, after the two existing
--    ledger guards by name). Insert: a TEST row carries neither column; a LIVE row carries both or neither; a
--    carried revision is an existing enabled LIVE revision of the row's own organization, restaurant and branch, and
--    the bounded flag equals that revision's bound. Update: both columns are immutable. A broken rule raises 23514.
-- 3. app.card_attempt_claim (CREATE OR REPLACE; signature, return type, owner, ACL, SECURITY DEFINER and the empty
--    search_path unchanged): the 20261104141959 body plus the blocks marked D-075. A LIVE claim that would otherwise
--    create its attempt - after the idempotent replay (6), so a replay keeps answering its own attempt, after the
--    order refusals, which keep their answers, and after the final caller check - is refused card_payments_disabled
--    when its bounded revision already admitted an attempt, with the existing denial evidence card_attempt.denied
--    {denied_reason: live_attempt_cap}. Before that check the bounded revision's window is checked again on the
--    database clock (clock_timestamp(); now() is the transaction's start, before any lock wait): a claim that reaches
--    the admission at or after window_until is refused card_payments_disabled without evidence, as the configuration
--    check refuses an ended window. The insert records the revision and its bound. Claims of the one enabled
--    terminal (payment_terminals_one_admitting_per_org) are serialized by its admission lock, so the next one sees
--    the committed attempt; when another writer of the same bounded revision commits first, the claim waits on the
--    unique index and is refused card_payments_disabled without evidence (like the one claim per order); when that
--    writer rolls back, the claim proceeds. The insert's own waits (that index, a foreign-key check) follow the
--    admission, so the window is checked once more on the database clock when the insert of a bounded attempt
--    ends: at or after window_until the row is undone with the insert's block (SQLSTATE ZC075, raised and caught
--    inside it) and the claim is refused card_payments_disabled without evidence.
-- 4. app.set_card_payments_pilot_bounded (new operator RPC; no wrapper, no grant): writes the explicitly bounded LIVE
--    revision - enabled, mode live, an explicit window and LIVE amount cap, max_live_attempts = 1 - under the same
--    attested approver, operator reference, text rules and pilot-scope lock as app.set_card_payments_pilot, with the
--    private event operator.card_payments_pilot_updated carrying max_live_attempts.
-- 5. app.card_event_detail_ok (CREATE OR REPLACE; IMMUTABLE as before): max_live_attempts joins the allowed detail keys
--    of operator.card_payments_pilot_updated (a widening only).
-- Unchanged: app.set_card_payments_pilot (an OFF is always recordable), TEST, the Edge function and its request,
-- envelope and refusal vocabularies (the cap's refusal is the existing card_payments_disabled), and every other RPC:
-- the status lookup and its reservation, finish, the recording legs, free_order, the orphan resolution and the shift
-- close stay available to an attempt of a bounded revision. No row is written by this migration.

alter table app.card_payments_pilot_revisions add column max_live_attempts integer;
alter table app.card_payments_pilot_revisions add constraint card_pilot_revisions_live_attempts check (
  max_live_attempts is null
  or (max_live_attempts = 1 and enabled and mode = 'live' and max_live_amount_minor is not null));
comment on column app.card_payments_pilot_revisions.max_live_attempts is
  'BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 (D-075; decision 037 section 4): the most LIVE attempts a claim may newly create under this revision. NULL = no attempt cap (app.set_card_payments_pilot; every earlier revision). 1 = an explicitly bounded LIVE revision written by app.set_card_payments_pilot_bounded; enforced by app.card_attempt_claim and the unique index card_attempts_one_live_per_bounded_revision.';

alter table app.card_provider_attempts add column pilot_revision bigint;
alter table app.card_provider_attempts add column pilot_live_attempt_bounded boolean;
comment on column app.card_provider_attempts.pilot_revision is
  'BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 (D-075): the operator revision under which the claim admitted this LIVE attempt (app.card_payments_pilot_revisions.revision). NULL on TEST and on rows written before this column. Checked at the insert and immutable (app.card_attempts_pilot_revision_guard).';
comment on column app.card_provider_attempts.pilot_live_attempt_bounded is
  'BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 (D-075): true when that revision was explicitly bounded (max_live_attempts = 1); then the attempt spends the revision''s one allowance (card_attempts_one_live_per_bounded_revision), whatever its later state. NULL on TEST. Immutable.';
-- One attempt per bounded revision, whatever its state (D-075 point 1).
create unique index card_attempts_one_live_per_bounded_revision
  on app.card_provider_attempts (pilot_revision)
  where pilot_live_attempt_bounded;

-- D-075 point 2: the pilot revision of an attempt - checked at the insert against
-- the revision store, immutable afterwards. Runs after card_attempts_guard and
-- card_attempts_insert_guard (BEFORE triggers fire in name order).
create function app.card_attempts_pilot_revision_guard()
  returns trigger
  language plpgsql
  security definer
  set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if (new.pilot_revision, new.pilot_live_attempt_bounded)
       is distinct from (old.pilot_revision, old.pilot_live_attempt_bounded) then
      raise exception 'card_provider_attempts: the pilot revision of an attempt is immutable' using errcode = '23514';
    end if;
    return new;
  end if;
  if new.mode = 'test' then
    if new.pilot_revision is not null or new.pilot_live_attempt_bounded is not null then
      raise exception 'card_provider_attempts: a TEST attempt carries no pilot revision' using errcode = '23514';
    end if;
    return new;
  end if;
  if (new.pilot_revision is null) <> (new.pilot_live_attempt_bounded is null) then
    raise exception 'card_provider_attempts: the pilot revision and its bound are set together' using errcode = '23514';
  end if;
  if new.pilot_revision is not null and not exists (
       select 1 from app.card_payments_pilot_revisions r
        where r.revision = new.pilot_revision and r.enabled and r.mode = 'live'
          and r.organization_id = new.organization_id and r.restaurant_id = new.restaurant_id
          and r.branch_id = new.branch_id
          and (r.max_live_attempts is not null) = new.pilot_live_attempt_bounded) then
    raise exception 'card_provider_attempts: the pilot revision is not an enabled LIVE revision of this branch with this bound'
      using errcode = '23514';
  end if;
  return new;
end;
$$;
create trigger card_attempts_pilot_revision_guard
  before insert or update on app.card_provider_attempts
  for each row execute function app.card_attempts_pilot_revision_guard();

-- D-075 point 3: the claim (the 20261104141959 body plus the blocks marked D-075).
create or replace function app.card_attempt_claim(
  p_pin_session_id uuid, p_device_id uuid, p_device_session_token text, p_attempt_id text,
  p_mode text, p_amount_minor bigint, p_currency_code text, p_order_id uuid, p_expected_revision integer,
  p_environment text, p_terminals jsonb, p_credentials jsonb, p_key_format_version text,
  p_caller_auth_user_id uuid)
  returns jsonb
  language plpgsql
  volatile
  security definer
  set search_path = ''
as $$
declare
  v_org uuid;
  v_proof jsonb;
  v_rest uuid;
  v_branch uuid;
  v_emp uuid;
  v_membership uuid;
  v_rev app.card_payments_pilot_revisions;
  v_map app.payment_terminals;
  v_mismatch text;
  v_existing app.card_provider_attempts;
  v_status_digest bytea;
  v_dup_digest bytea;
  v_query_key text;
  v_dup_key text;
  v_order public.orders;
  v_shift_id uuid;
  v_drawer_id uuid;
  v_tenant_currency text;
  v_row app.card_provider_attempts;
  v_constraint text;
  v_refusal text;
  v_detail text;
  v_denial text;
begin
  -- (0) request shape — no lock, no write.
  if p_attempt_id is null
     or p_attempt_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
     or p_mode is null or p_mode not in ('test', 'live')
     or p_amount_minor is null or p_amount_minor not between 1 and 99999999999
     or p_currency_code is null or p_currency_code !~ '^[A-Z]{3}$'
     or (p_mode = 'test' and (p_order_id is not null or p_expected_revision is not null))
     or (p_mode = 'live' and (p_order_id is null or p_expected_revision is null)) then
    return jsonb_build_object('ok', false, 'error', 'invalid_request', 'server_ts', clock_timestamp());
  end if;
  -- (0b) D-060 point 2, early: the original caller's binding - before any lock,
  --      proof, evidence write or renewal.
  v_denial := app.card_caller_binding_denial(p_caller_auth_user_id);
  if v_denial is not null then
    return jsonb_build_object('ok', false, 'error', v_denial, 'server_ts', clock_timestamp());
  end if;
  -- (1) the key formatter must be one of the closed candidate set (M7): an
  --     unknown or unselected version is refused before any lock or row.
  if p_key_format_version is null
     or p_key_format_version not in ('alpha16-l20-v1', 'alpha16-l24-v1', 'alpha16-l32-v1') then
    return jsonb_build_object('ok', false, 'error', 'provider_unavailable', 'server_ts', clock_timestamp());
  end if;
  -- (2) terminal / device admission lock first (organization read lock-free
  --     from the device row; the proof re-verifies the scope), then the shared
  --     purge barrier.
  select d.organization_id into v_org from public.devices d where d.id = p_device_id;
  if v_org is null then
    return jsonb_build_object('ok', false, 'error', 'invalid_session', 'server_ts', clock_timestamp());
  end if;
  perform app.card_terminal_lock(v_org, p_device_id);
  perform pg_advisory_xact_lock_shared(hashtextextended('card-purge/v1', 0));
  -- (3) the write-time proof (no JWT gate, no renewal).
  v_proof := app.card_attempt_proof(p_pin_session_id, p_device_id, p_device_session_token, false);
  if (v_proof ->> 'ok') is distinct from 'true' then
    if v_proof ->> 'error' = 'permission_denied' and (v_proof ->> 'proven_scope')::boolean then
      perform app.card_denial_evidence(p_mode, (v_proof ->> 'organization_id')::uuid,
        (v_proof ->> 'restaurant_id')::uuid, (v_proof ->> 'branch_id')::uuid,
        (v_proof ->> 'employee_profile_id')::uuid, p_device_id, null, 'claim', 'permission_denied');
    end if;
    return jsonb_build_object('ok', false, 'error', coalesce(v_proof ->> 'error', 'invalid_session'),
                              'server_ts', clock_timestamp());
  end if;
  if (v_proof ->> 'organization_id')::uuid <> v_org then
    return jsonb_build_object('ok', false, 'error', 'invalid_session', 'server_ts', clock_timestamp());
  end if;
  v_rest := (v_proof ->> 'restaurant_id')::uuid;
  v_branch := (v_proof ->> 'branch_id')::uuid;
  v_emp := (v_proof ->> 'employee_profile_id')::uuid;
  v_membership := (v_proof ->> 'resolved_membership_id')::uuid;
  -- (4) the full-identity lock, before the replay, the identity reads and any
  --     orders lock (D-058 point 5).
  perform app.card_identity_lock(v_org, p_device_id, p_attempt_id);
  -- (4b) D-060 point 2: the caller check again after the terminal, barrier and
  --      identity lock waits, before the configuration events and the replay.
  v_denial := app.card_caller_binding_denial(p_caller_auth_user_id);
  if v_denial is not null then
    return jsonb_build_object('ok', false, 'error', v_denial, 'server_ts', clock_timestamp());
  end if;
  -- (5) configuration checks (§4.55.4 step (3)).
  v_rev := app.card_pilot_revision_current();
  if v_rev.revision is null or not v_rev.enabled or v_rev.window_until <= now()
     or v_rev.organization_id <> v_org or v_rev.restaurant_id <> v_rest or v_rev.branch_id <> v_branch
     or v_rev.mode <> p_mode then
    return jsonb_build_object('ok', false, 'error', 'card_payments_disabled', 'server_ts', clock_timestamp());
  end if;
  select * into v_map from app.payment_terminals t
    where t.organization_id = v_org and t.device_id = p_device_id
      and t.deleted_at is null and t.lifecycle <> 'retired';
  if not found or v_map.lifecycle <> 'enabled' then
    return jsonb_build_object('ok', false, 'error', 'card_payments_disabled', 'server_ts', clock_timestamp());
  end if;
  v_mismatch := case when v_map.mode <> p_mode then 'mapping_mode'
                     else app.card_config_mismatch(p_mode, v_rest, v_map.terminal_ref, v_map.credential_ref,
                                                   p_environment, p_terminals, p_credentials) end;
  if v_mismatch is not null then
    perform app.card_private_event_write(v_org, v_rest, v_branch, null, p_mode,
      'security.card_credential_mismatch', 'employee', 'employee', null, null, v_emp, p_device_id, null,
      jsonb_build_object('check', v_mismatch, 'source', 'claim'));
    return jsonb_build_object('ok', false, 'error', 'card_payments_disabled', 'server_ts', clock_timestamp());
  end if;
  if p_mode = 'test' then
    if v_rev.max_test_amount_minor is null then
      return jsonb_build_object('ok', false, 'error', 'card_payments_disabled', 'server_ts', clock_timestamp());
    end if;
    select coalesce(r.currency_override, o.default_currency)::text into v_tenant_currency
      from public.restaurants r join public.organizations o on o.id = r.organization_id
      where r.id = v_rest and r.organization_id = v_org;
    v_detail := case when p_currency_code is distinct from v_tenant_currency then 'currency_not_supported'
                     when p_amount_minor > v_rev.max_test_amount_minor then 'max_test_amount_exceeded' end;
    if v_detail is not null then
      perform app.card_denial_evidence('test', v_org, v_rest, v_branch, v_emp, p_device_id, null, 'claim', v_detail);
      return jsonb_build_object('ok', false, 'error', 'precondition_failed', 'detail', v_detail,
                                'server_ts', clock_timestamp());
    end if;
  elsif v_rev.max_live_amount_minor is null then
    return jsonb_build_object('ok', false, 'error', 'card_payments_disabled', 'server_ts', clock_timestamp());
  end if;
  -- (6) the idempotent replay: an existing attempt of the identity answers its
  --     own state; different frozen fields are a conflict (no ledger change).
  select * into v_existing from app.card_provider_attempts a
    where a.organization_id = v_org and a.device_id = p_device_id and a.local_operation_id = p_attempt_id;
  if found then
    if v_existing.mode <> p_mode or v_existing.order_id is distinct from p_order_id
       or v_existing.amount_minor <> p_amount_minor or v_existing.currency_code <> p_currency_code then
      return jsonb_build_object('ok', false, 'error', 'conflict', 'attempt_id', v_existing.local_operation_id,
                                'attempt_state', v_existing.state, 'server_ts', clock_timestamp());
    end if;
    return app.card_attempt_envelope(v_existing) || jsonb_build_object(
      'claim_created', false, 'replayed', true, 'attempt_row_id', v_existing.id,
      'organization_id', v_existing.organization_id, 'restaurant_id', v_existing.restaurant_id,
      'device_id', v_existing.device_id, 'local_operation_id', v_existing.local_operation_id,
      'mode', v_existing.mode, 'terminal_ref', v_existing.terminal_ref, 'credential_ref', v_existing.credential_ref,
      'start_deadline_at', v_existing.start_deadline_at);
  end if;
  -- (7) the identity check (D-057 point 1; D-058 points 2 and 7): no sync row,
  --     payment or tombstone of the identity, no digest / key collision.
  v_status_digest := app.card_identity_digest('card-status-key/v1', v_org, p_device_id, p_attempt_id);
  v_dup_digest := app.card_identity_digest('card-duplicate-key/v1', v_org, p_device_id, p_attempt_id);
  v_query_key := app.card_provider_key(v_status_digest, p_key_format_version);
  v_dup_key := app.card_provider_key(v_dup_digest, p_key_format_version);
  if exists (select 1 from public.sync_operations so
              where so.organization_id = v_org and so.device_id = p_device_id and so.local_operation_id = p_attempt_id)
     or exists (select 1 from public.payments p
                 where p.device_id = p_device_id and p.local_operation_id = p_attempt_id)
     or exists (select 1 from app.card_attempt_identity_tombstones t
                 where (t.organization_id = v_org and t.device_id = p_device_id and t.local_operation_id = p_attempt_id)
                    or t.provider_status_digest in (v_status_digest, v_dup_digest)
                    or t.provider_duplicate_digest in (v_status_digest, v_dup_digest)
                    or t.provider_query_key in (v_query_key, v_dup_key)
                    or t.provider_duplicate_key in (v_query_key, v_dup_key))
     or exists (select 1 from app.card_provider_attempts a
                 where a.provider_status_digest in (v_status_digest, v_dup_digest)
                    or a.provider_duplicate_digest in (v_status_digest, v_dup_digest)
                    or a.provider_query_key in (v_query_key, v_dup_key)
                    or a.provider_duplicate_key in (v_query_key, v_dup_key)) then
    return jsonb_build_object('ok', false, 'error', 'conflict', 'detail', 'identity_in_use',
                              'server_ts', clock_timestamp());
  end if;
  -- (8) LIVE preconditions under the orders row FOR UPDATE (the lock
  --     app.record_payment takes first); each read is its own statement after
  --     the lock returned, so READ COMMITTED sees every committed payment.
  if p_mode = 'live' then
    select * into v_order from public.orders o
      where o.id = p_order_id and o.organization_id = v_org and o.branch_id = v_branch and o.deleted_at is null
      for update;
    if not found then
      v_refusal := 'precondition_failed'; v_detail := 'ineligible_order_state';
    elsif v_order.grand_total_minor <= 0 then
      v_refusal := 'order_not_chargeable';
    elsif exists (select 1 from public.payments p
                   where p.organization_id = v_org and p.order_id = p_order_id
                     and p.status = 'completed' and p.deleted_at is null) then
      v_refusal := 'order_already_settled';
    elsif app.order_is_fully_settled(v_org, p_order_id) then
      v_refusal := 'order_already_settled';
    elsif app.card_order_claim_active(v_org, p_order_id) then
      v_refusal := 'payment_in_progress';
    elsif v_order.status not in ('submitted', 'accepted', 'preparing', 'ready', 'served') then
      v_refusal := 'precondition_failed'; v_detail := 'ineligible_order_state';
    elsif v_order.revision <> p_expected_revision then
      v_refusal := 'conflict';
    elsif v_order.grand_total_minor <> p_amount_minor or v_order.currency_code <> p_currency_code then
      v_refusal := 'amount_mismatch';
    elsif p_amount_minor > v_rev.max_live_amount_minor then
      v_refusal := 'precondition_failed'; v_detail := 'max_live_amount_exceeded';
    end if;
    if v_refusal is null then
      select s.id into v_shift_id from public.shifts s
        where s.organization_id = v_org and s.branch_id = v_branch and s.device_id = p_device_id
          and s.status = 'open'
        for update limit 1;
      if v_shift_id is null then
        v_refusal := 'precondition_failed'; v_detail := 'no_open_shift';
      else
        select c.id into v_drawer_id from public.cash_drawer_sessions c
          where c.organization_id = v_org and c.shift_id = v_shift_id and c.status = 'active'
          for update limit 1;
        if v_drawer_id is null then
          v_refusal := 'precondition_failed'; v_detail := 'no_active_drawer';
        end if;
      end if;
    end if;
    -- (8b) D-060 point 2, final: after the orders / shifts / drawers lock waits,
    --      before the refusal evidence or the insert.
    v_denial := app.card_caller_binding_denial(p_caller_auth_user_id);
    if v_denial is not null then
      return jsonb_build_object('ok', false, 'error', v_denial, 'server_ts', clock_timestamp());
    end if;
    if v_refusal is not null then
      if v_refusal = 'precondition_failed' then
        perform app.card_denial_evidence('live', v_org, v_rest, v_branch, v_emp, p_device_id, null, 'claim', v_detail);
      end if;
      return jsonb_build_object('ok', false, 'error', v_refusal, 'server_ts', clock_timestamp())
             || case when v_detail is not null then jsonb_build_object('detail', v_detail) else '{}'::jsonb end;
    end if;
    -- (8c) D-075: one newly created LIVE attempt per explicitly bounded pilot
    --      revision. Only a claim that would otherwise create its attempt is
    --      refused here: after the replay (6), so a replay keeps answering its
    --      own attempt; after the order refusals above, which keep their
    --      answers; after the final caller check (8b), before any evidence.
    --      Whatever the state of the attempt that spent the allowance, it
    --      stays spent. Claims of the one enabled terminal are serialized by
    --      its admission lock (2); any other writer of the same revision is
    --      stopped by the unique index at the insert (9).
    if v_rev.max_live_attempts is not null then
      -- D-075 point 7: the bounded window again, on the database clock.
      -- now() is the transaction's start, and the claim may have waited on
      -- the terminal, identity, order, shift or drawer locks since the
      -- configuration check (5): from window_until on, no attempt is
      -- created under the bounded revision, whatever the allowance.
      -- Refused as (5) refuses an ended window, without evidence.
      if v_rev.window_until <= clock_timestamp() then
        return jsonb_build_object('ok', false, 'error', 'card_payments_disabled', 'server_ts', clock_timestamp());
      end if;
      if exists (select 1 from app.card_provider_attempts a
                  where a.pilot_revision = v_rev.revision and a.pilot_live_attempt_bounded) then
        perform app.card_denial_evidence('live', v_org, v_rest, v_branch, v_emp, p_device_id, null, 'claim',
                                         'live_attempt_cap');
        return jsonb_build_object('ok', false, 'error', 'card_payments_disabled', 'server_ts', clock_timestamp());
      end if;
    end if;
  end if;
  -- (9) the claim: the fresh sent row with its digests, keys and frozen context.
  begin
    insert into app.card_provider_attempts as a (
      organization_id, restaurant_id, branch_id, device_id, local_operation_id, order_id, shift_id,
      cash_drawer_session_id, initiated_by_employee_profile_id, initiated_by_membership_id, mode, state,
      amount_minor, currency_code, expected_revision, terminal_ref, credential_ref,
      provider_status_digest, provider_duplicate_digest, provider_key_format_version,
      provider_query_key, provider_duplicate_key, retention_until, start_deadline_at,
      pilot_revision, pilot_live_attempt_bounded)
    values (
      v_org, v_rest, v_branch, p_device_id, p_attempt_id, p_order_id, v_shift_id,
      v_drawer_id, v_emp, v_membership, p_mode, 'sent',
      p_amount_minor, p_currency_code, case when p_mode = 'live' then p_expected_revision end,
      v_map.terminal_ref, v_map.credential_ref,
      v_status_digest, v_dup_digest, p_key_format_version, v_query_key, v_dup_key,
      case when p_mode = 'test' then clock_timestamp() + interval '90 days' end,
      clock_timestamp() + interval '120 seconds',
      -- D-075: the revision a LIVE attempt is admitted under, and its bound.
      case when p_mode = 'live' then v_rev.revision end,
      case when p_mode = 'live' then v_rev.max_live_attempts is not null end)
    on conflict (organization_id, device_id, local_operation_id) do nothing
    returning a.* into v_row;
    -- D-075 point 7, after the insert's own waits (the unique index behind
    -- another writer, a foreign-key check), which follow the admission (8c):
    -- a bounded attempt whose insert ends at or after window_until is undone
    -- with this block and refused as an ended window, without evidence.
    if v_row.pilot_live_attempt_bounded is true and v_rev.window_until <= clock_timestamp() then
      raise exception 'card_attempt_claim: the bounded window ended during the insert' using errcode = 'ZC075';
    end if;
  exception when unique_violation then
    -- M9: only the key / digest constraints (identity_in_use), the one
    -- claim per order (payment_in_progress) and, D-075, the one LIVE attempt
    -- per bounded revision (card_payments_disabled) are mapped; anything else
    -- raises.
    get stacked diagnostics v_constraint = constraint_name;
    if v_constraint in ('card_attempts_status_digest_key', 'card_attempts_duplicate_digest_key',
                        'card_attempts_query_key_key', 'card_attempts_duplicate_key_key') then
      return jsonb_build_object('ok', false, 'error', 'conflict', 'detail', 'identity_in_use',
                                'server_ts', clock_timestamp());
    elsif v_constraint = 'card_attempts_one_claim_per_order' then
      return jsonb_build_object('ok', false, 'error', 'payment_in_progress', 'server_ts', clock_timestamp());
    elsif v_constraint = 'card_attempts_one_live_per_bounded_revision' then
      -- D-075: another writer of the same bounded revision committed first.
      -- Mapped like the one claim per order, without evidence: this index
      -- wait follows the final caller check (D-060 point 2).
      return jsonb_build_object('ok', false, 'error', 'card_payments_disabled', 'server_ts', clock_timestamp());
    end if;
    raise;
  when sqlstate 'ZC075' then
    -- D-075 point 7: the bounded window ended during the insert; the row is
    -- undone with the block.
    return jsonb_build_object('ok', false, 'error', 'card_payments_disabled', 'server_ts', clock_timestamp());
  end;
  if v_row.id is null then
    -- the identity backstop (a concurrent winner): answer its row as a replay.
    select * into v_existing from app.card_provider_attempts a
      where a.organization_id = v_org and a.device_id = p_device_id and a.local_operation_id = p_attempt_id;
    if v_existing.mode <> p_mode or v_existing.order_id is distinct from p_order_id
       or v_existing.amount_minor <> p_amount_minor or v_existing.currency_code <> p_currency_code then
      return jsonb_build_object('ok', false, 'error', 'conflict', 'attempt_id', v_existing.local_operation_id,
                                'attempt_state', v_existing.state, 'server_ts', clock_timestamp());
    end if;
    return app.card_attempt_envelope(v_existing) || jsonb_build_object(
      'claim_created', false, 'replayed', true, 'attempt_row_id', v_existing.id,
      'organization_id', v_existing.organization_id, 'restaurant_id', v_existing.restaurant_id,
      'device_id', v_existing.device_id, 'local_operation_id', v_existing.local_operation_id,
      'mode', v_existing.mode, 'terminal_ref', v_existing.terminal_ref, 'credential_ref', v_existing.credential_ref,
      'start_deadline_at', v_existing.start_deadline_at);
  end if;
  if p_mode = 'live' then
    perform app.card_audit_write(v_org, v_rest, v_branch, v_emp, p_device_id, 'card_attempt.started',
      jsonb_build_object('attempt_state', 'sent', 'mode', 'live',
                         'amount_minor', p_amount_minor, 'currency_code', p_currency_code));
  end if;
  return app.card_attempt_envelope(v_row) || jsonb_build_object(
    'claim_created', true, 'replayed', false, 'attempt_row_id', v_row.id,
    'organization_id', v_row.organization_id, 'restaurant_id', v_row.restaurant_id,
    'device_id', v_row.device_id, 'local_operation_id', v_row.local_operation_id,
    'mode', v_row.mode, 'terminal_ref', v_row.terminal_ref, 'credential_ref', v_row.credential_ref,
    'start_deadline_at', v_row.start_deadline_at,
    'provider_key_format_version', v_row.provider_key_format_version,
    'provider_query_key', v_row.provider_query_key,
    'provider_duplicate_key', v_row.provider_duplicate_key);
end;
$$;

-- D-075 point 5: the private-event detail allowlist (the 20261104141959 body; max_live_attempts added).
create or replace function app.card_event_detail_ok(p_action text, p_detail jsonb)
  returns boolean
  language sql
  immutable
  parallel safe
  set search_path = ''
as $$
  select p_detail is not null
     and jsonb_typeof(p_detail) = 'object'
     and not exists (select 1 from jsonb_each(p_detail) e
                      where jsonb_typeof(e.value) not in ('string', 'number', 'boolean', 'null'))
     and not exists (
       select 1 from jsonb_object_keys(p_detail) k
        where k <> all (case p_action
          when 'operator.card_payments_pilot_updated' then
            array['enabled', 'mode', 'window_until', 'max_test_amount_minor', 'max_live_amount_minor',
                  'max_live_attempts']
          when 'operator.payment_terminal_updated' then
            array['binding_mode', 'prior_lifecycle', 'new_lifecycle', 'starts_admitted', 'reason_code']
          when 'operator.card_attempt_orphan_resolved' then array['resolution', 'attempt_state']
          when 'operator.card_attempt_test_closed' then array['resolution', 'attempt_state']
          when 'operator.card_test_attempt_hold_updated' then array['target_kind', 'hold']
          when 'operator.card_test_attempts_purged' then
            array['attempts_purged', 'events_purged', 'attempts_deferred', 'events_deferred', 'devices_locked',
                  'cutoff']
          when 'test.card_attempt_denied' then array['rpc', 'denied_reason']
          when 'security.card_credential_mismatch' then array['check', 'source']
          when 'security.card_finish_scope_mismatch' then
            array['organization_id', 'device_id', 'local_operation_id', 'mode', 'amount_minor', 'currency_code']
          when 'security.card_resolution_contradicted' then array['source', 'outcome']
          when 'security.card_provider_field_dropped' then array['field', 'rule', 'source']
          else array[]::text[] end))
     and (p_action <> 'operator.payment_terminal_updated'
          or (p_detail ?& array['binding_mode', 'prior_lifecycle', 'new_lifecycle', 'starts_admitted', 'reason_code']
              and p_detail ->> 'binding_mode' in ('test', 'live')
              and (p_detail -> 'prior_lifecycle' = 'null'::jsonb
                   or p_detail ->> 'prior_lifecycle' in ('configured', 'enabled', 'draining', 'retired'))
              and p_detail ->> 'new_lifecycle' in ('configured', 'enabled', 'draining', 'retired')
              and jsonb_typeof(p_detail -> 'starts_admitted') = 'boolean'
              and p_detail ->> 'reason_code' in ('test_setup', 'test_end', 'live_activation', 'incident',
                                                 'rotation', 'end_of_pilot')))
     and (p_action <> 'security.card_provider_field_dropped'
          or (p_detail ?& array['field', 'rule', 'source']
              and p_detail ->> 'field' in ('provider_reference', 'approval_number', 'voucher_number', 'deposit_id',
                                           'card_last4', 'card_brand_code', 'approval_type', 'pan_entry_mode',
                                           'payment_method_code', 'provider_status_code', 'provider_return_code',
                                           'provider_saved_at', 'error_flag', 'phone_authorization', 'tip_amount',
                                           'provider_amount', 'provider_currency')
              and p_detail ->> 'rule' in ('charset', 'length', 'control_character', 'digit_run',
                                          'masked_pattern', 'format')
              and p_detail ->> 'source' in ('commit', 'lookup', 'release')))
     and (p_action <> 'test.card_recording_refused' or p_detail = '{}'::jsonb);
$$;

-- D-075 point 4: the explicitly bounded LIVE revision (an operator RPC like
-- app.set_card_payments_pilot, section 8.1 of 20261104141959: an attested owner
-- approver, the executor recorded, a private event, refusals RETURNed and
-- writing nothing). An OFF is written by app.set_card_payments_pilot.
create function app.set_card_payments_pilot_bounded(
  p_window_until timestamptz, p_max_live_amount_minor bigint, p_max_live_attempts integer, p_reason text,
  p_operator_reference text, p_actor_app_user_id uuid)
  returns jsonb
  language plpgsql
  volatile
  security definer
  set search_path = ''
as $$
declare
  v_reason text;
  v_reference text;
  v_revision bigint;
begin
  if p_window_until is null or p_max_live_amount_minor is null or p_max_live_attempts is null then
    return jsonb_build_object('ok', false, 'error', 'invalid_request');
  end if;
  if app.card_text_absent(p_operator_reference) or not app.card_attested_approver_ok(p_actor_app_user_id) then
    return jsonb_build_object('ok', false, 'error', 'permission_denied');
  end if;
  if p_reason is null or not coalesce(app.card_safe_text_ok(p_reason, 'reason'), false)
     or not coalesce(app.card_safe_text_ok(p_operator_reference, 'operator_reference'), false)
     or p_max_live_attempts <> 1
     or p_max_live_amount_minor not between 1 and 99999999999
     or p_window_until <= now() then
    return jsonb_build_object('ok', false, 'error', 'precondition_failed', 'detail', 'out_of_contract');
  end if;
  v_reason := app.card_text_canonical(p_reason);
  v_reference := app.card_text_canonical(p_operator_reference);
  -- The revision is drawn under the exclusive pilot-scope lock of
  -- app.set_card_payments_pilot, taken only after every refusal above.
  perform pg_advisory_xact_lock(hashtextextended(
    'card-pilot-revision/v1:20605c2b-3145-4803-a990-bbec3d9c1096:2847c0be-3e31-45a5-957c-508729f1971e', 0));
  insert into app.card_payments_pilot_revisions (organization_id, restaurant_id, branch_id, enabled, mode,
      window_until, max_test_amount_minor, max_live_amount_minor, max_live_attempts, reason, operator_reference,
      actor_app_user_id, executor_principal)
    values ('20605c2b-3145-4803-a990-bbec3d9c1096', 'de3bbc64-edad-4ff4-bccd-c2ef217c1d56',
      '2847c0be-3e31-45a5-957c-508729f1971e', true, 'live', p_window_until, null, p_max_live_amount_minor, 1,
      v_reason, v_reference, p_actor_app_user_id, session_user)
    returning revision into v_revision;
  perform app.card_private_event_write('20605c2b-3145-4803-a990-bbec3d9c1096', 'de3bbc64-edad-4ff4-bccd-c2ef217c1d56',
    '2847c0be-3e31-45a5-957c-508729f1971e', null, null, 'operator.card_payments_pilot_updated',
    'attested_owner_approver', v_reference, p_actor_app_user_id, session_user, null, null, v_reason,
    jsonb_build_object('enabled', true, 'mode', 'live', 'window_until', p_window_until,
                       'max_test_amount_minor', null, 'max_live_amount_minor', p_max_live_amount_minor,
                       'max_live_attempts', 1));
  return jsonb_build_object('ok', true, 'revision', v_revision, 'enabled', true, 'mode', 'live',
    'window_until', p_window_until, 'max_test_amount_minor', null, 'max_live_amount_minor', p_max_live_amount_minor,
    'max_live_attempts', 1);
end;
$$;

-- The two new functions: no grant to any app role (the hosted default ACL stamps
-- new functions, so PUBLIC and every app role are revoked explicitly).
revoke all on function
  app.card_attempts_pilot_revision_guard(),
  app.set_card_payments_pilot_bounded(timestamptz, bigint, integer, text, text, uuid)
from public, anon, authenticated, service_role;

comment on function app.set_card_payments_pilot_bounded(timestamptz, bigint, integer, text, text, uuid) is
  'BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 (D-075; decision 037 section 4): the operator revision that enables LIVE with at most one newly created LIVE attempt (max_live_attempts = 1). Operator-only (no grant); an attested owner approver, the executor recorded, a private event. An OFF is written by app.set_card_payments_pilot.';
comment on function app.card_attempts_pilot_revision_guard() is
  'BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 (D-075): checks the pilot revision a LIVE attempt is inserted with (an enabled LIVE revision of its branch, with its bound) and keeps it immutable; TEST rows carry none.';
