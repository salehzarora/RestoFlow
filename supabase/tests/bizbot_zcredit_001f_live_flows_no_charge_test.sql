-- BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001 (DECISION D-074, PROPOSED; command-room decision
-- LIVE-ENGINEERING-EXECUTION-036 section 3): the no-charge free of an out_of_contract anomaly through
-- app.card_attempt_free_order, and the same predicate at the ledger guard. Rollback-only synthetic fixtures, real
-- SQL roles, a disposable local or CI database; the shared ZC001D fixture below is copied verbatim.
-- Proves: before its start deadline, without a lookup at or after the row left sent, without evidence, with a
-- reference another attempt carries (case-insensitive), with a stored authorization / voucher / deposit, with the
-- stored success return code 0, or with an approving or open provider class the free is refused (one
-- card_attempt.denied each, no row change), while a stored not-found code (-80) does not refuse it; a cashier is
-- refused role-first; every other anomaly code stays charge_may_exist; the no-charge free clears charge_may_exist in
-- the same write as the free stamp, keeps the anomaly code, writes one card_attempt.order_freed carrying
-- anomaly_code (the owner projection unchanged) and releases the claim and the close block; unknown and released,
-- a lookup-born anomaly included; a later exact approval is orphan_approved and never recorded; a later anomaly
-- re-blocks the close (the documented residual); the in-progress free is unchanged; and the ledger guard admits the
-- clearing only with the manager free stamp under the full predicate (a bare clearing stays a silent no-op; every
-- broken predicate raises 42501).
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
-- NC helpers (migration-owner session; every row is synthetic and rolled back).
-- =============================================================================
create function pg_temp.nc_r(p_label text) returns jsonb language sql stable as $$
  select case when jsonb_typeof(r) = 'object' then r - 'server_ts' else r end from _zc_r where label = p_label;
$$;
create function pg_temp.nc_aid(p_label text) returns uuid language sql stable as $$
  select (r ->> 'attempt_row_id')::uuid from _zc_r where label = 'claim_' || p_label;
$$;
create function pg_temp.nc_row(p_label text) returns app.card_provider_attempts language sql stable
  security definer set search_path = '' as $$
  select a from app.card_provider_attempts a where a.id = pg_temp.nc_aid(p_label);
$$;
-- What a call wrote: the new tenant audit rows, the number of new private events and of attempt rows changed.
create temp table _nc_seen (id uuid primary key);
create temp table _nc_aseen (id uuid primary key);
create temp table _nc_rows (id uuid primary key, r jsonb);
create function pg_temp.nc_mark() returns void language plpgsql volatile security definer set search_path = '' as $$
begin
  insert into pg_temp._nc_seen select e.id from app.card_provider_private_events e on conflict do nothing;
  insert into pg_temp._nc_aseen select x.id from public.audit_events x on conflict do nothing;
  delete from pg_temp._nc_rows;
  insert into pg_temp._nc_rows select a.id, to_jsonb(a) from app.card_provider_attempts a;
end $$;
create function pg_temp.nc_delta() returns jsonb language sql volatile security definer set search_path = '' as $$
  select jsonb_build_object(
    'audit', coalesce((select jsonb_agg(jsonb_build_object('organization_id', x.organization_id,
                          'branch_id', x.branch_id, 'actor_app_user_id', x.actor_app_user_id,
                          'actor_employee_profile_id', x.actor_employee_profile_id, 'device_id', x.device_id,
                          'action', x.action, 'reason', x.reason, 'old_values', x.old_values,
                          'new_values', x.new_values) order by x.created_at, x.id)
                         from public.audit_events x
                        where not exists (select 1 from pg_temp._nc_aseen s where s.id = x.id)), '[]'::jsonb),
    'events', (select count(*) from app.card_provider_private_events e
                where not exists (select 1 from pg_temp._nc_seen s where s.id = e.id)),
    'attempts_changed', (select count(*) from app.card_provider_attempts a
                           full join pg_temp._nc_rows s on s.id = a.id
                          where a.id is null or s.id is null or to_jsonb(a) is distinct from s.r));
$$;
-- One free_order call (default: the manager, staff 2 PIN on d1, with full back-office evidence):
-- {result: the answer without server_ts, delta}. Call under SET LOCAL ROLE service_role.
create function pg_temp.nc_fo(p_label text, p_reference text default 'NC-BO/REF-1',
                              p_source text default 'provider_back_office',
                              p_reason text default 'ZC001F NC provider back office shows no charge',
                              p_n integer default 2)
