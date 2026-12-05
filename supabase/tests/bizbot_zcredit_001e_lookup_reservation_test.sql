-- BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-TIMING-AND-POLL-GUARDS-001 (DECISION D-073 point 5; review fix R1): the atomic
-- lookup reservation app.card_attempt_lookup_reserve of migration 20261205120000. Rollback-only synthetic fixtures,
-- real SQL roles, a disposable local or CI database; no provider value is written here. pgTAP runs in one
-- transaction and cannot show a lock wait: the concurrent reservations (two sessions at count 89, two operator checks
-- inside the cadence, a rolled-back reservation) are scenario C42 of supabase/tests/support/
-- run_bizbot_zcredit_001d_concurrency.mjs.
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

-- ===========================================================================
-- RV harness (rollback-only). The owner role reads the private tables; the service-only reservation and finish run
-- under SET LOCAL ROLE service_role inside rv_res / rv_fin (reset right after; a raise is caught as
-- {ok:false, error:'raised:<SQLSTATE>'}, the subtransaction undoing its writes and its SET LOCAL ROLE, so the
-- assertion that made the call fails by name instead of aborting the file).
-- ===========================================================================
create function pg_temp.rv_rid(p_c text) returns uuid language sql stable as $$
  select (r ->> 'attempt_row_id')::uuid from _zc_r where label = p_c $$;
create function pg_temp.rv_row(p_c text) returns jsonb language sql stable as $$
  select to_jsonb(a) from app.card_provider_attempts a where a.id = pg_temp.rv_rid(p_c) $$;
create function pg_temp.rv_res(p_c text, p_poll text, p_override jsonb default '{}'::jsonb)
returns jsonb language plpgsql as $$
declare
  c jsonb := (select r from _zc_r where label = p_c) || p_override;
  v jsonb;
begin
  begin
    execute 'set local role service_role';
    v := public.card_attempt_lookup_reserve((c ->> 'attempt_row_id')::uuid, (c ->> 'organization_id')::uuid,
      (c ->> 'device_id')::uuid, c ->> 'local_operation_id', c ->> 'mode', (c ->> 'amount_minor')::bigint,
      c ->> 'currency_code', p_poll);
    execute 'reset role';
  exception when others then
    v := jsonb_build_object('ok', false, 'error', 'raised:' || sqlstate);
  end;
  return v;
end $$;
create function pg_temp.rv_fin(p_c text, p_source text, p_outcome text, p_fields jsonb default '{}'::jsonb,
                               p_poll text default null)
returns jsonb language plpgsql as $$
declare
  v jsonb;
begin
  begin
    execute 'set local role service_role';
    v := pg_temp.zc_finish((select r from _zc_r where label = p_c), p_source, p_outcome, p_fields, p_poll);
    execute 'reset role';
  exception when others then
    v := jsonb_build_object('ok', false, 'error', 'raised:' || sqlstate);
  end;
  return v;
end $$;
-- One finish and the row after it, read by a later statement than the call (a STABLE read inside the calling
-- statement would see that statement's snapshot, not the finish's write): the answer's state, the automatic poll
-- count, whether the lookup stamp moved, and charge_may_exist.
create function pg_temp.rv_fin_sig(p_c text, p_source text, p_outcome text, p_fields jsonb default '{}'::jsonb,
                                   p_poll text default null)
returns text language plpgsql as $$
declare
  v_before jsonb;
  v jsonb;
  v_after jsonb;
begin
  v_before := pg_temp.rv_row(p_c);
  v := pg_temp.rv_fin(p_c, p_source, p_outcome, p_fields, p_poll);
  v_after := pg_temp.rv_row(p_c);
  return concat_ws(' | ',
    'state=' || coalesce(v ->> 'state', v ->> 'error', '-'),
    'polls=' || coalesce(v_after ->> 'auto_poll_count', '-'),
    'looked=' || ((v_after ->> 'last_lookup_at') is distinct from (v_before ->> 'last_lookup_at'))::text,
    'charge=' || coalesce(v_after ->> 'charge_may_exist', '-'));
