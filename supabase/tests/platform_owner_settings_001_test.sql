-- BIZBOT-PLATFORM-OWNER-001. Synthetic tenant, JWT and Storage rows only.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path to extensions, public, pg_catalog;
select plan(80);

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
create function pg_temp.setting(op text, extras jsonb default '{}'::jsonb, branch int default 5)
returns jsonb language sql volatile as $$
 select public.platform_owner_settings(pg_temp.sid(),pg_temp.key(branch),op,
  (case
    when op='list_timezones' then '{}'::jsonb
    when op in ('list_org_structure','soft_delete_quick_note_preset') then jsonb_build_object('p_organization_id',pg_temp.key(3))
    when op like '%pos_branch_ring' then jsonb_build_object('p_branch_id',pg_temp.key(5))
    when op like '%pos_contact_settings' or op like '%web_delivery_settings' then
      jsonb_build_object('p_org',pg_temp.key(3),'p_restaurant',pg_temp.key(4),'p_branch',pg_temp.key(5))
    else jsonb_build_object('p_organization_id',pg_temp.key(3),'p_restaurant_id',pg_temp.key(4)) ||
      case when op like '%online_order_settings_v2' or op like '%branch_%' or op='set_kitchen_workflow_mode'
           then jsonb_build_object('p_branch_id',pg_temp.key(5)) else '{}'::jsonb end
   end)||extras)
$$;

select ok((j->>'active')::boolean and (j->>'platform_owner')::boolean and (j->>'read_only')::boolean
  and not (j->>'editing')::boolean and length(j->>'reason')>0 and not j?'handoff_token','automatic audited open without handoff in browser') from visit;
select is(public.platform_owner_check(pg_temp.sid(),false)->>'expires_at',(select j->>'expires_at' from visit),'checks alone do not extend the session');
select ok((public.platform_owner_check(pg_temp.sid(),true)->>'expires_at')::timestamptz>
  (select (j->>'expires_at')::timestamptz from visit),'active owner renewal');
select throws_ok($$select pg_temp.setting('set_kitchen_workflow_mode','{"p_mode":"printer_only"}')$$,'42501',null,'locked on entry');
select throws_ok($$select pg_temp.setting('get_pos_branch_ring','{}',9)$$,'42501',null,'sibling branch cannot be selected');
select throws_ok($$select pg_temp.setting('get_pos_contact_settings',jsonb_build_object('p_branch',pg_temp.key(9)))$$,
  '42501',null,'foreign branch in payload');
select throws_ok($$select pg_temp.setting('get_restaurant_receipt_logo',jsonb_build_object('p_restaurant_id',pg_temp.key(8)))$$,
  '42501',null,'foreign restaurant in payload');
select is(jsonb_array_length(pg_temp.setting('list_org_structure')->'restaurants'),1,'no sibling restaurant returned');
select is(pg_temp.setting('get_restaurant_receipt_logo')->>'can_manage','true','logo editor available');
select is(pg_temp.setting('owner_active_orders','{"p_branch_id":null,"p_cursor":null,"p_limit":1}'),
  '{"ok":true,"summary":{"total":0}}'::jsonb,'currency guard count only');
select is(public.platform_owner_set_edit(pg_temp.sid(),true)->>'editing','true','explicit unlock');
select throws_ok($$select pg_temp.setting('record_payment')$$,'42501',null,'no payment access');
select throws_ok($$select pg_temp.setting('upsert_menu_item')$$,'42501',null,'no menu writes');
select throws_ok($$select pg_temp.setting('pos_contact_owner')$$,'42501',null,'no helper access');
select throws_ok($$select pg_temp.setting('set_branch_order_edit_settings','{"p_unexpected":true}')$$,'42501',null,'unknown field');
select throws_ok($$select pg_temp.setting('update_branch_settings','{"p_status":"suspended"}')$$,'42501',null,'cannot suspend branches');
select throws_ok($$select pg_temp.setting('get_pos_branch_ring',jsonb_build_object('p_branch_id',pg_temp.key(9)))$$,
  '42501',null,'single-argument ring API also bound to branch');
select throws_ok($$select pg_temp.setting('soft_delete_quick_note_preset',jsonb_build_object('p_preset_id',pg_temp.key(124)))$$,
  '42501',null,'no unscoped preset removal');
reset role;
select is(app.actor_rank_in_scope(pg_temp.key(3),pg_temp.key(4),pg_temp.key(5)),0,'no member rank granted');
set local role authenticated;
select is(pg_temp.setting('update_branch_settings',
  jsonb_build_object('p_client_request_id',gen_random_uuid(),'p_name','Main B','p_timezone','Asia/Jerusalem'))->>'ok','true','owner: update_branch_settings');