returns jsonb language plpgsql volatile as $$
declare
  v jsonb;
begin
  perform pg_temp.nc_mark();
  v := public.card_attempt_free_order(pg_temp.zc_id('pin-' || p_n), pg_temp.zc_id('device-1'), 'zc-token-1',
                                      pg_temp.zc_lop(p_label), p_reason, p_source, p_reference, pg_temp.zc_caller());
  return jsonb_build_object('result', v - 'server_ts', 'delta', pg_temp.nc_delta());
end $$;
-- Expected: a refusal decided after the resolution (exactly one card_attempt.denied {denied_reason} by the
-- manager on d1, no private event, no attempt row changed).
create function pg_temp.nc_refused(p_detail text, p_label text, p_state text) returns jsonb language sql stable as $$
  select jsonb_build_object(
    'result', jsonb_build_object('ok', false, 'error', 'precondition_failed', 'detail', p_detail,
                                 'attempt_id', pg_temp.zc_lop(p_label), 'attempt_state', p_state),
    'delta', jsonb_build_object(
      'audit', jsonb_build_array(jsonb_build_object('organization_id', pg_temp.zc_org(),
                 'branch_id', pg_temp.zc_branch(), 'actor_app_user_id', null,
                 'actor_employee_profile_id', pg_temp.zc_id('employee-2'), 'device_id', pg_temp.zc_id('device-1'),
                 'action', 'card_attempt.denied', 'reason', null, 'old_values', null,
                 'new_values', jsonb_build_object('denied_reason', p_detail))),
      'events', 0, 'attempts_changed', 0));
$$;
-- Expected: a free (the envelope of the freed attempt; one card_attempt.order_freed; one attempt row changed).
create function pg_temp.nc_freed(p_label text, p_state text, p_detail jsonb) returns jsonb language sql stable as $$
  select jsonb_build_object(
    'result', jsonb_build_object('ok', true, 'attempt_id', pg_temp.zc_lop(p_label), 'state', p_state,
                                 'classification', 'freed', 'recorded', false, 'amount_minor', 1234,
                                 'currency_code', 'ILS'),
    'delta', jsonb_build_object(
      'audit', jsonb_build_array(jsonb_build_object('organization_id', pg_temp.zc_org(),
                 'branch_id', pg_temp.zc_branch(), 'actor_app_user_id', null,
                 'actor_employee_profile_id', pg_temp.zc_id('employee-2'), 'device_id', pg_temp.zc_id('device-1'),
                 'action', 'card_attempt.order_freed', 'reason', null, 'old_values', null,
                 'new_values', p_detail)),
      'events', 0, 'attempts_changed', 1));
$$;
create function pg_temp.nc_oc_detail(p_state text) returns jsonb language sql immutable as $$
  select jsonb_build_object('attempt_state', p_state, 'confirmation_source', 'provider_back_office',
                            'anomaly_code', 'out_of_contract');
$$;
-- Row counts of a direct owner UPDATE (a skipped row counts 0); the SQLSTATE of one that raises.
create function pg_temp.nc_rows(p_sql text) returns bigint language plpgsql volatile as $$
declare
  n bigint;
begin
  execute p_sql;
  get diagnostics n = row_count;
  return n;
end $$;
create function pg_temp.nc_state(p_sql text) returns text language plpgsql volatile as $$
begin
  execute p_sql;
  return 'no error';
exception when others then
  return sqlstate || ' ' || sqlerrm;
end $$;
-- A direct owner UPDATE that writes the manager free stamp with evidence (and the given charge_may_exist /
-- anomaly code) on one attempt.
create function pg_temp.nc_stamp_sql(p_label text, p_charge boolean, p_anomaly text default null) returns text
language sql stable as $$
  select format('update app.card_provider_attempts set order_freed_at = clock_timestamp(), '
                || 'order_freed_reason = ''manager_confirmed'', confirmation_source = ''provider_report'', '
                || 'confirmation_reference = %L, order_freed_note = ''ZC001F NC direct owner write'', '
                || 'charge_may_exist = %L%s where id = %L',
                'nc-direct-' || p_label, p_charge,
                case when p_anomaly is null then '' else format(', provider_anomaly_code = %L', p_anomaly) end,
                pg_temp.nc_aid(p_label));
$$;

