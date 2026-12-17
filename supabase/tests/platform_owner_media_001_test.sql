-- BIZBOT-PLATFORM-OWNER-001. Synthetic tenant, JWT and Storage rows only.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path to extensions, public, pg_catalog;
select plan(46);

insert into auth.users (id,email) values ('f6030000-0000-0000-0000-000000000001','owner-media@example.test');
insert into auth.mfa_factors(id,user_id,factor_type,status,created_at,updated_at)
  values ('f6030000-0000-0000-0000-00000000000f','f6030000-0000-0000-0000-000000000001','totp','verified',now(),now());
insert into auth.sessions(id,user_id,aal,factor_id,created_at,updated_at) values
  ('f6030000-0000-0000-0000-000000000006','f6030000-0000-0000-0000-000000000001','aal2','f6030000-0000-0000-0000-00000000000f',now(),now()),
  ('f6030000-0000-0000-0000-000000000007','f6030000-0000-0000-0000-000000000001','aal2','f6030000-0000-0000-0000-00000000000f',now(),now());
insert into app_users (id,auth_user_id,email,is_active) values ('f6030000-0000-0000-0000-000000000001','f6030000-0000-0000-0000-000000000001','owner-media@example.test',true);
insert into platform_admin_grants (id,app_user_id,status,granted_by) values ('f6030000-0000-0000-0000-000000000002','f6030000-0000-0000-0000-000000000001','active','f6030000-0000-0000-0000-000000000001');
insert into owner_console.binding(grant_id,app_user_id,auth_user_id) values ('f6030000-0000-0000-0000-000000000002','f6030000-0000-0000-0000-000000000001','f6030000-0000-0000-0000-000000000001');
insert into organizations(id,name,slug,default_currency,status) values ('f6030000-0000-0000-0000-000000000003','Group','owner-media-test','ILS','active');
insert into restaurants(id,organization_id,name,timezone) values
  ('f6030000-0000-0000-0000-000000000004','f6030000-0000-0000-0000-000000000003','Demo','Asia/Jerusalem'),
  ('f6030000-0000-0000-0000-000000000008','f6030000-0000-0000-0000-000000000003','Sibling','Asia/Jerusalem');
insert into branches(id,organization_id,restaurant_id,name) values ('f6030000-0000-0000-0000-000000000005','f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','Main');

insert into branches(id,organization_id,restaurant_id,name) values ('f6030000-0000-0000-0000-000000000010','f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','Second');
insert into public.restaurant_storefront_profiles(organization_id,restaurant_id,storefront_branch_id,slug,display_name)
  values ('f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','f6030000-0000-0000-0000-000000000005','owner-media-test','Demo');

-- One staged logo, a menu item publication, and a second restaurant in the same organization.
create temp table paths as select
  'f6030000-0000-0000-0000-000000000003/f6030000-0000-0000-0000-000000000004/logo/f6030000-0000-0000-0000-00000000000a.png'::text logo,
  'f6030000-0000-0000-0000-000000000003/f6030000-0000-0000-0000-000000000008/logo/f6030000-0000-0000-0000-00000000000a.png'::text sibling,
  'f6030000-0000-0000-0000-000000000003/f6030000-0000-0000-0000-000000000004/f6030000-0000-0000-0000-00000000000a.mp4'::text video,
  'f6030000-0000-0000-0000-000000000003/f6030000-0000-0000-0000-000000000004/global/menu_item/f6030000-0000-0000-0000-00000000000a/f6030000-0000-0000-0000-00000000000b.jpg'::text item,
  app.storefront_media_prefix('f6030000-0000-0000-0000-000000000004') || '/' || repeat('a',64) || '.webp' staged,
  app.storefront_media_prefix('f6030000-0000-0000-0000-000000000004') || '/' || repeat('b',64) || '.webp' item_key,
  app.storefront_media_prefix('f6030000-0000-0000-0000-000000000008') || '/' || repeat('c',64) || '.webp' sibling_key,
  app.storefront_media_prefix('f6030000-0000-0000-0000-000000000004') || '/' || repeat('d',64) || '.mp4' staged_video;
grant select on pg_temp.paths to authenticated;
insert into menu_categories(id,organization_id,restaurant_id,name,is_active)
  values ('f6030000-0000-0000-0000-000000000009','f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','Test',true);
