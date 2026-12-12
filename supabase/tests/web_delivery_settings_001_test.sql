-- BIZBOT-WEB-DELIVERY-001. Real branch policy, synthetic data and rollback only.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path=extensions,public,pg_catalog;
set local timezone='UTC';
select no_plan();
create function pg_temp.did(label text) returns uuid language sql immutable as $$ select md5('delivery-settings-'||label)::uuid $$;
create function pg_temp.actor(label text) returns text language sql volatile as $$select set_config('request.jwt.claim.sub',pg_temp.did('auth-'||label)::text,true)$$;
insert into organizations(id,name,slug,default_currency) values(pg_temp.did('org'),'Synthetic','test-delivery-001','ILS');
insert into restaurants(id,organization_id,name,timezone) values(pg_temp.did('rest'),pg_temp.did('org'),'Synthetic','UTC');
insert into branches(id,organization_id,restaurant_id,name,timezone)
select pg_temp.did(b),pg_temp.did('org'),pg_temp.did('rest'),b,'UTC' from unnest(array['store','another']) b;
insert into menu_categories(id,organization_id,restaurant_id,name) values(pg_temp.did('cat'),pg_temp.did('org'),pg_temp.did('rest'),'Synthetic');
insert into menu_items(id,organization_id,restaurant_id,menu_category_id,name,base_price_minor,currency_code)
values(pg_temp.did('item'),pg_temp.did('org'),pg_temp.did('rest'),pg_temp.did('cat'),'Test meal',10000,'ILS');
insert into restaurant_storefront_profiles(restaurant_id,organization_id,storefront_branch_id,slug,display_name,pickup_enabled,opening_hours,is_published)
select pg_temp.did('rest'),pg_temp.did('org'),pg_temp.did('store'),'test-delivery-001','Synthetic',true,
 jsonb_build_object('weekly',(select jsonb_agg(jsonb_build_object('dow',d,'open',o,'close',c))
   from generate_series(0,6) d cross join(values('00:00','12:00'),('11:00','00:00')) w(o,c)),'exceptions','[]'::jsonb),true;
-- A second published storefront uses the same hours and pickup settings.
-- The slug and branch must determine the zone list even for anonymous readers.
insert into organizations(id,name,slug,default_currency)
values(pg_temp.did('org-b'),'Tenant B','test-delivery-002','ILS');
insert into restaurants(id,organization_id,name,timezone)
values(pg_temp.did('rest-b'),pg_temp.did('org-b'),'Restaurant B','UTC');
insert into branches(id,organization_id,restaurant_id,name,timezone)
values(pg_temp.did('store-b'),pg_temp.did('org-b'),pg_temp.did('rest-b'),'Branch B','UTC');
insert into menu_categories(id,organization_id,restaurant_id,name)
values(pg_temp.did('cat-b'),pg_temp.did('org-b'),pg_temp.did('rest-b'),'Food B');
insert into menu_items(id,organization_id,restaurant_id,menu_category_id,name,base_price_minor,currency_code)
values(pg_temp.did('item-b'),pg_temp.did('org-b'),pg_temp.did('rest-b'),pg_temp.did('cat-b'),'Meal B',5000,'ILS');
insert into restaurant_storefront_profiles(restaurant_id,organization_id,storefront_branch_id,slug,display_name,pickup_enabled,opening_hours,is_published)
select pg_temp.did('rest-b'),pg_temp.did('org-b'),pg_temp.did('store-b'),'test-delivery-002','Restaurant B',true,opening_hours,true
from restaurant_storefront_profiles where slug='test-delivery-001';
insert into auth.users(id,email) select pg_temp.did('auth-'||u),'web-delivery-'||u||'@example.test' from unnest(array['manager','cashier','owner','foreign']) u;
insert into app_users(id,email,auth_user_id) select pg_temp.did(u),'web-delivery-'||u||'@example.test',pg_temp.did('auth-'||u) from unnest(array['manager','cashier','owner','foreign']) u;
insert into memberships(id,app_user_id,organization_id,restaurant_id,branch_id,role)
select pg_temp.did(u||'-m'),pg_temp.did(u),pg_temp.did('org'),pg_temp.did('rest'),pg_temp.did(b),r from
(values('manager','store','manager'),('cashier','store','cashier'),('owner','store','restaurant_owner'),('foreign','another','restaurant_owner')) v(u,b,r);
create function pg_temp.read() returns jsonb language sql volatile as $$
select public.get_web_delivery_settings(pg_temp.did('org'),pg_temp.did('rest'),pg_temp.did('store')) $$;
create function pg_temp.write(c jsonb,p text default 'keep') returns jsonb language sql volatile as $$
 select public.set_web_delivery_settings(pg_temp.did('org'),pg_temp.did('rest'),pg_temp.did('store'),(pg_temp.read()->>'revision')::uuid,c,p) $$;