-- =============================================================================
-- 0. LIVE setup: the operator revision ON (live), an enabled LIVE binding of d1, one order and one LIVE claim
--    (staff 1, cashier, on d1) per label.
-- =============================================================================
insert into _zc_r select 'pilot_live', pg_temp.zc_pilot('live');
insert into _zc_r select 'bind_live', pg_temp.zc_bind(1, 'live');
select is(jsonb_build_array(pg_temp.nc_r('pilot_live') ->> 'ok', pg_temp.nc_r('pilot_live') ->> 'mode',
                            pg_temp.nc_r('bind_live') ->> 'binding_mode', pg_temp.nc_r('bind_live') ->> 'new_lifecycle'),
  '["true", "live", "live", "enabled"]'::jsonb,
  'NC-01 setup: LIVE operator revision ON and an enabled LIVE binding of d1');

create temp table _nc_labels (l text primary key);
insert into _nc_labels values
  ('nc-oc'), ('nc-oc2'), ('nc-look'), ('nc-rel'), ('nc-pre'), ('nc-ip'),
  ('nc-appr'), ('nc-vouch'), ('nc-dep'), ('nc-rc0'),
  ('nc-c-approved'), ('nc-c-pending'), ('nc-c-duplicate'), ('nc-c-phone_authorization'),
  ('nc-a-amount_mismatch'), ('nc-a-currency_mismatch'), ('nc-a-preauthorization'), ('nc-a-partial_refund'),
  ('nc-a-refunded'), ('nc-a-voided'),
  ('nc-g1'), ('nc-g5');
grant select on _nc_labels to service_role;
select count(pg_temp.zc_order(l, 1234)) from _nc_labels;
set local role service_role;
insert into _zc_r select 'claim_' || l, pg_temp.zc_claim(1, pg_temp.zc_lop(l), 'live', 1234,
                                                         pg_temp.zc_id('order-' || l), 1)
  from _nc_labels;
reset role;
select is((select count(*) from _zc_r z join _nc_labels n on z.label = 'claim_' || n.l
            where z.r ->> 'claim_created' = 'true' and z.r ->> 'state' = 'sent'),
  (select count(*) from _nc_labels),
  'NC-02 setup: one LIVE claim (sent) per label (22)');

-- The provider facts of each attempt (adapter calls as service_role).
set local role service_role;
-- Commit replies that could not be read: the out_of_contract anomaly (sent -> unknown, charge_may_exist).
insert into _zc_r select 'fin_' || l, pg_temp.zc_finish(pg_temp.nc_r('claim_' || l), 'commit', 'anomaly',
                                                        '{"anomaly_code": "out_of_contract"}'::jsonb)
  from unnest(array['nc-oc', 'nc-c-approved', 'nc-c-pending', 'nc-c-duplicate',
                    'nc-c-phone_authorization', 'nc-g1', 'nc-g5']) l;
-- The same anomaly beside a readable not-found return code (-80), and beside the success code 0.
insert into _zc_r select 'fin_nc-oc2', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-oc2'), 'commit', 'anomaly',
  '{"anomaly_code": "out_of_contract", "provider_return_code": -80}'::jsonb);
insert into _zc_r select 'fin_nc-rc0', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-rc0'), 'commit', 'anomaly',
  '{"anomaly_code": "out_of_contract", "provider_return_code": 0}'::jsonb);
-- The same anomaly with a stored authorization number, voucher number or deposit id.
insert into _zc_r select 'fin_nc-appr', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-appr'), 'commit', 'anomaly',
  '{"anomaly_code": "out_of_contract", "approval_number": "A1B2C3"}'::jsonb);
insert into _zc_r select 'fin_nc-vouch', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-vouch'), 'commit', 'anomaly',
  '{"anomaly_code": "out_of_contract", "voucher_number": "V1234"}'::jsonb);
insert into _zc_r select 'fin_nc-dep', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-dep'), 'commit', 'anomaly',
  '{"anomaly_code": "out_of_contract", "deposit_id": "D-1234"}'::jsonb);
-- Every other anomaly code.
insert into _zc_r select 'fin_' || l, pg_temp.zc_finish(pg_temp.nc_r('claim_' || l), 'commit', 'anomaly',
                                                        jsonb_build_object('anomaly_code', substr(l, 6)))
  from unnest(array['nc-a-amount_mismatch', 'nc-a-currency_mismatch', 'nc-a-preauthorization',
                    'nc-a-partial_refund', 'nc-a-refunded', 'nc-a-voided']) l;
