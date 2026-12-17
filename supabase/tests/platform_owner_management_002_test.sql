-- BIZBOT-PLATFORM-OWNER-001. Management. Synthetic data and rollback only.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path to extensions, public, pg_catalog;
select plan(231);

insert into auth.users (id,email) values ('f6030000-0000-0000-0000-000000000001','owner-settings@example.test');
insert into auth.sessions (id,user_id,created_at,updated_at) values ('f6030000-0000-0000-0000-000000000006','f6030000-0000-0000-0000-000000000001',now(),now()),('f6030000-0000-0000-0000-000000000007','f6030000-0000-0000-0000-000000000001',now(),now());
insert into app_users (id,auth_user_id,email,is_active) values ('f6030000-0000-0000-0000-000000000001','f6030000-0000-0000-0000-000000000001','owner-settings@example.test',true);
insert into platform_admin_grants (id,app_user_id,status,granted_by) values ('f6030000-0000-0000-0000-000000000002','f6030000-0000-0000-0000-000000000001','active','f6030000-0000-0000-0000-000000000001');
update auth.sessions set aal='aal2' where user_id='f6030000-0000-0000-0000-000000000001';
insert into auth.mfa_factors (id,user_id,factor_type,status,created_at,updated_at) values
  (gen_random_uuid(),'f6030000-0000-0000-0000-000000000001','totp','verified',now(),now());
insert into owner_console.binding(grant_id,app_user_id,auth_user_id) values ('f6030000-0000-0000-0000-000000000002','f6030000-0000-0000-0000-000000000001','f6030000-0000-0000-0000-000000000001');
insert into organizations(id,name,slug,default_currency,status) values ('f6030000-0000-0000-0000-000000000003','Group','owner-media-test','ILS','active');
insert into restaurants(id,organization_id,name,timezone) values
  ('f6030000-0000-0000-0000-000000000004','f6030000-0000-0000-0000-000000000003','Demo','Asia/Jerusalem'),
  ('f6030000-0000-0000-0000-000000000008','f6030000-0000-0000-0000-000000000003','Sibling','Asia/Jerusalem');
insert into branches(id,organization_id,restaurant_id,name) values ('f6030000-0000-0000-0000-000000000005','f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','Main');

insert into branches(id,organization_id,restaurant_id,name) values
('f6030000-0000-0000-0000-000000000009','f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000008','Sibling branch');
insert into auth.users(id,email) values ('f6030000-0000-0000-0000-000000000011','ordinary-support@example.test');
insert into auth.sessions(id,user_id,created_at,updated_at) values
  ('f6030000-0000-0000-0000-000000000016','f6030000-0000-0000-0000-000000000011',now(),now());
insert into app_users(id,auth_user_id,email) values
  ('f6030000-0000-0000-0000-000000000011','f6030000-0000-0000-0000-000000000011','ordinary-support@example.test');
insert into platform_admin_grants(app_user_id,status,granted_by) values
  ('f6030000-0000-0000-0000-000000000011','active','f6030000-0000-0000-0000-000000000001');
create function pg_temp.key(n int) returns uuid language sql immutable as $$
  select ('f6030000-0000-0000-0000-'||lpad(n::text,12,'0'))::uuid
$$;
select ok(not has_schema_privilege('authenticated','owner_console','usage'),'private implementation inaccessible');
select ok(not exists (select 1 from pg_proc where pronamespace='owner_console'::regnamespace
  and has_function_privilege('authenticated',oid,'execute')),'no direct execution of private routines');
select ok(not exists (select 1 from pg_proc where pronamespace='public'::regnamespace and proname like 'platform_owner_%'
  and (has_function_privilege('anon',oid,'execute') or has_function_privilege('service_role',oid,'execute'))),'no anonymous owner operations');

