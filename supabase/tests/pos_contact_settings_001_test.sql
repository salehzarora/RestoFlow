-- BIZBOT-CONTACT-SETTINGS-001. Synthetic owner + live paired-device roles.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path=extensions,public,pg_catalog;
select no_plan();

create function pg_temp.cid(k text) returns uuid language sql immutable as $$
  select md5('branch-contact-test/'||k)::uuid;
$$;
create function pg_temp.login(k text,anonymous boolean default false)
returns void language sql as $$
  select set_config('request.jwt.claims', jsonb_build_object(
    'sub',pg_temp.cid('auth/'||k),'aal','aal1','is_anonymous',anonymous)::text,true);
$$;

create temp table tills as
select name, kind, staff_role,
  pg_temp.cid('org/'||tenant) as org, pg_temp.cid('rest/'||restaurant) as rest,
  pg_temp.cid('branch/'||branch) as branch, pg_temp.cid('device/'||name) as device,
  pg_temp.cid('pairing/'||name) as pairing, pg_temp.cid('session/'||name) as session,
  pg_temp.cid('auth/'||name) as principal, pg_temp.cid('user/'||name) as app_user,
  pg_temp.cid('member/'||name) as member, pg_temp.cid('employee/'||name) as employee,
  pg_temp.cid('pin/'||name) as pin
from (values
  ('one',    'a','aa','north','pos','cashier'),
  ('two',    'a','aa','north','pos','cashier'),
  ('south',  'a','aa','south','pos','cashier'),
  ('sibling','a','ab','east', 'pos','cashier'),
  ('other',  'b','ba','west', 'pos','cashier'),
  ('kds',    'a','aa','north','kds','cashier'),
  ('kiosk',  'a','aa','north','kiosk','cashier'),
  ('kitchen','a','aa','north','pos','kitchen_staff')
) f(name,tenant,restaurant,branch,kind,staff_role);
grant select on tills to authenticated;
insert into organizations(id,name,slug,default_currency)
select distinct org,'Synthetic','contact-'||org,'ILS' from tills;
insert into restaurants(id,organization_id,name)
select distinct rest,org,'Synthetic Restaurant' from tills;
insert into branches(id,organization_id,restaurant_id,name)
select distinct branch,org,rest,'Synthetic Branch' from tills;
insert into devices(id,organization_id,restaurant_id,branch_id,device_type)
select device,org,rest,branch,kind from tills;
insert into device_pairings(id,organization_id,restaurant_id,branch_id,device_id,status)
select pairing,org,rest,branch,device,'active' from tills;
insert into device_sessions(id,organization_id,restaurant_id,branch_id,device_id,device_pairing_id,auth_user_id,expires_at)
select session,org,rest,branch,device,pairing,principal,now()+interval '3 hours' from tills;
insert into app_users(id,email) select app_user,name||'@contact-pos.example.test' from tills;
insert into memberships(id,organization_id,restaurant_id,branch_id,app_user_id,role)
select member,org,rest,branch,app_user,staff_role from tills;
insert into employee_profiles(id,organization_id,restaurant_id,branch_id,app_user_id,membership_id,display_name)
select employee,org,rest,branch,app_user,member,name from tills;
insert into pin_sessions(id,organization_id,restaurant_id,branch_id,device_session_id,employee_profile_id,resolved_membership_id,expires_at)
select pin,org,rest,branch,session,employee,member,now()+interval '2 hours' from tills;

insert into auth.users(id,email)
select pg_temp.cid('auth/'||u),u||'@contact-owner.example.test'
  from unnest(array['owner','org_owner','manager','cashier']) u;
insert into app_users(id,auth_user_id,email)
select pg_temp.cid('app/'||u),pg_temp.cid('auth/'||u),u||'@contact-owner.example.test'
  from unnest(array['owner','org_owner','manager','cashier']) u;
insert into memberships(id,app_user_id,organization_id,restaurant_id,branch_id,role)
select pg_temp.cid('membership/'||u),pg_temp.cid('app/'||u),org,
       case when u<>'org_owner' then rest end,case when u<>'org_owner' then branch end,
       case when u='owner' then 'restaurant_owner' else u end
  from tills cross join unnest(array['owner','org_owner','manager','cashier']) u where name='one';

insert into orders(id,organization_id,restaurant_id,branch_id,device_id,pin_session_id,
                   opened_by_employee_profile_id,resolved_membership_id,order_type,status,
                   currency_code,subtotal_minor,grand_total_minor,local_operation_id,
                   deleted_at,fulfillment,delivery_fee_minor)
select pg_temp.cid('order/'||k),org,rest,branch,device,
       case when kind='pos' then pin end,case when kind='pos' then employee end,case when kind='pos' then member end,
       case when k='dine' then 'dine_in' else 'takeaway' end,s,'ILS',700,700,k,
       case when k='removed' then now() end,
       case when k='delivery' then 'delivery' end,case when k='delivery' then 0 end