-- A lookup-born anomaly (sent -> unknown through the lookup itself).
insert into _zc_r select 'fin_nc-look', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-look'), 'lookup', 'anomaly',
  '{"anomaly_code": "out_of_contract"}'::jsonb, 'operator');
-- A confirmed release, then an anomaly read by a lookup (released stays released, charge_may_exist).
insert into _zc_r select 'rel_nc-rel', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-rel'), 'release', 'released');
insert into _zc_r select 'fin_nc-rel', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-rel'), 'lookup', 'anomaly',
  '{"anomaly_code": "out_of_contract"}'::jsonb, 'operator');
-- A lookup while still sent, then the commit anomaly: the only lookup predates the row leaving sent.
insert into _zc_r select 'pre_nc-pre', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-pre'), 'lookup', 'not_found',
  '{}'::jsonb, 'operator');
insert into _zc_r select 'fin_nc-pre', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-pre'), 'commit', 'anomaly',
  '{"anomaly_code": "out_of_contract"}'::jsonb);
-- The in-progress control: a commit that ended unknown (no anomaly), then one lookup.
insert into _zc_r select 'fin_nc-ip', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-ip'), 'commit', 'unknown');
insert into _zc_r select 'look_nc-ip', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-ip'), 'lookup', 'not_found',
  '{}'::jsonb, 'operator');
reset role;
select is(
  (select jsonb_object_agg(n.l, jsonb_build_array(a.state, a.charge_may_exist, a.provider_anomaly_code,
                                                  a.last_lookup_at is not null))
     from _nc_labels n join app.card_provider_attempts a on a.id = pg_temp.nc_aid(n.l)),
  '{"nc-oc": ["unknown", true, "out_of_contract", false], "nc-oc2": ["unknown", true, "out_of_contract", false],
    "nc-look": ["unknown", true, "out_of_contract", true], "nc-rel": ["released", true, "out_of_contract", true],
    "nc-pre": ["unknown", true, "out_of_contract", true], "nc-ip": ["unknown", false, null, true],
    "nc-appr": ["unknown", true, "out_of_contract", false], "nc-vouch": ["unknown", true, "out_of_contract", false],
    "nc-dep": ["unknown", true, "out_of_contract", false],
    "nc-rc0": ["unknown", true, "out_of_contract", false],
    "nc-c-approved": ["unknown", true, "out_of_contract", false],
    "nc-c-pending": ["unknown", true, "out_of_contract", false],
    "nc-c-duplicate": ["unknown", true, "out_of_contract", false],
    "nc-c-phone_authorization": ["unknown", true, "out_of_contract", false],
    "nc-a-amount_mismatch": ["unknown", true, "amount_mismatch", false],
    "nc-a-currency_mismatch": ["unknown", true, "currency_mismatch", false],
    "nc-a-preauthorization": ["unknown", true, "preauthorization", false],
    "nc-a-partial_refund": ["unknown", true, "partial_refund", false],
    "nc-a-refunded": ["unknown", true, "refunded", false], "nc-a-voided": ["unknown", true, "voided", false],
    "nc-g1": ["unknown", true, "out_of_contract", false], "nc-g5": ["unknown", true, "out_of_contract", false]}'::jsonb,
  'NC-03 setup: the provider facts - (state, charge_may_exist, anomaly code, looked up) of every attempt');
select is(
  (select jsonb_build_array(a.approval_number, b.voucher_number, c.deposit_id, d.provider_return_code,
                            e.provider_return_code)
     from app.card_provider_attempts a, app.card_provider_attempts b, app.card_provider_attempts c,
          app.card_provider_attempts d, app.card_provider_attempts e
    where a.id = pg_temp.nc_aid('nc-appr') and b.id = pg_temp.nc_aid('nc-vouch') and c.id = pg_temp.nc_aid('nc-dep')
      and d.id = pg_temp.nc_aid('nc-rc0') and e.id = pg_temp.nc_aid('nc-oc2')),
  '["A1B2C3", "V1234", "D-1234", 0, -80]'::jsonb,
  'NC-04 setup: the stored authorization number, voucher number and deposit id; the stored return codes 0 (nc-rc0) and -80 (nc-oc2)');

-- =============================================================================
-- 1. The main path (nc-oc): inside the start window, without a lookup, role-first, without evidence; then freed.
-- =============================================================================
set local role service_role;
insert into _zc_r select 'oc_early', pg_temp.nc_fo('nc-oc');
reset role;
select is(pg_temp.nc_r('oc_early'), pg_temp.nc_refused('charge_may_exist', 'nc-oc', 'unknown'),
  'NC-05 inside the start window the no-charge free is refused charge_may_exist (the terminal may still start a charge): one card_attempt.denied, no private event, no row changed');
