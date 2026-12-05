-- BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-TIMING-AND-POLL-GUARDS-001 (DECISION D-073 point 5; review fix R1): the atomic
-- lookup reservation of the pos-card-charge `status` action.
--
-- The adapter used to decide the start-deadline hold, the automatic poll cap and the 3 s cadence on its adapter read,
-- contact the provider, and only then stamp the lookup and count the poll inside app.card_attempt_finish. Two
-- concurrent status requests could therefore both pass the read-time checks and both reach the provider: the cap could
-- be exceeded by the number of concurrent requests and the cadence bypassed. This migration closes that window with a
-- reservation taken under the attempt row lock BEFORE any provider request.
--
-- Forward-only and additive:
--   * one nullable column, app.card_provider_attempts.lookup_reserved_at (no default, no backfill; NULL = never
--     reserved). It is not a frozen fact, never a provider fact, never a tenant-audited change and never advances the
--     claim signal (the existing guard keeps claim_signal_at for a write that changes no state, free or resolution);
--   * one scope-bound service-only function, app.card_attempt_lookup_reserve, with its SECURITY INVOKER public
--     wrapper, granted to service_role only on both layers (the D-035 / D-036 pairing of the 001D service-only set).
-- app.card_attempt_finish, app.card_attempt_adapter_read, the guard triggers, every other routine, table, policy and
-- grant are unchanged. A lookup that follows a reservation is finished with p_poll_source NULL, so it is never counted
-- twice; last_lookup_at keeps its meaning (the last lookup whose result was recorded by a finish), so the manager-free
-- predicate (old.last_lookup_at is not null) is never satisfied by a reservation alone. A function deployed before this
-- change never calls the reservation and keeps counting inside finish exactly as before.

alter table app.card_provider_attempts add column lookup_reserved_at timestamptz;

comment on column app.card_provider_attempts.lookup_reserved_at is
  'BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-TIMING-AND-POLL-GUARDS-001 (D-073 point 5): the database time of the last provider-lookup reservation by app.card_attempt_lookup_reserve, taken under the attempt row lock before the provider is contacted. Adapter bookkeeping only: not a provider fact, never audited, never advances claim_signal_at. NULL = never reserved.';

-- The reservation (API_CONTRACT §4.55.5 as amended by D-073 point 5). Scope-bound like app.card_attempt_finish
-- (D-056 point 4; no session proof, no caller binding - D-060 point 4): the row is addressed by its server id and
-- written only when the organization, device, identity, mode, amount and currency equal the adapter-read values of the
-- same request; a mismatch writes the same security.card_finish_scope_mismatch evidence as finish. Under the row lock it
-- re-checks, in order: an unresolved sent / unknown / released attempt; its start deadline passed (the D-070 / D-071 /
-- D-073 point 1 hold); for p_poll_source 'auto', fewer than 90 automatic polls (D-073 point 2: every role, per
-- attempt); for every source, no recorded lookup and no reservation inside the last 3 s (a stamp ahead of the clock
-- never suppresses a call and never hides the other stamp). Only then it stamps lookup_reserved_at and, for 'auto', consumes one poll slot. The answer
-- is the attempt envelope plus lookup_reserved (boolean) and, at the cap only, lookup_refusal 'poll_limit'.
create function app.card_attempt_lookup_reserve(
  p_attempt_row_id uuid, p_organization_id uuid, p_device_id uuid, p_local_operation_id text,
  p_mode text, p_amount_minor bigint, p_currency_code text, p_poll_source text)
  returns jsonb
  language plpgsql
  volatile
  security definer
  set search_path = ''
as $$
declare
  a app.card_provider_attempts;
  v_now timestamptz;
  v_last timestamptz;
  v_updated integer;