create function pg_temp.config() returns jsonb language sql immutable as $$
 select jsonb_build_object('devices_confirmed',true,'enabled',true,'starts_at',null,'ends_at',null,'zones',jsonb_build_array(
 jsonb_build_object('id',pg_temp.did('z'),'name','كفر مندا','enabled',true,'fee_minor',1000,'minimum_minor',4000,'free_from_minor',12000,'transit_minutes',15),
 jsonb_build_object('id',pg_temp.did('zz'),'name','Paused','enabled',false,'fee_minor',0,'minimum_minor',0,'free_from_minor',null,'transit_minutes',20))) $$;
select ok(not has_table_privilege('authenticated','app.web_delivery_settings','select,insert,update,delete'),'direct table access denied');
select ok(not has_function_privilege('anon','public.set_web_delivery_settings(uuid,uuid,uuid,uuid,jsonb,text)','execute'),'anonymous editing denied');
select ok(not has_function_privilege('authenticated','app.web_delivery_zones(uuid)','execute'),'public callers cannot query unpublished branches');
set local role anon;
select is(public.storefront_menu_v13('test-delivery-001')->>'ok','true','v13 anonymous menu is readable before activation');
select is(public.storefront_menu_v13('test-delivery-001')->'delivery_zones','[]'::jsonb,'default no delivery');
select is(public.storefront_menu_v13('test-delivery-001')-'delivery_zones'-'server_ts',
          public.storefront_menu_v12('test-delivery-001')-'server_ts',
          'v13 before activation preserves every v12 field except the independent read timestamp');
