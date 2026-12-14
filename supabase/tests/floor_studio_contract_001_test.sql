-- BIZBOT-FLOOR-STUDIO-CONTRACT-001. Two organizations, two branches in A.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path to extensions, public, pg_catalog;
select plan(31);

insert into organizations (id, name, slug, default_currency) values
  ('64000000-0000-0000-0000-0000000000a0', 'Org A', 'studio-a', 'USD'),
  ('64000000-0000-0000-0000-0000000000b0', 'Org B', 'studio-b', 'EUR');
insert into restaurants (id, organization_id, name) values
  ('64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-0000000000a0', 'Rest A1'),
  ('64000000-0000-0000-0000-0000000000b1', '64000000-0000-0000-0000-0000000000b0', 'Rest B1');
insert into branches (id, organization_id, restaurant_id, name) values
  ('64000000-0000-0000-0000-00000000a1b1', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', 'Branch A1a'),
  ('64000000-0000-0000-0000-00000000b1b1', '64000000-0000-0000-0000-0000000000b0', '64000000-0000-0000-0000-0000000000b1', 'Branch B1a');
insert into app_users (id, email) values
  ('64000000-0000-0000-0000-00000000ee01', 'studio-owner-a@example.test'),
  ('64000000-0000-0000-0000-00000000ee02', 'studio-cashier@example.test'),
  ('64000000-0000-0000-0000-00000000ee0b', 'studio-owner-b@example.test');
insert into memberships (id, app_user_id, organization_id, restaurant_id, branch_id, role) values
  ('64000000-0000-0000-0000-00000000ab01', '64000000-0000-0000-0000-00000000ee01', '64000000-0000-0000-0000-0000000000a0', null, null, 'org_owner'),
  ('64000000-0000-0000-0000-00000000ab02', '64000000-0000-0000-0000-00000000ee02', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', 'cashier'),
  ('64000000-0000-0000-0000-00000000ab0b', '64000000-0000-0000-0000-00000000ee0b', '64000000-0000-0000-0000-0000000000b0', null, null, 'org_owner');
insert into devices (id, organization_id, restaurant_id, branch_id, device_type, label) values
  ('64000000-0000-0000-0000-00000000da11', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', 'pos',   'Front POS'),
  ('64000000-0000-0000-0000-00000000da21', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', 'kiosk', 'Kiosk One');
insert into device_pairings (id, organization_id, restaurant_id, branch_id, device_id, status) values
  ('64000000-0000-0000-0000-00000000fa11', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', '64000000-0000-0000-0000-00000000da11', 'active'),
  ('64000000-0000-0000-0000-00000000fa21', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', '64000000-0000-0000-0000-00000000da21', 'active');
insert into device_sessions (id, organization_id, restaurant_id, branch_id, device_id, device_pairing_id) values
  ('64000000-0000-0000-0000-0000000005a1', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', '64000000-0000-0000-0000-00000000da11', '64000000-0000-0000-0000-00000000fa11');
insert into device_sessions (id, organization_id, restaurant_id, branch_id, device_id, device_pairing_id, session_token_ref, is_active, revoked_at, expires_at) values
  ('64000000-0000-0000-0000-0000000005a2', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', '64000000-0000-0000-0000-00000000da21', '64000000-0000-0000-0000-00000000fa21', app.hash_provisioning_secret('floor-test-session'), true, null, now() + interval '1 day');
insert into employee_profiles (id, organization_id, restaurant_id, branch_id, app_user_id, membership_id) values
  ('64000000-0000-0000-0000-0000000ef002', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', '64000000-0000-0000-0000-00000000ee02', '64000000-0000-0000-0000-00000000ab02');
insert into pin_sessions (id, organization_id, restaurant_id, branch_id, device_session_id, employee_profile_id, resolved_membership_id, expires_at) values
  ('64000000-0000-0000-0000-00000000c501', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', '64000000-0000-0000-0000-0000000005a1', '64000000-0000-0000-0000-0000000ef002', '64000000-0000-0000-0000-00000000ab02', now() + interval '1 hour');
insert into table_sections (id, organization_id, restaurant_id, branch_id, name, display_order) values
  ('64000000-0000-0000-0000-00000000ec01', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', 'Main Hall', 0),
  ('64000000-0000-0000-0000-00000000ec0b', '64000000-0000-0000-0000-0000000000b0', '64000000-0000-0000-0000-0000000000b1', '64000000-0000-0000-0000-00000000b1b1', 'B Hall',    0);
insert into tables (id, organization_id, restaurant_id, branch_id, label, seats, area, section_id, layout_x, layout_y) values
  ('64000000-0000-0000-0000-000000000001', '64000000-0000-0000-0000-0000000000a0', '64000000-0000-0000-0000-0000000000a1', '64000000-0000-0000-0000-00000000a1b1', 'Alpha', 4, 'Main',
   '64000000-0000-0000-0000-00000000ec01', 2500, 7500);

insert into branches (id,organization_id,restaurant_id,name)
  values ('64000000-0000-0000-0000-00000000a1b2','64000000-0000-0000-0000-0000000000a0','64000000-0000-0000-0000-0000000000a1','Branch A1b');
insert into table_sections (id,organization_id,restaurant_id,branch_id,name)
  values ('64000000-0000-0000-0000-00000000ec02','64000000-0000-0000-0000-0000000000a0','64000000-0000-0000-0000-0000000000a1','64000000-0000-0000-0000-00000000a1b2','Side Hall');
insert into tables (id,organization_id,restaurant_id,branch_id,label,seats,section_id)
  values ('64000000-0000-0000-0000-000000000002','64000000-0000-0000-0000-0000000000a0','64000000-0000-0000-0000-0000000000a1','64000000-0000-0000-0000-00000000a1b1','Beta',2,'64000000-0000-0000-0000-00000000ec01'),
         ('64000000-0000-0000-0000-000000000003','64000000-0000-0000-0000-0000000000a0','64000000-0000-0000-0000-0000000000a1','64000000-0000-0000-0000-00000000a1b2','Gamma',2,'64000000-0000-0000-0000-00000000ec02'),
         ('64000000-0000-0000-0000-000000000004','64000000-0000-0000-0000-0000000000b0','64000000-0000-0000-0000-0000000000b1','64000000-0000-0000-0000-00000000b1b1','Delta',2,'64000000-0000-0000-0000-00000000ec0b');

select ok(not has_function_privilege('anon','public.set_table_section_plan(uuid,uuid,uuid,int,jsonb)','execute')
      and not has_function_privilege('anon','app.set_table_section_plan(uuid,uuid,uuid,int,jsonb)','execute'),
  'anonymous callers cannot save plans');
select ok(not has_function_privilege('authenticated','app.device_floor_plans(uuid,uuid,uuid,jsonb)','execute')
      and not has_table_privilege('authenticated','app.table_section_plans','select,insert,update,delete')
      and not has_table_privilege('anon','app.table_section_plans','select,insert,update,delete')
      and (select relrowsecurity from pg_class where oid='app.table_section_plans'::regclass),
  'plan storage and projection helpers are private');

set local role authenticated;
set local app.current_app_user_id = '64000000-0000-0000-0000-00000000ee01';
create temp table model as select '{
  "v":1,"w":1400,"h":900,"shape":2,"turn":1,"span":300,"depth":200,"offset":100,
  "floor":11,"depth3d":true,"walls":[{"x":200,"y":480,"l":300,"t":18,"v":0}],
  "objects":[{"k":14,"x":880,"y":450,"rot":1,"z":90,"power":80,"tone":2,"angle":-37,"reach":480,"label":"مدخل"}],
  "tables":{
    "64000000-0000-0000-0000-000000000001":{"x":350,"y":250,"rot":2,"a":8,"m":11,"chair":3,"tint":0,"leather":16777215},
    "64000000-0000-0000-0000-000000000002":{"x":0,"y":0,"rot":0,"a":0,"m":0,"chair":0,"tint":0,"leather":0}
  }
}'::jsonb as p;
create function pg_temp.save_plan(p jsonb, revision int default 0, request_id uuid default gen_random_uuid())
  returns jsonb language sql as $$
    select public.set_table_section_plan('64000000-0000-0000-0000-0000000000a0',$3,'64000000-0000-0000-0000-00000000ec01',$2,$1);
  $$;
create function pg_temp.dashboard_section()
  returns jsonb language sql as $$
    select public.list_tables('64000000-0000-0000-0000-0000000000a0','64000000-0000-0000-0000-0000000000a1','64000000-0000-0000-0000-00000000a1b1')->'sections'->0;
  $$;
create function pg_temp.pos()
  returns jsonb language sql as $$
    select public.pos_tables('64000000-0000-0000-0000-00000000c501','64000000-0000-0000-0000-00000000da11');
  $$;
create function pg_temp.kiosk()
  returns jsonb language sql as $$
    select public.kiosk_tables('64000000-0000-0000-0000-00000000da21','floor-test-session');
  $$;
select ok(pg_temp.dashboard_section() @> '{"floor_plan":null,"floor_plan_revision":0}',
  'legacy sections have no plan at revision zero');
select is(pg_temp.pos()->'floor_plans','{}'::jsonb,'no implicit device plan');

-- Reject malformed, uncontrolled and out-of-scope payloads before mutation.
select is((select count(*)::int from model cross join lateral (values
  ('{}'::jsonb),
  (p || '{"w":199}'), (p || '{"v":2}'), (p || '{"h":"900"}'),
  (p || '{"h":900.1}'), (p || '{"status":"available"}'), (p - 'floor'),
  (p || '{"depth3d":null}'), (p || '{"walls":false}'), (p || '{"tables":[]}'),
  (p || '{"span":800}'), (p || '{"shape":1}'), (p || '{"offset":29}'),
  (jsonb_set(p,'{walls,0,x}','1390')),
  (jsonb_set(p,'{walls,0,t}','41')),
  (jsonb_set(p,'{objects,0,label}','"too many characters"')),
  (jsonb_set(p,'{objects,0,k}','2')),
  (jsonb_set(p,'{objects,0,k}','31')),
  (jsonb_set(p,'{objects,0,rot}','-1')),
  (jsonb_set(p,'{objects,0,angle}','-51')),
  (jsonb_set(p,'{tables,64000000-0000-0000-0000-000000000001,m}','12')),
  (jsonb_set(p,'{tables,64000000-0000-0000-0000-000000000001,x}','1401')),
  (jsonb_set(p,'{tables,64000000-0000-0000-0000-000000000001,tint}','16777216')),
  (jsonb_set(p,'{tables,64000000-0000-0000-0000-000000000001,seats}','9')),
  (jsonb_set(p,'{tables,unknown}',p#>'{tables,64000000-0000-0000-0000-000000000001}')),
  (jsonb_set(p,'{tables,64000000-0000-0000-0000-000000000003}',p#>'{tables,64000000-0000-0000-0000-000000000001}')),
  (jsonb_set(p,'{tables,64000000-0000-0000-0000-000000000004}',p#>'{tables,64000000-0000-0000-0000-000000000001}')),
  (jsonb_set(p,'{objects}',(select jsonb_agg(p#>'{objects,0}' order by n) from generate_series(1,81) n))),
  (jsonb_set(p,'{walls}',(select jsonb_agg(p#>'{walls,0}' order by n) from generate_series(1,21) n)))
) as invalid(doc) where pg_temp.save_plan(doc)->>'error' is distinct from 'invalid_plan'),0,
  'shape, type, count, length, extra data, unknown tables, cross-branch and cross-tenant IDs refused');

select ok((select pg_temp.save_plan(p,0,'64000000-0000-0000-0000-00000000c001') @> '{"ok":true,"revision":1}' from model),
  'owner stores a measured plan');
select ok((select pg_temp.save_plan(p,0,'64000000-0000-0000-0000-00000000c001') @> '{"idempotent_replay":true,"revision":1}' from model),
  'retry returns original result');
select throws_ok($$ select pg_temp.save_plan(null,0,'64000000-0000-0000-0000-00000000c001') $$,'42501',null,
  'same request ID with changed inputs refused');
select ok((select pg_temp.save_plan(p,1) @> '{"ok":true,"revision":1}' from model),
  'identical save retains revision');
select ok(pg_temp.save_plan(null) @> '{"ok":false,"error":"conflict","revision":1}',
  'stale clear fails without overwriting a concurrent edit');
select is(pg_temp.dashboard_section()->'floor_plan',(select p from model),
  'dashboard round-trips wall, furniture, styles and parked position');
select is(pg_temp.dashboard_section()->>'floor_plan_revision','1','revision returned on read');

select ok((select public.set_table_section_plan('64000000-0000-0000-0000-0000000000a0',gen_random_uuid(),'64000000-0000-0000-0000-00000000ec02',0,
  jsonb_set(p,'{tables}','{}')) @> '{"ok":true}' from model),'same owner can save another branch');
select is(pg_temp.pos()->'floor_plans',(select jsonb_build_object('64000000-0000-0000-0000-00000000ec01',p) from model),
  'valid POS sees exactly its section');
select is(pg_temp.kiosk()->'floor_plans',(select jsonb_build_object('64000000-0000-0000-0000-00000000ec01',p) from model),
  'valid kiosk sees exactly its section');
select ok(not (public.kiosk_tables('64000000-0000-0000-0000-00000000da21','wrong-test-session') ? 'floor_plans'),
  'invalid kiosk session cannot read any plan');
select throws_ok($$ select public.pos_tables('64000000-0000-0000-0000-00000000c501','64000000-0000-0000-0000-00000000da21') $$,'42501',null,
  'mismatched POS device cannot read any plan');

set local app.current_app_user_id = '64000000-0000-0000-0000-00000000ee02';
select is(pg_temp.save_plan(null,1)->>'error','permission_denied','cashier cannot change a plan');
set local app.current_app_user_id = '64000000-0000-0000-0000-00000000ee0b';
select throws_ok($$ select pg_temp.save_plan(null,1) $$,'42501',null,'foreign owner cannot save');
reset role;
select is((select count(*)::int from audit_events
  where organization_id='64000000-0000-0000-0000-0000000000a0' and branch_id='64000000-0000-0000-0000-00000000a1b1' and action='table_section.plan_set'),1,
  'exactly one audit for the change in the target branch');
select is((select count(*)::int from audit_events
  where organization_id='64000000-0000-0000-0000-0000000000a0' and branch_id='64000000-0000-0000-0000-00000000a1b1' and action='table_section.plan_denied'),1,
  'cashier denial audited');
select ok((select (layout_x,layout_y,seats,label)=(2500,7500,4,'Alpha') from tables where id='64000000-0000-0000-0000-000000000001'),
  'legacy coordinates, live capacity and label untouched');

update memberships set role='manager',restaurant_id='64000000-0000-0000-0000-0000000000a1',branch_id='64000000-0000-0000-0000-00000000a1b2' where id='64000000-0000-0000-0000-00000000ab01';
set local role authenticated;
set local app.current_app_user_id = '64000000-0000-0000-0000-00000000ee01';
select throws_ok($$ select pg_temp.save_plan(p,0,'64000000-0000-0000-0000-00000000c001') from model $$,'42501',null,
  'replay after loss of branch access refused');
reset role;
update memberships set branch_id='64000000-0000-0000-0000-00000000a1b1' where id='64000000-0000-0000-0000-00000000ab01';
update tables set is_active=false where id='64000000-0000-0000-0000-000000000002';
set local role authenticated;
select is(pg_temp.pos()#>'{floor_plans,64000000-0000-0000-0000-00000000ec01,tables}',(select (p->'tables') - '64000000-0000-0000-0000-000000000002' from model),
  'inactive table removed from device plan');
select is(pg_temp.kiosk()#>'{floor_plans,64000000-0000-0000-0000-00000000ec01,tables}',(select (p->'tables') - '64000000-0000-0000-0000-000000000002' from model),
  'kiosk never receives hidden IDs');
reset role;
update tables set section_id=null,layout_x=null,layout_y=null where id='64000000-0000-0000-0000-000000000001';
set local role authenticated;
select is(pg_temp.pos()->'floor_plans','{}'::jsonb,'sections without visible tables withheld');
select is(pg_temp.kiosk()->'floor_plans','{}'::jsonb,'empty section also withheld on kiosk');
select is(pg_temp.dashboard_section()#>'{floor_plan,tables}',(select (p->'tables') - '64000000-0000-0000-0000-000000000001' from model),
  'detached table removed from manager read');
select ok(pg_temp.save_plan(null,1) @> '{"ok":true,"revision":2}',
  'branch manager clears only the studio plan');
select ok(pg_temp.dashboard_section() @> '{"floor_plan":null,"floor_plan_revision":2}',
  'revision retained after clear');
select is(pg_temp.save_plan(null,0)->>'error','conflict','stale writer cannot restore pre-clear state');
reset role;
select * from finish();
rollback;