set local role authenticated;
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000011","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000016"}';
select is(public.platform_owner_capability()->>'platform_owner','false','ordinary platform admin is not an owner');
select throws_ok('select public.platform_owner_open(pg_temp.key(3), pg_temp.key(4))','42501',null,'ordinary support cannot open owner visit');
select throws_ok('select public.platform_admin_start_support_session(pg_temp.key(3),pg_temp.key(4),'''')','42501',null,'ordinary support must still provide a reason');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal1","session_id":"f6030000-0000-0000-0000-000000000006"}';
select is(public.platform_owner_capability()->>'platform_owner','false','low assurance owner cannot open');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000006"}';
select is(public.platform_owner_capability()->>'platform_owner','true','exact owner grant and MFA');
select throws_ok('select public.platform_owner_open(pg_temp.key(3), pg_temp.key(9))','42501',null,'refuse mismatched tenant');
create temp table visit as select public.platform_owner_open(pg_temp.key(3), pg_temp.key(4)) j;
create function pg_temp.sid() returns uuid language sql as $$
 select (j->>'support_session_id')::uuid from visit
$$;
create function pg_temp.manage(op text,args jsonb,branch int default 5)
returns jsonb language sql volatile as $$
  select public.platform_owner_manage(pg_temp.sid(),pg_temp.key(branch),op,args)
$$;
create function pg_temp.menu_scope() returns jsonb language sql stable as $$
  select jsonb_build_object('p_organization_id',pg_temp.key(3),'p_restaurant_id',pg_temp.key(4),
                           'p_branch_id',pg_temp.key(5))
$$;
select is(pg_temp.manage('list_menu',pg_temp.menu_scope())->>'ok','true','inspect menu without unlocking');
select throws_ok($$select pg_temp.manage('menu_upsert_category',pg_temp.menu_scope()||'{"p_name":"locked"}')$$,
                 '42501',null,'viewing cannot write');
select is(public.platform_owner_set_edit(pg_temp.sid(),true)->>'editing','true','editing enabled explicitly');

-- Menu item edits use the exact same full-state wire format as the editor.
create function pg_temp.item_payload(price int) returns jsonb language sql stable as $$
  select pg_temp.menu_scope()||jsonb_build_object(
    'p_id',pg_temp.key(302),'p_menu_category_id',pg_temp.key(301),'p_base_price_minor',price,
    'p_name','عصير لوز','p_description','Fresh','p_currency_code','ILS','p_display_order',2,
    'p_default_station_id',null,'p_image_path',null,'p_sku','TEST-10','p_kitchen_note','No ice',
    'p_tags','["test"]'::jsonb,'p_item_type','drink','p_prep_minutes',6,'p_is_active',true,
    'p_attributes','{"test":true}'::jsonb)
$$;
select is(pg_temp.manage('menu_upsert_category',pg_temp.menu_scope()||
  jsonb_build_object('p_id',pg_temp.key(301),'p_name','Juice'))->>'ok','true','create category');
select is(pg_temp.manage('menu_upsert_item',pg_temp.item_payload(1500))->>'ok','true','create item');
select is(pg_temp.manage('menu_upsert_size',pg_temp.menu_scope()||
  jsonb_build_object('p_id',pg_temp.key(303),'p_name','Large','p_menu_item_id',pg_temp.key(302),
                     'p_price_delta_minor',400))->>'ok','true','add size');
select is(pg_temp.manage('menu_upsert_variant',pg_temp.menu_scope()||
  jsonb_build_object('p_id',pg_temp.key(304),'p_name','Fresh','p_menu_item_id',pg_temp.key(302),
                     'p_price_delta_minor',250))->>'ok','true','add variant');
select is(pg_temp.manage('menu_upsert_modifier',pg_temp.menu_scope()||
  jsonb_build_object('p_id',pg_temp.key(305),'p_name','Toppings','p_menu_item_id',pg_temp.key(302),
                     'p_selection_type','multiple','p_allow_quantity',true,'p_max_quantity',3))->>'ok',
          'true','add repeatable modifier');
select is(pg_temp.manage('menu_upsert_modifier_option',pg_temp.menu_scope()||
  jsonb_build_object('p_id',pg_temp.key(306),'p_name','Mango','p_modifier_id',pg_temp.key(305),
                     'p_price_delta_minor',100))->>'ok','true','add modifier option, omit optional kitchen data');
select is(pg_temp.manage('menu_upsert_item',pg_temp.item_payload(1975))->>'ok','true','save new menu price');
select is(pg_temp.manage('menu_upsert_modifier_option',pg_temp.menu_scope()||
  jsonb_build_object('p_id',pg_temp.key(306),'p_name','Mango','p_modifier_id',pg_temp.key(305),
                     'p_price_delta_minor',175))->>'ok','true','save option price');
select is(pg_temp.manage('menu_set_item_availability',pg_temp.menu_scope()||
  jsonb_build_object('p_menu_item_id',pg_temp.key(302),'p_availability','unavailable',
                     'p_reason','sold_out'))->>'ok','true','mark sold out');
select is(pg_temp.manage('menu_set_item_availability',pg_temp.menu_scope()||
  jsonb_build_object('p_menu_item_id',pg_temp.key(302),'p_availability','available'))->>'ok',
          'true','restore availability');
select is(pg_temp.manage('menu_reorder',pg_temp.menu_scope()||
  jsonb_build_object('p_entity','menu_item','p_ids',array[pg_temp.key(302)]))->>'ok','true','reorder siblings');
create temp table menu_snapshot as select pg_temp.manage('list_menu',pg_temp.menu_scope()) j;
select is((select j#>>'{items,0,base_price_minor}' from menu_snapshot),'1975','read back price exactly in minor units');
select is((select j#>>'{items,0,sku}' from menu_snapshot),'TEST-10','preserve SKU');
select is((select j#>>'{items,0,kitchen_note}' from menu_snapshot),'No ice','preserve kitchen note');
select is((select j#>>'{sizes,0,price_delta_minor}' from menu_snapshot),'400','size retained');
select is((select j#>>'{variants,0,price_delta_minor}' from menu_snapshot),'250','variant retained');
select is((select j#>>'{modifiers,0,max_quantity}' from menu_snapshot),'3','quantity retained');
select is((select j#>>'{modifier_options,0,price_delta_minor}' from menu_snapshot),'175','modifier price updated');
select throws_ok($$select pg_temp.manage('menu_upsert_item',pg_temp.item_payload(1900)-'p_image_path')$$,
  '42501',null,'a partial edit must not erase the photo');
select throws_ok($$select pg_temp.manage('menu_upsert_item',pg_temp.item_payload(-1))$$,
  '42501',null,'negative price rejected');
select throws_ok($$select pg_temp.manage('menu_upsert_item',pg_temp.item_payload(2000)||
                    '{"p_base_price_minor":1234.75}')$$,'42501',null,'fractional minor units rejected');
select throws_ok($$select pg_temp.manage('menu_upsert_item',pg_temp.item_payload(99)||
  jsonb_build_object('p_restaurant_id',pg_temp.key(8)))$$,'42501',null,'other restaurant unavailable');
select throws_ok($$select pg_temp.manage('menu_upsert_item',pg_temp.item_payload(99),9)$$,
  '42501',null,'mismatched branch rejected');
select throws_ok($$select pg_temp.manage('list_menu',pg_temp.menu_scope()-'p_branch_id')$$,
  '42501',null,'no broad menu read');
select throws_ok($$select pg_temp.manage('menu_upsert_item',pg_temp.item_payload(1)||
                  '{"p_other_operation":"capture"}')$$,'42501',null,'unknown parameters rejected');
select throws_ok($$select pg_temp.manage('menu_upsert_item',pg_temp.item_payload(1)||
                  '{"p_image_path":"different/scope.jpg"}')$$,'42501',null,'no foreign image reference');
select throws_ok($$select pg_temp.manage('menu_guard',pg_temp.menu_scope())$$,
  '42501',null,'private helper cannot be dispatched');
select throws_ok(format('select pg_temp.manage(%L,''{}'')',op),'42501',null,
  'outside owner management: '||op) from unnest(array[
    'record_payment','cash_sale','refund_payment','cancel_order','capture_payment',
    'open_cash_drawer','close_shift','apply_discount','change_role','invite_user',
    'create_membership','set_membership_permissions','platform_admin_start_support_session'
  ]) as deny(op);
select is((pg_temp.manage('list_menu',pg_temp.menu_scope())#>>'{items,0,base_price_minor}'),'1975',
          'refused requests left the price intact');
select is(pg_temp.manage('menu_soft_delete',jsonb_build_object('p_organization_id',pg_temp.key(3),
          'p_entity','item_variant','p_id',pg_temp.key(304)))->>'ok','true','delete in-scope variant');
select is(jsonb_array_length(pg_temp.manage('list_menu',pg_temp.menu_scope())->'variants'),0,
          'deleted variant no longer listed');


-- Branch-scoped staff, device, printer and floor operations. The other branch
-- belongs to the SAME restaurant so restaurant-only authorization would fail.
reset role;
insert into public.branches(id,organization_id,restaurant_id,name)
  values(pg_temp.key(125),pg_temp.key(3),pg_temp.key(4),'Operations sibling');
insert into public.stations(id,organization_id,restaurant_id,branch_id,name)
  values(pg_temp.key(126),pg_temp.key(3),pg_temp.key(4),pg_temp.key(5),'Operations kitchen'),
        (pg_temp.key(127),pg_temp.key(3),pg_temp.key(4),pg_temp.key(125),'Sibling kitchen');
set local role authenticated;
create function pg_temp.ops_scope(branch int default 5) returns jsonb language sql immutable as $$
  select jsonb_build_object('p_organization_id',pg_temp.key(3),'p_restaurant_id',pg_temp.key(4),
                            'p_branch_id',pg_temp.key(branch))
$$;
create function pg_temp.ops_req() returns jsonb language sql volatile as $$
  select jsonb_build_object('p_client_request_id', gen_random_uuid())
$$;
create function pg_temp.ops_row(k text,id uuid) returns jsonb language sql volatile as $$
  select pg_temp.ops_req()||jsonb_build_object('p_organization_id',pg_temp.key(3),k,id)
$$;

select throws_ok($$select pg_temp.manage('list_staff',pg_temp.ops_scope()-'p_branch_id')$$,
  '42501',null,'staff cannot use an omitted branch for broader access');
select throws_ok($$select pg_temp.manage('list_devices',pg_temp.ops_scope()||'{"p_branch_id":null}')$$,
  '42501',null,'null branch cannot reveal all devices');
select throws_ok($$select pg_temp.manage('list_printers',pg_temp.ops_scope(125))$$,
  '42501',null,'printer list must use the selected branch');
select throws_ok($$select pg_temp.manage('list_tables',pg_temp.ops_scope()-'p_restaurant_id')$$,
  '42501',null,'table list requires restaurant match');

-- Staff operations retain the ordinary PIN-only provisioning path.
create temp table ops_staff as select (pg_temp.manage('create_staff_member',
  pg_temp.ops_scope()||pg_temp.ops_req()||'{"p_display_name":"Ops cashier","p_role":"cashier"}')->>'employee_profile_id')::uuid id;
select ok((select id is not null from ops_staff),'PIN-only profile created');
select ok(pg_temp.manage('create_staff_member',pg_temp.ops_scope()||pg_temp.ops_req()
  ||'{"p_display_name":"Restricted cashier","p_role":"cashier","p_capabilities":{
      "apply_discount":"false","void_order":"false","close_shift":"false","manage_menu_availability":"false",
      "open_cash_drawer":"true","apply_full_comp":"true"}}')
  @> '{"ok":true}','accept explicit denials and the two opt-in cashier grants');
select ok(pg_temp.manage('create_staff_member',pg_temp.ops_scope()||pg_temp.ops_req()
  ||'{"p_display_name":"Ops kitchen","p_role":"kitchen_staff"}')
  @> '{"ok":true}','provision kitchen staff without finance overrides');
select throws_ok($$select pg_temp.manage('create_staff_member',pg_temp.ops_scope()||pg_temp.ops_req()
    ||'{"p_display_name":"Invalid","p_role":"cashier","p_capabilities":{"apply_discount":"true"}}')$$,
  '42501',null,'discount defaults on and its only valid creation override is an explicit denial');
select ok(pg_temp.manage('list_staff',pg_temp.ops_scope())->'staff' @>
   jsonb_build_array(jsonb_build_object('employee_profile_id',(select id from ops_staff),'has_pin',false)),
  'the selected branch shows the operational employee');
select ok(pg_temp.manage('list_staff',pg_temp.ops_scope())->'staff' @>
   jsonb_build_array(jsonb_build_object('employee_profile_id',(select id from ops_staff),
     'capabilities','{"apply_discount":true,"void_order":true,"close_shift":true,"apply_full_comp":false,
                       "open_cash_drawer":false,"manage_menu_availability":true,"manage_table_operations":true}'::jsonb)),
  'omitted cashier overrides use the same defaults as the restaurant');
select ok(pg_temp.manage('list_staff',pg_temp.ops_scope())->'staff' @>
  '[{"display_name":"Restricted cashier","capabilities":{"apply_discount":false,"void_order":false,
      "close_shift":false,"manage_menu_availability":false,"open_cash_drawer":true,"apply_full_comp":true}}]'::jsonb,
  'initial denials and grants reach the selected cashier');
create temp table ops_manager as select (pg_temp.manage('create_staff_member',pg_temp.ops_scope()||pg_temp.ops_req()
  ||'{"p_display_name":"Ops manager","p_role":"manager"}')->>'employee_profile_id')::uuid id;
select ok(pg_temp.manage('list_staff',pg_temp.ops_scope())->'staff' @>
  jsonb_build_array(jsonb_build_object('employee_profile_id',(select id from ops_manager),'role','manager','has_pin',false)),
  'a PIN-only manager can be created on the selected branch');
select throws_ok($$select pg_temp.manage('create_staff_member',pg_temp.ops_scope()||pg_temp.ops_req()
    ||'{"p_display_name":"Invalid","p_role":"manager"}',125)$$,
  '42501',null,'manager creation cannot target a different branch');
select throws_ok($$select pg_temp.manage('create_staff_member',pg_temp.ops_scope()||pg_temp.ops_req()
    ||'{"p_display_name":"Invalid","p_role":"org_owner"}')$$,
  '42501',null,'cannot create organization owner');
select throws_ok($$select pg_temp.manage('create_staff_member',pg_temp.ops_scope()||pg_temp.ops_req()
    ||'{"p_display_name":"Invalid","p_role":"restaurant_owner"}')$$,
  '42501',null,'cannot create restaurant owner');
select throws_ok($$select pg_temp.manage('create_staff_member',pg_temp.ops_scope()||pg_temp.ops_req()
    ||'{"p_display_name":"Invalid","p_role":"cashier","p_capabilities":{"open_cash_drawer":true}}')$$,
  '42501',null,'creation requires canonical string overrides, not JSON booleans');
create function pg_temp.ops_pin() returns jsonb language sql volatile as $$
  select pg_temp.ops_req()||jsonb_build_object('p_employee_profile_id',(select id from ops_staff),
   'p_pin',lpad(floor(random()*1000000)::int::text,6,'0'))
$$;
select throws_ok($$select pg_temp.manage('set_employee_pin',pg_temp.ops_pin(),125)$$,
  '42501',null,'employee profile IDs cannot cross branches');
select ok(pg_temp.manage('set_employee_pin',pg_temp.ops_pin()) @> '{"ok":true}','valid employee PIN rotation');
select ok(not exists(select 1 from jsonb_array_elements(pg_temp.manage('list_staff',pg_temp.ops_scope())->'staff') x
  where x ?| array['pin','pin_credential_ref','p_pin']),'staff list contains no credentials');
select ok((select pg_temp.manage('set_employee_pin',pg_temp.ops_pin()||jsonb_build_object('p_employee_profile_id',id))
  @> '{"ok":true,"pin_set":true}' from ops_manager),'platform owner can set a PIN-only manager credential');
select ok((select pg_temp.manage('set_employee_pin',pg_temp.ops_pin()||jsonb_build_object('p_employee_profile_id',id))
  @> '{"ok":true,"pin_set":true}' from ops_manager),'platform owner can rotate the manager PIN');
reset role;
select ok((select role='manager' and permissions='{}'::jsonb
  from public.memberships where id=(select membership_id from public.employee_profiles where id=(select id from ops_manager))),
  'manager PIN change leaves role and overrides untouched');
update public.memberships set role='cashier',permissions='{"apply_discount":"true","open_cash_drawer":"true","close_shift":"false","apply_full_comp":"false"}'
 where id=(select membership_id from public.employee_profiles where id=(select id from ops_staff));
set local role authenticated;
select ok(pg_temp.manage('set_employee_pin',pg_temp.ops_pin()) @> '{"ok":true,"pin_set":true}',
  'platform owner can reset a PIN-only cashier credential with financial privileges');
reset role;
select ok((select role='cashier' and permissions='{"apply_discount":"true","open_cash_drawer":"true","close_shift":"false","apply_full_comp":"false"}'::jsonb
  from public.memberships where id=(select membership_id from public.employee_profiles where id=(select id from ops_staff))),
  'cashier PIN change leaves role and financial overrides untouched');
set local role authenticated;
create function pg_temp.ops_caps(enabled boolean default true) returns jsonb language sql volatile as $$
  select pg_temp.ops_req()||jsonb_build_object('p_employee_profile_id',(select id from ops_staff),
     'p_apply_discount',enabled,'p_close_shift',enabled,'p_void_order',enabled,'p_apply_full_comp',enabled,
     'p_open_cash_drawer',enabled,'p_manage_menu_availability',enabled,'p_manage_table_operations',enabled)
$$;
select throws_ok($$select pg_temp.manage('set_staff_capabilities',pg_temp.ops_caps(),125)$$,
  '42501',null,'cashier permissions cannot cross branches');
select throws_ok($$select pg_temp.manage('set_staff_capabilities',pg_temp.ops_caps()||
  jsonb_build_object('p_employee_profile_id',id)) from ops_manager$$,
  '42501',null,'cashier switches cannot target a manager');
select ok((select pg_temp.manage('remove_staff_member',jsonb_build_object('p_employee_profile_id',id))
  @> '{"ok":true}' from ops_manager),'platform owner removes the PIN-only manager');
select throws_ok($$select pg_temp.manage('set_staff_capabilities',pg_temp.ops_caps()-'p_open_cash_drawer')$$,
  '42501',null,'drawer switch must be present even though the native RPC has a default');
select throws_ok($$select pg_temp.manage('set_staff_capabilities',pg_temp.ops_caps()||'{"p_apply_full_comp":"true"}')$$,
  '42501',null,'cashier switches cannot be coerced from strings');
select throws_ok($$select pg_temp.manage('set_staff_capabilities',pg_temp.ops_caps()||'{"p_close_shift":null}')$$,
  '42501',null,'cashier switches cannot be null');
select throws_ok($$select pg_temp.manage('set_staff_capabilities',pg_temp.ops_caps()||'{"p_role":"manager"}')$$,
  '42501',null,'no role change piggybacked on cashier permissions');
select ok(pg_temp.manage('set_staff_capabilities',pg_temp.ops_caps(false)) @> '{"ok":true}',
  'platform owner can turn off all seven switches');
reset role;
select ok((select role='cashier' and permissions='{"apply_discount":"false","void_order":"false","close_shift":"false",
  "manage_menu_availability":"false","manage_table_operations":"false"}'::jsonb
  from public.memberships where id=(select membership_id from public.employee_profiles where id=(select id from ops_staff))),
  'disabling removes opt-in grants and stores all five explicit denials');
set local role authenticated;
select ok(pg_temp.manage('set_staff_capabilities',pg_temp.ops_caps()) @> '{"ok":true}',
  'platform owner can grant all seven cashier capabilities');
reset role;
select ok((select role='cashier' and permissions='{"open_cash_drawer":"true","apply_full_comp":"true"}'::jsonb
  from public.memberships where id=(select membership_id from public.employee_profiles where id=(select id from ops_staff))),
  'enabling stores only opt-in grants, keeps the role and clears explicit denials');
insert into auth.users(id,email) values(pg_temp.key(131),'ops-linked@example.test');
update public.app_users set auth_user_id=pg_temp.key(131)
 where id=(select app_user_id from public.employee_profiles where id=(select id from ops_staff));
set local role authenticated;
select throws_ok($$select pg_temp.manage('set_employee_pin',pg_temp.ops_pin())$$,
  '42501',null,'no PIN management for an Auth-linked account');
select throws_ok($$select pg_temp.manage('set_staff_capabilities',pg_temp.ops_caps(false))$$,
  '42501',null,'no cashier permission changes for an Auth-linked account');

-- Device pairing secrets are never printed by these tests.
create temp table ops_device as select (pg_temp.manage('create_device',
    pg_temp.ops_scope()||pg_temp.ops_req()||'{"p_label":"Ops POS","p_device_type":"pos"}')->>'device_id')::uuid id;
select ok((select id is not null from ops_device),'create POS');
select ok(pg_temp.manage('list_devices',pg_temp.ops_scope()) @> '{"ok":true}','list devices');
select throws_ok($$select pg_temp.manage('create_device',pg_temp.ops_scope()||pg_temp.ops_req()
  ||'{"p_device_type":"payment_terminal"}')$$, '42501',null,'reject out-of-scope device types');
create temp table ops_issue as select pg_temp.ops_req()||jsonb_build_object('p_device_id',(select id from ops_device)) a;
select throws_ok($$select pg_temp.manage('issue_device_enrollment_code',a,125) from ops_issue$$,
  '42501',null,'pairing is scoped by device ID and authorized branch');
select throws_ok($$select pg_temp.manage('issue_device_enrollment_code',a||'{"p_ttl":"1 day"}') from ops_issue$$,
  '42501',null,'cannot override enrollment duration');
select ok((select pg_temp.manage('issue_device_enrollment_code',a) ? 'enrollment_code' from ops_issue),
  'one-time enrollment response exists');
select ok((select not (pg_temp.manage('issue_device_enrollment_code',a) ? 'enrollment_code') from ops_issue),
  'enrollment replay cannot expose the secret');

-- BIZBOT-ADMIN-ROSTER-DB-001. Reuse the branch operators and device. The
-- synthetic POS starts a shift before revocation, with an active PIN session.
create temp table roster as
select (select id from ops_device) device,
       (select (x->>'employee_profile_id')::uuid from jsonb_array_elements(s) x
        where x->>'display_name'='Restricted cashier') cashier,
       (select (x->>'employee_profile_id')::uuid from jsonb_array_elements(s) x
        where x->>'display_name'='Ops kitchen') kitchen
from (select pg_temp.manage('list_staff',pg_temp.ops_scope())->'staff' s) q;
create function pg_temp.remove_operator(branch int default 5) returns jsonb language sql volatile as $$
  select pg_temp.manage('remove_staff_member',jsonb_build_object('p_employee_profile_id',cashier),branch) from roster
$$;
create function pg_temp.remove_pos(branch int default 5) returns jsonb language sql volatile as $$
  select pg_temp.manage('remove_revoked_device',jsonb_build_object('p_device_id',device),branch) from roster
$$;
select throws_ok($$select pg_temp.remove_pos()$$,'42501',null,'an issued code is not a revocation');
select ok((select pg_temp.manage('set_employee_pin',pg_temp.ops_pin()||
  jsonb_build_object('p_employee_profile_id',cashier)) @> '{"ok":true}' from roster),'staff has a PIN before removal');
reset role;
update public.device_pairings set status='active', paired_at=now()
  where device_id=(select device from roster) and status='code_issued';
insert into public.device_sessions(id,organization_id,restaurant_id,branch_id,device_id,device_pairing_id,expires_at)
  select pg_temp.key(141),organization_id,restaurant_id,branch_id,device_id,id,now()+interval '1 day'
  from public.device_pairings where device_id=(select device from roster) and status='active';
insert into public.pin_sessions(id,organization_id,restaurant_id,branch_id,device_session_id,employee_profile_id,
  resolved_membership_id,expires_at)
  select pg_temp.key(142),organization_id,restaurant_id,branch_id,pg_temp.key(141),id,membership_id,now()+interval '1 hour'
  from public.employee_profiles where id=(select cashier from roster);
insert into public.shifts(id,organization_id,restaurant_id,branch_id,device_id,opened_by_employee_profile_id,
  resolved_membership_id,local_operation_id)
  select pg_temp.key(143),organization_id,restaurant_id,branch_id,(select device from roster),id,membership_id,'roster-open'
  from public.employee_profiles where id=(select cashier from roster);
set local role authenticated;
select throws_ok($$select pg_temp.remove_pos()$$,'42501',null,'active POS cannot be removed');
select ok(pg_temp.remove_operator() @> '{"ok":false,"error":"open_shift"}','cannot remove an operator with a live shift');

-- BIZBOT-ADMIN-ROSTER-003. Pausing a PIN operator is independent of cashier
-- reconciliation and is available only in the bound owner's unlocked visit.
create function pg_temp.pause_operator(want boolean,branch int default 5) returns jsonb language sql volatile as $$
  select pg_temp.manage('set_staff_suspended',jsonb_build_object(
    'p_employee_profile_id',cashier,'p_suspended',want),branch) from roster
$$;
select throws_ok($$select pg_temp.pause_operator(true,125)$$,'42501',null,'suspension cannot cross branches');
select throws_ok($$select pg_temp.pause_operator(null)$$,'42501',null,'owner gateway rejects a null status');
select throws_ok($$select pg_temp.manage('set_staff_suspended',
  jsonb_build_object('p_employee_profile_id',cashier,'p_suspended','false')) from roster$$,
  '42501',null,'gateway rejects string booleans');
select throws_ok($$select pg_temp.manage('set_staff_suspended',
  jsonb_build_object('p_employee_profile_id',cashier,'p_suspended',true,'p_role','manager')) from roster$$,
  '42501',null,'suspension cannot change permissions or identity');
select throws_ok($$select pg_temp.manage('set_staff_suspended',
  jsonb_build_object('p_employee_profile_id',id,'p_suspended',true)) from ops_staff$$,
  '42501',null,'cannot suspend an Auth-linked dashboard account');
select ok(pg_temp.pause_operator(true) @> '{"ok":true,"employment_status":"suspended"}',
  'platform owner pauses an operator with an open shift');
select ok((select pg_temp.manage('list_staff',pg_temp.ops_scope())->'staff'
    @> jsonb_build_array(jsonb_build_object('employee_profile_id',cashier,'employment_status','suspended'))
    from roster),'suspended operator remains manageable in the platform visit');
select ok(pg_temp.pause_operator(false) @> '{"ok":true,"employment_status":"active"}',
  'platform owner reactivates an operator in the same branch');
reset role;
select ok(exists(select 1 from public.shifts s join roster r on r.cashier=s.opened_by_employee_profile_id
  where s.id=pg_temp.key(143) and s.status='open' and s.closed_at is null and s.counted_total_minor is null),
  'suspension and reactivation leave the cashier shift intact');
select is((select count(*) from public.platform_admin_audit_events
    where action='platform.owner.management.edit' and details->>'operation'='set_staff_suspended'
      and details->>'ok'='true' and details->>'branch_id'=pg_temp.key(5)::text),
    2::bigint,'suspension and reactivation both logged in platform audit');
set local role authenticated;

select throws_ok($$select pg_temp.manage('revoke_device_management',pg_temp.ops_req()
  ||jsonb_build_object('p_device_id',(select id from ops_device)),125)$$,'42501',null,'cannot revoke across branches');
select ok(pg_temp.manage('revoke_device_management',pg_temp.ops_req()
  ||jsonb_build_object('p_device_id',(select id from ops_device),'p_reason',null)) @> '{"ok":true}',
  'revoke same branch device');
select ok(pg_temp.remove_pos() @> '{"ok":false,"error":"open_shift"}','missing drawer blocks archival of an open shift');
reset role;
select ok(exists(select 1 from public.employee_profiles e join roster r on r.cashier=e.id
  join public.devices d on d.id=r.device
  where e.employment_status='active' and e.pin_credential_ref is not null and e.deleted_at is null and d.deleted_at is null),
  'open shift denials leave both identities intact');
-- BIZBOT-ADMIN-ROSTER-002. The accounting rows outlive a removed PIN
-- operator and a revoked terminal, even with reconciliation turned off.
insert into public.cash_drawer_sessions(id,organization_id,restaurant_id,branch_id,device_id,shift_id,
  opened_by_employee_profile_id,opening_float_minor,local_operation_id)
  select pg_temp.key(151),organization_id,restaurant_id,branch_id,device_id,id,
         opened_by_employee_profile_id,0,'roster-drawer' from public.shifts where id=pg_temp.key(143);
set local role authenticated;
select ok(pg_temp.remove_operator() @> '{"error":"open_shift"}','manual reconciliation still blocks removal');
reset role;
update public.branches set pos_shift_close_enabled=false where id=pg_temp.key(5);
update public.cash_drawer_sessions set status='counting' where id=pg_temp.key(151);
set local role authenticated;
select ok(pg_temp.remove_operator() @> '{"error":"open_shift"}','staff retained during a count');
select ok(pg_temp.remove_pos() @> '{"error":"open_shift"}','device retained during a count');
reset role;
update public.cash_drawer_sessions set status='active' where id=pg_temp.key(151);
update public.shifts set status='closing' where id=pg_temp.key(143);
set local role authenticated;
select ok(pg_temp.remove_operator() @> '{"error":"open_shift"}','closing shift still blocks staff removal');
select ok(pg_temp.remove_pos() @> '{"error":"open_shift"}','closing shift still blocks device removal');
reset role;
update public.shifts set status='open',opened_at=now()+interval '1 minute' where id=pg_temp.key(143);
set local role authenticated;
select ok(pg_temp.remove_pos() @> '{"error":"open_shift"}','cannot archive a shift opened after revocation');
reset role;
update public.shifts set opened_at=now()-interval '1 minute' where id=pg_temp.key(143);
create temp table accounting_before as
  select to_jsonb(s) shift_row,to_jsonb(c) drawer_row from public.shifts s
    join public.cash_drawer_sessions c on c.shift_id=s.id where s.id=pg_temp.key(143);
-- Subtransaction restores the fixture so the closed-shift and retry scenarios below still run.
create function pg_temp.archive_probe(manual boolean) returns boolean language plpgsql as $$
declare
  accepted boolean;
begin
  begin
    update public.branches set pos_shift_close_enabled=manual where id=pg_temp.key(5);
    set local role authenticated;
    accepted := pg_temp.remove_pos() @> '{"ok":true}';
    if not manual then
      accepted := accepted and pg_temp.remove_operator() @> '{"ok":true}';
    end if;
    reset role;
    accepted := accepted and exists (
      select 1 from roster r join public.devices d on d.id=r.device
        join public.employee_profiles e on e.id=r.cashier
        join public.memberships m on m.id=e.membership_id
        join public.pin_sessions ps on ps.id=pg_temp.key(142)
        join public.shifts s on s.device_id=d.id and s.opened_by_employee_profile_id=e.id
        join public.cash_drawer_sessions c on c.shift_id=s.id
        join accounting_before a on a.shift_row=to_jsonb(s) and a.drawer_row=to_jsonb(c)
       where d.deleted_at is not null and not d.is_active
         and ((manual and e.deleted_at is null and m.status='active')
           or (not manual and e.deleted_at is not null and e.pin_credential_ref is null
             and m.status='revoked' and not ps.is_active and ps.ended_at is not null)));
    raise exception using errcode='P0097';
  exception when sqlstate 'P0097' then
    return accepted;
  end;
end;
$$;
select ok(pg_temp.archive_probe(false),'auto shift and drawer unchanged after device and operator removal');
select ok(pg_temp.archive_probe(true),'revoked device leaves accounting intact in a counting branch');
update public.branches set pos_shift_close_enabled=true where id=pg_temp.key(5);
update public.cash_drawer_sessions set status='closed',closed_at=now() where id=pg_temp.key(151);
update public.shifts set status='closed',closed_at=now() where id=pg_temp.key(143);
insert into auth.users(id,email) values(pg_temp.key(144),'tenant-roster@example.test');
insert into public.app_users(id,auth_user_id,email) values(pg_temp.key(144),pg_temp.key(144),'tenant-roster@example.test');
insert into public.memberships(id,app_user_id,organization_id,restaurant_id,role)
  values(pg_temp.key(145),pg_temp.key(144),pg_temp.key(3),pg_temp.key(4),'manager');
select ok(not exists(select 1 from pg_proc where proname='remove_revoked_device'
  and pronamespace in ('public'::regnamespace,'app'::regnamespace)
  and has_function_privilege('authenticated',oid,'execute')),
  'no standalone device removal grant for tenant accounts');
select ok(not has_function_privilege('anon','public.remove_staff_member(uuid,uuid,uuid,uuid)','execute')
  and not has_function_privilege('service_role','public.remove_staff_member(uuid,uuid,uuid,uuid)','execute'),
  'staff removal cannot bypass tenant authentication');
set local role authenticated;
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000144","aal":"aal1"}';
create function pg_temp.tenant_remove(branch int default 5) returns jsonb language sql volatile as $$
  select public.remove_staff_member(pg_temp.key(3),pg_temp.key(4),pg_temp.key(branch),kitchen) from roster
$$;
select throws_ok($$select pg_temp.tenant_remove()$$,'42501',null,'manager cannot remove staff');
select throws_ok($$select public.set_staff_suspended(pg_temp.key(3),pg_temp.key(4),pg_temp.key(5),cashier,true)
    from roster$$,'42501',null,'manager cannot suspend a cashier');
reset role;
update public.memberships set role='restaurant_owner' where id=pg_temp.key(145);
update public.app_users set is_active=false where id=pg_temp.key(144);
set local role authenticated;
select throws_ok($$select pg_temp.tenant_remove()$$,'42501',null,'inactive owner cannot remove staff');
reset role;
update public.app_users set is_active=true where id=pg_temp.key(144);
set local role authenticated;
select throws_ok($$select pg_temp.tenant_remove(125)$$,'42501',null,'tenant owner cannot remove a profile from the wrong branch');
select throws_ok($$select pg_temp.remove_pos()$$,'42501',null,'tenant owner cannot remove a revoked device');
select ok(pg_temp.tenant_remove() @> '{"ok":true}','restaurant owner removes a PIN-only employee');
select ok(pg_temp.tenant_remove() @> '{"ok":true}','tenant removal retry succeeds');
select ok(not exists(select 1 from roster r, jsonb_array_elements(
  public.list_staff(pg_temp.key(3),pg_temp.key(4),pg_temp.key(5))->'staff') x
  where x->>'employee_profile_id'=r.kitchen::text),'tenant no longer lists removed kitchen operator');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000011","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000016"}';
select throws_ok($$select pg_temp.remove_operator()$$,'42501',null,'ordinary support cannot remove staff');
select throws_ok($$select pg_temp.pause_operator(true)$$,'42501',null,'ordinary support cannot pause operators');
select throws_ok($$select pg_temp.remove_pos()$$,'42501',null,'ordinary support cannot remove revoked devices');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000006"}';
select is(public.platform_owner_set_edit(pg_temp.sid(),false)->>'editing','false','lock roster');
select throws_ok($$select pg_temp.remove_operator()$$,'42501',null,'locked visit cannot remove staff');
select throws_ok($$select pg_temp.pause_operator(true)$$,'42501',null,'locked visit cannot suspend staff');
select throws_ok($$select pg_temp.remove_pos()$$,'42501',null,'locked visit cannot remove revoked devices');
select is(public.platform_owner_set_edit(pg_temp.sid(),true)->>'editing','true','unlock roster');
select throws_ok($$select pg_temp.remove_operator(125)$$,'42501',null,'staff removal scoped to selected branch');
select throws_ok($$select pg_temp.remove_pos(125)$$,'42501',null,'revoked POS removal scoped to selected branch');
select throws_ok($$select pg_temp.manage('remove_staff_member',
  jsonb_build_object('p_employee_profile_id',id)) from ops_staff$$,'42501',null,'cannot remove Auth-linked user');
select throws_ok($$select pg_temp.manage('remove_revoked_device',
  jsonb_build_object('p_device_id',device,'p_force',true)) from roster$$,'42501',null,'no force-removal flag');
select throws_ok($$select pg_temp.manage('remove_staff_member',
  jsonb_build_object('p_employee_profile_id',cashier,'p_role','manager')) from roster$$,'42501',null,'staff removal cannot alter a role');
select ok(pg_temp.remove_operator() @> '{"ok":true}','platform owner removes a cashier');
select ok(pg_temp.remove_operator() @> '{"ok":true}','platform staff removal retry succeeds');
select throws_ok($$select pg_temp.pause_operator(false)$$,'42501',null,'suspension cannot restore a removed operator');
select ok(pg_temp.remove_pos() @> '{"ok":true}','platform owner removes a revoked POS');
select ok(pg_temp.remove_pos() @> '{"ok":true}','revoked POS removal retry succeeds');
select is(pg_temp.manage('list_staff',pg_temp.ops_scope())->'staff','[]'::jsonb,'both removals reflected in owner roster');
select is(pg_temp.manage('list_devices',pg_temp.ops_scope())->'devices','[]'::jsonb,'removed POS no longer listed for owner');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000144","aal":"aal1"}';
select is(public.list_devices(pg_temp.key(3),pg_temp.key(4),pg_temp.key(5))->'devices','[]'::jsonb,
  'removed POS no longer listed for restaurant');
reset role;
select ok(exists(select 1 from public.shifts s join roster r on r.cashier=s.opened_by_employee_profile_id and r.device=s.device_id
  join public.employee_profiles e on e.id=r.cashier join public.memberships m on m.id=s.resolved_membership_id
  join public.devices d on d.id=r.device join public.device_pairings p on p.device_id=d.id
  where s.id=pg_temp.key(143) and s.status='closed' and s.deleted_at is null and e.display_name='Restricted cashier'
  and e.employment_status='terminated' and e.pin_credential_ref is null and m.status='revoked'
  and d.deleted_at is not null and not d.is_active and p.status='revoked'),
  'history still joins to the terminated employee, revoked membership, device and pairing');
select ok(exists(select 1 from public.pin_sessions where id=pg_temp.key(142) and not is_active and ended_at is not null),
  'employee PIN session ended');
select throws_ok($$insert into public.pin_sessions(id,organization_id,restaurant_id,branch_id,
    device_session_id,employee_profile_id,resolved_membership_id,expires_at)
  select pg_temp.key(149),organization_id,restaurant_id,branch_id,pg_temp.key(141),id,membership_id,now()+interval '1 hour'
  from public.employee_profiles where id=(select cashier from roster)$$,
  '42501',null,'an in-flight sign-in cannot create a session after removal');
select throws_ok($$insert into public.shifts(id,organization_id,restaurant_id,branch_id,device_id,
    opened_by_employee_profile_id,resolved_membership_id,local_operation_id)
  select pg_temp.key(150),organization_id,restaurant_id,branch_id,(select device from roster),id,membership_id,'roster-late'
  from public.employee_profiles where id=(select cashier from roster)$$,
  '42501',null,'an in-flight open shift cannot land after removal');
select is((select count(*) from public.audit_events where action='staff.removed'
  and new_values->>'employee_profile_id'=(select cashier::text from roster)),1::bigint,'staff retry makes no second removal');
select is((select count(*) from public.audit_events where action='device.removed'
  and new_values->>'device_id'=(select device::text from roster)),1::bigint,'device retry makes no second removal');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000006"}';
select ok(not exists(select 1 from public.management_request_results where actor_app_user_id=pg_temp.key(1)
    and operation in ('set_employee_pin','issue_device_enrollment_code')
    and result ?| array['pin','p_pin','pin_credential_ref','enrollment_code','enrollment_code_hash'])
  and not exists(select 1 from public.platform_admin_audit_events where actor_app_user_id=pg_temp.key(1)
    and details ?| array['args','p_arguments','p_pin','pin','pin_credential_ref','enrollment_code','enrollment_code_hash']),
  'no credentials or raw argument objects in replay and platform logs');
set local role authenticated;

-- Physical printer registration and routing, independent station and printer checks.
create temp table ops_printer as select (pg_temp.manage('upsert_printer_device',pg_temp.ops_scope()
  ||'{"p_display_name":"Ops kitchen","p_connection_type":"usb","p_role":"kitchen","p_is_enabled":true}')->>'id')::uuid id;
select ok((select id is not null from ops_printer),'register kitchen printer');
select ok(pg_temp.manage('list_printers',pg_temp.ops_scope())->'printers'
  @> jsonb_build_array(jsonb_build_object('id',(select id from ops_printer))),'registered printer visible');
select throws_ok($$select pg_temp.manage('set_printer_route',pg_temp.ops_scope()
  ||jsonb_build_object('p_station_id',pg_temp.key(127),'p_printer_device_id',(select id from ops_printer)))$$,
  '42501',null,'reject cross-branch kitchen station');
select throws_ok($$select pg_temp.manage('set_printer_route',pg_temp.ops_scope(125)
  ||jsonb_build_object('p_station_id',pg_temp.key(127),'p_printer_device_id',(select id from ops_printer)),125)$$,
  '42501',null,'reject cross-branch printer');
select ok(pg_temp.manage('set_printer_route',pg_temp.ops_scope()
  ||jsonb_build_object('p_station_id',pg_temp.key(126),'p_printer_device_id',(select id from ops_printer),'p_is_enabled',true))
  @> '{"ok":true}','route an authorized pair');
select ok(pg_temp.manage('soft_delete_printer_device',pg_temp.ops_scope()||jsonb_build_object('p_id',(select id from ops_printer)))
  @> '{"ok":true}','remove local printer');

-- Layout, section styles, seating and floor plan revision checks.
create temp table ops_section as select (pg_temp.manage('upsert_table_section',pg_temp.ops_scope()
  ||pg_temp.ops_req()||'{"p_name":"Operations hall","p_is_active":true}')->>'id')::uuid id;
create temp table ops_table as select (pg_temp.manage('upsert_table',pg_temp.ops_scope()
  ||pg_temp.ops_req()||'{"p_label":"Ops table","p_seats":4,"p_is_active":true}')->>'id')::uuid id;
create function pg_temp.ops_section() returns jsonb language sql as $$
  select jsonb_build_object('p_section_id',id) from ops_section
$$;
create function pg_temp.ops_table() returns jsonb language sql volatile as $$
  select pg_temp.ops_row('p_table_id',id) from ops_table
$$;
select ok(pg_temp.manage('set_table_section',pg_temp.ops_table()||pg_temp.ops_section()) @> '{"ok":true}',
  'assign table to section');
select ok(pg_temp.manage('set_table_status',pg_temp.ops_table()||'{"p_status":"available"}') @> '{"ok":true}',
  'update idle table status');
select ok(pg_temp.manage('set_table_visual_material',pg_temp.ops_table()||'{"p_visual_material":"wood"}')
  @> '{"ok":true}','select table material');
select ok(pg_temp.manage('set_table_visual_preset',pg_temp.ops_table()||'{"p_visual_preset":"round"}')
  @> '{"ok":true}','select table preset');
select ok(pg_temp.manage('set_table_layout_position',pg_temp.ops_table()||'{"p_layout_x":3500,"p_layout_y":7100}')
  @> '{"ok":true}','position the table');
select ok(pg_temp.manage('set_table_section_floor_preset',pg_temp.ops_row('p_section_id',(select id from ops_section))
  ||'{"p_floor_preset":"wood"}') @> '{"ok":true}','select floor preset');
select ok(pg_temp.manage('set_table_section_room_frame_preset',pg_temp.ops_row('p_section_id',(select id from ops_section))
  ||'{"p_room_frame_preset":"wide"}') @> '{"ok":true}','select room frame');
select throws_ok($$select pg_temp.manage('reorder_table_sections',pg_temp.ops_scope(125)
  ||jsonb_build_object('p_ids',jsonb_build_array((select id from ops_section))),125)$$,
  '42501',null,'cannot reorder a foreign section');
select ok(pg_temp.manage('reorder_table_sections',pg_temp.ops_scope()
  ||jsonb_build_object('p_ids',jsonb_build_array((select id from ops_section)))) @> '{"ok":true}','reorder sections');
select throws_ok($$select pg_temp.manage('set_table_section_plan',pg_temp.ops_row('p_section_id',(select id from ops_section))
  ||'{"p_expected_revision":0,"p_plan":null}',125)$$,'42501',null,'section ID cannot change another branch');
create temp table ops_plan as select '{
  "v":1,"w":1400,"h":900,"shape":2,"turn":1,"span":300,"depth":200,"offset":100,
  "floor":11,"depth3d":true,"walls":[{"x":200,"y":480,"l":300,"t":18,"v":0}],
  "objects":[],"tables":{}
}'::jsonb ||jsonb_build_object('tables',jsonb_build_object(id::text,
  '{"x":350,"y":250,"rot":2,"a":8,"m":11,"chair":3,"tint":0,"leather":16777215}'::jsonb)) p from ops_table;
select ok(pg_temp.manage('set_table_section_plan',pg_temp.ops_row('p_section_id',(select id from ops_section))
  ||jsonb_build_object('p_expected_revision',0,'p_plan',(select p from ops_plan))) @> '{"ok":true,"revision":1}',
  'store floor plan with table and wall');
select ok(pg_temp.manage('set_table_section_plan',pg_temp.ops_row('p_section_id',(select id from ops_section))
  ||'{"p_expected_revision":0,"p_plan":null}') @> '{"ok":false}','honor floor revision conflict');
create temp table ops_plant as select (pg_temp.manage('upsert_floor_element',pg_temp.ops_scope()
  ||pg_temp.ops_req()||pg_temp.ops_section()||'{"p_kind":"plant","p_layout_x":5000,"p_layout_y":5000}')->>'id')::uuid id;
select ok(pg_temp.manage('set_floor_element_style',pg_temp.ops_row('p_element_id',(select id from ops_plant))
  ||'{"p_visual_style":"palm"}') @> '{"ok":true}','adjust decoration');
select ok(pg_temp.manage('list_tables',pg_temp.ops_scope())->'tables'
  @> jsonb_build_array(jsonb_build_object('id',(select id from ops_table))),'list configured tables');
select ok(pg_temp.manage('list_tables',pg_temp.ops_scope(125),125)->'tables' = '[]'::jsonb,'empty sibling branch stays empty');
select throws_ok($$select pg_temp.manage('delete_floor_element',pg_temp.ops_row('p_element_id',(select id from ops_plant)),125)$$,
  '42501',null,'cannot remove a decoration from another branch');
select throws_ok($$select pg_temp.manage('soft_delete_table',pg_temp.ops_table(),125)$$,
  '42501',null,'cannot remove a table in another branch');
select ok(pg_temp.manage('delete_floor_element',pg_temp.ops_row('p_element_id',(select id from ops_plant)))
  @> '{"ok":true}','remove local decoration');

-- Grouped tables and active orders must survive accidental overrides.
reset role;
insert into public.table_groups(id,organization_id,restaurant_id,branch_id)
  values(pg_temp.key(132),pg_temp.key(3),pg_temp.key(4),pg_temp.key(5));
insert into public.table_group_members(organization_id,restaurant_id,branch_id,group_id,table_id)
  values(pg_temp.key(3),pg_temp.key(4),pg_temp.key(5),pg_temp.key(132),(select id from ops_table));
set local role authenticated;
select throws_ok($$select pg_temp.manage('set_table_status',pg_temp.ops_table()||'{"p_status":"reserved"}')$$,
  '42501',null,'cannot override grouped table status');
create temp table ops_kiosk as select (pg_temp.manage('create_device',
    pg_temp.ops_scope()||pg_temp.ops_req()||'{"p_label":"Ops kiosk","p_device_type":"kiosk"}')->>'device_id')::uuid id;
reset role;
delete from public.table_group_members where group_id=pg_temp.key(132);
insert into public.orders(id,organization_id,restaurant_id,branch_id,device_id,order_type,table_id,status,
                          currency_code,subtotal_minor,grand_total_minor,local_operation_id)
  values(pg_temp.key(133),pg_temp.key(3),pg_temp.key(4),pg_temp.key(5),(select id from ops_kiosk),
      'dine_in',(select id from ops_table),'submitted','ILS',5000,5000,'ops-owner-test');
set local role authenticated;
select throws_ok($$select pg_temp.manage('upsert_table',pg_temp.ops_scope()||pg_temp.ops_req()
  ||jsonb_build_object('p_id',(select id from ops_table),'p_label','Ops table','p_is_active',false))$$,
  '42501',null,'cannot deactivate a table with an active order');
select throws_ok($$select pg_temp.manage('soft_delete_table',pg_temp.ops_table())$$,
  '42501',null,'cannot delete an occupied table');
reset role;
update public.orders set status='cancelled' where id=pg_temp.key(133);
set local role authenticated;
select ok(pg_temp.manage('soft_delete_table',pg_temp.ops_table()) @> '{"ok":true}','remove idle table');
select ok(pg_temp.manage('soft_delete_table_section',pg_temp.ops_row('p_section_id',(select id from ops_section)))
  @> '{"ok":true}','remove section');

-- Scoped media uses only synthetic Storage metadata and the authenticated
-- gateway. No restaurant member role or private database grants.
reset role;
insert into public.branches(id,organization_id,restaurant_id,name) values
  (pg_temp.key(7600),pg_temp.key(3),pg_temp.key(4),'Second media branch');
insert into public.menu_categories(id,organization_id,restaurant_id,name,is_active)
  values(pg_temp.key(7601),pg_temp.key(3),pg_temp.key(4),'Media category',true);
insert into public.menu_items(id,organization_id,restaurant_id,branch_id,menu_category_id,name,base_price_minor,currency_code)
  values(pg_temp.key(7602),pg_temp.key(3),pg_temp.key(4),pg_temp.key(5),pg_temp.key(7601),'Existing item',1000,'ILS'),
        (pg_temp.key(7603),pg_temp.key(3),pg_temp.key(4),pg_temp.key(7600),pg_temp.key(7601),'Other item',1000,'ILS'),
        (pg_temp.key(7604),pg_temp.key(3),pg_temp.key(4),null,pg_temp.key(7601),'Global item',1000,'ILS');
set local role authenticated;
create function pg_temp.pic(i int,b int,n int) returns text language sql immutable as $$
 select pg_temp.key(3)::text||'/'||pg_temp.key(4)::text||'/'||coalesce(pg_temp.key(b)::text,'global')
        ||'/menu_item/'||pg_temp.key(i)::text||'/'||pg_temp.key(n)::text||'.png'
$$;
create function pg_temp.photo(op text,args jsonb,branch int default 5) returns jsonb language sql as $$
 select pg_temp.manage(op,jsonb_build_object('p_organization_id',pg_temp.key(3),
                                              'p_restaurant_id',pg_temp.key(4))||args,branch)
$$;
create function pg_temp.ticket(k text,purpose text default 'original') returns jsonb language sql as $$
 select pg_temp.photo('prepare_menu_image_upload',jsonb_build_object('p_object_key',k,'p_purpose',purpose))
$$;
create function pg_temp.point_photo(k text) returns jsonb language sql as $$
 select pg_temp.photo('menu_upsert_item',jsonb_build_object(
   'p_branch_id',pg_temp.key(5),'p_id',pg_temp.key(7602),'p_menu_category_id',pg_temp.key(7601),
   'p_name','Existing item','p_base_price_minor',1000,'p_currency_code','ILS','p_is_active',true,
   'p_display_order',0,'p_item_type',null,'p_tags',null,'p_prep_minutes',null,'p_sku',null,
   'p_kitchen_note',null,'p_attributes',null,'p_description',null,'p_default_station_id',null,'p_image_path',k))
$$;
select throws_ok($$select pg_temp.ticket(pg_temp.pic(7603,7600,7610))$$,'42501',null,'no ticket for another branch');
select throws_ok($$select pg_temp.ticket(pg_temp.pic(7603,5,7610))$$,'42501',null,'cannot forge branch segment');
select throws_ok($$select pg_temp.ticket(pg_temp.pic(7602,5,7610)||'.exe')$$,'42501',null,'no malformed key');
select throws_ok($$select pg_temp.ticket(replace(pg_temp.pic(7602,5,7610),pg_temp.key(4)::text,pg_temp.key(8)::text))$$,
  '42501',null,'no ticket for sibling');
select throws_ok($$insert into storage.objects(bucket_id,name) values('menu-images',pg_temp.pic(7602,5,7610))$$,
  '42501',null,'no upload before approval');
select is(pg_temp.ticket(pg_temp.pic(7604,null,7611))->>'ok','true','global item path is supported');
select is(pg_temp.ticket(pg_temp.pic(7602,5,7610))->>'ok','true','branch item ticket');
select throws_ok($$select pg_temp.point_photo(pg_temp.pic(7602,5,7610))$$,'42501',null,'missing blob cannot be linked');
insert into storage.objects(bucket_id,name,owner_id,metadata)
  values('menu-images',pg_temp.pic(7602,5,7610),auth.uid()::text,'{"size":128,"mimetype":"image/png"}');
select is(pg_temp.point_photo(pg_temp.pic(7602,5,7610))->>'ok','true','original linked through scoped menu update');
with changed as (update storage.objects set metadata='{}' where bucket_id='menu-images' and name=pg_temp.pic(7602,5,7610) returning 1)
  select is(count(*),0::bigint,'cannot overwrite private original') from changed;
select is(pg_temp.ticket(pg_temp.pic(7602,5,7612),'cutout')->>'ok','true','cutout ticket');
insert into storage.objects(bucket_id,name,owner_id,metadata)
  values('menu-images',pg_temp.pic(7602,5,7612),auth.uid()::text,'{"size":128,"mimetype":"image/png"}');
select is(pg_temp.ticket(pg_temp.pic(7602,5,7612),'cutout')->>'ok','true','same-visit candidate retry permitted');
select throws_ok($$select pg_temp.ticket(pg_temp.pic(7602,5,7612))$$,'42501',null,'cannot repurpose a product candidate');
select throws_ok($$select pg_temp.point_photo(pg_temp.pic(7602,5,7612))$$,'42501',null,'cutout cannot replace original');
select throws_ok($$select pg_temp.photo('get_storefront_product_original_v1',jsonb_build_object('p_item_id',pg_temp.key(7602)),7600)$$,
  '42501',null,'another branch cannot read product source');
create temp table original_photo as select pg_temp.photo('get_storefront_product_original_v1',jsonb_build_object('p_item_id',pg_temp.key(7602))) j;
select is(j->>'source_key',pg_temp.pic(7602,5,7610),'current original is the private source') from original_photo;
create temp table product_choice as select pg_temp.photo('register_storefront_product_derivative_v1',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_item_id',pg_temp.key(7602),'p_original_key',j->>'source_key',
  'p_original_snapshot',j->'source_snapshot','p_candidate_key',pg_temp.pic(7602,5,7612),
  'p_treatment','cutout','p_expected_selection_version',0)) j from original_photo;
select is(j->>'ok','true','private product photo registered') from product_choice;
create temp table product_source as select pg_temp.photo('get_storefront_product_source_v1',jsonb_build_object(
  'p_derivative_id',j->>'derivative_id')) j from product_choice;
select is(j->>'source_key',pg_temp.pic(7602,5,7612),'only the separate candidate will be published') from product_source;
create temp table product_stages as select pg_temp.photo('stage_storefront_product_media_v1',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_derivative_id',c.j->>'derivative_id','p_source_key',p.j->>'source_key',
  'p_source_snapshot',p.j->'source_snapshot','p_variant','w'||size,'p_content_hash',repeat(case size when 480 then '4' else '9' end,64),
  'p_width',size,'p_height',size/2,'p_bytes',100)) j from product_choice c,product_source p,unnest(array[480,960]) size;
select is(count(*),2::bigint,'both variants staged') from product_stages where j->>'state'='staged';
select is(pg_temp.photo('select_storefront_product_derivative_v1',jsonb_build_object('p_client_request_id',gen_random_uuid(),
  'p_derivative_id',j->>'derivative_id'))->>'error','media_unavailable','incomplete publication remains invisible') from product_choice;
insert into storage.objects(bucket_id,name,owner_id,metadata)
  select 'storefront-media',j->>'object_key',auth.uid()::text,'{"size":100,"mimetype":"image/webp"}'::jsonb from product_stages;
select throws_ok($$select pg_temp.photo('finalize_storefront_product_media_v1',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_media_id',j->>'media_id'),7600) from product_stages$$,
  '42501',null,'another branch cannot finalize product photo');
create temp table finished_photos as select pg_temp.photo('finalize_storefront_product_media_v1',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_media_id',j->>'media_id')) j from product_stages;
select is(count(*),2::bigint,'both product variants published') from finished_photos where j->>'state'='published';
select is(pg_temp.photo('select_storefront_product_derivative_v1',jsonb_build_object('p_client_request_id',gen_random_uuid(),
  'p_derivative_id',j->>'derivative_id'))->>'selection_version','1','published pair selected atomically') from product_choice;
select is(pg_temp.photo('get_storefront_product_original_v1',jsonb_build_object('p_item_id',pg_temp.key(7602)))->>'source_key',
   pg_temp.pic(7602,5,7610),'publication does not alter the menu/POS original');
select is(pg_temp.ticket(pg_temp.pic(7602,5,7613))->>'ok','true','new private path prepared');
select is(public.platform_owner_set_edit(pg_temp.sid(),false)->>'editing','false','edit disabled before upload');
select throws_ok($$insert into storage.objects(bucket_id,name) values('menu-images',pg_temp.pic(7602,5,7613))$$,
  '42501',null,'closing edit mode revokes unconsumed tickets');
select is(public.platform_owner_set_edit(pg_temp.sid(),true)->>'editing','true','return to editable fixture');
select is((select count(*) from pg_catalog.pg_policies where schemaname='storage' and tablename='objects'
           and policyname like 'platform_owner_%' and cmd not in ('SELECT','INSERT')),0::bigint,
  'owner media has no update or delete policy');

-- A second visit may review a confirmed selection but cannot take over
-- another visit's tickets or registrations. Restore the enclosing fixture.
create function pg_temp.check_second_media_visit() returns boolean language plpgsql as $$
declare id2 uuid; selected_key text;
begin
  id2:=(public.platform_owner_open(pg_temp.key(3),pg_temp.key(4))->>'support_session_id')::uuid;
  if public.platform_owner_set_edit(id2,true)->>'editing' is distinct from 'true' then
    raise exception 'cannot enable new visit'; end if;
  begin
    insert into storage.objects(bucket_id,name) values('menu-images',pg_temp.pic(7602,5,7613));
    raise exception 'new visit reused a prior upload ticket';
  exception when insufficient_privilege then null; end;
  select public.platform_owner_manage(id2,pg_temp.key(5),'get_storefront_product_source_v1',jsonb_build_object(
    'p_organization_id',pg_temp.key(3),'p_restaurant_id',pg_temp.key(4),'p_derivative_id',j->>'derivative_id'))->>'source_key'
    into selected_key from product_choice;
  if selected_key is distinct from pg_temp.pic(7602,5,7612) then raise exception 'selected photo missing'; end if;
  begin
    perform public.platform_owner_manage(id2,pg_temp.key(5),'finalize_storefront_product_media_v1',jsonb_build_object(
      'p_organization_id',pg_temp.key(3),'p_restaurant_id',pg_temp.key(4),'p_client_request_id',gen_random_uuid(),
      'p_media_id',j->>'media_id')) from product_stages;
    raise exception 'new visit inherited prior publication';
  exception when insufficient_privilege then null; end;
  raise exception 'restore prior test visit' using errcode='X7601';
exception when sqlstate 'X7601' then return true;
end;
$$;
select ok(pg_temp.check_second_media_visit(),'new visit can review published selection but cannot inherit prior uploads or jobs');


select is(public.platform_owner_set_edit(pg_temp.sid(),false)->>'editing','false','lock edits');
select throws_ok($$select pg_temp.manage('menu_upsert_item',pg_temp.item_payload(1700))$$,
                  '42501',null,'relocking disables menu writes');
reset role;
select ok(exists(select 1 from public.platform_admin_audit_events
  where action='platform.owner.management.edit' and details->>'operation'='menu_upsert_item'
  and details->>'target_restaurant_id'=pg_temp.key(4)::text and details->>'branch_id'=pg_temp.key(5)::text
  and details->>'ok'='true'),'actor and target recorded on successful menu edits');
select ok(not exists(select 1 from public.platform_admin_audit_events
  where action like 'platform.owner.management.%' and details - array[
   'support_session_id','target_restaurant_id','branch_id','operation','request_id','ok'] <> '{}'::jsonb),
   'audit has no PIN, pairing code, free text or raw arguments');
select is((select count(*)::int from public.payments where organization_id=pg_temp.key(3)),0,
          'no payment written');
select is((select count(*)::int from public.memberships where app_user_id=pg_temp.key(1)),0,
          'platform owner did not acquire tenant membership');
set local role authenticated;
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000011","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000016"}';
select throws_ok($$select pg_temp.manage('list_menu',pg_temp.menu_scope())$$,
  '42501',null,'ordinary platform admin cannot borrow a visit');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000007"}';
select throws_ok($$select pg_temp.manage('list_menu',pg_temp.menu_scope())$$,
  '42501',null,'another login of the owner cannot borrow a visit');
reset role;
delete from owner_console.binding where app_user_id=pg_temp.key(1);
set local role authenticated;
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000006"}';
select throws_ok($$select pg_temp.manage('list_menu',pg_temp.menu_scope())$$,
  '42501',null,'binding revocation denies access immediately');
select * from finish();
rollback;