select pg_temp.zc_age_attempt(pg_temp.nc_aid(l)) from _nc_labels where l not in ('nc-g5', 'nc-ip');
set local role service_role;
insert into _zc_r select 'oc_nolookup', pg_temp.nc_fo('nc-oc');
reset role;
select is(pg_temp.nc_r('oc_nolookup'), pg_temp.nc_refused('confirmation_required', 'nc-oc', 'unknown'),
  'NC-06 after the start deadline but with no provider lookup the free is refused confirmation_required');
set local role service_role;
insert into _zc_r select 'look_' || l, pg_temp.zc_finish(pg_temp.nc_r('claim_' || l), 'lookup', 'not_found',
                                                         '{}'::jsonb, 'operator')
  from unnest(array['nc-oc', 'nc-oc2', 'nc-appr', 'nc-vouch', 'nc-dep', 'nc-rc0', 'nc-a-amount_mismatch',
                    'nc-a-currency_mismatch', 'nc-a-preauthorization', 'nc-a-partial_refund', 'nc-a-refunded',
                    'nc-a-voided', 'nc-g1', 'nc-g5']) l;
insert into _zc_r select 'look_' || l, pg_temp.zc_finish(pg_temp.nc_r('claim_' || l), 'lookup', 'not_found',
                                                         jsonb_build_object('provider_return_class', substr(l, 6)),
                                                         'operator')
  from unnest(array['nc-c-approved', 'nc-c-pending', 'nc-c-duplicate', 'nc-c-phone_authorization']) l;
insert into _zc_r select 'oc_cashier', pg_temp.nc_fo('nc-oc', p_n => 1);
insert into _zc_r select 'oc_nosource', pg_temp.nc_fo('nc-oc', p_source => null);
insert into _zc_r select 'oc_noreference', pg_temp.nc_fo('nc-oc', p_reference => null);
reset role;
select is(
  (select jsonb_object_agg(n.l, jsonb_build_array(a.state, a.charge_may_exist, a.provider_return_class))
     from unnest(array['nc-c-approved', 'nc-c-pending', 'nc-c-duplicate', 'nc-c-phone_authorization']) n(l)
     join app.card_provider_attempts a on a.id = pg_temp.nc_aid(n.l)),
  '{"nc-c-approved": ["unknown", true, "approved"], "nc-c-pending": ["unknown", true, "pending"],
    "nc-c-duplicate": ["unknown", true, "duplicate"],
    "nc-c-phone_authorization": ["unknown", true, "phone_authorization"]}'::jsonb,
  'NC-07 setup: a not_found lookup carrying each approving or open class stores it and changes nothing else');
select is(pg_temp.nc_r('oc_cashier'),
  jsonb_build_object('result', '{"ok": false, "error": "permission_denied"}'::jsonb,
                     'delta', '{"audit": [], "events": 0, "attempts_changed": 0}'::jsonb),
  'NC-08 a cashier is refused permission_denied role-first: no attempt detail, no audit, no row changed');
select is(jsonb_build_array(pg_temp.nc_r('oc_nosource'), pg_temp.nc_r('oc_noreference')),
  jsonb_build_array(pg_temp.nc_refused('confirmation_required', 'nc-oc', 'unknown'),
                    pg_temp.nc_refused('confirmation_required', 'nc-oc', 'unknown')),
  'NC-09 without a confirmation source, or without a reference, the free is refused confirmation_required');

set local role service_role;
insert into _zc_r select 'oc_free', pg_temp.nc_fo('nc-oc');
reset role;
select is(pg_temp.nc_r('oc_free'), pg_temp.nc_freed('nc-oc', 'unknown', pg_temp.nc_oc_detail('unknown')),
  'NC-10 the no-charge free: the envelope says freed (state unknown, no anomaly_code), exactly one card_attempt.order_freed {attempt_state, confirmation_source, anomaly_code} by the manager on d1, no private event, one row changed');
