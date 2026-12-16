-- BIZBOT-ADMIN-HUB-DB-001. Offline fixtures only. All rows roll back.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = extensions,public,pg_catalog;
set local timezone = 'UTC';
select no_plan();

create function pg_temp.f(label text) returns uuid language sql immutable as $$
  select md5('admin-hub/' || label)::uuid;
$$;

create temp table sites as
  select pg_temp.f(tenant) org, pg_temp.f('restaurant/'||tenant) rest, pg_temp.f(site) branch,
         pg_temp.f('device/'||site) device, pg_temp.f('session/'||site) sess, tenant, site, kind, zone
    from (values ('alpha','north','pos','Pacific/Kiritimati'), ('alpha','south','kds','America/Los_Angeles'),
                 ('beta','foreign','kiosk','UTC')) s(tenant,site,kind,zone);
insert into organizations(id,name,slug,default_currency)
  select distinct org,tenant,'admin-hub-'||tenant,'ILS' from sites;
insert into restaurants(id,organization_id,name,currency_override,timezone,status)
  select distinct rest,org,tenant,case when tenant='beta' then 'USD' end,'UTC',
    case when tenant='beta' then 'suspended' else 'active' end from sites;
insert into branches(id,organization_id,restaurant_id,name,timezone)
  select branch,org,rest,site,zone from sites;
insert into organization_subscriptions(organization_id,plan_code,status,current_period_end)
  values(pg_temp.f('alpha'),'basic','trialing',now()+interval '3 days');

insert into auth.users(id,email) select pg_temp.f(u),u||'@example.test' from unnest(array['operator','tenant']) u;
insert into app_users(id,auth_user_id,email)
  select pg_temp.f(u),pg_temp.f(u),u||'@example.test' from unnest(array['operator','tenant']) u;
insert into platform_admin_grants(app_user_id,status,granted_by)
  values(pg_temp.f('operator'),'active',pg_temp.f('operator'));
insert into memberships(id,app_user_id,organization_id,role)
  values(pg_temp.f('membership'),pg_temp.f('tenant'),pg_temp.f('alpha'),'org_owner');
insert into devices(id,organization_id,restaurant_id,branch_id,device_type,label,last_seen_at)
  select device,org,rest,branch,kind,site,now()-interval '1 hour' from sites;
insert into devices(organization_id,restaurant_id,branch_id,device_type,label,deleted_at)
  select org,rest,branch,kind,'hidden device',now() from sites;
insert into device_pairings(id,organization_id,restaurant_id,branch_id,device_id,status)
  select pg_temp.f('pair/'||site),org,rest,branch,device,'active' from sites;
insert into device_sessions(id,organization_id,restaurant_id,branch_id,device_id,device_pairing_id,expires_at)
  select sess,org,rest,branch,device,pg_temp.f('pair/'||site),now()+interval '1 day' from sites;
insert into app.device_build_reports(organization_id,restaurant_id,branch_id,device_id,device_session_id,build_number)
  select org,rest,branch,device,sess,104 from sites where site='north';

insert into employee_profiles(id,organization_id,app_user_id,membership_id,display_name)
  values(pg_temp.f('employee'),pg_temp.f('alpha'),pg_temp.f('tenant'),pg_temp.f('membership'),'Private employee');
insert into pin_sessions(id,organization_id,restaurant_id,branch_id,device_session_id,
                         employee_profile_id,resolved_membership_id,expires_at)
  select pg_temp.f('pin'),org,rest,branch,sess,pg_temp.f('employee'),pg_temp.f('membership'),now()+interval '1 hour'
    from sites where site='north';
insert into orders(organization_id,restaurant_id,branch_id,device_id,pin_session_id,
                   opened_by_employee_profile_id,resolved_membership_id,order_type,status,currency_code,
                   subtotal_minor,discount_total_minor,grand_total_minor,local_operation_id,created_at)
  select org,rest,branch,device,pg_temp.f('pin'),pg_temp.f('employee'),pg_temp.f('membership'),
         'takeaway',state,'ILS',1000,100,900,'admin-hub-'||n,
         (((now() at time zone zone)::date-age_days)+time '00:01') at time zone zone
    from sites cross join (values(1,0,'submitted'),(2,1,'completed'),(3,1,'voided'),(4,7,'completed')) o(n,age_days,state)
   where site='north';

-- Two overlapping overnight windows cover all 24 hours on all days.
insert into web_order_channel_settings(organization_id,restaurant_id,branch_id,submission_enabled)
  select org,rest,branch,true from sites where site='north';
insert into restaurant_storefront_profiles(organization_id,restaurant_id,storefront_branch_id,
                                           slug,display_name,is_published,pickup_enabled,opening_hours)
  select org,rest,branch,'admin-hub-north','North menu',true,true,
    (select jsonb_build_object('weekly',jsonb_agg(jsonb_build_object('dow',i,'open',op,'close',cl)))
       from generate_series(0,6) i cross join (values('00:00','12:00'),('12:00','00:00')) t(op,cl))
    from sites where site='north';

