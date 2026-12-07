-- BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 (DECISION D-075; command-room decision
-- LIVE-PUBLICATION-AND-ATTEMPT-CAP-037 section 4): one newly created LIVE attempt per explicitly bounded pilot
-- revision, enforced by the server inside the claim transaction. Rollback-only synthetic fixtures, real SQL roles, a
-- disposable local or CI database; the shared ZC001D fixture below is copied verbatim.
-- Proves: the catalog shape (the revision bound, the attempt's revision and bound, the CHECK, the partial unique
-- index, the third BEFORE trigger in name order, the re-emitted claim and detail allowlist, the new operator RPC);
-- the bounded setter refuses every incomplete or out-of-contract call writing nothing, and writes one enabled LIVE
-- revision with max_live_attempts = 1 and its private event; the CHECK admits the bound only on an enabled LIVE
-- revision with a LIVE amount cap; TEST claims carry no revision and stay uncapped; under a bounded revision the
-- first LIVE claim is created and carries the revision and its bound, its replay answers the same attempt, and every
-- later claim that would create an attempt - another order, another staff member - is refused card_payments_disabled
-- with one card_attempt.denied {denied_reason: live_attempt_cap} and no row, while the order refusals keep their own
-- answers; a decline, an unknown, an expired start deadline, a lookup, a free, an anomaly, its orphan resolution, an
-- approval and its recording never replenish the allowance and stay available; an OFF refuses at the configuration
-- check without evidence; each new bounded revision admits exactly one more attempt, an unbounded revision none
-- fewer; an expired bounded revision refuses at the configuration check, a claim whose transaction began inside
-- an unused bounded window refuses at the admission once the window has ended (the database clock), a claim whose
-- insert ends after the window is undone and refused, and the window check comes before the cap check (no cap
-- evidence after the end); the trigger refuses (23514) a revision on a TEST row, half a pair, a missing, disabled, TEST, other-branch or other-bound revision, the unique index (23505) a
-- second bounded row, and every change of the pair after the insert; a LIVE row inserted directly without the pair
-- is accepted and not counted (the documented residual); the LIVE binding still drains.
-- Terse error output: a statement error prints its message only, never a DETAIL line.
\set VERBOSITY terse
begin;
create extension if not exists pgtap with schema extensions;
set local search_path to extensions, public, pg_catalog;
set local timezone to 'UTC';
select no_plan();
-- ZC001D shared synthetic fixture (copied verbatim into each 001D pgTAP file).
-- This scoped pilot pins the Maps Burger scope UUIDs (D-051 point 1; the
-- in-repo constants of 20261017004438). Every row below is a synthetic fixture
-- in a disposable local / CI database, never hosted restaurant operations.
create function pg_temp.zc_id(label text) returns uuid language sql immutable as
$$ select md5('bizbot-zcredit-001d-synthetic-' || label)::uuid $$;
create function pg_temp.zc_org() returns uuid language sql immutable as
$$ select '20605c2b-3145-4803-a990-bbec3d9c1096'::uuid $$;
create function pg_temp.zc_rest() returns uuid language sql immutable as
$$ select 'de3bbc64-edad-4ff4-bccd-c2ef217c1d56'::uuid $$;
create function pg_temp.zc_branch() returns uuid language sql immutable as
$$ select '2847c0be-3e31-45a5-957c-508729f1971e'::uuid $$;
-- A canonical lowercase UUID v4 text identity per label.
create function pg_temp.zc_lop(label text) returns text language sql immutable as
$$ select substr(h, 1, 8) || '-' || substr(h, 9, 4) || '-4' || substr(h, 14, 3) || '-8' || substr(h, 18, 3)
          || '-' || substr(h, 21, 12)
     from (select md5('bizbot-zcredit-001d-lop-' || label) as h) s $$;

insert into organizations (id, name, slug, default_currency) values
  (pg_temp.zc_org(), 'ZC001D Pilot (synthetic)', 'zc001d-pilot-synthetic', 'ILS'),
  (pg_temp.zc_id('org_b'), 'ZC001D Foreign (synthetic)', 'zc001d-foreign-synthetic', 'ILS');
insert into restaurants (id, organization_id, name, timezone) values
  (pg_temp.zc_rest(), pg_temp.zc_org(), 'ZC001D Pilot Restaurant', 'UTC'),
  (pg_temp.zc_id('rest_b'), pg_temp.zc_id('org_b'), 'ZC001D Foreign Restaurant', 'UTC');
insert into branches (id, organization_id, restaurant_id, name, timezone) values
  (pg_temp.zc_branch(), pg_temp.zc_org(), pg_temp.zc_rest(), 'ZC001D Pilot Branch', 'UTC'),
  (pg_temp.zc_id('branch_sib'), pg_temp.zc_org(), pg_temp.zc_rest(), 'ZC001D Sibling Branch', 'UTC'),
  (pg_temp.zc_id('branch_b'), pg_temp.zc_id('org_b'), pg_temp.zc_id('rest_b'), 'ZC001D Foreign Branch', 'UTC');

-- Devices: d1 / d2 pilot POS tills, d3 a pilot KDS, d4 a foreign POS, d5 a sibling-branch POS.
create temp table _zc_device as
select d, org, rest, branch, dtype from (values
  (1, pg_temp.zc_org(), pg_temp.zc_rest(), pg_temp.zc_branch(), 'pos'),
  (2, pg_temp.zc_org(), pg_temp.zc_rest(), pg_temp.zc_branch(), 'pos'),
  (3, pg_temp.zc_org(), pg_temp.zc_rest(), pg_temp.zc_branch(), 'kds'),
  (4, pg_temp.zc_id('org_b'), pg_temp.zc_id('rest_b'), pg_temp.zc_id('branch_b'), 'pos'),
  (5, pg_temp.zc_org(), pg_temp.zc_rest(), pg_temp.zc_id('branch_sib'), 'pos')) v(d, org, rest, branch, dtype);
insert into devices (id, organization_id, restaurant_id, branch_id, device_type)
select pg_temp.zc_id('device-' || d), org, rest, branch, dtype from _zc_device;
insert into device_pairings (id, organization_id, restaurant_id, branch_id, device_id, status)
select pg_temp.zc_id('pairing-' || d), org, rest, branch, pg_temp.zc_id('device-' || d), 'active' from _zc_device;
insert into device_sessions (id, organization_id, restaurant_id, branch_id, device_id, device_pairing_id,
                             session_token_ref, expires_at)
select pg_temp.zc_id('dsession-' || d), org, rest, branch, pg_temp.zc_id('device-' || d),
       pg_temp.zc_id('pairing-' || d), app.hash_provisioning_secret('zc-token-' || d), now() + interval '30 days'
  from _zc_device;

-- Staff: n, role, PIN device. 1 cashier@d1, 2 manager@d1, 3 manager@d2, 4 kitchen_staff@d1,
-- 5 accountant@d1, 6 cashier@d3 (KDS), 7 cashier@d4 (foreign), 8 cashier@d2,
-- 9 org_owner (attested approver; PIN on d1), 10 cashier@d5 (sibling branch).
create temp table _zc_staff as
select n, role, d from (values
  (1, 'cashier', 1), (2, 'manager', 1), (3, 'manager', 2), (4, 'kitchen_staff', 1), (5, 'accountant', 1),
  (6, 'cashier', 3), (7, 'cashier', 4), (8, 'cashier', 2), (9, 'org_owner', 1), (10, 'cashier', 5)) v(n, role, d);
insert into app_users (id, email)
select pg_temp.zc_id('user-' || n), 'zc001d-staff-' || n || '@example.test' from _zc_staff;
insert into memberships (id, app_user_id, organization_id, restaurant_id, branch_id, role)
select pg_temp.zc_id('membership-' || s.n), pg_temp.zc_id('user-' || s.n), dv.org,
       case when s.role = 'org_owner' then null else dv.rest end,
       case when s.role = 'org_owner' then null else dv.branch end, s.role
  from _zc_staff s join _zc_device dv on dv.d = s.d;
insert into employee_profiles (id, organization_id, restaurant_id, branch_id, app_user_id, membership_id, display_name)
select pg_temp.zc_id('employee-' || s.n), dv.org, dv.rest, dv.branch, pg_temp.zc_id('user-' || s.n),
       pg_temp.zc_id('membership-' || s.n), 'ZC001D Staff ' || s.n
  from _zc_staff s join _zc_device dv on dv.d = s.d;
insert into pin_sessions (id, organization_id, restaurant_id, branch_id, device_session_id, employee_profile_id,
                          resolved_membership_id, expires_at)
select pg_temp.zc_id('pin-' || s.n), dv.org, dv.rest, dv.branch, pg_temp.zc_id('dsession-' || s.d),
       pg_temp.zc_id('employee-' || s.n), pg_temp.zc_id('membership-' || s.n), now() + interval '6 hours'
  from _zc_staff s join _zc_device dv on dv.d = s.d;

-- An OPEN shift with an ACTIVE drawer on tills d1, d2, d4 and d5.
insert into shifts (id, organization_id, restaurant_id, branch_id, device_id, opened_by_employee_profile_id,
                    resolved_membership_id, local_operation_id, status)
select pg_temp.zc_id('shift-' || dv.d), dv.org, dv.rest, dv.branch, pg_temp.zc_id('device-' || dv.d),
       pg_temp.zc_id('employee-' || s.n), pg_temp.zc_id('membership-' || s.n), 'zc001d-shift-' || dv.d, 'open'
  from _zc_device dv join _zc_staff s on s.n = case dv.d when 1 then 1 when 2 then 8 when 4 then 7 when 5 then 10 end
 where dv.d in (1, 2, 4, 5);
insert into cash_drawer_sessions (id, organization_id, restaurant_id, branch_id, device_id, shift_id,
                                  opened_by_employee_profile_id, opening_float_minor, local_operation_id)
select pg_temp.zc_id('drawer-' || s.device_id), s.organization_id, s.restaurant_id, s.branch_id, s.device_id, s.id,
       s.opened_by_employee_profile_id, 0, 'zc001d-drawer-' || s.local_operation_id
  from shifts s where s.id in (select pg_temp.zc_id('shift-' || d) from generate_series(1, 5) d);

