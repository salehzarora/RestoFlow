-- BIZBOT-ADMIN-OPS-DB-002: restaurant reads must never write to a scratch
-- table. To exercise the hosted planner hook, also run in a local Supabase
-- superuser session with LOAD 'safeupdate' before this file.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path to extensions, public, pg_catalog;
select plan(12);

insert into auth.users (id, email) values
  ('f6020000-0000-0000-0000-000000000001', 'ops002@example.test');
insert into app_users (id, auth_user_id, email, is_active) values
  ('f6020000-0000-0000-0000-000000000001', 'f6020000-0000-0000-0000-000000000001',
   'ops002@example.test', true);
insert into platform_admin_grants (id, app_user_id, status, granted_by) values
  ('f6020000-0000-0000-0000-000000000002', 'f6020000-0000-0000-0000-000000000001',
   'active', 'f6020000-0000-0000-0000-000000000001');
insert into organizations (id, name, slug, default_currency, status) values
  ('f6020000-0000-0000-0000-000000000003', 'Demo Group', 'ops002-demo', 'ILS', 'active');
insert into restaurants (id, organization_id, name, timezone) values
  ('f6020000-0000-0000-0000-000000000004', 'f6020000-0000-0000-0000-000000000003',
   'Louza demo', 'Asia/Jerusalem');
insert into branches (id, organization_id, restaurant_id, name) values
  ('f6020000-0000-0000-0000-000000000005', 'f6020000-0000-0000-0000-000000000003',
   'f6020000-0000-0000-0000-000000000004', 'Main');
insert into restaurants (id, organization_id, name, timezone)
  select gen_random_uuid(), 'f6020000-0000-0000-0000-000000000003', 'Ops002 sample ' || i, 'UTC'
    from generate_series(1, 200) as i;

set local role authenticated;
set local request.jwt.claim.sub = 'f6020000-0000-0000-0000-000000000001';
set local request.jwt.claims = '{"sub":"f6020000-0000-0000-0000-000000000001","aal":"aal2"}';

-- Guard against both hosted safeupdate failures and a SECURITY DEFINER
-- touching caller-owned data, even on test servers without the extension.
create temp table _pa_ops (sentinel text) on commit drop;
insert into pg_temp._pa_ops values ('untouched');

create temp table matching as select public.platform_admin_restaurant_operations(
  'ops002 synthetic lookup', 20, 0, ' louza ', 'active', 'orders_desc', false) as res;
select is((select res->>'total_count' from matching), '1', 'narrow search works above the global cap');
select is((select res#>>'{rows,0,restaurant_name}' from matching), 'Louza demo', 'matching restaurant');
select is((select res#>>'{rows,0,branches_count}' from matching), '1', 'restaurant branch count');
select is((select res#>>'{totals_by_currency,0,currency_code}' from matching), 'ILS', 'owner report currency');
select is(current_setting('app.platform_report_read', true), '', 'report marker cleared after success');

select is(public.platform_admin_restaurant_operations(
  'ops002 sales lookup', 20, 0, 'louza', null, 'sales_desc', true)->'rows',
  '[]'::jsonb, 'a second filter in the same transaction cannot reuse previous results');

create temp table after_page as select public.platform_admin_restaurant_operations(
  'ops002 page beyond last', 20, 2147483647, 'louza') as res;
select is((select res->'rows' from after_page), '[]'::jsonb, 'large valid offset yields an empty page');
select is((select res->'totals_by_currency' from after_page),
          (select res->'totals_by_currency' from matching), 'totals still cover all matches');
select is(public.platform_admin_restaurant_operations(
  'ops002 exact boundary', 1, 0, 'Ops002 sample')->>'total_count', '200', '200 matches are allowed');
select throws_ok(
  $$ select public.platform_admin_restaurant_operations('ops002 above boundary', 1, 0, 'Demo Group') $$,
  '22023', 'platform admin: more than 200 restaurants match; narrow the search',
  '201 matches reject the request before paging');
select is(current_setting('app.platform_report_read', true), '', 'report marker cleared after rejection');
select is((select sentinel from pg_temp._pa_ops), 'untouched', 'caller data is never mutated');

reset role;
select * from finish();
rollback;