end $$;
create function pg_temp.rv_audits() returns bigint language sql stable as $$
  select count(*) from public.audit_events a
   where a.organization_id in (pg_temp.zc_org(), pg_temp.zc_id('org_b')) and a.action like 'card_attempt.%' $$;
create function pg_temp.rv_events() returns bigint language sql stable as $$
  select count(*) from app.card_provider_private_events $$;
-- One reservation and its trace: the answer (reserved=<bool>[/<refusal>] or error[/detail]), the automatic poll count
-- after it, whether lookup_reserved_at was stamped, whether any OTHER column changed (updated_at excepted), and the
-- tenant audit rows and private events it wrote. The answer is kept in _zc_r as 'sig:<label>:<sequence>'.
create function pg_temp.rv_sig(p_c text, p_poll text, p_override jsonb default '{}'::jsonb)
returns text language plpgsql as $$
declare
  v_before jsonb;
  v_audits bigint;
  v_events bigint;
  v jsonb;
  v_after jsonb;
begin
  v_before := pg_temp.rv_row(p_c);
  v_audits := pg_temp.rv_audits();
  v_events := pg_temp.rv_events();
  v := pg_temp.rv_res(p_c, p_poll, p_override);
  v_after := pg_temp.rv_row(p_c);
  insert into _zc_r values ('sig:' || p_c || ':' || lpad((select count(*) from _zc_r)::text, 6, '0'), v);
  return concat_ws(' | ',
    'answer=' || case when (v ->> 'ok')::boolean
                      then 'reserved=' || coalesce(v ->> 'lookup_reserved', '-') || coalesce('/' || (v ->> 'lookup_refusal'), '')
                      else coalesce(v ->> 'error', '-') || coalesce('/' || (v ->> 'detail'), '') end,
    'polls=' || coalesce(v_after ->> 'auto_poll_count', '-'),
    'stamped=' || ((v_after ->> 'lookup_reserved_at') is distinct from (v_before ->> 'lookup_reserved_at'))::text,
    'other=' || ((v_after - 'updated_at' - 'lookup_reserved_at' - 'auto_poll_count')
                 is distinct from (v_before - 'updated_at' - 'lookup_reserved_at' - 'auto_poll_count'))::text,
    'audit=+' || (pg_temp.rv_audits() - v_audits)::text,
    'events=+' || (pg_temp.rv_events() - v_events)::text);
end $$;
-- The last answer rv_sig kept for a label.
create function pg_temp.rv_last(p_c text) returns jsonb language sql stable as $$
  select r from _zc_r where label like 'sig:' || p_c || ':%' order by label desc limit 1 $$;
-- Owner-only bookkeeping for the cadence and cap cases (neither column is a frozen fact; the guard allows the write
-- on an unresolved row, keeps claim_signal_at, and turns any write to a resolved row into a no-op).
create function pg_temp.rv_set(p_c text, p_polls integer, p_reserved_ago interval, p_lookup_ago interval)
returns void language sql as $$
  update app.card_provider_attempts a
     set auto_poll_count = p_polls,
         lookup_reserved_at = clock_timestamp() - p_reserved_ago,
         last_lookup_at = clock_timestamp() - p_lookup_ago
   where a.id = pg_temp.rv_rid(p_c);
$$;
-- A statement run AS a role; an error becomes its SQLSTATE.
create function pg_temp.rv_try(p_role text, p_sql text) returns text language plpgsql as $$
declare
  v text := 'passed';
begin
  execute format('set local role %I', p_role);
  begin
    execute p_sql;
  exception when others then
    v := sqlstate;
  end;
  execute 'reset role';
  return v;
end $$;
-- Fresh claims as the adapter makes them: LIVE on d1 by the cashier (staff 1, a synthetic 1234 ILS order each), TEST
-- on d2 by the cashier (staff 8).
create function pg_temp.rv_claim(p_label text, p_mode text) returns text language plpgsql as $$
declare
  v jsonb;
