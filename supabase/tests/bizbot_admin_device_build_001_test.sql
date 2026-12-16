-- BIZBOT-ADMIN-HUB-VERSION-001. All fixtures and writes roll back.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path to extensions, public, pg_catalog;
select no_plan();

create temp table build_fixtures as
  select kind, md5('build-org-'||tenant)::uuid org, md5('build-rest-'||tenant)::uuid rest,
         md5('build-branch-'||tenant)::uuid branch, md5('build-device-'||kind)::uuid device,
         md5('build-pair-'||kind)::uuid pairing, md5('build-session-'||kind)::uuid sid
    from (values ('pos','a'),('kds','a'),('kiosk','a'),('other','b')) f(kind,tenant);
insert into organizations (id,name,slug,default_currency)
  select distinct org,'Build fixture','build-fixture-'||left(org::text,8),'USD' from build_fixtures;
insert into restaurants (id,organization_id,name)
  select distinct rest,org,'Test restaurant' from build_fixtures;
insert into branches (id,organization_id,restaurant_id,name)
  select distinct branch,org,rest,'Test branch' from build_fixtures;
insert into devices (id,organization_id,restaurant_id,branch_id,device_type,label)
  select device,org,rest,branch,case when kind='other' then 'pos' else kind end,kind from build_fixtures;
insert into device_pairings (id,organization_id,restaurant_id,branch_id,device_id,status,paired_at)
  select pairing,org,rest,branch,device,'active',now() from build_fixtures;
insert into device_sessions (id,organization_id,restaurant_id,branch_id,device_id,
    device_pairing_id,session_token_ref,expires_at,auth_user_id)
  select sid,org,rest,branch,device,pairing,app.hash_provisioning_secret('test-'||kind),
    now()+interval '1 day','ac170100-0000-0000-0000-000000000001' from build_fixtures;
create function pg_temp.build_report(kind text, build integer) returns boolean language sql as $$
  select public.report_device_build(md5('build-device-'||kind)::uuid,
    md5('build-session-'||kind)::uuid,'test-'||kind,build)
$$;

select ok(not has_function_privilege('anon','public.report_device_build(uuid,uuid,text,integer)','EXECUTE'),
  'anonymous callers cannot submit a report');
select ok(not has_function_privilege('anon','app.report_device_build(uuid,uuid,text,integer)','EXECUTE'),
  'anonymous callers cannot enter the helper');
select ok(not has_table_privilege('authenticated','app.device_build_reports','SELECT,INSERT,UPDATE,DELETE'),
  'authenticated principals have no raw access to reports');
select ok((select relrowsecurity and relforcerowsecurity from pg_class
  where oid='app.device_build_reports'::regclass),'private table enforces RLS');
set local role authenticated;
set local request.jwt.claim.sub = 'ac170100-0000-0000-0000-000000000002';
select is(pg_temp.build_report('pos',100),false,'a different principal cannot submit a valid proof');
set local request.jwt.claim.sub = 'ac170100-0000-0000-0000-000000000001';
select is(public.report_device_build(md5('build-device-other')::uuid,md5('build-session-other')::uuid,
  'test-pos',100),false,'device proof cannot report under a different tenant');
select is(public.report_device_build(md5('build-device-pos')::uuid,md5('build-session-kds')::uuid,
  'test-pos',100),false,'device session must match the device');
select is(pg_temp.build_report('pos',null),false,'missing build rejected');
select is(pg_temp.build_report('pos',0),false,'zero rejected');
select is(pg_temp.build_report('pos',2100000001),false,'unrepresentable version code rejected');
select is(pg_temp.build_report('pos',100),true,'POS reports its version');
select is(pg_temp.build_report('kds',99),true,'KDS reports its version');
select is(pg_temp.build_report('kiosk',32),true,'Kiosk reports its separate version');
select is(pg_temp.build_report('pos',100),true,'duplicates are accepted');
select is(pg_temp.build_report('pos',101),true,'updated APK replaces the previous version');
select throws_ok('select * from app.device_build_reports','42501',null,'raw reads denied');
reset role;
select is((select count(*) from app.device_build_reports r join build_fixtures f
  on (r.organization_id,r.restaurant_id,r.branch_id,r.device_id,r.device_session_id)
   = (f.org,f.rest,f.branch,f.device,f.sid)),3::bigint,'one correctly scoped report per device');
select is((select build_number from app.device_build_reports where device_id=md5('build-device-pos')::uuid),
  101,'last successful build is stored');
select is((select count(*) from device_sessions s join build_fixtures f on s.id=f.sid
  where expires_at=now()+interval '1 day'),4::bigint,'report does not renew a session');
select is((select count(*) from devices d join build_fixtures f on d.id=f.device
  where last_seen_at is not null),0::bigint,'report does not fabricate a heartbeat');

update device_sessions set expires_at=now() where id=md5('build-session-kds')::uuid;
select is(pg_temp.build_report('kds',120),false,'expired session rejected');
update device_sessions set revoked_at=now(),is_active=false where id=md5('build-session-pos')::uuid;
select is(pg_temp.build_report('pos',120),false,'revoked session rejected');
update device_pairings set status='revoked',revoked_at=now() where id=md5('build-pair-kiosk')::uuid;
select is(pg_temp.build_report('kiosk',120),false,'revoked pairing rejected');
update branches set status='suspended' where id=md5('build-branch-b')::uuid;
select is(pg_temp.build_report('other',120),false,'suspended branch rejected');
select is((select count(*) from app.device_build_reports where build_number=120),
  0::bigint,'invalid reports cannot replace existing build numbers');
select * from finish();
rollback;