insert into menu_items(id,organization_id,restaurant_id,menu_category_id,name,base_price_minor,currency_code,image_path)
  select 'f6030000-0000-0000-0000-00000000000a','f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004',
         'f6030000-0000-0000-0000-000000000009','Existing item',1000,'ILS',item from paths;
insert into storage.objects(bucket_id,name,metadata) select 'menu-images',item,'{"size":100,"mimetype":"image/jpeg"}'::jsonb from paths;
insert into public.storefront_media(id,organization_id,restaurant_id,source_bucket,source_key,
  variant,content_hash,object_key,width,height,bytes)
  select 'f6030000-0000-0000-0000-00000000000a'::uuid,'f6030000-0000-0000-0000-000000000003'::uuid,'f6030000-0000-0000-0000-000000000004'::uuid,'restaurant-logos',logo,'w480',repeat('a',64),staged,100,100,100 from paths
  union all select 'f6030000-0000-0000-0000-00000000000b','f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','menu-images',item,'w480',repeat('b',64),item_key,100,100,100 from paths
  union all select 'f6030000-0000-0000-0000-00000000000c','f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000008','restaurant-logos',sibling,'w480',repeat('c',64),sibling_key,100,100,100 from paths;
insert into app.storefront_welcome_video_media(organization_id,restaurant_id,request_id,created_by,
  source_key,content_hash,object_key,width,height,duration_ms,bytes)
  select 'f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','f6030000-0000-0000-0000-00000000000d','f6030000-0000-0000-0000-000000000001',video,repeat('d',64),staged_video,100,100,1000,100 from paths;

select ok(owner_console.check_media('f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','stage_storefront_media',
  jsonb_build_object('p_source_bucket','restaurant-logos','p_variant','w960','p_source_key',logo)),
  'editorial hero is allowed') from paths;
select ok(not owner_console.check_media('f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','stage_storefront_media',
  jsonb_build_object('p_source_bucket','restaurant-logos','p_variant','w960','p_source_key',sibling)),
  'cannot stage a sibling original') from paths;
select ok(not owner_console.check_media('f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','stage_storefront_media',
  jsonb_build_object('p_source_bucket','menu-images','p_variant','w480','p_source_key',item)),
  'no item publication without snapshot') from paths;
select ok(owner_console.check_media('f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','finalize_storefront_media',
  '{"p_media_id":"f6030000-0000-0000-0000-00000000000a"}'),'can finalize the in-scope logo');
select ok(not owner_console.check_media('f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','retract_storefront_media',
  '{"p_media_id":"f6030000-0000-0000-0000-00000000000b"}'),'no item retraction');
select ok(not owner_console.check_media('f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004','cancel_storefront_media',
  '{"p_media_id":"f6030000-0000-0000-0000-00000000000c"}'),'cannot cancel a sibling publication');

set local role authenticated;
set local request.jwt.claim.sub = 'f6030000-0000-0000-0000-000000000001';
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000006"}';
select ok(not app.platform_owner_media_access('restaurant-logos',logo,false),'no visit, no logo read') from paths;
create temp table visit as select (public.platform_owner_open('f6030000-0000-0000-0000-000000000003','f6030000-0000-0000-0000-000000000004')->>'support_session_id')::uuid id;
select throws_ok($$insert into storage.objects(bucket_id,name) select 'restaurant-logos',logo from paths$$,
  '42501',null,'default read-only visit cannot upload');
select ok((public.platform_owner_set_edit(id,true)->>'editing')::boolean,'explicit edit enabled') from visit;
select lives_ok($$insert into storage.objects(bucket_id,name) select 'restaurant-logos',logo from paths$$,
  'new private logo uploaded');
select is((select count(*) from storage.objects o,paths p where o.bucket_id='restaurant-logos' and o.name=p.logo),1::bigint,
  'current logo can be read');
select throws_ok($$insert into storage.objects(bucket_id,name) select 'restaurant-logos',sibling from paths$$,
  '42501',null,'no sibling uploads');
select throws_ok($$insert into storage.objects(bucket_id,name) select 'menu-images',replace(item,'00b.jpg','00c.jpg') from paths$$,
  '42501',null,'no menu uploads');
select throws_ok($$insert into storage.objects(bucket_id,name) select 'restaurant-logos',logo||'.exe' from paths$$,
  '42501',null,'invalid original path rejected');