begin
  if p_mode = 'live' then
    perform pg_temp.zc_order('rv-' || p_label, 1234, 1);
  end if;
  execute 'set local role service_role';
  if p_mode = 'live' then
    v := pg_temp.zc_claim(1, pg_temp.zc_lop('rv-' || p_label), 'live', 1234, pg_temp.zc_id('order-rv-' || p_label), 1);
  else
    v := pg_temp.zc_claim(8, pg_temp.zc_lop('rv-' || p_label), 'test', 1234);
  end if;
  execute 'reset role';
  insert into _zc_r values (p_label, v);
  return concat_ws('/', v ->> 'ok', v ->> 'claim_created', v ->> 'state');
end $$;

-- ===========================================================================
-- 1. Catalog and ACL.
-- ===========================================================================
select is(
  (select format('identity=(%s) returns=%s lang=%s volatile=%s secdef=%s config=%s owner=%s acl=%s overloads=%s',
                 pg_get_function_identity_arguments(p.oid), pg_get_function_result(p.oid), l.lanname, p.provolatile,
                 p.prosecdef::text, array_to_string(p.proconfig, ','), pg_get_userbyid(p.proowner), p.proacl,
                 (select count(*) from pg_proc q where q.pronamespace = p.pronamespace and q.proname = p.proname))
     from pg_proc p join pg_language l on l.oid = p.prolang
    where p.oid = 'app.card_attempt_lookup_reserve(uuid,uuid,uuid,text,text,bigint,text,text)'::regprocedure),
  'identity=(p_attempt_row_id uuid, p_organization_id uuid, p_device_id uuid, p_local_operation_id text, p_mode text, '
  || 'p_amount_minor bigint, p_currency_code text, p_poll_source text) returns=jsonb lang=plpgsql volatile=v secdef=true '
  || 'config=search_path="" owner=postgres acl={postgres=X/postgres,service_role=X/postgres} overloads=1',
  'RV-001 app.card_attempt_lookup_reserve: its identity, jsonb, plpgsql VOLATILE SECURITY DEFINER with the empty search_path, one overload, EXECUTE for service_role only');
select is(
  (select format('identity=(%s) returns=%s lang=%s volatile=%s secdef=%s config=%s owner=%s acl=%s overloads=%s',
                 pg_get_function_identity_arguments(p.oid), pg_get_function_result(p.oid), l.lanname, p.provolatile,
                 p.prosecdef::text, array_to_string(p.proconfig, ','), pg_get_userbyid(p.proowner), p.proacl,
                 (select count(*) from pg_proc q where q.pronamespace = p.pronamespace and q.proname = p.proname))
     from pg_proc p join pg_language l on l.oid = p.prolang
    where p.oid = 'public.card_attempt_lookup_reserve(uuid,uuid,uuid,text,text,bigint,text,text)'::regprocedure),
  'identity=(p_attempt_row_id uuid, p_organization_id uuid, p_device_id uuid, p_local_operation_id text, p_mode text, '
  || 'p_amount_minor bigint, p_currency_code text, p_poll_source text) returns=jsonb lang=sql volatile=v secdef=false '
  || 'config=search_path="" owner=postgres acl={postgres=X/postgres,service_role=X/postgres} overloads=1',
  'RV-002 public.card_attempt_lookup_reserve: the SECURITY INVOKER SQL wrapper of the same identity, one overload, EXECUTE for service_role only');
select is(
  (select regexp_replace(p.prosrc, '\s+', ' ', 'g') from pg_proc p
    where p.oid = 'public.card_attempt_lookup_reserve(uuid,uuid,uuid,text,text,bigint,text,text)'::regprocedure),
  ' select app.card_attempt_lookup_reserve(p_attempt_row_id, p_organization_id, p_device_id, p_local_operation_id, '
  || 'p_mode, p_amount_minor, p_currency_code, p_poll_source); ',
  'RV-003 the wrapper delegates to exactly its own app body with the arguments in order');