-- An unpaid synthetic order of the given device's branch.
create function pg_temp.zc_order(label text, total bigint default 1234, d integer default 1,
                                 status text default 'submitted', currency text default 'ILS')
returns uuid language sql volatile security definer set search_path = '' as $$
  insert into public.orders (id, organization_id, restaurant_id, branch_id, device_id, pin_session_id,
      opened_by_employee_profile_id, resolved_membership_id, order_type, status, currency_code, subtotal_minor,
      discount_total_minor, tax_total_minor, grand_total_minor, local_operation_id, revision)
  select pg_temp.zc_id('order-' || zc_order.label), dv.organization_id, dv.restaurant_id, dv.branch_id, dv.id,
         pg_temp.zc_id('pin-' || st.n), pg_temp.zc_id('employee-' || st.n), pg_temp.zc_id('membership-' || st.n),
         'takeaway', zc_order.status, zc_order.currency, zc_order.total, 0, 0, zc_order.total,
         'zc001d-order-' || zc_order.label, 1
    from public.devices dv
    cross join (select case zc_order.d when 2 then 8 when 4 then 7 when 5 then 10 else 1 end as n) st
   where dv.id = pg_temp.zc_id('device-' || zc_order.d)
  returning id;
$$;

-- Operator helpers (run as the migration owner, like an operator SQL session).
create function pg_temp.zc_owner() returns uuid language sql immutable as $$ select pg_temp.zc_id('user-9') $$;
-- D-060 point 2: the native POS transport principal - an auth.users row with no app user (the JWT subject of every
-- POS request below) - and the original-caller binding the service-only calls pass for it.
insert into auth.users (id, email) values (pg_temp.zc_id('transport-principal'), 'zc001d-transport@example.test');
create function pg_temp.zc_caller() returns uuid language sql immutable as $$ select pg_temp.zc_id('transport-principal') $$;
create function pg_temp.zc_pilot(mode text, enabled boolean default true, test_cap bigint default 100000,
                                 live_cap bigint default 1000000, window_until timestamptz default null)
returns jsonb language sql volatile as $$
  select app.set_card_payments_pilot(enabled, mode, window_until, test_cap, live_cap,
    'ZC001D synthetic revision', 'zc001d-op/ref-1', pg_temp.zc_owner());
$$;
create function pg_temp.zc_bind(d integer, mode text, lifecycle text default 'enabled', term text default null,
                                cred text default null, reason_code text default null)
returns jsonb language plpgsql volatile as $$
declare
  v_term text := coalesce(term, 'zc-term-' || mode || '-' || d);
  v_cred text := coalesce(cred, 'zc-cred-' || mode || '-' || d);
  v_rc text := coalesce(reason_code, case mode when 'test' then 'test_setup' else 'live_activation' end);
  r jsonb;
begin
  r := app.set_payment_terminal(pg_temp.zc_id('device-' || d), mode, v_term, v_cred, 'configured', v_rc,
         'ZC001D synthetic binding', 'zc001d-op/ref-2', pg_temp.zc_owner());
  if lifecycle <> 'configured' and coalesce((r ->> 'ok')::boolean, false) then
    r := app.set_payment_terminal(pg_temp.zc_id('device-' || d), mode, v_term, v_cred, lifecycle, v_rc,
           'ZC001D synthetic binding', 'zc001d-op/ref-2', pg_temp.zc_owner());
  end if;
  return r;
end $$;
-- The adapter's configuration maps for device d (references, tokens and ids only).
create function pg_temp.zc_terminals(d integer, mode text) returns jsonb language sql immutable as $$
  select jsonb_build_object('zc-term-' || mode || '-' || d, 'zc-cred-' || mode || '-' || d) $$;
create function pg_temp.zc_credentials(d integer, mode text) returns jsonb language sql immutable as $$
  select jsonb_build_object('zc-cred-' || mode || '-' || d,
    case mode when 'live' then jsonb_build_object('mode', 'live', 'scope', 'merchant', 'restaurant_id', pg_temp.zc_rest())
              else jsonb_build_object('mode', 'test', 'scope', 'development') end) $$;
-- The service-only claim as the adapter makes it (call under SET LOCAL ROLE service_role).
create function pg_temp.zc_staff_device(n integer) returns integer language sql immutable as $$
  select case n when 3 then 2 when 6 then 3 when 7 then 4 when 8 then 2 when 10 then 5 else 1 end $$;
create function pg_temp.zc_claim(n integer, lop text, mode text, amount bigint default 1234,
                                 order_id uuid default null, expected_revision integer default null,
                                 version text default 'alpha16-l32-v1', d integer default null)
returns jsonb language sql volatile as $$
  select public.card_attempt_claim(pg_temp.zc_id('pin-' || zc_claim.n),
    pg_temp.zc_id('device-' || coalesce(zc_claim.d, pg_temp.zc_staff_device(zc_claim.n))),
    'zc-token-' || coalesce(zc_claim.d, pg_temp.zc_staff_device(zc_claim.n)), zc_claim.lop, zc_claim.mode,
    zc_claim.amount, 'ILS', zc_claim.order_id, zc_claim.expected_revision,
    case zc_claim.mode when 'live' then 'production' else 'test' end,
    pg_temp.zc_terminals(coalesce(zc_claim.d, pg_temp.zc_staff_device(zc_claim.n)), zc_claim.mode),
    pg_temp.zc_credentials(coalesce(zc_claim.d, pg_temp.zc_staff_device(zc_claim.n)), zc_claim.mode),
    zc_claim.version, pg_temp.zc_caller());
$$;
-- The scope-bound finish with the claim / adapter-read facts (call as service_role).
create function pg_temp.zc_finish(c jsonb, source text, outcome text, fields jsonb default '{}'::jsonb,
                                  poll text default null)
returns jsonb language sql volatile as $$
  select public.card_attempt_finish((c ->> 'attempt_row_id')::uuid, (c ->> 'organization_id')::uuid,
    (c ->> 'device_id')::uuid, c ->> 'local_operation_id', c ->> 'mode', (c ->> 'amount_minor')::bigint,
    c ->> 'currency_code', source, outcome, fields, poll);
$$;
-- A commit reply that approves (the essential approval inputs present and valid).
create function pg_temp.zc_approved_fields() returns jsonb language sql immutable as $$
  select jsonb_build_object('error_flag', false, 'provider_return_code', 0, 'approval_type', 'approved',
                            'provider_status_code', 'ok1', 'provider_return_class', 'approved') $$;
-- One payment.create operation (the canonical recording leg shape by default).
create function pg_temp.zc_pay_op(lop text, order_id uuid, tender text default 'card', amount bigint default 1234,
                                  extra jsonb default '{}'::jsonb)
returns jsonb language sql immutable as $$
  select jsonb_build_object('local_operation_id', lop, 'operation_type', 'payment.create',
    'target_entity', 'order', 'target_id', order_id, 'client_created_at', '2026-10-24T00:00:00Z',
    'payload', jsonb_build_object('order_id', order_id, 'tender_type', tender, 'amount_tendered_minor', amount))
    || extra $$;
-- app.sync_push through the public wrapper as the POS (call under SET LOCAL ROLE authenticated).
create function pg_temp.zc_push(n integer, ops jsonb, d integer default null) returns jsonb
language sql volatile as $$
  select public.sync_push(pg_temp.zc_id('pin-' || zc_push.n),
    pg_temp.zc_id('device-' || coalesce(zc_push.d, pg_temp.zc_staff_device(zc_push.n))), zc_push.ops);