select lives_ok($$insert into storage.objects(bucket_id,name) select 'storefront-media',staged from paths$$,
  'registered logo object accepted');
select throws_ok($$insert into storage.objects(bucket_id,name) select 'storefront-media',item_key from paths$$,
  '42501',null,'no derivative without active source snapshot');
select throws_ok($$insert into storage.objects(bucket_id,name) select 'storefront-media',sibling_key from paths$$,
  '42501',null,'registered sibling object rejected');
select throws_ok($$insert into storage.objects(bucket_id,name) select 'storefront-media',replace(staged,repeat('a',64),repeat('e',64)) from paths$$,
  '42501',null,'unregistered public derivative rejected');
select lives_ok($$insert into storage.objects(bucket_id,name,metadata) select 'storefront-welcome-video-originals',video,'{"size":100,"mimetype":"video/mp4"}'::jsonb from paths$$,
  'private welcome video original accepted');
select lives_ok($$insert into storage.objects(bucket_id,name) select 'storefront-welcome-videos',staged_video from paths$$,
  'registered welcome video accepted');
select throws_ok($$insert into storage.objects(bucket_id,name) select 'storefront-welcome-videos',replace(staged_video,repeat('d',64),repeat('e',64)) from paths$$,
  '42501',null,'unregistered video rejected');
-- Exercise the actual publisher gateway and the staged object policies
-- together under the caller's JWT, without tenant membership.
create function pg_temp.media_rpc(op text,args jsonb default '{}') returns jsonb language sql as $$
  select public.platform_owner_settings((select id from visit),'f6030000-0000-0000-0000-000000000005',op,
    jsonb_build_object('p_organization_id','f6030000-0000-0000-0000-000000000003',
                       'p_restaurant_id','f6030000-0000-0000-0000-000000000004')||args)