begin
  if p_attempt_row_id is null or p_poll_source is null or p_poll_source not in ('auto', 'operator') then
    return jsonb_build_object('ok', false, 'error', 'invalid_request', 'server_ts', clock_timestamp());
  end if;
  select * into a from app.card_provider_attempts x where x.id = p_attempt_row_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'error', 'attempt_not_found', 'server_ts', clock_timestamp());
  end if;
  if a.organization_id is distinct from p_organization_id or a.device_id is distinct from p_device_id
     or a.local_operation_id is distinct from p_local_operation_id or a.mode is distinct from p_mode
     or a.amount_minor is distinct from p_amount_minor or a.currency_code is distinct from p_currency_code then
    perform app.card_private_event_write(a.organization_id, a.restaurant_id, a.branch_id, a.id, a.mode,
      'security.card_finish_scope_mismatch', 'adapter', 'card_adapter', null, null, null, a.device_id, null,
      jsonb_build_object(
        'organization_id', a.organization_id is distinct from p_organization_id,
        'device_id', a.device_id is distinct from p_device_id,
        'local_operation_id', a.local_operation_id is distinct from p_local_operation_id,
        'mode', a.mode is distinct from p_mode,
        'amount_minor', a.amount_minor is distinct from p_amount_minor,
        'currency_code', a.currency_code is distinct from p_currency_code));
    return jsonb_build_object('ok', false, 'error', 'conflict', 'detail', 'attempt_scope_mismatch',
                              'server_ts', clock_timestamp());
  end if;
  -- The decisions below read the clock after the row lock, so a request that waited behind another reservation
  -- decides on that reservation's committed stamp and count.
  v_now := clock_timestamp();
  -- (1) Only an unresolved sent / unknown / released attempt is ever looked up.
  if a.resolution is not null or a.state not in ('sent', 'unknown', 'released') then
    return app.card_attempt_envelope(a) || jsonb_build_object('lookup_reserved', false);
  end if;
  -- (2) D-070 / D-071 / D-073 point 1: no lookup before the start deadline.
  if a.start_deadline_at > v_now then
    return app.card_attempt_envelope(a) || jsonb_build_object('lookup_reserved', false);
  end if;
  -- (3) D-073 point 2: the automatic cap, 90 per attempt for every role; an operator call is never capped.
  if p_poll_source = 'auto' and a.auto_poll_count >= 90 then
    return app.card_attempt_envelope(a) || jsonb_build_object('lookup_reserved', false, 'lookup_refusal', 'poll_limit');
  end if;
  -- (4) The 3 s cadence for every source and role, over the later of the last recorded lookup and the last
  -- reservation that is not ahead of the clock: a stamp ahead of it never suppresses a call (as in the adapter's
  -- own pre-check), and it never hides the other stamp either. greatest() ignores a NULL.
  v_last := greatest(case when a.last_lookup_at <= v_now then a.last_lookup_at end,
                     case when a.lookup_reserved_at <= v_now then a.lookup_reserved_at end);
  if v_last is not null and v_now - v_last < interval '3 seconds' then
    return app.card_attempt_envelope(a) || jsonb_build_object('lookup_reserved', false);
  end if;
  update app.card_provider_attempts x
     set lookup_reserved_at = v_now,
         auto_poll_count = a.auto_poll_count + case when p_poll_source = 'auto' then 1 else 0 end
   where x.id = a.id
  returning x.* into a;
  get diagnostics v_updated = row_count;
  if v_updated = 0 then
    -- The guard declined the write (it never should for these columns): nothing was reserved.
    select * into a from app.card_provider_attempts x where x.id = p_attempt_row_id;
    return app.card_attempt_envelope(a) || jsonb_build_object('lookup_reserved', false);
  end if;
  return app.card_attempt_envelope(a) || jsonb_build_object('lookup_reserved', true);
end;
$$;

create function public.card_attempt_lookup_reserve(
  p_attempt_row_id uuid, p_organization_id uuid, p_device_id uuid, p_local_operation_id text,
  p_mode text, p_amount_minor bigint, p_currency_code text, p_poll_source text)
  returns jsonb
  language sql
  volatile
  security invoker
  set search_path = ''
as $$
  select app.card_attempt_lookup_reserve(p_attempt_row_id, p_organization_id, p_device_id, p_local_operation_id,
    p_mode, p_amount_minor, p_currency_code, p_poll_source);
$$;

-- The service-only pair: first revoked from PUBLIC and every app role (the hosted default ACL stamps authenticated and
-- service_role on new public functions), then granted to service_role on both layers (the 001E ledger module).
revoke all on function
  app.card_attempt_lookup_reserve(uuid, uuid, uuid, text, text, bigint, text, text),
  public.card_attempt_lookup_reserve(uuid, uuid, uuid, text, text, bigint, text, text)
from public, anon, authenticated, service_role;
grant execute on function
  app.card_attempt_lookup_reserve(uuid, uuid, uuid, text, text, bigint, text, text),
  public.card_attempt_lookup_reserve(uuid, uuid, uuid, text, text, bigint, text, text)
to service_role;

comment on function app.card_attempt_lookup_reserve(uuid, uuid, uuid, text, text, bigint, text, text) is
  'BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-TIMING-AND-POLL-GUARDS-001 (API §4.55.5; D-073 point 5): the scope-bound atomic lookup reservation of the status action. Under the attempt row lock: unresolved sent / unknown / released, start deadline passed, auto cap 90 (every role), 3 s cadence over last_lookup_at and lookup_reserved_at; then stamps lookup_reserved_at and consumes one automatic poll slot. Service-only (service_role on both layers).';