$$;
-- Test-only time travel (rolled back with the file): the frozen-fact triggers
-- forbid moving start_deadline_at / retention_until, so these owner-only helpers
-- disable the one guard trigger for a single UPDATE (the table lock it takes is
-- held until the file's ROLLBACK).
create function pg_temp.zc_age_attempt(attempt_row_id uuid, deadline_past boolean default true,
                                       retention_past boolean default false)
returns void language plpgsql as $$
begin
  alter table app.card_provider_attempts disable trigger card_attempts_guard;
  update app.card_provider_attempts a
     set start_deadline_at = case when zc_age_attempt.deadline_past then now() - interval '1 second'
                                  else a.start_deadline_at end,
         retention_until = case when zc_age_attempt.retention_past and a.mode = 'test'
                                then now() - interval '1 second' else a.retention_until end
   where a.id = zc_age_attempt.attempt_row_id;
  alter table app.card_provider_attempts enable trigger card_attempts_guard;
end $$;
create function pg_temp.zc_age_event(event_id uuid) returns void language plpgsql as $$
begin
  alter table app.card_provider_private_events disable trigger card_events_guard;
  update app.card_provider_private_events e set retention_until = now() - interval '1 second'
   where e.id = zc_age_event.event_id and e.mode = 'test';
  alter table app.card_provider_private_events enable trigger card_events_guard;
end $$;
-- Results captured across role switches.
create temp table _zc_r (label text primary key, r jsonb);
grant all on _zc_r to authenticated, service_role;
select set_config('request.jwt.claim.sub', pg_temp.zc_id('transport-principal')::text, true);
-- ZC001D FIXTURE END: the concurrency runner commits only the prefix above.

-- =============================================================================
-- CAP helpers (migration-owner session; every row is synthetic and rolled back).
-- =============================================================================
create function pg_temp.cap_r(p_label text) returns jsonb language sql stable as $$
  select case when jsonb_typeof(r) = 'object' then r - 'server_ts' else r end from _zc_r where label = p_label;
$$;
-- The attempt row id a labelled claim answered.
create function pg_temp.cap_aid(p_label text) returns uuid language sql stable as $$
  select (r -> 'result' ->> 'attempt_row_id')::uuid from _zc_r where label = 'claim_' || p_label;
$$;
-- The revision number a labelled setter call answered.
create function pg_temp.cap_rev(p_label text) returns bigint language sql stable as $$
  select (r ->> 'revision')::bigint from _zc_r where label = p_label;
$$;
-- The mode, state and pilot pair of the attempt of a label on device p_d.
create function pg_temp.cap_pilot(p_label text, p_d integer default 1) returns jsonb language sql stable
  security definer set search_path = '' as $$
  select jsonb_build_object('mode', a.mode, 'state', a.state, 'pilot_revision', a.pilot_revision,
                            'bounded', a.pilot_live_attempt_bounded)
    from app.card_provider_attempts a
   where a.organization_id = pg_temp.zc_org() and a.device_id = pg_temp.zc_id('device-' || p_d)
     and a.local_operation_id = pg_temp.zc_lop(p_label);
$$;
-- What a call wrote: its new tenant audit rows, its new private events, the attempt rows it added or changed.
create temp table _cap_seen (id uuid primary key);
create temp table _cap_aseen (id uuid primary key);
create temp table _cap_rows (id uuid primary key, r jsonb);
create function pg_temp.cap_mark() returns void language plpgsql volatile security definer set search_path = '' as $$
begin
  insert into pg_temp._cap_seen select e.id from app.card_provider_private_events e on conflict do nothing;
  insert into pg_temp._cap_aseen select x.id from public.audit_events x on conflict do nothing;
  delete from pg_temp._cap_rows;
  insert into pg_temp._cap_rows select a.id, to_jsonb(a) from app.card_provider_attempts a;
end $$;
create function pg_temp.cap_delta() returns jsonb language sql volatile security definer set search_path = '' as $$
  select jsonb_build_object(
    'audit', coalesce((select jsonb_agg(jsonb_build_object('action', x.action,
                          'employee', x.actor_employee_profile_id, 'device', x.device_id,
                          'new_values', x.new_values) order by x.created_at, x.id)
                         from public.audit_events x
                        where not exists (select 1 from pg_temp._cap_aseen s where s.id = x.id)), '[]'::jsonb),
    'events', (select count(*) from app.card_provider_private_events e
                where not exists (select 1 from pg_temp._cap_seen s where s.id = e.id)),
    'attempts_added', (select count(*) from app.card_provider_attempts a
                        where not exists (select 1 from pg_temp._cap_rows s where s.id = a.id)),
    'attempts_changed', (select count(*) from app.card_provider_attempts a join pg_temp._cap_rows s on s.id = a.id
                          where to_jsonb(a) is distinct from s.r));
$$;
-- One LIVE claim by staff p_n (default the cashier, staff 1, on d1) for the order of p_order (1234 ILS by default,
-- expected revision 1): {result: the answer without server_ts, delta}. Call under SET LOCAL ROLE service_role.
create function pg_temp.cap_claim(p_label text, p_order text, p_n integer default 1, p_amount bigint default 1234)
returns jsonb language plpgsql volatile as $$
declare
  v jsonb;
begin
  perform pg_temp.cap_mark();
  v := pg_temp.zc_claim(p_n, pg_temp.zc_lop(p_label), 'live', p_amount, pg_temp.zc_id('order-' || p_order), 1);
  return jsonb_build_object('result', v - 'server_ts', 'delta', pg_temp.cap_delta());
end $$;
-- A created claim, projected: {created, replayed, state, audit actions, events, attempts_added, attempts_changed}.
create function pg_temp.cap_created(p_label text) returns jsonb language sql stable as $$
  select jsonb_build_object('created', r -> 'result' -> 'claim_created', 'replayed', r -> 'result' -> 'replayed',
                            'state', r -> 'result' ->> 'state',
                            'audit', (select coalesce(jsonb_agg(e ->> 'action'), '[]'::jsonb)
                                        from jsonb_array_elements(r -> 'delta' -> 'audit') e),
                            'events', r -> 'delta' -> 'events', 'attempts_added', r -> 'delta' -> 'attempts_added',
                            'attempts_changed', r -> 'delta' -> 'attempts_changed')
    from _zc_r where label = p_label;
$$;
create function pg_temp.cap_created_ok() returns jsonb language sql immutable as $$
  select '{"created": true, "replayed": false, "state": "sent", "audit": ["card_attempt.started"], "events": 0,
           "attempts_added": 1, "attempts_changed": 0}'::jsonb;
$$;
-- Expected: the cap refusal (card_payments_disabled; exactly one card_attempt.denied {denied_reason:
-- live_attempt_cap} by the claiming staff member on d1; no private event; no attempt row added or changed).
create function pg_temp.cap_capped(p_n integer default 1) returns jsonb language sql stable as $$
  select jsonb_build_object(
    'result', '{"ok": false, "error": "card_payments_disabled"}'::jsonb,
    'delta', jsonb_build_object(
      'audit', jsonb_build_array(jsonb_build_object('action', 'card_attempt.denied',
                 'employee', pg_temp.zc_id('employee-' || p_n), 'device', pg_temp.zc_id('device-1'),
                 'new_values', '{"denied_reason": "live_attempt_cap"}'::jsonb)),
      'events', 0, 'attempts_added', 0, 'attempts_changed', 0));
$$;
-- Expected: a refusal that writes nothing at all.
create function pg_temp.cap_silent(p_result jsonb) returns jsonb language sql immutable as $$
  select jsonb_build_object('result', p_result,
    'delta', '{"audit": [], "events": 0, "attempts_added": 0, "attempts_changed": 0}'::jsonb);
$$;
-- The bounded operator revision with CAP defaults (the attested approver = staff 9, org_owner).
create function pg_temp.cap_bounded(p_ref text default 'zc001f-cap/rev-1', p_amount bigint default 5000,
                                    p_attempts integer default 1,
                                    p_window timestamptz default now() + interval '1 hour',
                                    p_reason text default 'ZC001F CAP bounded revision',
                                    p_actor uuid default pg_temp.zc_id('user-9'))
returns jsonb language sql volatile as $$
  select app.set_card_payments_pilot_bounded(p_window, p_amount, p_attempts, p_reason, p_ref, p_actor);
$$;
-- A direct owner INSERT of an operator revision (the store admits owner inserts; its CHECKs apply).
create function pg_temp.cap_rev_sql(p_enabled boolean, p_mode text, p_live bigint, p_attempts integer,
                                    p_window text default 'now() + interval ''1 hour''') returns text
language sql stable as $$
  select format('insert into app.card_payments_pilot_revisions (organization_id, restaurant_id, branch_id, enabled, '
                || 'mode, window_until, max_test_amount_minor, max_live_amount_minor, max_live_attempts, reason, '
                || 'operator_reference, actor_app_user_id, executor_principal) values (%L, %L, %L, %L, %L, %s, '
                || 'null, %s, %s, ''ZC001F CAP direct revision'', ''zc001f-cap/rev-9'', %L, ''zc001f-cap'')',
                pg_temp.zc_org(), pg_temp.zc_rest(), pg_temp.zc_branch(), p_enabled, p_mode, p_window,
                coalesce(p_live::text, 'null'), coalesce(p_attempts::text, 'null'), pg_temp.zc_id('user-9'));
$$;
-- A direct owner INSERT of a sent attempt through the ledger guards (as pg_temp.fr_aged of the field-rules file):
-- staff 1 on d1 or staff 10 on d5 (LIVE: its own order, the frozen shift and drawer of that device), with the given
-- pilot pair.
create function pg_temp.cap_insert(p_l text, p_mode text, p_rev bigint, p_bound boolean, p_d integer default 1)
returns uuid language plpgsql as $$
declare
  v_lop text := pg_temp.zc_lop('cap-ins-' || p_l);
  v_dev uuid := pg_temp.zc_id('device-' || p_d);
  v_n integer := case p_d when 5 then 10 else 1 end;
  v_live boolean := p_mode = 'live';
  v_sd bytea := app.card_identity_digest('card-status-key/v1', pg_temp.zc_org(), v_dev, v_lop);
  v_dd bytea := app.card_identity_digest('card-duplicate-key/v1', pg_temp.zc_org(), v_dev, v_lop);
  v_id uuid;
begin
  insert into app.card_provider_attempts (organization_id, restaurant_id, branch_id, device_id, local_operation_id,
      order_id, shift_id, cash_drawer_session_id, initiated_by_employee_profile_id, initiated_by_membership_id, mode,
      state, amount_minor, currency_code, expected_revision, terminal_ref, credential_ref, provider_status_digest,
      provider_duplicate_digest, provider_key_format_version, provider_query_key, provider_duplicate_key,
      start_deadline_at, pilot_revision, pilot_live_attempt_bounded)
  select dv.organization_id, dv.restaurant_id, dv.branch_id, v_dev, v_lop,
      case when v_live then pg_temp.zc_order('cap-ins-' || p_l, 1234, p_d) end,
      case when v_live then pg_temp.zc_id('shift-' || p_d) end,
      case when v_live then pg_temp.zc_id('drawer-' || v_dev::text) end,
      pg_temp.zc_id('employee-' || v_n), pg_temp.zc_id('membership-' || v_n), p_mode, 'sent', 1234, 'ILS',
      case when v_live then 1 end, 'zc-term-live-1', 'zc-cred-live-1', v_sd, v_dd, 'alpha16-l32-v1',
      app.card_provider_key(v_sd, 'alpha16-l32-v1'), app.card_provider_key(v_dd, 'alpha16-l32-v1'),
      clock_timestamp() + interval '90 seconds', p_rev, p_bound
    from public.devices dv where dv.id = v_dev
  returning id into v_id;
  return v_id;
end $$;
-- The same insert, answering 'inserted' or the SQLSTATE and message it raised (never aborting the file).
create function pg_temp.cap_try_insert(p_l text, p_mode text, p_rev bigint, p_bound boolean, p_d integer default 1)
returns text language plpgsql volatile as $$
begin
  perform pg_temp.cap_insert(p_l, p_mode, p_rev, p_bound, p_d);
  return 'inserted';
exception when others then
  return sqlstate || ' ' || sqlerrm;
end $$;
-- A direct owner statement: its row count, or the SQLSTATE and message it raised.
create function pg_temp.cap_exec(p_sql text) returns text language plpgsql volatile as $$
declare
  n bigint;