select is(pg_temp.setting('update_restaurant_settings',
  jsonb_build_object('p_client_request_id',gen_random_uuid(),'p_name','Louza test'))->>'ok','true','owner: update_restaurant_settings');
select is(pg_temp.setting('set_restaurant_receipt_logo',
  jsonb_build_object('p_client_request_id',gen_random_uuid(),'p_logo_path',null,'p_enabled',false,'p_expected_version',0))->>'ok','true','owner: set_restaurant_receipt_logo');
select is(pg_temp.setting('set_kitchen_workflow_mode',
  '{"p_mode":"printer_only"}')->>'ok','true','owner: set_kitchen_workflow_mode');
select is(pg_temp.setting('set_branch_order_edit_settings',
  jsonb_build_object('p_client_request_id',gen_random_uuid(),'p_order_edit_enabled',true,'p_finished_food_manager_only',true))->>'ok','true','owner: set_branch_order_edit_settings');
select is(pg_temp.setting('set_branch_pos_shift_close_enabled',
  jsonb_build_object('p_client_request_id',gen_random_uuid(),'p_enabled',false))->>'ok','true','owner: set_branch_pos_shift_close_enabled');
select is(pg_temp.setting('upsert_quick_note_preset',
  jsonb_build_object('p_client_request_id',gen_random_uuid(),'p_label','Less sugar'))->>'ok','true','owner: upsert_quick_note_preset');
select is(pg_temp.setting('set_pos_branch_ring',
  '{"p_expected_revision":null,"p_mode":"device"}')->>'ok','true','owner: set_pos_branch_ring');
select is(pg_temp.setting('set_pos_contact_settings',
  '{"p_revision":null,"p_config":{"enabled":true,"language":"ar","contact_template":"أهلاً {customer}","ready_template":"{order}","dispatched_template":""}}')->>'enabled','true','owner: set_pos_contact_settings');
select is(pg_temp.setting('set_online_order_settings_v2',
  jsonb_build_object('p_client_request_id',gen_random_uuid(),'p_expected_revision',pg_temp.setting('get_online_order_settings_v2')->>'revision','p_ordering_enabled',true,'p_printing_enabled',true,'p_alerts_enabled',false))->>'ok','true','owner: set_online_order_settings_v2');
select is(pg_temp.setting('set_storefront_seo_consent_v1',
  jsonb_build_object('p_client_request_id',gen_random_uuid(),'p_expected_revision',0,'p_consent_enabled',true))->>'ok','true','owner: set_storefront_seo_consent_v1');
select is(pg_temp.setting('set_restaurant_storefront_profile',
  jsonb_build_object('p_client_request_id',gen_random_uuid(),'p_expected_version',0,'p_patch',jsonb_build_object('slug','owner-test-louza','display_name','Louza','storefront_branch_id',pg_temp.key(5))))->>'ok','true','owner: set_restaurant_storefront_profile');
select is(pg_temp.setting('set_web_delivery_settings',
  jsonb_build_object('p_revision',pg_temp.setting('get_web_delivery_settings')->>'revision','p_pause','keep','p_config',jsonb_build_object(
   'devices_confirmed',true,'enabled',true,'starts_at',null,'ends_at',null,'zones',jsonb_build_array(
    jsonb_build_object('id',gen_random_uuid(),'name','West','enabled',true,'fee_minor',1000,'minimum_minor',4000,'free_from_minor',12000,'transit_minutes',15)))))->>'ok','true','owner: set_web_delivery_settings');