select is(
  (select jsonb_build_object('state', a.state, 'charge_may_exist', a.charge_may_exist,
                             'anomaly', a.provider_anomaly_code, 'freed', a.order_freed_at is not null,
                             'reason', a.order_freed_reason, 'source', a.confirmation_source,
                             'reference', a.confirmation_reference, 'note', a.order_freed_note,
                             'resolution', a.resolution, 'refusal', a.refusal_code)
     from app.card_provider_attempts a where a.id = pg_temp.nc_aid('nc-oc')),
  '{"state": "unknown", "charge_may_exist": false, "anomaly": "out_of_contract", "freed": true,
    "reason": "manager_confirmed", "source": "provider_back_office", "reference": "NC-BO/REF-1",
    "note": "ZC001F NC provider back office shows no charge", "resolution": null, "refusal": null}'::jsonb,
  'NC-11 the freed row: state unchanged (never a decline), charge_may_exist cleared, the anomaly code kept as history, the free stamp manager_confirmed with the evidence, no resolution');
select is(
  (select jsonb_build_object('classification', d ->> 'classification', 'claim_active', d -> 'claim_active',
                             'blocks_close', d -> 'blocks_close', 'unresolved', d -> 'unresolved',
                             'order_claim_active', app.card_order_claim_active(pg_temp.zc_org(),
                                                                               pg_temp.zc_id('order-nc-oc')))
     from (select app.card_attempt_derive(pg_temp.nc_row('nc-oc')) as d) s),
  '{"classification": "freed", "claim_active": false, "blocks_close": false, "unresolved": false,
    "order_claim_active": false}'::jsonb,
  'NC-12 the freed attempt no longer holds its order and no longer blocks its shift close (claim_active, blocks_close and unresolved false)');
select is(
  (select app.audit_safe_detail(x.action, x.new_values) from public.audit_events x
    where x.organization_id = pg_temp.zc_org() and x.action = 'card_attempt.order_freed'
      and x.new_values ->> 'anomaly_code' = 'out_of_contract'
    order by x.created_at limit 1),
  '{"attempt_state": "unknown", "confirmation_source": "provider_back_office"}'::jsonb,
  'NC-13 the owner projection of that audit row is unchanged: attempt_state and confirmation_source only');
set local role service_role;
insert into _zc_r select 'oc_again', pg_temp.nc_fo('nc-oc', 'NC-BO/REF-9');
reset role;
select is(pg_temp.nc_r('oc_again'),
  jsonb_build_object('result', pg_temp.nc_r('oc_free') -> 'result',
                     'delta', '{"audit": [], "events": 0, "attempts_changed": 0}'::jsonb),
  'NC-14 a second free answers the current envelope with no write and no audit');

-- =============================================================================
-- 2. One provider confirmation binds one attempt; the lookup must follow the row leaving sent.
-- =============================================================================
set local role service_role;
insert into _zc_r select 'oc2_reused', pg_temp.nc_fo('nc-oc2', 'nc-bo/ref-1');
insert into _zc_r select 'oc2_free', pg_temp.nc_fo('nc-oc2', 'NC-BO/REF-2');
insert into _zc_r select 'pre_stale', pg_temp.nc_fo('nc-pre', 'NC-BO/REF-3');
insert into _zc_r select 'pre_look', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-pre'), 'lookup', 'not_found',
                                                       '{}'::jsonb, 'operator');
insert into _zc_r select 'pre_free', pg_temp.nc_fo('nc-pre', 'NC-BO/REF-3');
reset role;
select is(pg_temp.nc_r('oc2_reused'), pg_temp.nc_refused('confirmation_required', 'nc-oc2', 'unknown'),
  'NC-15 a reference another attempt carries (nc-bo/ref-1 against NC-BO/REF-1: case-insensitive) is refused confirmation_required');
select is(pg_temp.nc_r('oc2_free'),
  jsonb_set(pg_temp.nc_freed('nc-oc2', 'unknown', pg_temp.nc_oc_detail('unknown')), '{result,provider_return_code}',
            '-80'::jsonb),
  'NC-16 the same attempt (a stored not-found return code, -80, in its envelope) with its own reference is freed');
select is(pg_temp.nc_r('pre_stale'), pg_temp.nc_refused('confirmation_required', 'nc-pre', 'unknown'),
  'NC-17 when the only lookup predates the row leaving sent the free is refused confirmation_required');
select is(pg_temp.nc_r('pre_free'), pg_temp.nc_freed('nc-pre', 'unknown', pg_temp.nc_oc_detail('unknown')),
  'NC-18 after a lookup that follows the anomaly the same free passes');