from tills join (values
  ('one','active','submitted'),('two','cross_till','served'),('one','web','ready'),
  ('south','cross_branch','ready'),('sibling','cross_rest','ready'),('other','cross_tenant','ready'),
  ('kiosk','self_service','ready'),('one','cancel','cancelled'),('one','void','voided'),
  ('one','done','completed'),('one','removed','submitted'),('one','delivery','ready'),
  ('one','draft','draft'),('one','dine','preparing')
) as fixtures(till,k,s) on name=till;
insert into web_order_channel_settings(organization_id,restaurant_id,branch_id)
select org,rest,branch from tills where name='one';
insert into web_order_requests(
  organization_id,restaurant_id,branch_id,client_request_id,status_token_hash,payload_hash,
  customer_name,customer_phone,priced_items,currency_code,subtotal_minor,tax_total_minor,
  grand_total_minor,expires_at,status_until,status,canonical_order_id,decided_at)
select org,rest,branch,pg_temp.cid('request'),repeat('0',64),repeat('1',64),
       'Synthetic','+12025550100','[{}]','ILS',700,0,700,now()+interval '5 minutes',
       now()+interval '1 hour','accepted',pg_temp.cid('order/web'),now()
  from tills where name='one';

create function pg_temp.read_settings(till text default 'one') returns jsonb language sql as $$
  select public.get_pos_contact_settings(org,rest,branch) from tills where name=till;
$$;
create function pg_temp.save_settings(cfg jsonb,rev uuid default null,till text default 'one')
returns jsonb language sql as $$
  select public.set_pos_contact_settings(org,rest,branch,rev,cfg) from tills where name=till;
$$;
create function pg_temp.config() returns jsonb language sql immutable as $$
  select jsonb_build_object('enabled',true,'language','he','contact_template',E'  أهلاً {customer}\n{restaurant}  ',
    'ready_template','{order} מוכן','dispatched_template','');
$$;
create function pg_temp.pos(till text,order_key text default null) returns jsonb language sql as $$
  select public.pos_contact_settings(pin,device,pg_temp.cid('order/'||order_key)) from tills where name=till;
$$;

select ok(not has_table_privilege('authenticated','app.pos_branch_contact_settings','select,insert,update,delete'),
  'staff and owners cannot bypass the RPCs');
select ok((select relrowsecurity and relforcerowsecurity from pg_class
           where oid='app.pos_branch_contact_settings'::regclass),'RLS is forced');
select ok(not has_function_privilege('anon',s||'.'||f,'execute'),s||'.'||f||' denies anon')
  from unnest(array['public','app']) s cross join unnest(array[
    'get_pos_contact_settings(uuid,uuid,uuid)','set_pos_contact_settings(uuid,uuid,uuid,uuid,jsonb)',
    'pos_contact_settings(uuid,uuid,uuid)']) f;
select ok(not has_function_privilege('authenticated','app.pos_contact_payload(uuid,uuid,uuid)','execute'),
  'private projection cannot be invoked directly');

set local role authenticated;
select pg_temp.login('manager');
select is(pg_temp.read_settings()->>'error','unauthorized','manager cannot read owner settings');
select is(pg_temp.save_settings(pg_temp.config())->>'error','unauthorized','manager cannot save settings');
select pg_temp.login('cashier');
select is(pg_temp.save_settings(pg_temp.config())->>'error','unauthorized','cashier cannot save settings');
select pg_temp.login('owner',true);
select is(pg_temp.read_settings()->>'error','unauthorized','anonymous JWT cannot claim owner rights');
select pg_temp.login('owner');
select is(pg_temp.read_settings(),jsonb_build_object('branch_id',pg_temp.cid('branch/north'),
  'revision',null,'enabled',true,'language','ar','contact_template','','ready_template','','dispatched_template',''),
  'defaults apply without a database write');
select is(pg_temp.pos('one')->>'error','invalid_session','even an owner cannot substitute for device proof');
select is(pg_temp.read_settings(t)->>'error','unauthorized','out-of-scope owner read blocked for '||t)
  from unnest(array['south','other','sibling']) t;
select is(pg_temp.save_settings(pg_temp.config(),null,t)->>'error','unauthorized','owner write blocked for '||t)
  from unnest(array['south','other','sibling']) t;
select is(public.get_pos_contact_settings(pg_temp.cid('org/a'),pg_temp.cid('rest/ab'),pg_temp.cid('branch/north'))->>'error',
          'unauthorized','mixed tenant tuple denied');