select is(
  (select string_agg(x.role || '/' || x.layer || '=' || pg_temp.rv_try(x.role, format(
            'select %s.card_attempt_lookup_reserve((select null::uuid), (select null::uuid), (select null::uuid), '
            || '(select null::text), (select null::text), (select null::bigint), (select null::text), (select null::text))',
            x.layer)), ', ' order by x.ord)
     from (values (1, 'anon', 'public'), (2, 'anon', 'app'), (3, 'authenticated', 'public'), (4, 'authenticated', 'app'),
                  (5, 'service_role', 'public'), (6, 'service_role', 'app')) x(ord, role, layer)),
  'anon/public=42501, anon/app=42501, authenticated/public=42501, authenticated/app=42501, service_role/public=passed, '
  || 'service_role/app=passed',
  'RV-004 runtime probes: anon and authenticated are refused on both layers (42501); service_role executes both');
select is(
  (select format('%s nullable=%s default=%s attacl=%s', format_type(a.atttypid, a.atttypmod), (not a.attnotnull)::text,
                 coalesce(pg_get_expr(d.adbin, d.adrelid), 'none'), coalesce(a.attacl::text, 'none'))
     from pg_attribute a left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
    where a.attrelid = 'app.card_provider_attempts'::regclass and a.attname = 'lookup_reserved_at' and not a.attisdropped),
  'timestamp with time zone nullable=true default=none attacl=none',
  'RV-005 app.card_provider_attempts.lookup_reserved_at: timestamptz, nullable, no default, no column-level ACL');
select is(
  (select count(*) from app.card_provider_attempts where lookup_reserved_at is not null), 0::bigint,
  'RV-006 additive: no existing row carries a reservation stamp (no backfill)');

-- ===========================================================================
-- 2. TEST: a TEST attempt on d2 under the TEST revision (the TEST binding first; only one binding of the organization
--    may be enabled / draining at a time). The reservation rule is mode-independent, like the finish's own count.
-- ===========================================================================
select is(pg_temp.zc_pilot('test') ->> 'mode', 'test', 'RV-010 setup: an enabled TEST revision is recorded');
select is(pg_temp.zc_bind(2, 'test') ->> 'new_lifecycle', 'enabled', 'RV-011 setup: the TEST binding of d2 is enabled');
select is(pg_temp.rv_claim('t1', 'test'), 'true/true/sent', 'RV-012 setup: a fresh TEST claim t1 on d2');
select is(pg_temp.rv_sig('t1', 'auto'), 'answer=reserved=false | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-013 TEST: before its start deadline a TEST attempt is not reserved; nothing written');
select pg_temp.zc_age_attempt(pg_temp.rv_rid('t1'));
select is(pg_temp.rv_sig('t1', 'auto') || ' || ' || pg_temp.rv_sig('t1', 'operator'),
  'answer=reserved=true | polls=1 | stamped=true | other=false | audit=+0 | events=+0 || '
  || 'answer=reserved=false | polls=1 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-014 TEST: from the deadline on an automatic poll is reserved and counted once; an operator check inside the 3 s cadence is not reserved');
select is(pg_temp.rv_fin_sig('t1', 'lookup', 'not_found'), 'state=unknown | polls=1 | looked=true | charge=false',
  'RV-015 TEST: the lookup finish after the reservation (p_poll_source NULL) stamps the lookup and counts nothing again');
select is(app.card_attempt_resolve_orphan(pg_temp.rv_rid('t1'), 'test_closed', 'zc-rv-t1/ref-1',
            'ZC001D synthetic RV TEST closure', 'zc001d-op/ref-5', pg_temp.zc_owner()) ->> 'resolution', 'test_closed',
  'RV-016 setup: the unknown TEST attempt is closed (test_closed)');