-- =============================================================================
-- 3. A lookup-born anomaly and a released attempt.
-- =============================================================================
set local role service_role;
insert into _zc_r select 'look_free', pg_temp.nc_fo('nc-look', 'NC-BO/REF-4');
insert into _zc_r select 'rel_free', pg_temp.nc_fo('nc-rel', 'NC-BO/REF-5', 'provider_report');
reset role;
select is(pg_temp.nc_r('look_free'), pg_temp.nc_freed('nc-look', 'unknown', pg_temp.nc_oc_detail('unknown')),
  'NC-19 an anomaly read by the lookup itself (the lookup that left sent) is freed without another lookup');
select is(pg_temp.nc_r('rel_free'),
  pg_temp.nc_freed('nc-rel', 'released', jsonb_build_object('attempt_state', 'released',
                                                            'confirmation_source', 'provider_report',
                                                            'anomaly_code', 'out_of_contract')),
  'NC-20 a released attempt with an out_of_contract anomaly is freed and stays released');

-- =============================================================================
-- 4. Contradicting provider facts and every other anomaly code stay charge_may_exist.
-- =============================================================================
set local role service_role;
insert into _zc_r select 'x_' || l, pg_temp.nc_fo(l, 'NC-BO/X-' || l)
  from unnest(array['nc-appr', 'nc-vouch', 'nc-dep', 'nc-rc0', 'nc-c-approved', 'nc-c-pending', 'nc-c-duplicate',
                    'nc-c-phone_authorization', 'nc-a-amount_mismatch', 'nc-a-currency_mismatch',
                    'nc-a-preauthorization', 'nc-a-partial_refund', 'nc-a-refunded', 'nc-a-voided']) l;
reset role;
select is(
  (select coalesce(string_agg(n.l, ', ' order by n.l), '')
     from unnest(array['nc-appr', 'nc-vouch', 'nc-dep', 'nc-rc0', 'nc-c-approved', 'nc-c-pending', 'nc-c-duplicate',
                       'nc-c-phone_authorization', 'nc-a-amount_mismatch', 'nc-a-currency_mismatch',
                       'nc-a-preauthorization', 'nc-a-partial_refund', 'nc-a-refunded', 'nc-a-voided']) n(l)
    where pg_temp.nc_r('x_' || n.l) is distinct from pg_temp.nc_refused('charge_may_exist', n.l, 'unknown')),
  '',
  'NC-21 refused charge_may_exist (one card_attempt.denied each, no row changed), the start window over and each looked up: a stored authorization number, voucher number or deposit id; the stored success return code 0; an approved, pending, duplicate or phone_authorization class; and each of the six other anomaly codes');

-- =============================================================================
-- 5. After the free: a later exact approval, a later anomaly (the documented residual), the unchanged
--    in-progress free.
-- =============================================================================
set local role service_role;
insert into _zc_r select 'oc_late_approval', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-oc'), 'lookup', 'approved',
  pg_temp.zc_approved_fields() || '{"provider_amount": "12.34", "provider_currency": "ILS"}'::jsonb, 'operator');
insert into _zc_r select 'look_late_anomaly', pg_temp.zc_finish(pg_temp.nc_r('claim_nc-look'), 'lookup', 'anomaly',
  '{"anomaly_code": "out_of_contract"}'::jsonb, 'operator');
insert into _zc_r select 'look_free_again', pg_temp.nc_fo('nc-look', 'NC-BO/REF-6');
insert into _zc_r select 'ip_free', pg_temp.nc_fo('nc-ip', 'NC-BO/REF-1');
reset role;
select is(
  (select jsonb_build_object('state', a.state, 'classification', d ->> 'classification', 'reason', d ->> 'reason',
                             'recorded', d -> 'recorded', 'blocks_close', d -> 'blocks_close')
     from app.card_provider_attempts a cross join lateral (select app.card_attempt_derive(a) as d) s
    where a.id = pg_temp.nc_aid('nc-oc')),
  '{"state": "approved", "classification": "orphan_approved", "reason": "order_freed", "recorded": false,
    "blocks_close": true}'::jsonb,
  'NC-22 a later exact approval of a no-charge-freed attempt is orphan_approved (order_freed), never recorded, and blocks its shift close until the operator resolves it');
select is(
  (select jsonb_build_object('charge_may_exist', a.charge_may_exist, 'classification', d ->> 'classification',
                             'blocks_close', d -> 'blocks_close',
                             'free_again', pg_temp.nc_r('look_free_again') -> 'delta')
     from app.card_provider_attempts a cross join lateral (select app.card_attempt_derive(a) as d) s
    where a.id = pg_temp.nc_aid('nc-look')),
  '{"charge_may_exist": true, "classification": "provider_anomaly", "blocks_close": true,
    "free_again": {"audit": [], "events": 0, "attempts_changed": 0}}'::jsonb,
  'NC-23 (the documented residual) a later anomaly on a freed attempt sets charge_may_exist again and blocks the close; another free writes nothing (the operator resolution or a later exact result settles it)');