insert into web_order_requests(organization_id,restaurant_id,branch_id,client_request_id,status_token_hash,
  payload_hash,customer_name,customer_phone,priced_items,currency_code,subtotal_minor,tax_total_minor,
  grand_total_minor,created_at,expires_at,status_until)
  select org,rest,branch,pg_temp.f('pending/'||age_min),repeat('a',64),repeat('b',64),
    'Private customer','+10000000001','[{}]'::jsonb,'ILS',1000,0,1000,
    now()-make_interval(mins=>age_min),now()+make_interval(mins=>15-age_min),now()+interval '1 hour'
    from sites cross join (values(1),(11),(16)) q(age_min) where site='north';

-- Synthetic authorization only. Nothing is sent to an external service.
insert into app.pos_order_alert_settings(enabled,reason,operator_reference)
  values(true,'Synthetic admin fixture','ADMIN-HUB-LOCAL');
insert into app.pos_order_alert_installation_owners(installation_id,organization_id,restaurant_id,branch_id,device_id)
  select pg_temp.f('installation'),org,rest,branch,device from sites where site='north';
insert into app.pos_order_alert_registrations(installation_id,setting_revision,organization_id,restaurant_id,branch_id,
  device_id,device_session_id,pin_session_id,employee_profile_id,resolved_membership_id,fcm_token,token_hash,
  status_secret_hash,authority_expires_at)
  select pg_temp.f('installation'),(select max(revision) from app.pos_order_alert_settings),org,rest,branch,device,sess,
         pg_temp.f('pin'),pg_temp.f('employee'),pg_temp.f('membership'),'synthetic-admin-only-inert-registration',
         repeat('d',64),repeat('e',64),now()+interval '1 hour'
    from sites where site='north';

select ok(not has_function_privilege('anon','public.platform_admin_operations(text,integer,integer,integer)','EXECUTE'),
          'anonymous has no public execute');
select ok(not has_function_privilege('anon','app.platform_admin_operations(text,integer,integer,integer)','EXECUTE'),
          'anonymous has no private execute');
select ok(not has_function_privilege('service_role','public.platform_admin_operations(text,integer,integer,integer)','EXECUTE'),
          'service role cannot invoke admin read');

set local role authenticated;
select set_config('request.jwt.claim.sub',pg_temp.f('tenant')::text,true) is not null as _;
set local request.jwt.claims = '{"aal":"aal2"}';
select throws_ok($$select public.platform_admin_operations('probe')$$,'42501',null,'org owner with MFA denied');
select throws_ok($$select app.platform_admin_operations('probe')$$,'42501',null,'private path also denies tenant');
select set_config('request.jwt.claim.sub',pg_temp.f('operator')::text,true) is not null as _;
set local request.jwt.claims = '{"aal":"aal1"}';
select throws_ok($$select public.platform_admin_operations('probe')$$,'42501',null,'MFA required');
set local request.jwt.claims = '{"aal":"aal2"}';
select throws_ok($$select public.platform_admin_operations('   ')$$,'42501',null,'reason required');
select throws_ok($$select public.platform_admin_operations('probe',0)$$,'22023',null,'unknown period refused');
select throws_ok($$select public.platform_admin_operations('probe',1,-1)$$,'22023',null,'negative offset refused');
select throws_ok($$select public.platform_admin_operations('probe',7,0,101)$$,'22023',null,'oversized page refused');
create temp table snap as select public.platform_admin_operations('operations test') v;
select isnt(current_setting('app.platform_report_read',true),'on','report authority marker cleared');
reset role;
select is((select count(*) from platform_admin_audit_events
    where action='platform.operations.read' and actor_app_user_id=pg_temp.f('operator')
      and reason='operations test' and details='{"days":7,"offset":0,"limit":50}'::jsonb),1::bigint,
    'attributed audit record with exact scope');
create temp table entries as select r from snap, jsonb_array_elements(v->'restaurants') r;
create temp table places as select r->>'restaurant_name' tenant,b from entries,jsonb_array_elements(r->'branches') b;
select is((select v->>'total' from snap),'2','includes suspended restaurants');
select is((select r->>'currency_code' from entries where r->>'restaurant_name'='beta'),'USD','effective currency');
select is((select r->'plan_code' from entries where r->>'restaurant_name'='beta'),'null'::jsonb,'no implied plan');
select is((select r->>'subscription_status' from entries where r->>'restaurant_name'='alpha'),'trialing','trial status');
select is((select r->'daily_orders' from entries where r->>'restaurant_name'='alpha'),
          '[0,0,0,0,0,1,1]'::jsonb,'local branch dates, counted orders only');
select is((select r->>'revenue_minor' from entries where r->>'restaurant_name'='alpha'),'1800','net excludes void and outside range');
select is((select r->>'orders_count' from entries where r->>'restaurant_name'='alpha'),'2','owner count');
select is((select (r->>'last_order_at')::timestamptz from entries where r->>'restaurant_name'='alpha'),
          (select created_at from orders where local_operation_id='admin-hub-1'),'latest counted order');