select pg_temp.rv_set('t1', 1, interval '10 seconds', interval '10 seconds');
select is(pg_temp.rv_sig('t1', 'auto') || ' || ' || pg_temp.rv_sig('t1', 'operator'),
  'answer=reserved=false | polls=1 | stamped=false | other=false | audit=+0 | events=+0 || '
  || 'answer=reserved=false | polls=1 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-017 a resolved attempt is final: no reservation for any source (the owner write above was a guard no-op)');
select is(pg_temp.rv_last('t1') ->> 'resolution', 'test_closed', 'RV-018 the refused answer is the resolved envelope');
select is(app.set_payment_terminal(pg_temp.zc_id('device-2'), 'test', 'zc-term-test-2', 'zc-cred-test-2', 'draining', 'test_end',
                                   'ZC001D synthetic binding', 'zc001d-op/ref-2', pg_temp.zc_owner()) ->> 'new_lifecycle', 'draining',
  'RV-019 setup: the TEST binding of d2 drains');
select is(app.set_payment_terminal(pg_temp.zc_id('device-2'), 'test', 'zc-term-test-2', 'zc-cred-test-2', 'retired', 'test_end',
                                   'ZC001D synthetic binding', 'zc001d-op/ref-2', pg_temp.zc_owner()) ->> 'new_lifecycle', 'retired',
  'RV-019 setup: the TEST binding of d2 retires');

-- ===========================================================================
-- 3. LIVE attempts on d1 under the LIVE revision.
-- ===========================================================================
select is(pg_temp.zc_pilot('live') ->> 'mode', 'live', 'RV-020 setup: an enabled LIVE revision is recorded');
select is(pg_temp.zc_bind(1, 'live') ->> 'new_lifecycle', 'enabled', 'RV-021 setup: the LIVE binding of d1 is enabled');
select is((select string_agg(l || '=' || pg_temp.rv_claim(l, 'live'), ',' order by l)
             from unnest(array['a', 'b', 'c', 'd', 'e', 'f', 'g']) l),
  'a=true/true/sent,b=true/true/sent,c=true/true/sent,d=true/true/sent,e=true/true/sent,f=true/true/sent,g=true/true/sent',
  'RV-022 setup: seven fresh LIVE claims a..g on d1');

-- ===========================================================================
-- 4. Refusals before the row decision: arguments, a missing row, the scope.
-- ===========================================================================
select is(pg_temp.rv_sig('a', null), 'answer=invalid_request | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-030 a NULL poll source is invalid_request; nothing written');
select is(pg_temp.rv_sig('a', 'manual'), 'answer=invalid_request | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-031 a poll source other than auto / operator is invalid_request; nothing written');
select is(pg_temp.rv_sig('a', 'auto', '{"attempt_row_id": null}'),
  'answer=invalid_request | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-032 a NULL attempt row id is invalid_request');
select is(pg_temp.rv_sig('a', 'auto', jsonb_build_object('attempt_row_id', pg_temp.zc_id('rv-no-such-row'))),
  'answer=attempt_not_found | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-033 an unknown row id is attempt_not_found; the claimed row is untouched');
select is(
  (select string_agg(x.k || ':' || pg_temp.rv_sig('a', 'auto', x.o), ' ; ' order by x.ord)
     from (values (1, 'org', jsonb_build_object('organization_id', pg_temp.zc_id('org_b'))),
                  (2, 'device', jsonb_build_object('device_id', pg_temp.zc_id('device-2'))),
                  (3, 'identity', jsonb_build_object('local_operation_id', pg_temp.zc_lop('rv-other'))),
                  (4, 'mode', '{"mode": "test"}'::jsonb),
                  (5, 'amount', '{"amount_minor": 1235}'::jsonb),
                  (6, 'currency', '{"currency_code": "USD"}'::jsonb)) x(ord, k, o)),
  'org:answer=conflict/attempt_scope_mismatch | polls=0 | stamped=false | other=false | audit=+0 | events=+1 ; '
  || 'device:answer=conflict/attempt_scope_mismatch | polls=0 | stamped=false | other=false | audit=+0 | events=+1 ; '
  || 'identity:answer=conflict/attempt_scope_mismatch | polls=0 | stamped=false | other=false | audit=+0 | events=+1 ; '
  || 'mode:answer=conflict/attempt_scope_mismatch | polls=0 | stamped=false | other=false | audit=+0 | events=+1 ; '
  || 'amount:answer=conflict/attempt_scope_mismatch | polls=0 | stamped=false | other=false | audit=+0 | events=+1 ; '
  || 'currency:answer=conflict/attempt_scope_mismatch | polls=0 | stamped=false | other=false | audit=+0 | events=+1',
  'RV-034 each scope fact that differs from the row (organization, device, identity, mode, amount, currency) is conflict / attempt_scope_mismatch with one private event and no write');