reset role;
select ok(not app.valid_web_delivery_zones(jsonb_build_array(pg_temp.config()#>'{zones,0}',pg_temp.config()#>'{zones,0}')),'no repeated IDs');
select ok(not app.valid_web_delivery_zones(jsonb_set(pg_temp.config()->'zones','{0,extra}','1')),'extra fields rejected');
select ok(not app.valid_web_delivery_zones(jsonb_set(pg_temp.config()->'zones','{0,fee_minor}','-1')),'negative fee rejected');
select ok(not app.valid_web_delivery_zones(jsonb_set(pg_temp.config()->'zones','{0,fee_minor}','0.2')),'fractional minor units rejected');
select ok(not app.valid_web_delivery_zones(jsonb_set(pg_temp.config()->'zones','{0,free_from_minor}','1')),'free below minimum rejected');
select ok(not app.valid_web_delivery_zones(jsonb_set(pg_temp.config()->'zones','{0,transit_minutes}','0')),'zero ETA rejected');
set local role authenticated;
select pg_temp.actor('foreign');
select is(pg_temp.read()->>'ok','false','owner of another branch cannot read');
select is(pg_temp.write(pg_temp.config())->>'ok','false','owner of another branch cannot change rates');
select pg_temp.actor('cashier');
select is(pg_temp.read()->>'ok','false','cashier cannot read configuration');
select pg_temp.actor('manager');
select is(pg_temp.write(pg_temp.config())->>'error','unauthorized','manager cannot change rates');
select pg_temp.actor('owner');
select is(pg_temp.read()->>'closed_reason','disabled','not enabled by default');
select is(pg_temp.write(pg_temp.config()-'devices_confirmed')->>'ok','false','activation requires explicit compatible tills acknowledgement');
select is(pg_temp.read()->>'enabled','false','initially off');
select is(pg_temp.write(jsonb_set(pg_temp.config(),'{zones}','[]'))->>'error','invalid_request','no opening without an active zone');
select is(pg_temp.write(pg_temp.config()||'{"starts_at":"11:00","ends_at":"11:00"}')->>'error','invalid_request','invalid hours');
select is(pg_temp.write(pg_temp.config())->>'open_now','true','owner opens service');
select is(public.set_web_delivery_settings(pg_temp.did('org'),pg_temp.did('rest'),pg_temp.did('store'),null,pg_temp.config(),'keep')->>'error','stale','concurrent stale save refused');
select is(public.storefront_menu_v12('test-delivery-001')#>>'{service,delivery_enabled}','false','old menu unchanged');
select is(public.storefront_menu_v13('test-delivery-001')#>>'{service,delivery_enabled}','true','current menu sees delivery');
select is(jsonb_array_length(public.storefront_menu_v13('test-delivery-001')->'delivery_zones'),1,'no inactive zones');
select is(public.storefront_menu_v13('test-delivery-001')#>>'{delivery_zones,0,fee_minor}','1000','public fee');
select is(public.storefront_menu_v13('test-delivery-001')#>>'{delivery_zones,0,enabled}',null,'private flags omitted');
select is(public.get_web_delivery_settings(pg_temp.did('org-b'),pg_temp.did('rest-b'),pg_temp.did('store-b'))->>'ok',
          'false','owner cannot read another restaurant delivery settings');
select is(public.set_web_delivery_settings(pg_temp.did('org-b'),pg_temp.did('rest-b'),pg_temp.did('store-b'),null,pg_temp.config(),'keep')->>'error',
          'unauthorized','owner cannot activate delivery in another tenant');
set local role anon;
select is(public.storefront_menu_v13('test-delivery-001')#>>'{delivery_zones,0,fee_minor}','1000',
          'anonymous shoppers see the active zone on its own slug');
select is(public.storefront_menu_v13('test-delivery-002')#>>'{restaurant,slug}','test-delivery-002',
          'second tenant has its own readable storefront');
select is(public.storefront_menu_v13('test-delivery-002')#>>'{service,delivery_enabled}','false',
          'active delivery in another restaurant does not activate this tenant');
select is(public.storefront_menu_v13('test-delivery-002')->'delivery_zones','[]'::jsonb,
          'second tenant never publishes the active restaurant zones');
select is(public.storefront_menu_v13('test-delivery-002')-'delivery_zones'-'server_ts',
          public.storefront_menu_v12('test-delivery-002')-'server_ts',
          'second tenant retains its own v12 projection while the first offers delivery');
set local role authenticated;
select pg_temp.actor('owner');
create function pg_temp.current_config() returns jsonb language sql volatile as $$
 select jsonb_set(pg_temp.config(),'{zones}',pg_temp.read()->'zones')
$$;
select set_config('test.original_zone',pg_temp.read()#>>'{zones,0,id}',true);
select is(pg_temp.write(jsonb_set(pg_temp.current_config(),'{zones,0,fee_minor}','1100'))#>>'{zones,0,id}',
  current_setting('test.original_zone'),'rate changes keep zone identity for price consent');
select isnt(pg_temp.write(jsonb_set(pg_temp.current_config(),'{zones,0,name}','"New Village"'))#>>'{zones,0,id}',
  current_setting('test.original_zone'),'renamed zone invalidates old checkout even at same fee');
select set_config('test.renamed_zone',pg_temp.read()#>>'{zones,0,id}',true);
select isnt(pg_temp.write(jsonb_set(pg_temp.current_config(),'{zones,0,transit_minutes}','36'))#>>'{zones,0,id}',
  current_setting('test.renamed_zone'),'changed travel estimate requires a fresh selection');
select pg_temp.actor('manager');
select is(pg_temp.write(null,'30')->>'paused','true','temporary manager pause');
select is(public.storefront_menu_v13('test-delivery-001')#>>'{service,ordering_enabled}','true','pickup continues');
select is(public.storefront_menu_v13('test-delivery-001')->'delivery_zones','[]'::jsonb,'paused delivery hidden');
select is(pg_temp.write(null,'resume')->>'open_now','true','delivery resumed');
reset role;
update restaurant_storefront_profiles set pickup_enabled=false where slug='test-delivery-001';
select is(public.storefront_menu_v13('test-delivery-001')#>>'{service,ordering_enabled}','true','delivery only accepts orders');
select is(public.storefront_menu_v12('test-delivery-001')#>>'{service,ordering_enabled}','false','old client stays closed');
update app.online_order_settings set ordering_enabled=false where branch_id=pg_temp.did('store');
select is(public.storefront_menu_v13('test-delivery-001')#>>'{service,ordering_enabled}','false','master off blocks delivery and pickup');
select is(pg_temp.read()->>'closed_reason','ordering_disabled','correct reason for closure');
update app.online_order_settings set ordering_enabled=true where branch_id=pg_temp.did('store');
update app.web_delivery_settings set starts_at=(statement_timestamp()+interval '1 hour')::time,
 ends_at=(statement_timestamp()+interval '2 hours')::time where branch_id=pg_temp.did('store');
select is(pg_temp.read()->>'closed_reason','delivery_closed','narrower window than website');
update app.web_delivery_settings set starts_at=(statement_timestamp()-interval '1 hour')::time where branch_id=pg_temp.did('store');
select is(pg_temp.read()->>'open_now','true','daily window covers current time even across midnight');
select * from finish();
rollback;