$$;
select is(pg_temp.media_rpc('set_restaurant_receipt_logo',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_logo_path',logo,'p_enabled',true,'p_expected_version',0))->>'ok',
  'true','receipt logo pointer saved via gateway') from paths;
select is(pg_temp.media_rpc('get_restaurant_receipt_logo')->>'receipt_logo_path',logo,'receipt logo pointer readable') from paths;
select is(pg_temp.media_rpc('list_storefront_media')->>'ok','true','publisher preflight');
select throws_ok($$select pg_temp.media_rpc('finalize_storefront_media',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_media_id','f6030000-0000-0000-0000-00000000000b'))$$,
  '42501',null,'gateway rejects item rows lacking a current snapshot');
create temp table item_source as select pg_temp.media_rpc('get_storefront_item_source',jsonb_build_object('p_source_key',item)) j from paths;
select is(j->>'ok','true','existing item source is eligible for publication') from item_source;
select is((select count(*) from storage.objects o,paths p where o.bucket_id='menu-images' and o.name=p.item),
  1::bigint,'only a current item source can be read while editing');
create temp table item_stage as select pg_temp.media_rpc('stage_storefront_media',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_source_bucket','menu-images','p_source_key',item,'p_source_snapshot',j->'source_snapshot',
  'p_variant','w480','p_content_hash',repeat('2',64),'p_width',480,'p_height',240,'p_bytes',100)) j from item_source,paths;
select is(j->>'state','staged','existing item public derivative staged') from item_stage;
insert into storage.objects(bucket_id,name,metadata) select 'storefront-media',j->>'object_key','{"size":100,"mimetype":"image/webp"}'::jsonb from item_stage;
select is(pg_temp.media_rpc('finalize_storefront_media',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_media_id',j->>'media_id'))->>'ok','true','existing item derivative published') from item_stage;
select throws_ok($$select pg_temp.media_rpc('retract_storefront_media',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_media_id',j->>'media_id')) from item_stage$$,
  '42501',null,'no item retraction in settings');
create temp table hero_stage as select pg_temp.media_rpc('stage_storefront_media',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_source_bucket','restaurant-logos','p_source_key',logo,'p_variant','w960',
  'p_content_hash',repeat('e',64),'p_width',960,'p_height',480,'p_bytes',100)) j from paths;
select is(j->>'state','staged','hero staged') from hero_stage;
insert into storage.objects(bucket_id,name,metadata) select 'storefront-media',j->>'object_key','{"size":100,"mimetype":"image/webp"}'::jsonb from hero_stage;
select is(pg_temp.media_rpc('finalize_storefront_media',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_media_id',j->>'media_id'))->>'ok','true','hero published') from hero_stage;
create temp table background_source as select pg_temp.media_rpc('get_storefront_background_source_v1',jsonb_build_object(
  'p_branch_id','f6030000-0000-0000-0000-000000000005','p_base_media_id',j->>'media_id')) j from hero_stage;
select is(j->>'ok','true','published hero eligible for a larger background') from background_source;
create temp table background_stage as select pg_temp.media_rpc('stage_storefront_background_variant_v1',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_branch_id','f6030000-0000-0000-0000-000000000005',
  'p_base_media_id',j->>'base_media_id','p_source_snapshot',j->'source_snapshot','p_expected_base_hash',j->>'base_hash',
  'p_content_hash',repeat('f',64),'p_width',1920,'p_height',960,'p_bytes',200)) j from background_source;
select is(j->>'ok','true','larger background staged') from background_stage;
insert into storage.objects(bucket_id,name,metadata) select 'storefront-media',j->>'object_key','{"size":200,"mimetype":"image/webp"}'::jsonb from background_stage;
select throws_ok($$select public.platform_owner_settings((select id from visit),'f6030000-0000-0000-0000-000000000010',
  'finalize_storefront_background_variant_v1',jsonb_build_object(
  'p_organization_id','f6030000-0000-0000-0000-000000000003','p_restaurant_id','f6030000-0000-0000-0000-000000000004',
  'p_client_request_id',gen_random_uuid(),'p_variant_id',j->>'variant_id')) from background_stage$$,
  '42501',null,'same restaurant, wrong branch cannot finalize background');
select is(pg_temp.media_rpc('finalize_storefront_background_variant_v1',jsonb_build_object(
  'p_client_request_id',gen_random_uuid(),'p_variant_id',j->>'variant_id'))->>'ok','true','background published') from background_stage;
create temp table video_stage as select pg_temp.media_rpc('register_storefront_welcome_video_v1',jsonb_build_object(
  'p_request_id','f6030000-0000-0000-0000-00000000000e','p_source_key',video,'p_duration_ms',2000,
  'p_content_hash',repeat('1',64),'p_width',1280,'p_height',720,'p_bytes',100)) j from paths;
select is(j->>'ok','true','welcome video registered') from video_stage;
insert into storage.objects(bucket_id,name,metadata) select 'storefront-welcome-videos',j#>>'{media,object_key}','{"size":100,"mimetype":"video/mp4"}'::jsonb from video_stage;
select is(pg_temp.media_rpc('publish_storefront_welcome_video_v1',jsonb_build_object(
  'p_request_id','f6030000-0000-0000-0000-00000000000e','p_media_id',j#>>'{media,id}'))#>>'{media,published}',
  'true','welcome video published') from video_stage;

with updated as (update storage.objects o set metadata='{}' where bucket_id='restaurant-logos' and name=(select logo from paths) returning 1)
  select is(count(*),0::bigint,'no overwrite') from updated;
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000007"}';
select is((select count(*) from storage.objects o,paths p where o.bucket_id='restaurant-logos' and o.name=p.logo),
  0::bigint,'another JWT session cannot read the original');
set local request.jwt.claims = '{"sub":"f6030000-0000-0000-0000-000000000001","aal":"aal2","session_id":"f6030000-0000-0000-0000-000000000006"}';
select ok(not (public.platform_owner_set_edit(id,false)->>'editing')::boolean,'edit disabled') from visit;
select ok(not app.platform_owner_media_access('restaurant-logos',logo,true),'upload permission removed') from paths;
select is((select count(*) from storage.objects o,paths p where o.bucket_id='menu-images' and o.name=p.item),
  0::bigint,'item original unavailable without edit');
select ok(app.platform_owner_media_access('restaurant-logos',logo,false),'read-only receipt preview still available') from paths;
select ok((public.platform_support_end(id)->>'ended')::boolean,'visit ended') from visit;
select is((select count(*) from storage.objects o,paths p where o.bucket_id='restaurant-logos' and o.name=p.logo),
  0::bigint,'no read after ending visit');
select * from finish();
rollback;