select is(
  (select format('events=%s one_true_each=%s key_sets=%s true_keys=%s', count(*), count(*) filter (where x.trues = 1),
                 string_agg(distinct x.keyset, ';'), string_agg(x.true_key, ',' order by x.true_key))
     from app.card_provider_private_events e
     cross join lateral (
       select string_agg(d.key, ',' order by d.key) as keyset,
              count(*) filter (where d.value = 'true'::jsonb) as trues,
              max(d.key) filter (where d.value = 'true'::jsonb) as true_key
         from jsonb_each(e.detail) d) x
    where e.attempt_row_id = pg_temp.rv_rid('a') and e.action = 'security.card_finish_scope_mismatch'),
  'events=6 one_true_each=6 key_sets=amount_minor,currency_code,device_id,local_operation_id,mode,organization_id '
  || 'true_keys=amount_minor,currency_code,device_id,local_operation_id,mode,organization_id',
  'RV-035 the mismatch evidence is the finish''s own security.card_finish_scope_mismatch: six boolean keys, exactly the differing fact true, on the row''s own attempt');
select is(
  (select format('%s/%s/%s/%s', string_agg(distinct e.actor_kind, ','), string_agg(distinct e.actor_reference, ','),
                 string_agg(distinct e.mode, ','),
                 bool_and(e.device_id = pg_temp.zc_id('device-1') and e.organization_id = pg_temp.zc_org())::text)
     from app.card_provider_private_events e
    where e.attempt_row_id = pg_temp.rv_rid('a') and e.action = 'security.card_finish_scope_mismatch'),
  'adapter/card_adapter/live/true',
  'RV-036 the evidence is attributed to the adapter and to the row''s own organization, mode and device');

-- ===========================================================================
-- 5. The hold, the cap and the cadence under the row lock.
-- ===========================================================================
select is(pg_temp.rv_sig('a', 'auto'), 'answer=reserved=false | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-040 (D-070) a sent attempt before its start deadline is not reserved for an automatic poll; nothing written');
select is(pg_temp.rv_sig('a', 'operator'), 'answer=reserved=false | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-041 (D-070) nor for an operator check');
select pg_temp.zc_age_attempt(pg_temp.rv_rid(l)) from unnest(array['a', 'b', 'c', 'd', 'e', 'f']) l;
insert into _zc_r select 'signal:a', jsonb_build_object('claim_signal_at', pg_temp.rv_row('a') ->> 'claim_signal_at');
select is(pg_temp.rv_sig('a', 'auto'), 'answer=reserved=true | polls=1 | stamped=true | other=false | audit=+0 | events=+0',
  'RV-042 from the start deadline on, an automatic poll is reserved: the stamp and one poll slot, no other column, no tenant audit, no private event');
select is((select string_agg(k, ',' order by k) from jsonb_object_keys(pg_temp.rv_last('a')) k),
  'amount_minor,attempt_id,classification,currency_code,lookup_reserved,ok,recorded,server_ts,state',
  'RV-043 the granted answer is the attempt envelope plus lookup_reserved and nothing else (no row id, key, count or stamp)');