begin
  execute p_sql;
  get diagnostics n = row_count;
  return n::text || ' row(s)';
exception when others then
  return sqlstate || ' ' || sqlerrm;
end $$;
-- app.sync_push as the POS (call under SET LOCAL ROLE authenticated); a raise is captured, never aborting the file.
create function pg_temp.cap_push(p_label text, p_n integer, p_ops jsonb) returns void language plpgsql volatile as $$
begin
  insert into _zc_r (label, r) values (p_label, pg_temp.zc_push(p_n, p_ops));
exception when others then
  insert into _zc_r (label, r) values (p_label, jsonb_build_object('__error__', sqlstate, 'message', sqlerrm));
end $$;
create temp table _cap_counts (k text primary key, revisions bigint, events bigint);
grant all on _cap_counts to service_role;

-- =============================================================================
-- 0. The catalog.
-- =============================================================================
select is(
  (select jsonb_object_agg(c.table_name || '.' || c.column_name,
                           jsonb_build_array(c.data_type, c.is_nullable, coalesce(c.column_default, 'none')))
     from information_schema.columns c
    where c.table_schema = 'app'
      and (c.table_name, c.column_name) in (('card_payments_pilot_revisions', 'max_live_attempts'),
                                            ('card_provider_attempts', 'pilot_revision'),
                                            ('card_provider_attempts', 'pilot_live_attempt_bounded'))),
  '{"card_payments_pilot_revisions.max_live_attempts": ["integer", "YES", "none"],
    "card_provider_attempts.pilot_revision": ["bigint", "YES", "none"],
    "card_provider_attempts.pilot_live_attempt_bounded": ["boolean", "YES", "none"]}'::jsonb,
  'CAP-01 three nullable columns without a default: the revision bound (integer), the attempt''s revision (bigint) and its bound (boolean)');
select is(
  jsonb_build_object(
    'check', (select pg_get_constraintdef(k.oid) from pg_constraint k
               where k.conrelid = 'app.card_payments_pilot_revisions'::regclass
                 and k.conname = 'card_pilot_revisions_live_attempts'),
    'index', pg_get_indexdef(to_regclass('app.card_attempts_one_live_per_bounded_revision'))),
  jsonb_build_object(
    'check', 'CHECK (((max_live_attempts IS NULL) OR ((max_live_attempts = 1) AND enabled AND (mode = ''live''::text) AND (max_live_amount_minor IS NOT NULL))))',
    'index', 'CREATE UNIQUE INDEX card_attempts_one_live_per_bounded_revision ON app.card_provider_attempts USING btree (pilot_revision) WHERE pilot_live_attempt_bounded'),
  'CAP-02 the CHECK admits the bound 1 only on an enabled LIVE revision with a LIVE amount cap; the partial unique index admits one attempt per bounded revision');
select is(
  (select string_agg(t.tgname || ':' || t.tgfoid::regproc::text, ', ' order by t.tgname)
     from pg_trigger t
    where t.tgrelid = 'app.card_provider_attempts'::regclass and not t.tgisinternal
      and t.tgtype & 2 = 2 and t.tgtype & 1 = 1),
  'card_attempts_guard:app.card_attempts_guard, card_attempts_insert_guard:app.card_attempts_insert_guard, '
  || 'card_attempts_pilot_revision_guard:app.card_attempts_pilot_revision_guard',
  'CAP-03 the BEFORE row triggers of the ledger fire in name order: the two ledger guards, then the pilot revision guard');
select is(
  (select jsonb_object_agg(p.proname, jsonb_build_array(pg_get_function_identity_arguments(p.oid), p.prosecdef,
                                                        p.proconfig, pg_get_userbyid(p.proowner), p.proacl::text,
                                                        p.provolatile))
     from pg_proc p
    where p.pronamespace = 'app'::regnamespace
      and p.proname in ('card_attempt_claim', 'card_attempts_pilot_revision_guard', 'set_card_payments_pilot_bounded',
                        'card_event_detail_ok')),
  jsonb_build_object(
    'card_attempt_claim', jsonb_build_array(
      'p_pin_session_id uuid, p_device_id uuid, p_device_session_token text, p_attempt_id text, p_mode text, '
      || 'p_amount_minor bigint, p_currency_code text, p_order_id uuid, p_expected_revision integer, '
      || 'p_environment text, p_terminals jsonb, p_credentials jsonb, p_key_format_version text, '
      || 'p_caller_auth_user_id uuid',
      true, jsonb_build_array('search_path=""'), 'postgres', '{postgres=X/postgres,service_role=X/postgres}', 'v'),
    'card_attempts_pilot_revision_guard', jsonb_build_array('', true, jsonb_build_array('search_path=""'),
      'postgres', '{postgres=X/postgres}', 'v'),
    'set_card_payments_pilot_bounded', jsonb_build_array(
      'p_window_until timestamp with time zone, p_max_live_amount_minor bigint, p_max_live_attempts integer, '
      || 'p_reason text, p_operator_reference text, p_actor_app_user_id uuid',
      true, jsonb_build_array('search_path=""'), 'postgres', '{postgres=X/postgres}', 'v'),
    'card_event_detail_ok', jsonb_build_array('p_action text, p_detail jsonb', false,
      jsonb_build_array('search_path=""'), 'postgres', '{postgres=X/postgres}', 'i')),
  'CAP-04 one overload each: the claim keeps its signature, SECURITY DEFINER, empty search_path, owner and ACL; the trigger function and the bounded setter are SECURITY DEFINER with an empty search_path and no grant to any app role; the detail allowlist stays IMMUTABLE');

-- =============================================================================
-- 1. TEST is unchanged (d2): TEST claims carry no pilot revision and are never capped.
-- =============================================================================
insert into _zc_r select 'pilot_test', pg_temp.zc_pilot('test');
insert into _zc_r select 'bind_test', pg_temp.zc_bind(2, 'test');
set local role service_role;
insert into _zc_r select 'claim_cap-t1', pg_temp.zc_claim(8, pg_temp.zc_lop('cap-t1'), 'test', 500);
insert into _zc_r select 'claim_cap-t2', pg_temp.zc_claim(8, pg_temp.zc_lop('cap-t2'), 'test', 600);
-- Both TEST attempts end declined, so the TEST binding can retire (a binding with an unresolved attempt cannot)
-- and the one enabled-or-draining binding of the organization becomes the LIVE binding of d1 below.
insert into _zc_r select 'fin_cap-t1', pg_temp.zc_finish(pg_temp.cap_r('claim_cap-t1'), 'commit', 'declined',
                                                         '{"approval_type": "declined"}'::jsonb);
insert into _zc_r select 'fin_cap-t2', pg_temp.zc_finish(pg_temp.cap_r('claim_cap-t2'), 'commit', 'declined',
                                                         '{"approval_type": "declined"}'::jsonb);
reset role;
insert into _zc_r select 'drain_test', app.set_payment_terminal(pg_temp.zc_id('device-2'), 'test', 'zc-term-test-2',
  'zc-cred-test-2', 'draining', 'test_end', 'ZC001D synthetic binding', 'zc001d-op/ref-2', pg_temp.zc_owner());
insert into _zc_r select 'retire_test', app.set_payment_terminal(pg_temp.zc_id('device-2'), 'test', 'zc-term-test-2',
  'zc-cred-test-2', 'retired', 'test_end', 'ZC001D synthetic binding', 'zc001d-op/ref-2', pg_temp.zc_owner());
select is(
  jsonb_build_array(pg_temp.cap_r('pilot_test') ->> 'mode', pg_temp.cap_r('bind_test') ->> 'new_lifecycle',
                    pg_temp.cap_r('claim_cap-t1') ->> 'claim_created', pg_temp.cap_r('claim_cap-t2') ->> 'claim_created',
                    pg_temp.cap_r('fin_cap-t1') ->> 'state', pg_temp.cap_r('fin_cap-t2') ->> 'state',
                    pg_temp.cap_pilot('cap-t1', 2), pg_temp.cap_pilot('cap-t2', 2),
                    pg_temp.cap_r('drain_test') ->> 'new_lifecycle', pg_temp.cap_r('retire_test') ->> 'new_lifecycle'),
  '["test", "enabled", "true", "true", "declined", "declined",
    {"mode": "test", "state": "declined", "pilot_revision": null, "bounded": null},
    {"mode": "test", "state": "declined", "pilot_revision": null, "bounded": null},
    "draining", "retired"]'::jsonb,
  'CAP-05 TEST unchanged: under a TEST revision two TEST claims of d2 are both created and carry no pilot revision and no bound; both end declined, and the TEST binding drains and retires');

-- =============================================================================
-- 2. The bounded setter: refusals write nothing; the success writes one revision and its private event.
-- =============================================================================
insert into _cap_counts select 'before_refusals', (select count(*) from app.card_payments_pilot_revisions),
                               (select count(*) from app.card_provider_private_events);