select is(pg_temp.setting('list_org_structure')->>'ok','true','read: list_org_structure');
select is(pg_temp.setting('list_timezones')->>'ok','true','read: list_timezones');
select is(pg_temp.setting('get_restaurant_receipt_logo')->>'ok','true','read: get_restaurant_receipt_logo');
select is(pg_temp.setting('get_branch_kitchen_workflow_mode')->>'ok','true','read: get_branch_kitchen_workflow_mode');
select is(pg_temp.setting('get_branch_order_edit_settings')->>'ok','true','read: get_branch_order_edit_settings');
select is(pg_temp.setting('get_branch_pos_shift_close_enabled')->>'ok','true','read: get_branch_pos_shift_close_enabled');
select is(pg_temp.setting('list_quick_note_presets')->>'ok','true','read: list_quick_note_presets');
select is(pg_temp.setting('get_pos_branch_ring')->>'ok','true','read: get_pos_branch_ring');
select is(pg_temp.setting('get_pos_contact_settings')->>'enabled','true','read: get_pos_contact_settings');
select is(pg_temp.setting('get_web_delivery_settings')->>'ok','true','read: get_web_delivery_settings');
select is(pg_temp.setting('get_online_order_settings_v2')->>'ok','true','read: get_online_order_settings_v2');
select is(pg_temp.setting('get_storefront_seo_consent_v1')->>'ok','true','read: get_storefront_seo_consent_v1');
select is(pg_temp.setting('get_restaurant_storefront_profile')->>'ok','true','read: get_restaurant_storefront_profile');
select is(pg_temp.setting('get_restaurant_storefront_content_v7')->>'ok','true','read: get_restaurant_storefront_content_v7');
select is(pg_temp.setting('list_storefront_content_media_v2')->>'ok','true','read: list_storefront_content_media_v2');
select is(pg_temp.setting('list_storefront_welcome_videos_v1')->>'ok','true','read: list_storefront_welcome_videos_v1');
select is(pg_temp.setting('list_storefront_media')->>'ok','true','read: list_storefront_media');
select is(pg_temp.setting('list_org_structure')#>>'{restaurants,0,branches,0,name}','Main B','read back saved branch');
select is(pg_temp.setting('get_pos_branch_ring')->>'mode','device','read back saved mode');
select is(pg_temp.setting('get_pos_contact_settings')->>'contact_template','أهلاً {customer}','read back saved WhatsApp template');
select is(pg_temp.setting('get_web_delivery_settings')#>>'{zones,0,name}','West','read back delivery');
select is(pg_temp.setting('get_online_order_settings_v2')->>'alerts_enabled','false','read back alerts');
select is(pg_temp.setting('get_storefront_seo_consent_v1')->>'consent_enabled','true','read back privacy');
select is(public.platform_owner_set_edit(pg_temp.sid(),false)->>'editing','false','relock');
select throws_ok($$select pg_temp.setting('set_kitchen_workflow_mode','{"p_mode":"kds"}')$$,'42501',null,'server refuses after relock');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000007"}';
select throws_ok('select public.platform_owner_check(pg_temp.sid(),true)','42501',null,'different login cannot renew');
select throws_ok('select public.platform_owner_set_edit(pg_temp.sid(),true)','42501',null,'different login cannot edit');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000006"}';
reset role;
select is((select count(*) from public.memberships where app_user_id=pg_temp.key(1)),0::bigint,'no membership created');
select is((select count(*) from public.platform_admin_audit_events where actor_app_user_id=pg_temp.key(1)
  and action='platform.owner.settings.edit' and details->>'ok'='true' and details->>'support_session_id'=pg_temp.sid()::text),
  13::bigint,'successful writes audited under real operator');
select ok(not exists(select 1 from public.platform_admin_audit_events where action like 'platform.owner.%'
and details::text like '%{customer}%'),'audit excludes template contents');
update public.platform_admin_grants set status='suspended' where id=pg_temp.key(2);
set local role authenticated;
select throws_ok('select public.platform_owner_check(pg_temp.sid(),true)','42501',null,'suspended grant immediately denied');
reset role;
update public.platform_admin_grants set status='active' where id=pg_temp.key(2);
update auth.mfa_factors set status='unverified' where user_id=pg_temp.key(1);
set local role authenticated;
select throws_ok('select public.platform_owner_set_edit(pg_temp.sid(),true)','42501',null,'removed factor revokes access');
reset role;
update auth.mfa_factors set status='verified' where user_id=pg_temp.key(1);
update auth.users set banned_until=now()+interval '1 hour' where id=pg_temp.key(1);
set local role authenticated;
select is(public.platform_owner_capability()->>'platform_owner','false','banned login has no capability');
reset role;
update auth.users set banned_until=null where id=pg_temp.key(1);
update public.platform_support_sessions set expires_at=now()-interval '1 second' where id=pg_temp.sid();
set local role authenticated;
select throws_ok('select public.platform_owner_check(pg_temp.sid(),true)','42501',null,'idle session cannot be revived');
select throws_ok('select public.platform_owner_set_edit(pg_temp.sid(),true)','42501',null,'cannot edit after expiry');
create temp table reopened as select (public.platform_owner_open(pg_temp.key(3),pg_temp.key(4))->>'support_session_id')::uuid id;
select throws_ok('select public.platform_owner_check(pg_temp.sid(),true)','42501',null,'old tab cannot renew newer visit');
select is(public.platform_support_end((select id from reopened))->>'ended','true','return to admin ends owner visit');
select throws_ok('select public.platform_owner_check((select id from reopened),true)','42501',null,'no renewal after return');
reset role;
delete from auth.sessions where id=pg_temp.key(6);
set local role authenticated;
select is(public.platform_owner_capability()->>'platform_owner','false','signed out login cannot reopen');
select * from finish();
rollback;