select is(
  (select concat_ws(' ', ((r ->> 'attempt_id') = pg_temp.zc_lop('rv-a'))::text, r ->> 'state', r ->> 'classification',
                    r ->> 'amount_minor', r ->> 'currency_code', jsonb_typeof(r -> 'lookup_reserved'))
     from (select pg_temp.rv_last('a') as r) x),
  'true sent in_progress 1234 ILS boolean',
  'RV-044 the envelope is the attempt''s own (identity, state, classification, amount, currency) and lookup_reserved is a JSON boolean');
select is(
  (select concat_ws(' ', coalesce(r ->> 'last_lookup_at', 'null'), r ->> 'state', ((r ->> 'lookup_reserved_at') is not null)::text)
     from (select pg_temp.rv_row('a') as r) x),
  'null sent true',
  'RV-045 the reservation is not a lookup: last_lookup_at stays NULL (the manager-free predicate cannot be met by it) and the state is unchanged');
select is(pg_temp.rv_sig('a', 'auto'), 'answer=reserved=false | polls=1 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-046 a second automatic poll inside 3 s of the reservation is not reserved and not counted');
select is(pg_temp.rv_sig('a', 'operator'), 'answer=reserved=false | polls=1 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-047 nor is an operator check inside 3 s of it (the cadence binds every source)');
select pg_temp.rv_set('a', 1, interval '4 seconds', null);
select is(pg_temp.rv_sig('a', 'operator'), 'answer=reserved=true | polls=1 | stamped=true | other=false | audit=+0 | events=+0',
  'RV-048 after 3 s an operator check is reserved and never counted');
select pg_temp.rv_set('a', 89, interval '10 seconds', interval '10 seconds');
select is(pg_temp.rv_sig('a', 'auto'), 'answer=reserved=true | polls=90 | stamped=true | other=false | audit=+0 | events=+0',
  'RV-049 (D-073 point 2) at count 89 an automatic poll is reserved and the count reaches the cap of 90');
select pg_temp.rv_set('a', 90, interval '10 seconds', interval '10 seconds');
select is(pg_temp.rv_sig('a', 'auto'), 'answer=reserved=false/poll_limit | polls=90 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-050 at the cap an automatic poll is refused with lookup_refusal poll_limit: no stamp, the count stays 90');
select is((select string_agg(k, ',' order by k) from jsonb_object_keys(pg_temp.rv_last('a')) k),
  'amount_minor,attempt_id,classification,currency_code,lookup_refusal,lookup_reserved,ok,recorded,server_ts,state',
  'RV-051 the refusal at the cap is the envelope plus lookup_reserved false and lookup_refusal - the only answer with a refusal token');
select is(pg_temp.rv_sig('a', 'operator'), 'answer=reserved=true | polls=90 | stamped=true | other=false | audit=+0 | events=+0',
  'RV-052 at the cap an operator check is still reserved (never capped) and not counted');
select pg_temp.rv_set('a', 400, interval '10 seconds', interval '10 seconds');
select is(pg_temp.rv_sig('a', 'auto') || ' || ' || pg_temp.rv_sig('a', 'operator'),
  'answer=reserved=false/poll_limit | polls=400 | stamped=false | other=false | audit=+0 | events=+0 || '
  || 'answer=reserved=true | polls=400 | stamped=true | other=false | audit=+0 | events=+0',
  'RV-053 far above the cap: automatic polls are refused, operator checks reserved');
select is(pg_temp.rv_row('a') ->> 'claim_signal_at', (select r ->> 'claim_signal_at' from _zc_r where label = 'signal:a'),
  'RV-054 (D-059 point 1) no reservation advanced the claim signal');

-- ===========================================================================
-- 6. The finish after a reservation, the unchanged finish, and the clock.
-- ===========================================================================
select pg_temp.rv_set('b', 5, interval '10 seconds', interval '10 seconds');
select is(pg_temp.rv_sig('b', 'auto'), 'answer=reserved=true | polls=6 | stamped=true | other=false | audit=+0 | events=+0',
  'RV-060 setup: b reserved for an automatic poll (count 6)');