select is(pg_temp.save_settings(c)->>'error','invalid_request','invalid config rejected: '||test_name)
  from (values
    ('sql null',null::jsonb),('json null','null'::jsonb),('array','[]'::jsonb),
    ('missing template',pg_temp.config()-'ready_template'),
    ('extra property',pg_temp.config()||'{"other":true}'::jsonb),
    ('unsupported language',pg_temp.config()||'{"language":"fr"}'::jsonb),
    ('wrong type',pg_temp.config()||'{"enabled":"true"}'::jsonb),
    ('null property',pg_temp.config()||'{"dispatched_template":null}'::jsonb),
    ('bad token',pg_temp.config()||'{"contact_template":"{phone}"}'::jsonb),
    ('nested braces',pg_temp.config()||'{"ready_template":"{{order}}"}'::jsonb),
    ('stray brace',pg_temp.config()||'{"dispatched_template":"}"}'::jsonb),
    ('long template',pg_temp.config()||jsonb_build_object('contact_template',repeat('🍔',501))),
    ('tab',pg_temp.config()||jsonb_build_object('contact_template',chr(9))),
    ('cr',pg_temp.config()||jsonb_build_object('dispatched_template',chr(13))),
    ('delete',pg_temp.config()||jsonb_build_object('ready_template',chr(127))),
    ('override',pg_temp.config()||jsonb_build_object('ready_template',chr(8238))),
    ('isolate',pg_temp.config()||jsonb_build_object('ready_template',chr(8294)))
  ) s(test_name,c);

select is(pg_temp.save_settings(pg_temp.config(),gen_random_uuid())->>'error','stale','must save new config with null revision');
create temp table first_save as select pg_temp.save_settings(pg_temp.config()) as payload;
select is((select payload-'revision'-'branch_id' from first_save),pg_temp.config(),'save preserves spaces, LF, tokens and Unicode');
select ok((select (payload->>'revision')::uuid is not null from first_save),'opaque revision generated');
select is(pg_temp.save_settings(pg_temp.config())->>'error','stale','concurrent creation cannot overwrite the winner');
select is(pg_temp.read_settings(),(select payload from first_save),'owner gets saved branch scope');
select pg_temp.login('org_owner');
select is(pg_temp.read_settings(),(select payload from first_save),'org owner sees saved configuration');
select is(pg_temp.read_settings('other')->>'error','unauthorized','org owner cannot cross tenant');
select is(pg_temp.read_settings('south')->'revision','null'::jsonb,'another branch retains its own default');
select is(pg_temp.save_settings(pg_temp.config(),(select (payload->>'revision')::uuid from first_save),'south')->>'error',
          'stale','a revision cannot be transferred across branches');

select pg_temp.login('one',true);
select is((select public.pos_contact_settings(pin,device) from tills where name='one'),
          (select payload from first_save)||'{"manual_pickup":false}'::jsonb,
          'paired cashier gets the station branch only, order optional');
select is(pg_temp.pos('two')->>'error','invalid_session','foreign authenticated device session refused');
select is((select public.pos_contact_settings(a.pin,b.device)->>'error' from tills a,tills b where a.name='one' and b.name='two'),
          'invalid_session','device and PIN must match');
select is(pg_temp.pos('one',k)->'manual_pickup','true'::jsonb,'open staff takeaway '||k)
  from unnest(array['active','cross_till']) k;
select is(pg_temp.pos('one',k)->'manual_pickup','false'::jsonb,'not eligible as manual pickup: '||k)
  from unnest(array['unknown','cross_branch','cross_rest','cross_tenant','web','self_service','dine',
                    'draft','removed','void','done','delivery','cancel']) k;
select pg_temp.login('two',true);
select is(pg_temp.pos('two')-'manual_pickup',(select payload from first_save),'second till gets the same settings');
select pg_temp.login('south',true);
select is(pg_temp.pos('south')->'revision','null'::jsonb,'other branch device cannot read the saved template');
select pg_temp.login('kds',true);
select is(pg_temp.pos('kds')->>'error','invalid_session','KDS denied');
select pg_temp.login('kiosk',true);
select is(pg_temp.pos('kiosk')->>'error','invalid_session','Kiosk denied');
select pg_temp.login('kitchen',true);
select is(pg_temp.pos('kitchen')->>'error','invalid_session','kitchen-only role denied');

select pg_temp.login('owner');
create temp table second_save as
select pg_temp.save_settings(pg_temp.config()||jsonb_build_object(
  'enabled',false,'language','en','ready_template',repeat('🍔',500)),(payload->>'revision')::uuid) as next from first_save;
select is((select char_length(next->>'ready_template') from second_save),500,'500 Unicode code points accepted');
select isnt((select next->>'revision' from second_save),(select payload->>'revision' from first_save),'revision rotates');
select is(pg_temp.save_settings(pg_temp.config(),(select (payload->>'revision')::uuid from first_save))->>'error',
          'stale','stale edit rejected');
select pg_temp.login('one',true);
select is(pg_temp.pos('one')->'enabled','false'::jsonb,'fresh POS read reflects disabling without pairing again');
reset role;
update pin_sessions set is_active=false where id=pg_temp.cid('pin/one');
set local role authenticated;
select is(pg_temp.pos('one')->>'error','invalid_session','inactive staff session denied');
reset role;
select is((select count(*) from audit_events where action='settings.pos_contact.updated'
           and branch_id=pg_temp.cid('branch/north')),2::bigint,'only successful saves are audited');
select ok(not exists(select 1 from audit_events where action='settings.pos_contact.updated'
  and (old_values-'revision'<>'{}'::jsonb or new_values-'revision'<>'{}'::jsonb)),
  'audit metadata never copies message templates');
select * from finish();
rollback;