select is((select r->'last_order_at' from entries where r->>'restaurant_name'='beta'),'null'::jsonb,'no order is null');
select ok((select bool_and(jsonb_typeof(b->k)='boolean') from places
  cross join unnest(array['published','ordering_enabled','alerts_enabled','delivery_enabled','open_now']) k),
  'including unpublished branches, service flags are always boolean');
select is((select b->>'slug' from places where b->>'branch_name'='north'),'admin-hub-north','published menu slug');
select is((select b->>'open_now' from places where b->>'branch_name'='north'),'true','ordering open for published pickup');
select is((select count(*) from places where b->>'open_now'='true'),1::bigint,'sibling and foreign branch not open');
select is((select b->>'pending_count' from places where b->>'branch_name'='north'),'2','excludes expired requests even before cleanup');
select is((select b->>'stalled_count' from places where b->>'branch_name'='north'),'1','only unexpired requests older than ten minutes');
select ok((select bool_and(b->>'pending_count'='0') from places where b->>'branch_name'<>'north'),'no sibling request leakage');
select ok((select bool_and(jsonb_array_length(b->'devices')=1 and b#>>'{devices,0,label}'=b->>'branch_name') from places),
          'device lists constrained to their own branch, with tombstones excluded');
select is((select b#>>'{devices,0,version}' from places where b->>'branch_name'='north'),'104','build from confirmed session');
select is((select b#>>'{devices,0,alerts_ready}' from places where b->>'branch_name'='north'),'true','authorized POS registration');
select ok((select bool_and(b#>>'{devices,0,alerts_ready}'='false' and b#>'{devices,0,version}'='null'::jsonb)
           from places where b->>'branch_name'<>'north'),'no invented version or alert eligibility for KDS and kiosk');
select ok((select v::text !~* 'private|token|credential|installation|session|customer|phone|email|[+]10000000001|synthetic-admin|employee|priced_items' from snap),
          'no identity, secrets, registration or order details');

update restaurant_storefront_profiles set paused_until=now()+interval '1 hour' where slug='admin-hub-north';
update device_sessions set revoked_at=now() where id=pg_temp.f('session/north');
set local role authenticated;
create temp table changed as select public.platform_admin_operations('paused',1) v;
reset role;
create temp table north as
  select r,b from changed,jsonb_array_elements(v->'restaurants') r,jsonb_array_elements(r->'branches') b
  where b->>'branch_name'='north';
select is((select b->>'open_now' from north),'false','pause closes admission');
select is((select b#>'{devices,0,version}' from north),'null'::jsonb,'revoked session loses build attribution');
select is((select b#>>'{devices,0,alerts_ready}' from north),'false','revoked device cannot be ready');
select is((select r->'daily_orders' from north),'[1]'::jsonb,'today uses local midnight');
update orders set status='voided' where local_operation_id='admin-hub-1';
set local role authenticated;
create temp table quiet as select public.platform_admin_operations('last order',1) v;
reset role;
select is((select (r->>'last_order_at')::timestamptz from quiet,jsonb_array_elements(v->'restaurants') r
            where r->>'restaurant_name'='alpha'),
          (select created_at from orders where local_operation_id='admin-hub-2'),
          'latest order excludes voided and looks beyond the selected period');

-- A roster larger than the old 200-match ceiling remains pageable.
insert into restaurants(organization_id,name,timezone)
  select pg_temp.f('alpha'),'extra-'||i,'UTC' from generate_series(1,201) i;
insert into restaurants(organization_id,name,timezone,deleted_at)
  values(pg_temp.f('alpha'),'tombstone','UTC',now());
set local role authenticated;
create temp table pages as
  select n,public.platform_admin_operations('page',30,n,3) page from (values(198),(201),(204)) n(n);
reset role;
select is((select page->>'total' from pages where n=201),'203','excludes deleted restaurant above previous cap');
select is((select jsonb_array_length(page->'restaurants') from pages where n=201),2,'partial last page');
select is((select page->'restaurants' from pages where n=204),'[]'::jsonb,'offset beyond roster');
select is((select count(distinct r->>'restaurant_id') from pages,jsonb_array_elements(page->'restaurants') r),
          5::bigint,'no overlap on adjacent pages');
select is((select count(distinct page->>'roster_hash') from pages),1::bigint,'stable roster across pages');
select isnt((select page->>'roster_hash' from pages where n=201),(select v->>'roster_hash' from snap),'roster changes observable');
select ok((select bool_and(
    (r->>'orders_count')::bigint = (select sum(x.c::bigint) from jsonb_array_elements_text(r->'daily_orders') x(c))
    and jsonb_array_length(r->'daily_orders') = 30)
    from pages,jsonb_array_elements(page->'restaurants') r),'thirty-day series matches order count across pages');
update app_users set is_active=false where id=pg_temp.f('operator');
set local role authenticated;
select throws_ok($$select public.platform_admin_operations('probe')$$,'42501',null,'inactive principal denied');
reset role;
update app_users set is_active=true where id=pg_temp.f('operator');
update platform_admin_grants set status='revoked' where app_user_id=pg_temp.f('operator');
set local role authenticated;
select throws_ok($$select public.platform_admin_operations('probe')$$,'42501',null,'revoked operator denied');
reset role;
select * from finish();
rollback;