select is(pg_temp.rv_fin_sig('b', 'lookup', 'pending'), 'state=unknown | polls=6 | looked=true | charge=false',
  'RV-061 the lookup finish after the reservation (p_poll_source NULL, as the adapter sends it) stamps the lookup and counts nothing again');
select is(pg_temp.rv_sig('b', 'operator'), 'answer=reserved=false | polls=6 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-062 a recorded lookup inside 3 s also keeps every source out (the cadence reads last_lookup_at as well)');
select pg_temp.rv_set('c', 7, interval '10 seconds', interval '10 seconds');
select is(pg_temp.rv_fin_sig('c', 'lookup', 'pending', '{}'::jsonb, 'auto'), 'state=unknown | polls=8 | looked=true | charge=false',
  'RV-063 the finish itself is unchanged: an automatic poll source still counts there (the function deployed before this change keeps counting)');
select pg_temp.rv_set('c', 8, interval '-1 hour', interval '-1 hour');
select is(pg_temp.rv_sig('c', 'auto'), 'answer=reserved=true | polls=9 | stamped=true | other=false | audit=+0 | events=+0',
  'RV-064 stamps ahead of the database clock never suppress a reservation');
select is(pg_temp.rv_sig('c', 'auto'), 'answer=reserved=false | polls=9 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-065 and a lookup stamp ahead of the clock never hides the new reservation stamp, which binds the cadence as usual');

-- ===========================================================================
-- 7. Final, unknown and released LIVE attempts.
-- ===========================================================================
select is(pg_temp.rv_fin('d', 'lookup', 'approved', jsonb_build_object('provider_status_code', 'ok1',
            'provider_amount', '12.34', 'provider_currency', 'ILS')) ->> 'state', 'approved',
  'RV-070 setup: d approved by an exact lookup');
select is(pg_temp.rv_sig('d', 'auto') || ' || ' || pg_temp.rv_sig('d', 'operator'),
  'answer=reserved=false | polls=0 | stamped=false | other=false | audit=+0 | events=+0 || '
  || 'answer=reserved=false | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-071 an approved attempt is final: no reservation for any source');
select is(pg_temp.rv_fin('e', 'lookup', 'declined', '{"approval_type": "declined"}'::jsonb) ->> 'state', 'declined',
  'RV-072 setup: e declined by a lookup');
select is(pg_temp.rv_sig('e', 'operator'), 'answer=reserved=false | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-073 a declined attempt is final: no reservation');
select is(pg_temp.rv_fin_sig('f', 'lookup', 'anomaly', '{"anomaly_code": "out_of_contract"}'::jsonb),
  'state=unknown | polls=0 | looked=true | charge=true',
  'RV-074 setup: f unknown with an out_of_contract anomaly (charge_may_exist)');
select pg_temp.rv_set('f', 0, interval '10 seconds', interval '10 seconds');
select is(pg_temp.rv_sig('f', 'auto'), 'answer=reserved=true | polls=1 | stamped=true | other=false | audit=+0 | events=+0',
  'RV-075 an unknown attempt with a charge risk is still looked up (reserved) as before');
select is(pg_temp.rv_fin('g', 'release', 'released') ->> 'state', 'released',
  'RV-076 setup: g released before its start deadline');
select is(pg_temp.rv_sig('g', 'auto'), 'answer=reserved=false | polls=0 | stamped=false | other=false | audit=+0 | events=+0',
  'RV-077 (D-071) a released attempt before its start deadline is not reserved');
select pg_temp.zc_age_attempt(pg_temp.rv_rid('g'));
select is(pg_temp.rv_sig('g', 'auto'), 'answer=reserved=true | polls=1 | stamped=true | other=false | audit=+0 | events=+0',
  'RV-078 from its deadline on a released attempt is reserved');

select * from finish();
rollback;