create temp table _cap_refusals as
select t.k, app.set_card_payments_pilot_bounded(t.w, t.a, t.n, t.reason, t.ref, t.actor) - 'server_ts' as r
  from (values
    ('a_null_window', null::timestamptz, 5000::bigint, 1, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-9')),
    ('b_null_amount', now() + interval '1 hour', null, 1, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-9')),
    ('c_null_attempts', now() + interval '1 hour', 5000, null, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-9')),
    ('d_no_reference', now() + interval '1 hour', 5000, 1, 'ZC001F CAP bounded revision', '',
     pg_temp.zc_id('user-9')),
    ('e_not_attested', now() + interval '1 hour', 5000, 1, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-2')),
    ('f_unsafe_reason', now() + interval '1 hour', 5000, 1, U&'ZC001F CAP \0001 reason', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-9')),
    ('g_null_reason', now() + interval '1 hour', 5000, 1, null, 'zc001f-cap/rev-x', pg_temp.zc_id('user-9')),
    ('h_attempts_2', now() + interval '1 hour', 5000, 2, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-9')),
    ('i_attempts_0', now() + interval '1 hour', 5000, 0, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-9')),
    ('j_amount_0', now() + interval '1 hour', 0, 1, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-9')),
    ('k_amount_big', now() + interval '1 hour', 100000000000, 1, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-9')),
    ('l_window_now', now(), 5000, 1, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x', pg_temp.zc_id('user-9')),
    ('m_window_past', now() - interval '1 minute', 5000, 1, 'ZC001F CAP bounded revision', 'zc001f-cap/rev-x',
     pg_temp.zc_id('user-9'))) t(k, w, a, n, reason, ref, actor);
insert into _cap_counts select 'after_refusals', (select count(*) from app.card_payments_pilot_revisions),
                               (select count(*) from app.card_provider_private_events);
select is((select jsonb_object_agg(k, r) from _cap_refusals),
  '{"a_null_window": {"ok": false, "error": "invalid_request"},
    "b_null_amount": {"ok": false, "error": "invalid_request"},
    "c_null_attempts": {"ok": false, "error": "invalid_request"},
    "d_no_reference": {"ok": false, "error": "permission_denied"},
    "e_not_attested": {"ok": false, "error": "permission_denied"},
    "f_unsafe_reason": {"ok": false, "error": "precondition_failed", "detail": "out_of_contract"},
    "g_null_reason": {"ok": false, "error": "precondition_failed", "detail": "out_of_contract"},
    "h_attempts_2": {"ok": false, "error": "precondition_failed", "detail": "out_of_contract"},
    "i_attempts_0": {"ok": false, "error": "precondition_failed", "detail": "out_of_contract"},
    "j_amount_0": {"ok": false, "error": "precondition_failed", "detail": "out_of_contract"},
    "k_amount_big": {"ok": false, "error": "precondition_failed", "detail": "out_of_contract"},
    "l_window_now": {"ok": false, "error": "precondition_failed", "detail": "out_of_contract"},
    "m_window_past": {"ok": false, "error": "precondition_failed", "detail": "out_of_contract"}}'::jsonb,
  'CAP-06 the bounded setter refuses a missing window, amount or bound (invalid_request), a missing operator reference or a non-attested approver (permission_denied), an unsafe or missing reason, a bound other than 1, an amount outside 1..99999999999 and a window not in the future (precondition_failed / out_of_contract)');
select is((select jsonb_agg(jsonb_build_array(c.revisions, c.events) order by c.k) from _cap_counts c),
  (select jsonb_build_array(jsonb_build_array(c.revisions, c.events), jsonb_build_array(c.revisions, c.events))
     from _cap_counts c where c.k = 'before_refusals'),
  'CAP-07 ... and those thirteen refusals wrote no revision and no private event');

select pg_temp.cap_mark();
insert into _zc_r select 'rev_r1', pg_temp.cap_bounded();
insert into _zc_r select 'rev_r1_delta', pg_temp.cap_delta();
select is(
  jsonb_build_object('answer', pg_temp.cap_r('rev_r1') - 'revision' - 'window_until',
                     'window', (pg_temp.cap_r('rev_r1') ->> 'window_until')::timestamptz = now() + interval '1 hour',
                     'revision_is_latest', pg_temp.cap_rev('rev_r1') =
                                           (select max(r.revision) from app.card_payments_pilot_revisions r)),
  '{"answer": {"ok": true, "enabled": true, "mode": "live", "max_test_amount_minor": null,
               "max_live_amount_minor": 5000, "max_live_attempts": 1},
    "window": true, "revision_is_latest": true}'::jsonb,
  'CAP-08 the bounded setter answers the new revision: enabled, live, its window, no TEST cap, the LIVE amount cap and max_live_attempts 1');
select is(
  (select jsonb_build_object('enabled', r.enabled, 'mode', r.mode, 'window', r.window_until = now() + interval '1 hour',
                             'max_test', r.max_test_amount_minor, 'max_live', r.max_live_amount_minor,
                             'max_live_attempts', r.max_live_attempts, 'reason', r.reason,
                             'operator_reference', r.operator_reference,
                             'actor_is_owner', r.actor_app_user_id = pg_temp.zc_id('user-9'),
                             'executor_is_session_user', r.executor_principal = session_user::text,
                             'current', (app.card_pilot_revision_current()).revision = r.revision)
     from app.card_payments_pilot_revisions r where r.revision = pg_temp.cap_rev('rev_r1')),
  '{"enabled": true, "mode": "live", "window": true, "max_test": null, "max_live": 5000, "max_live_attempts": 1,
    "reason": "ZC001F CAP bounded revision", "operator_reference": "zc001f-cap/rev-1", "actor_is_owner": true,
    "executor_is_session_user": true, "current": true}'::jsonb,
  'CAP-09 ... and stores it: the revision row holds max_live_attempts 1 with the attested approver and the session executor, and it is the current revision');
select is(
  jsonb_build_object(
    'delta', pg_temp.cap_r('rev_r1_delta') - 'attempts_added' - 'attempts_changed',
    'event', (select jsonb_build_object('action', e.action, 'detail', e.detail - 'window_until',
                                        'window', (e.detail ->> 'window_until')::timestamptz = now() + interval '1 hour')
                from app.card_provider_private_events e
               where not exists (select 1 from _cap_seen s where s.id = e.id))),
  '{"delta": {"audit": [], "events": 1},
    "event": {"action": "operator.card_payments_pilot_updated",
              "detail": {"enabled": true, "mode": "live", "max_test_amount_minor": null,
                         "max_live_amount_minor": 5000, "max_live_attempts": 1},
              "window": true}}'::jsonb,
  'CAP-10 ... with exactly one private event operator.card_payments_pilot_updated whose detail carries max_live_attempts, and no tenant audit row');
select is(
  jsonb_build_array(
    app.card_event_detail_ok('operator.card_payments_pilot_updated',
      '{"enabled": true, "mode": "live", "window_until": "x", "max_test_amount_minor": null,
        "max_live_amount_minor": 5000, "max_live_attempts": 1}'::jsonb),
    app.card_event_detail_ok('operator.card_payments_pilot_updated',
      '{"enabled": true, "mode": "live", "max_live_attempt": 1}'::jsonb),
    app.card_event_detail_ok('operator.payment_terminal_updated', '{"max_live_attempts": 1}'::jsonb)),
  '[true, false, false]'::jsonb,
  'CAP-11 the detail allowlist admits max_live_attempts on operator.card_payments_pilot_updated only (a misspelt key, or the key on another action, stays refused)');

-- =============================================================================
-- 3. The CHECK on the revision store (direct owner inserts).
-- =============================================================================
select throws_ok(pg_temp.cap_rev_sql(true, 'live', 5000, 2), '23514',
  'new row for relation "card_payments_pilot_revisions" violates check constraint "card_pilot_revisions_live_attempts"',
  'CAP-12 the CHECK refuses a bound other than 1');
select throws_ok(pg_temp.cap_rev_sql(false, 'live', 5000, 1), '23514',
  'new row for relation "card_payments_pilot_revisions" violates check constraint "card_pilot_revisions_live_attempts"',
  'CAP-13 the CHECK refuses the bound on a disabled revision');
select throws_ok(pg_temp.cap_rev_sql(true, 'test', 5000, 1), '23514',
  'new row for relation "card_payments_pilot_revisions" violates check constraint "card_pilot_revisions_live_attempts"',
  'CAP-14 the CHECK refuses the bound on a TEST revision');
select throws_ok(pg_temp.cap_rev_sql(true, 'live', null, 1), '23514',
  'new row for relation "card_payments_pilot_revisions" violates check constraint "card_pilot_revisions_live_attempts"',
  'CAP-15 the CHECK refuses the bound on a LIVE revision without a LIVE amount cap');

-- =============================================================================
-- 4. The first bounded revision (R1, written in section 2): one attempt, then the cap.
-- =============================================================================
insert into _zc_r select 'bind_live', pg_temp.zc_bind(1, 'live');
select count(pg_temp.zc_order(l, 1234))
  from unnest(array['cap-o1', 'cap-o2', 'cap-o3', 'cap-o4', 'cap-o5', 'cap-o6', 'cap-o7', 'cap-o8', 'cap-o9',
                    'cap-o10', 'cap-o11', 'cap-o12', 'cap-o13', 'cap-o14']) l;
select pg_temp.zc_order('cap-big', 6000);
select is(
  jsonb_build_object('bind', pg_temp.cap_r('bind_live') ->> 'new_lifecycle',
                     'current_revision_is_r1', (app.card_pilot_revision_current()).revision = pg_temp.cap_rev('rev_r1'),
                     'current_max_live_attempts', (app.card_pilot_revision_current()).max_live_attempts),
  '{"bind": "enabled", "current_revision_is_r1": true, "current_max_live_attempts": 1}'::jsonb,
  'CAP-16 setup: an enabled LIVE binding of d1; the current revision is R1 and its bound reads 1 by direct read');
set local role service_role;
insert into _zc_r select 'claim_cap-a1', pg_temp.cap_claim('cap-a1', 'cap-o1');
insert into _zc_r select 'replay_cap-a1', pg_temp.cap_claim('cap-a1', 'cap-o1');
insert into _zc_r select 'claim_cap-a2', pg_temp.cap_claim('cap-a2', 'cap-o2');
insert into _zc_r select 'claim_cap-a6', pg_temp.cap_claim('cap-a6', 'cap-o2', 2);
insert into _zc_r select 'claim_cap-a3', pg_temp.cap_claim('cap-a3', 'cap-o1');
insert into _zc_r select 'claim_cap-a5', pg_temp.cap_claim('cap-a5', 'cap-big', 1, 6000);
reset role;
select is(jsonb_build_array(pg_temp.cap_created('claim_cap-a1'), pg_temp.cap_pilot('cap-a1')),
  jsonb_build_array(pg_temp.cap_created_ok(),
                    jsonb_build_object('mode', 'live', 'state', 'sent', 'pilot_revision', pg_temp.cap_rev('rev_r1'),
                                       'bounded', true)),
  'CAP-17 the first LIVE claim under R1 is created (sent, one card_attempt.started) and the attempt carries R1 and its bound');
select is(
  jsonb_build_object('projection', pg_temp.cap_created('replay_cap-a1'),
                     'same_attempt', pg_temp.cap_r('replay_cap-a1') -> 'result' -> 'attempt_row_id'
                                     = pg_temp.cap_r('claim_cap-a1') -> 'result' -> 'attempt_row_id'),
  '{"projection": {"created": false, "replayed": true, "state": "sent", "audit": [], "events": 0,
                   "attempts_added": 0, "attempts_changed": 0},
    "same_attempt": true}'::jsonb,
  'CAP-18 its replay stays idempotent: the same attempt answers (replayed), no evidence, no row added or changed');
select is(pg_temp.cap_r('claim_cap-a2'), pg_temp.cap_capped(1),
  'CAP-19 a second claim under R1 for another order is refused card_payments_disabled with one card_attempt.denied {denied_reason: live_attempt_cap} and no attempt row');
select is(pg_temp.cap_r('claim_cap-a6'), pg_temp.cap_capped(2),
  'CAP-20 ... the same for another staff member (the manager on d1): the allowance belongs to the revision');
select is(jsonb_build_array(pg_temp.cap_r('claim_cap-a3'), pg_temp.cap_r('claim_cap-a5')),
  jsonb_build_array(
    pg_temp.cap_silent('{"ok": false, "error": "payment_in_progress"}'::jsonb),
    jsonb_build_object(
      'result', '{"ok": false, "error": "precondition_failed", "detail": "max_live_amount_exceeded"}'::jsonb,
      'delta', jsonb_build_object(
        'audit', jsonb_build_array(jsonb_build_object('action', 'card_attempt.denied',
                   'employee', pg_temp.zc_id('employee-1'), 'device', pg_temp.zc_id('device-1'),
                   'new_values', '{"denied_reason": "max_live_amount_exceeded"}'::jsonb)),
        'events', 0, 'attempts_added', 0, 'attempts_changed', 0))),
  'CAP-21 the order refusals keep their own answers under a spent allowance: the order of the in-flight attempt is payment_in_progress (no evidence), an amount above the cap is max_live_amount_exceeded (its own evidence)');

-- Decline: the declined attempt keeps the allowance spent.
set local role service_role;
insert into _zc_r select 'fin_cap-a1', pg_temp.zc_finish(pg_temp.cap_r('claim_cap-a1') -> 'result', 'commit',
                                                         'declined', '{"approval_type": "declined"}'::jsonb);
insert into _zc_r select 'claim_cap-a4', pg_temp.cap_claim('cap-a4', 'cap-o2');
reset role;
select is(jsonb_build_array(pg_temp.cap_r('fin_cap-a1') ->> 'state', pg_temp.cap_pilot('cap-a1') ->> 'state',
                            pg_temp.cap_r('claim_cap-a4')),
  jsonb_build_array('declined', 'declined', pg_temp.cap_capped(1)),
  'CAP-22 a decline does not replenish the allowance: after R1''s attempt is declined, a new claim is still refused live_attempt_cap');

-- =============================================================================
-- 5. R2: an unknown attempt, its expired start deadline, a lookup and a free.
-- =============================================================================
insert into _zc_r select 'rev_r2', pg_temp.cap_bounded('zc001f-cap/rev-2');
set local role service_role;
insert into _zc_r select 'claim_cap-b1', pg_temp.cap_claim('cap-b1', 'cap-o3');
insert into _zc_r select 'fin_cap-b1', pg_temp.zc_finish(pg_temp.cap_r('claim_cap-b1') -> 'result', 'commit',
                                                         'unknown');
insert into _zc_r select 'claim_cap-b2', pg_temp.cap_claim('cap-b2', 'cap-o4');
reset role;
select is(jsonb_build_array(pg_temp.cap_created('claim_cap-b1'), pg_temp.cap_pilot('cap-b1'),
                            pg_temp.cap_r('claim_cap-b2')),
  jsonb_build_array(pg_temp.cap_created_ok(),
                    jsonb_build_object('mode', 'live', 'state', 'unknown', 'pilot_revision', pg_temp.cap_rev('rev_r2'),
                                       'bounded', true),
                    pg_temp.cap_capped(1)),
  'CAP-23 a new bounded revision R2 admits exactly one more attempt (created, carrying R2); after it ends unknown a further claim is refused live_attempt_cap');
select pg_temp.zc_age_attempt(pg_temp.cap_aid('cap-b1'));
set local role service_role;
insert into _zc_r select 'claim_cap-b3', pg_temp.cap_claim('cap-b3', 'cap-o4');
insert into _zc_r select 'look_cap-b1', pg_temp.zc_finish(pg_temp.cap_r('claim_cap-b1') -> 'result', 'lookup',
                                                          'failed', '{}'::jsonb, 'operator');
reset role;
select is(pg_temp.cap_r('claim_cap-b3'), pg_temp.cap_capped(1),
  'CAP-24 an expired start deadline does not replenish the allowance: the unresolved attempt still holds it');
select is(
  (select jsonb_build_object('ok', pg_temp.cap_r('look_cap-b1') -> 'ok', 'state', a.state,
                             'looked_up', a.last_lookup_at is not null)
     from app.card_provider_attempts a where a.id = pg_temp.cap_aid('cap-b1')),
  '{"ok": true, "state": "unknown", "looked_up": true}'::jsonb,
  'CAP-25 the status lookup stays available to the attempt of a spent bounded revision');
set local role service_role;
insert into _zc_r select 'free_cap-b1', public.card_attempt_free_order(pg_temp.zc_id('pin-2'), pg_temp.zc_id('device-1'),
  'zc-token-1', pg_temp.zc_lop('cap-b1'), 'ZC001F CAP synthetic evidence free', 'provider_report',
  'zc001f-cap-free-b1', pg_temp.zc_caller());
insert into _zc_r select 'claim_cap-b4', pg_temp.cap_claim('cap-b4', 'cap-o3');
reset role;
select is(
  (select jsonb_build_object('classification', pg_temp.cap_r('free_cap-b1') ->> 'classification',
                             'freed', a.order_freed_at is not null, 'reference', a.confirmation_reference)
     from app.card_provider_attempts a where a.id = pg_temp.cap_aid('cap-b1')),
  '{"classification": "freed", "freed": true, "reference": "zc001f-cap-free-b1"}'::jsonb,
  'CAP-26 the manager free stays available: the unknown attempt is freed with its evidence');
select is(pg_temp.cap_r('claim_cap-b4'), pg_temp.cap_capped(1),
  'CAP-27 a free does not replenish the allowance: the freed order is claimable again only under a new revision (live_attempt_cap)');

-- =============================================================================
-- 6. R3: an anomaly and its orphan resolution.
-- =============================================================================
insert into _zc_r select 'rev_r3', pg_temp.cap_bounded('zc001f-cap/rev-3');
set local role service_role;
insert into _zc_r select 'claim_cap-c1', pg_temp.cap_claim('cap-c1', 'cap-o5');
insert into _zc_r select 'fin_cap-c1', pg_temp.zc_finish(pg_temp.cap_r('claim_cap-c1') -> 'result', 'commit',
                                                         'anomaly', '{"anomaly_code": "amount_mismatch"}'::jsonb);
insert into _zc_r select 'claim_cap-c2', pg_temp.cap_claim('cap-c2', 'cap-o6');
reset role;
insert into _zc_r select 'res_cap-c1', app.card_attempt_resolve_orphan(pg_temp.cap_aid('cap-c1'), 'provider_voided',
  'zc001f-cap-res-c1', 'ZC001F CAP synthetic resolution', 'zc001f-cap/ref-3', pg_temp.zc_owner());
set local role service_role;
insert into _zc_r select 'claim_cap-c3', pg_temp.cap_claim('cap-c3', 'cap-o6');
reset role;
select is(
  (select jsonb_build_array(pg_temp.cap_created('claim_cap-c1'),
                            jsonb_build_object('state', a.state, 'charge_may_exist', a.charge_may_exist,
                                               'anomaly', a.provider_anomaly_code,
                                               'pilot_revision', a.pilot_revision, 'bounded', a.pilot_live_attempt_bounded),
                            pg_temp.cap_r('claim_cap-c2'))
     from app.card_provider_attempts a where a.id = pg_temp.cap_aid('cap-c1')),
  jsonb_build_array(pg_temp.cap_created_ok(),
                    jsonb_build_object('state', 'unknown', 'charge_may_exist', true, 'anomaly', 'amount_mismatch',
                                       'pilot_revision', pg_temp.cap_rev('rev_r3'), 'bounded', true),
                    pg_temp.cap_capped(1)),
  'CAP-28 R3 admits one attempt; an anomaly does not replenish the allowance (live_attempt_cap)');
select is(
  (select jsonb_build_object('ok', pg_temp.cap_r('res_cap-c1') -> 'ok', 'resolution', a.resolution)
     from app.card_provider_attempts a where a.id = pg_temp.cap_aid('cap-c1')),
  '{"ok": true, "resolution": "provider_voided"}'::jsonb,
  'CAP-29 the operator''s orphan resolution stays available to that attempt (provider_voided)');
select is(pg_temp.cap_r('claim_cap-c3'), pg_temp.cap_capped(1),
  'CAP-30 a resolution does not replenish the allowance (live_attempt_cap)');

-- =============================================================================
-- 7. R4: an approval and its recording.
-- =============================================================================
insert into _zc_r select 'rev_r4', pg_temp.cap_bounded('zc001f-cap/rev-4');
set local role service_role;
insert into _zc_r select 'claim_cap-d1', pg_temp.cap_claim('cap-d1', 'cap-o7');
insert into _zc_r select 'fin_cap-d1', pg_temp.zc_finish(pg_temp.cap_r('claim_cap-d1') -> 'result', 'commit',
                                                         'approved', pg_temp.zc_approved_fields());
insert into _zc_r select 'claim_cap-d2', pg_temp.cap_claim('cap-d2', 'cap-o8');
reset role;
set local role authenticated;
select pg_temp.cap_push('push_cap-d1', 1, jsonb_build_array(
  pg_temp.zc_pay_op(pg_temp.zc_lop('cap-d1'), pg_temp.zc_id('order-cap-o7'), 'card', 1234)));
reset role;
set local role service_role;
insert into _zc_r select 'claim_cap-d3', pg_temp.cap_claim('cap-d3', 'cap-o8');
reset role;
select is(jsonb_build_array(pg_temp.cap_created('claim_cap-d1'), pg_temp.cap_r('fin_cap-d1') ->> 'state',
                            pg_temp.cap_r('claim_cap-d2')),
  jsonb_build_array(pg_temp.cap_created_ok(), 'approved', pg_temp.cap_capped(1)),
  'CAP-31 R4 admits one attempt; it is approved, and an approval does not replenish the allowance (live_attempt_cap)');
select is(
  jsonb_build_object('status', pg_temp.cap_r('push_cap-d1') -> 'results' -> 0 ->> 'status',
                     'payments', (select jsonb_agg(jsonb_build_array(p.method, p.status, p.amount_minor))
                                    from public.payments p where p.order_id = pg_temp.zc_id('order-cap-o7'))),
  '{"status": "applied", "payments": [["card", "completed", 1234]]}'::jsonb,
  'CAP-32 the recording leg stays available: the approved attempt''s payment.create is applied as one completed card payment');
select is(pg_temp.cap_r('claim_cap-d3'), pg_temp.cap_capped(1),
  'CAP-33 a recorded approval does not replenish the allowance either (live_attempt_cap)');

-- =============================================================================
-- 8. The protective OFF, then a new bounded revision (R5).
-- =============================================================================
insert into _zc_r select 'rev_off', pg_temp.zc_pilot('live', false);
set local role service_role;
insert into _zc_r select 'claim_cap-e1', pg_temp.cap_claim('cap-e1', 'cap-o8');
reset role;
select is(jsonb_build_array(pg_temp.cap_r('rev_off') ->> 'ok', pg_temp.cap_r('rev_off') ->> 'enabled',
                            pg_temp.cap_r('claim_cap-e1')),
  jsonb_build_array('true', 'false', pg_temp.cap_silent('{"ok": false, "error": "card_payments_disabled"}'::jsonb)),
  'CAP-34 the OFF stays recordable through app.set_card_payments_pilot and refuses claims at the configuration check, without the cap''s evidence');
insert into _zc_r select 'rev_r5', pg_temp.cap_bounded('zc001f-cap/rev-5');
set local role service_role;
insert into _zc_r select 'claim_cap-f1', pg_temp.cap_claim('cap-f1', 'cap-o8');
insert into _zc_r select 'claim_cap-f2', pg_temp.cap_claim('cap-f2', 'cap-o9');
reset role;
select is(jsonb_build_array(pg_temp.cap_created('claim_cap-f1'), pg_temp.cap_pilot('cap-f1'),
                            pg_temp.cap_r('claim_cap-f2')),
  jsonb_build_array(pg_temp.cap_created_ok(),
                    jsonb_build_object('mode', 'live', 'state', 'sent', 'pilot_revision', pg_temp.cap_rev('rev_r5'),
                                       'bounded', true),
                    pg_temp.cap_capped(1)),
  'CAP-35 after the OFF a new bounded revision R5 admits exactly one attempt, then refuses (live_attempt_cap)');

-- =============================================================================
-- 9. An unbounded LIVE revision (R6): no attempt cap for regular operations.
-- =============================================================================
insert into _zc_r select 'rev_r6', pg_temp.zc_pilot('live');
set local role service_role;
insert into _zc_r select 'claim_' || v.l, pg_temp.cap_claim(v.l, v.o)
  from (values ('cap-g1', 'cap-o9'), ('cap-g2', 'cap-o10'), ('cap-g3', 'cap-o11')) v(l, o);
reset role;
select is(
  jsonb_build_array(pg_temp.cap_created('claim_cap-g1'), pg_temp.cap_created('claim_cap-g2'),
                    pg_temp.cap_created('claim_cap-g3'),
                    (select jsonb_agg(distinct jsonb_build_array(a.pilot_revision = pg_temp.cap_rev('rev_r6'),
                                                                  a.pilot_live_attempt_bounded))
                       from app.card_provider_attempts a
                      where a.id in (pg_temp.cap_aid('cap-g1'), pg_temp.cap_aid('cap-g2'), pg_temp.cap_aid('cap-g3'))),
                    (select max_live_attempts from app.card_payments_pilot_revisions
                      where revision = pg_temp.cap_rev('rev_r6'))),
  jsonb_build_array(pg_temp.cap_created_ok(), pg_temp.cap_created_ok(), pg_temp.cap_created_ok(),
                    '[[true, false]]'::jsonb, null::jsonb),
  'CAP-36 an unbounded LIVE revision (app.set_card_payments_pilot, max_live_attempts NULL) admits every claim: three are created, each carrying R6 with the bound false');

-- =============================================================================
-- 10. An expired bounded revision: refused at the configuration check, at the admission and after the insert.
-- =============================================================================
select pg_temp.cap_exec(pg_temp.cap_rev_sql(true, 'live', 5000, 1, 'now()'));
set local role service_role;
insert into _zc_r select 'claim_cap-h1', pg_temp.cap_claim('cap-h1', 'cap-o12');
reset role;
select is(
  jsonb_build_object('current', (select jsonb_build_array(c.max_live_attempts, c.window_until <= now())
                                   from app.card_pilot_revision_current() c),
                     'claim', pg_temp.cap_r('claim_cap-h1'),
                     'attempts_under_it', (select count(*) from app.card_provider_attempts a
                                            where a.pilot_revision = (app.card_pilot_revision_current()).revision)),
  jsonb_build_object('current', '[1, true]'::jsonb,
                     'claim', pg_temp.cap_silent('{"ok": false, "error": "card_payments_disabled"}'::jsonb),
                     'attempts_under_it', 0),
  'CAP-37 server expiry refuses independently: under an expired bounded revision the claim is card_payments_disabled at the configuration check, with no evidence and no attempt');

-- The window ends after the claim's transaction began (the review of 9f123d57): this file's transaction began before
-- R7 was written, so now() - the configuration check's clock - is still inside R7's window when the claim runs, as
-- for a claim that waited on a lock across the end. The admission checks the window again on clock_timestamp().
insert into _zc_r select 'rev_r7', pg_temp.cap_bounded('zc001f-cap/rev-7', 5000, 1, clock_timestamp() + interval '2 seconds');
select pg_sleep(2.5);
set local role service_role;
insert into _zc_r select 'claim_cap-h2', pg_temp.cap_claim('cap-h2', 'cap-o12');
reset role;
select is(
  jsonb_build_object('scene', (select jsonb_build_array(c.revision = pg_temp.cap_rev('rev_r7'), c.max_live_attempts,
                                                        c.window_until > now(), c.window_until <= clock_timestamp())
                                 from app.card_pilot_revision_current() c),
                     'claim', pg_temp.cap_r('claim_cap-h2'),
                     'attempts_under_r7', (select count(*) from app.card_provider_attempts a
                                            where a.pilot_revision = pg_temp.cap_rev('rev_r7'))),
  jsonb_build_object('scene', '[true, 1, true, true]'::jsonb,
                     'claim', pg_temp.cap_silent('{"ok": false, "error": "card_payments_disabled"}'::jsonb),
                     'attempts_under_r7', 0),
  'CAP-43 server expiry on the database clock: a claim whose transaction began inside the unused bounded window R7 and that reaches the admission after its end is card_payments_disabled, with no evidence and no attempt');

-- The window ends during the insert itself: the insert's own waits (the unique index behind another writer, a
-- foreign-key check) follow the admission. A test-only BEFORE INSERT trigger, created and dropped inside this file's
-- transaction, holds the insert of a bounded attempt for three seconds, as such a wait would; the claim passes the
-- admission inside R8's window and its insert ends after it. The check after the insert undoes the row. The temporary
-- sequence counts the trigger's firings (a sequence is not rolled back with the insert's block).
insert into _zc_r select 'rev_r8', pg_temp.cap_bounded('zc001f-cap/rev-8', 5000, 1, clock_timestamp() + interval '2 seconds');
create temp sequence _cap44_insert_reached;
create function public.zc001f_cap44_insert_wait() returns trigger language plpgsql set search_path = '' as $f$
begin
  perform nextval('pg_temp._cap44_insert_reached');
  perform pg_sleep(3);
  return new;
end $f$;
create trigger zz_zc001f_cap44_insert_wait before insert on app.card_provider_attempts
  for each row when (new.pilot_live_attempt_bounded) execute function public.zc001f_cap44_insert_wait();
set local role service_role;
insert into _zc_r select 'claim_cap-h3', pg_temp.cap_claim('cap-h3', 'cap-o12');
reset role;
drop trigger zz_zc001f_cap44_insert_wait on app.card_provider_attempts;
drop function public.zc001f_cap44_insert_wait();
select is(
  jsonb_build_object('scene', (select jsonb_build_array(c.revision = pg_temp.cap_rev('rev_r8'), c.max_live_attempts,
                                                        c.window_until > now(), c.window_until <= clock_timestamp())
                                 from app.card_pilot_revision_current() c),
                     'insert_reached', (select jsonb_build_array(s.last_value, s.is_called) from pg_temp._cap44_insert_reached s),
                     'claim', pg_temp.cap_r('claim_cap-h3'),
                     'attempts_under_r8', (select count(*) from app.card_provider_attempts a
                                            where a.pilot_revision = pg_temp.cap_rev('rev_r8')),
                     'test_trigger_left', (select count(*) from pg_trigger t where t.tgname = 'zz_zc001f_cap44_insert_wait')),
  jsonb_build_object('scene', '[true, 1, true, true]'::jsonb,
                     'insert_reached', '[1, true]'::jsonb,
                     'claim', pg_temp.cap_silent('{"ok": false, "error": "card_payments_disabled"}'::jsonb),
                     'attempts_under_r8', 0,
                     'test_trigger_left', 0),
  'CAP-44 the window checked again when the insert ends: a claim that passes the admission inside the unused bounded window R8 and whose insert ends after it (held by a test-only trigger, as a wait at the unique index or a foreign-key check would hold it) is card_payments_disabled, with no evidence and no attempt; the insert was reached once and undone');

-- The window check comes before the cap check: R9 is spent inside its window; a claim that reaches the admission
-- after the end is refused as an ended window, without the cap's evidence.
insert into _zc_r select 'rev_r9', pg_temp.cap_bounded('zc001f-cap/rev-9', 5000, 1, clock_timestamp() + interval '2 seconds');
set local role service_role;
insert into _zc_r select 'claim_cap-h4', pg_temp.cap_claim('cap-h4', 'cap-o13');
reset role;
select pg_sleep(2.5);
set local role service_role;
insert into _zc_r select 'claim_cap-h5', pg_temp.cap_claim('cap-h5', 'cap-o14');
reset role;
select is(
  jsonb_build_object('first', pg_temp.cap_created('claim_cap-h4'),
                     'scene', (select jsonb_build_array(c.revision = pg_temp.cap_rev('rev_r9'), c.window_until > now(),
                                                          c.window_until <= clock_timestamp())
                                 from app.card_pilot_revision_current() c),
                     'second', pg_temp.cap_r('claim_cap-h5'),
                     'attempts_under_r9', (select count(*) from app.card_provider_attempts a
                                            where a.pilot_revision = pg_temp.cap_rev('rev_r9'))),
  jsonb_build_object('first', pg_temp.cap_created_ok(),
                     'scene', '[true, true, true]'::jsonb,
                     'second', pg_temp.cap_silent('{"ok": false, "error": "card_payments_disabled"}'::jsonb),
                     'attempts_under_r9', 1),
  'CAP-45 the window check comes before the cap check: under the bounded revision R9, spent inside its window, a claim for another order that reaches the admission after the end is card_payments_disabled as an ended window, without the cap''s evidence and without an attempt');

-- =============================================================================
-- 11. The pilot revision guard and the unique index (direct owner writes).
-- =============================================================================
select is(
  jsonb_build_object(
    'test_with_revision', pg_temp.cap_try_insert('t-rev', 'test', pg_temp.cap_rev('rev_r6'), false),
    'test_with_bound', pg_temp.cap_try_insert('t-bound', 'test', null, false),
    'live_revision_only', pg_temp.cap_try_insert('l-rev', 'live', pg_temp.cap_rev('rev_r6'), null),
    'live_bound_only', pg_temp.cap_try_insert('l-bound', 'live', null, true),
    'live_missing_revision', pg_temp.cap_try_insert('l-missing', 'live', 999999999, false),
    'live_off_revision', pg_temp.cap_try_insert('l-off', 'live', pg_temp.cap_rev('rev_off'), false),
    'live_test_revision', pg_temp.cap_try_insert('l-test', 'live', pg_temp.cap_rev('pilot_test'), false),
    'live_unbounded_as_bounded', pg_temp.cap_try_insert('l-ub', 'live', pg_temp.cap_rev('rev_r6'), true),
    'live_bounded_as_unbounded', pg_temp.cap_try_insert('l-bu', 'live', pg_temp.cap_rev('rev_r5'), false),
    'live_other_branch', pg_temp.cap_try_insert('l-sib', 'live', pg_temp.cap_rev('rev_r6'), false, 5),
    'live_spent_bounded', pg_temp.cap_try_insert('l-spent', 'live', pg_temp.cap_rev('rev_r1'), true)),
  jsonb_build_object(
    'test_with_revision', '23514 card_provider_attempts: a TEST attempt carries no pilot revision',
    'test_with_bound', '23514 card_provider_attempts: a TEST attempt carries no pilot revision',
    'live_revision_only', '23514 card_provider_attempts: the pilot revision and its bound are set together',
    'live_bound_only', '23514 card_provider_attempts: the pilot revision and its bound are set together',
    'live_missing_revision',
      '23514 card_provider_attempts: the pilot revision is not an enabled LIVE revision of this branch with this bound',
    'live_off_revision',
      '23514 card_provider_attempts: the pilot revision is not an enabled LIVE revision of this branch with this bound',
    'live_test_revision',
      '23514 card_provider_attempts: the pilot revision is not an enabled LIVE revision of this branch with this bound',
    'live_unbounded_as_bounded',
      '23514 card_provider_attempts: the pilot revision is not an enabled LIVE revision of this branch with this bound',
    'live_bounded_as_unbounded',
      '23514 card_provider_attempts: the pilot revision is not an enabled LIVE revision of this branch with this bound',
    'live_other_branch',
      '23514 card_provider_attempts: the pilot revision is not an enabled LIVE revision of this branch with this bound',
    'live_spent_bounded',
      '23505 duplicate key value violates unique constraint "card_attempts_one_live_per_bounded_revision"'),
  'CAP-38 the guard refuses (23514) a pilot revision or bound on a TEST row, half a pair, a missing, disabled or TEST revision, a bound that differs from the revision''s, and a revision of another branch; the unique index refuses (23505) a second row of a spent bounded revision');
-- The insert runs in its own statement: a read-back in the same statement would use that statement's snapshot,
-- which does not see a row written by a volatile helper called inside it.
insert into _zc_r select 'ins_l-neither', to_jsonb(pg_temp.cap_try_insert('l-neither', 'live', null, null));
select is(
  jsonb_build_object('insert', pg_temp.cap_r('ins_l-neither') #>> '{}',
                     'row', (select jsonb_build_array(a.mode, a.pilot_revision, a.pilot_live_attempt_bounded)
                               from app.card_provider_attempts a
                              where a.local_operation_id = pg_temp.zc_lop('cap-ins-l-neither'))),
  '{"insert": "inserted", "row": ["live", null, null]}'::jsonb,
  'CAP-39 the documented residual: a LIVE row inserted directly by the owner without the pair is accepted and counted under no revision (only the claim writes attempts for the app roles)');
select is(
  jsonb_build_object(
    'revision', pg_temp.cap_exec(format('update app.card_provider_attempts set pilot_revision = %s where id = %L',
                                        pg_temp.cap_rev('rev_r2'), pg_temp.cap_aid('cap-a1'))),
    'bound', pg_temp.cap_exec(format('update app.card_provider_attempts set pilot_live_attempt_bounded = false '
                                     || 'where id = %L', pg_temp.cap_aid('cap-a1'))),
    'clear', pg_temp.cap_exec(format('update app.card_provider_attempts set pilot_revision = null, '
                                     || 'pilot_live_attempt_bounded = null where id = %L', pg_temp.cap_aid('cap-a1'))),
    'set_on_unpaired', pg_temp.cap_exec(format('update app.card_provider_attempts set pilot_revision = %s, '
                                               || 'pilot_live_attempt_bounded = false where local_operation_id = %L',
                                               pg_temp.cap_rev('rev_r6'), pg_temp.zc_lop('cap-ins-l-neither'))),
    'same_values', pg_temp.cap_exec(format('update app.card_provider_attempts set pilot_revision = pilot_revision '
                                           || 'where id = %L', pg_temp.cap_aid('cap-a1'))),
    'kept', pg_temp.cap_pilot('cap-a1')),
  jsonb_build_object(
    'revision', '23514 card_provider_attempts: the pilot revision of an attempt is immutable',
    'bound', '23514 card_provider_attempts: the pilot revision of an attempt is immutable',
    'clear', '23514 card_provider_attempts: the pilot revision of an attempt is immutable',
    'set_on_unpaired', '23514 card_provider_attempts: the pilot revision of an attempt is immutable',
    'same_values', '1 row(s)',
    'kept', jsonb_build_object('mode', 'live', 'state', 'declined', 'pilot_revision', pg_temp.cap_rev('rev_r1'),
                               'bounded', true)),
  'CAP-40 the pair is immutable after the insert: moving, unbounding, clearing or adding it raises 23514; an update that keeps it passes; R1''s attempt keeps R1 and its bound');

-- =============================================================================
-- 12. The protective drain, and the whole ledger of the file.
-- =============================================================================
insert into _zc_r select 'drain_live', app.set_payment_terminal(pg_temp.zc_id('device-1'), 'live', 'zc-term-live-1',
  'zc-cred-live-1', 'draining', 'incident', 'ZC001D synthetic binding', 'zc001d-op/ref-2', pg_temp.zc_owner());
select is(pg_temp.cap_r('drain_live') ->> 'new_lifecycle', 'draining',
  'CAP-41 the LIVE binding still drains (the protective shutdown of the terminal stays available)');
select is(
  jsonb_build_object(
    'bounded', (select jsonb_object_agg(v.k, (select count(*) from app.card_provider_attempts a
                                               where a.pilot_revision = pg_temp.cap_rev(v.k)))
                  from unnest(array['rev_r1', 'rev_r2', 'rev_r3', 'rev_r4', 'rev_r5', 'rev_r9']) v(k)),
    'unbounded_r6', (select count(*) from app.card_provider_attempts a where a.pilot_revision = pg_temp.cap_rev('rev_r6')),
    'expired_r7', (select count(*) from app.card_provider_attempts a where a.pilot_revision = pg_temp.cap_rev('rev_r7')),
    'expired_r8', (select count(*) from app.card_provider_attempts a where a.pilot_revision = pg_temp.cap_rev('rev_r8')),
    'cap_denials', (select count(*) from public.audit_events x
                     where x.organization_id = pg_temp.zc_org() and x.action = 'card_attempt.denied'
                       and x.new_values ->> 'denied_reason' = 'live_attempt_cap')),
  '{"bounded": {"rev_r1": 1, "rev_r2": 1, "rev_r3": 1, "rev_r4": 1, "rev_r5": 1, "rev_r9": 1}, "unbounded_r6": 3,
    "expired_r7": 0, "expired_r8": 0, "cap_denials": 11}'::jsonb,
  'CAP-42 the whole file: exactly one attempt under each of the six used bounded revisions, none under the bounded revisions R7 and R8 that ended unused, three under the unbounded one, and one live_attempt_cap denial per claim refused by the cap (eleven; none after a window ended)');

select * from finish();
rollback;