select is(pg_temp.nc_r('ip_free'),
  pg_temp.nc_freed('nc-ip', 'unknown', '{"attempt_state": "unknown", "confirmation_source": "provider_back_office"}'::jsonb),
  'NC-24 the in-progress free (no anomaly) is unchanged: inside its start window, with a reference another attempt carries, it is freed, and its audit row carries no anomaly_code');

-- =============================================================================
-- 6. The ledger guard under direct owner UPDATEs.
-- =============================================================================
insert into _zc_r select 'g1_before', to_jsonb(pg_temp.nc_row('nc-g1'));
insert into _zc_r select 'g_bare', to_jsonb(pg_temp.nc_rows(format(
  'update app.card_provider_attempts set charge_may_exist = false where id = %L', pg_temp.nc_aid('nc-g1'))));
select is(jsonb_build_object('rows_changed', pg_temp.nc_r('g_bare'),
                             'row_identical', to_jsonb(pg_temp.nc_row('nc-g1')) = pg_temp.nc_r('g1_before')),
  '{"rows_changed": 0, "row_identical": true}'::jsonb,
  'NC-25 on a row that meets the no-charge predicate a bare clearing of charge_may_exist (no free stamp) is still a silent no-op');
select is(
  jsonb_build_object(
    'charge_kept', pg_temp.nc_state(pg_temp.nc_stamp_sql('nc-g1', true)),
    'code_changed', pg_temp.nc_state(pg_temp.nc_stamp_sql('nc-g1', false, 'voided')),
    'other_code', pg_temp.nc_state(pg_temp.nc_stamp_sql('nc-a-refunded', false)),
    'authorization', pg_temp.nc_state(pg_temp.nc_stamp_sql('nc-appr', false)),
    'success_code', pg_temp.nc_state(pg_temp.nc_stamp_sql('nc-rc0', false)),
    'open_class', pg_temp.nc_state(pg_temp.nc_stamp_sql('nc-c-pending', false)),
    'start_window', pg_temp.nc_state(pg_temp.nc_stamp_sql('nc-g5', false))),
  jsonb_build_object(
    'charge_kept', '42501 card_provider_attempts: the manager free predicate does not hold',
    'code_changed', '42501 card_provider_attempts: the manager free predicate does not hold',
    'other_code', '42501 card_provider_attempts: the manager free predicate does not hold',
    'authorization', '42501 card_provider_attempts: the manager free predicate does not hold',
    'success_code', '42501 card_provider_attempts: the manager free predicate does not hold',
    'open_class', '42501 card_provider_attempts: the manager free predicate does not hold',
    'start_window', '42501 card_provider_attempts: the manager free predicate does not hold'),
  'NC-26 the manager free stamp raises 42501 when the predicate is broken: charge_may_exist kept, the anomaly code changed, another anomaly code, a stored authorization number, the stored success return code 0, an open provider class, the start window not over');
select is(
  jsonb_build_object('g1', to_jsonb(pg_temp.nc_row('nc-g1')) = pg_temp.nc_r('g1_before'),
                     'g5_freed', (pg_temp.nc_row('nc-g5')).order_freed_at is not null),
  '{"g1": true, "g5_freed": false}'::jsonb,
  'NC-27 ... and those refused writes changed nothing');
insert into _zc_r select 'g_ok', to_jsonb(pg_temp.nc_rows(pg_temp.nc_stamp_sql('nc-g1', false)));
select is(
  (select jsonb_build_object('rows_changed', pg_temp.nc_r('g_ok'), 'charge_may_exist', a.charge_may_exist,
                             'anomaly', a.provider_anomaly_code, 'reason', a.order_freed_reason,
                             'classification', app.card_attempt_derive(a) ->> 'classification')
     from app.card_provider_attempts a where a.id = pg_temp.nc_aid('nc-g1')),
  '{"rows_changed": 1, "charge_may_exist": false, "anomaly": "out_of_contract", "reason": "manager_confirmed",
    "classification": "freed"}'::jsonb,
  'NC-28 the guard admits exactly the full predicate: the same stamp with charge_may_exist cleared and the anomaly code unchanged writes one row');

select * from finish();
rollback;
