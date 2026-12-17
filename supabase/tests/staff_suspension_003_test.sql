-- BIZBOT-ADMIN-ROSTER-003. Exercise real PIN login on two disposable devices.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path to extensions, public, pg_catalog;
select plan(30);
create function pg_temp.k(n int) returns uuid language sql immutable as $$
  select ('ec030000-0000-0000-0000-'||lpad(n::text,12,'0'))::uuid
$$;
insert into auth.users(id,email) values(pg_temp.k(1),'pause-owner@example.test'),(pg_temp.k(2),'other-owner@example.test');
insert into public.app_users(id,auth_user_id,email) select id,id,email from auth.users where id in (pg_temp.k(1),pg_temp.k(2));
insert into public.organizations(id,name,slug,default_currency) values
  (pg_temp.k(3),'Fixture A','pause-staff-003-a','ILS'),(pg_temp.k(4),'Fixture B','pause-staff-003-b','ILS');
insert into public.restaurants(id,organization_id,name) values(pg_temp.k(5),pg_temp.k(3),'Test restaurant');
insert into public.branches(id,organization_id,restaurant_id,name) values
  (pg_temp.k(6),pg_temp.k(3),pg_temp.k(5),'Test A'),(pg_temp.k(7),pg_temp.k(3),pg_temp.k(5),'Test B');
insert into public.memberships(app_user_id,organization_id,restaurant_id,role) values
  (pg_temp.k(1),pg_temp.k(3),pg_temp.k(5),'restaurant_owner'),(pg_temp.k(2),pg_temp.k(4),null,'org_owner');
insert into public.devices(id,organization_id,restaurant_id,branch_id,device_type) values
  (pg_temp.k(10),pg_temp.k(3),pg_temp.k(5),pg_temp.k(6),'pos'),
  (pg_temp.k(11),pg_temp.k(3),pg_temp.k(5),pg_temp.k(6),'kds');
insert into public.device_pairings(id,organization_id,restaurant_id,branch_id,device_id,status,paired_at)
  select pg_temp.k(n+10),pg_temp.k(3),pg_temp.k(5),pg_temp.k(6),pg_temp.k(n),'active',now() from generate_series(10,11) n;
insert into public.device_sessions(id,organization_id,restaurant_id,branch_id,device_id,device_pairing_id,session_token_ref,expires_at)
  select pg_temp.k(n+20),pg_temp.k(3),pg_temp.k(5),pg_temp.k(6),pg_temp.k(n),pg_temp.k(n+10),
         app.hash_provisioning_secret('fixture-'||n),now()+interval '1 day' from generate_series(10,11) n;

select ok(not has_function_privilege('anon','public.set_staff_suspended(uuid,uuid,uuid,uuid,boolean)','execute')
  and not has_function_privilege('service_role','public.set_staff_suspended(uuid,uuid,uuid,uuid,boolean)','execute')
  and not has_function_privilege('authenticated','owner_console.set_staff_suspended(uuid,uuid,uuid,uuid,boolean)','execute'),
  'no anonymous or direct private gateway');
set local role authenticated;
set local request.jwt.claims='{"sub":"ec030000-0000-0000-0000-000000000001","aal":"aal1"}';
create temp table people as
  select n,(public.create_staff_member(pg_temp.k(40+n),pg_temp.k(3),pg_temp.k(5),pg_temp.k(6),
    'Same name',role_name)->>'employee_profile_id')::uuid id,
    lpad(floor(random()*1000000)::int::text,6,'0') pin
  from (values (1,'cashier'),(2,'kitchen_staff'),(3,'manager')) operators(n,role_name);
select ok((select count(id)=3 from people),'provision three PIN roles with the same name');
select ok((select public.set_employee_pin(pg_temp.k(44),id,pin) @> '{"ok":true}' from people where n=1),
 'cashier has an original PIN');
create function pg_temp.pause(want boolean,person int default 1,branch int default 6)
returns jsonb language sql volatile as $$
  select public.set_staff_suspended(pg_temp.k(3),pg_temp.k(5),pg_temp.k(branch),id,want)
    from people where n=person
$$;
create function pg_temp.visible_on(terminal int,person int default 1)
returns boolean language sql stable as $$
  select public.list_device_staff(pg_temp.k(terminal),'fixture-'||terminal)->'staff'
    @> jsonb_build_array(jsonb_build_object('employee_profile_id',id)) from people where n=person
$$;
create function pg_temp.sign_in(terminal int,operation text) returns uuid language sql volatile as $$
  select public.start_pin_session(pg_temp.k(terminal+20),id,pin,operation) from people where n=1
$$;
select ok(pg_temp.visible_on(10) and pg_temp.visible_on(11),'cashier visible on POS and KDS before pause');
select ok(pg_temp.sign_in(10,'pos-before') is not null and pg_temp.sign_in(11,'kds-before') is not null,
  'two simultaneous valid sessions');
select throws_ok($$select pg_temp.pause(true,1,7)$$,'42501',null,'wrong branch cannot target a valid employee');
select throws_ok($$select pg_temp.pause(null)$$,'22023',null,'null is not a request to resume');
set local request.jwt.claims='{"sub":"ec030000-0000-0000-0000-000000000002","aal":"aal1"}';
select throws_ok($$select pg_temp.pause(true)$$,'42501',null,'other organization owner denied');
reset role;
create temp table before_pause as
  select ep.id,ep.pin_credential_ref,m.permissions,m.role,m.status from public.employee_profiles ep
   join public.memberships m on m.id=ep.membership_id where ep.id=(select id from people where n=1);
set local request.jwt.claims='{"sub":"ec030000-0000-0000-0000-000000000001","aal":"aal1"}';
set local role authenticated;
select ok(pg_temp.pause(true) @> '{"ok":true,"employment_status":"suspended"}','owner suspends cashier');
select ok(pg_temp.pause(true) @> '{"idempotent_replay":true}','repeat is not a toggle');
select ok(not pg_temp.visible_on(10) and not pg_temp.visible_on(11),'hidden on both paired devices');
select ok(pg_temp.visible_on(10,2) and pg_temp.visible_on(11,3),'namesakes unaffected');
select ok((select public.list_staff(pg_temp.k(3),pg_temp.k(5),pg_temp.k(6))->'staff'
  @> jsonb_build_array(jsonb_build_object('employee_profile_id',id,'employment_status','suspended','has_pin',true))
  from people where n=1),'owner still sees the suspended profile and PIN indicator');
select throws_ok($$select pg_temp.sign_in(10,'pos-before')$$,'42501',null,'old operation cannot bypass suspension');
select throws_ok($$select pg_temp.sign_in(11,'kds-paused')$$,'42501',null,'correct PIN cannot sign in while suspended');
reset role;
select ok((select count(*)=2 and bool_and(not is_active and ended_at is not null)
    from public.pin_sessions where employee_profile_id=(select id from people where n=1)),
    'all cashier PIN sessions ended');
select throws_ok($$insert into public.pin_sessions(organization_id,restaurant_id,branch_id,device_session_id,
    employee_profile_id,resolved_membership_id,expires_at)
    select organization_id,restaurant_id,branch_id,pg_temp.k(30),id,membership_id,now()+interval '1 hour'
    from public.employee_profiles where id=(select id from people where n=1)$$,
    '42501',null,'a late session insertion cannot bypass suspension');
select throws_ok($$insert into public.shifts(organization_id,restaurant_id,branch_id,device_id,
    opened_by_employee_profile_id,resolved_membership_id,local_operation_id)
    select organization_id,restaurant_id,branch_id,pg_temp.k(10),id,membership_id,'late-open'
    from public.employee_profiles where id=(select id from people where n=1)$$,
    '42501',null,'a late shift opening cannot bypass suspension');
select ok(exists(select 1 from before_pause p join public.employee_profiles e on e.id=p.id
    join public.memberships m on m.id=e.membership_id
    where e.pin_credential_ref=p.pin_credential_ref and e.deleted_at is null and m.role=p.role
    and m.permissions is not distinct from p.permissions and m.status=p.status and m.status='active'),
    'same profile, PIN, membership, role and permissions while paused');
set local role authenticated;
select ok(pg_temp.pause(false) @> '{"ok":true,"employment_status":"active"}','owner restores the original profile');
select ok(pg_temp.visible_on(11) and pg_temp.visible_on(10),'visible on POS and KDS again');
reset role;
select ok(not exists(select 1 from public.pin_sessions where employee_profile_id=(select id from people where n=1)
    and is_active),'reactivation does not revive old sessions');
set local role authenticated;
select ok(pg_temp.sign_in(10,'pos-fresh') is not null,'original PIN starts a fresh session');
select ok(pg_temp.pause(false) @> '{"idempotent_replay":true}','repeated restore is a no-op');
select ok(pg_temp.pause(true,2) @> '{"ok":true}','kitchen operator can be paused');
select ok(pg_temp.pause(false,2) @> '{"ok":true}','kitchen operator can be restored');
select ok(pg_temp.pause(true,3) @> '{"ok":true}','manager can be paused');
select ok(pg_temp.pause(false,3) @> '{"ok":true}','manager can be restored');
reset role;
select ok((select count(*)=1 from public.pin_sessions where employee_profile_id=(select id from people where n=1)
    and is_active),'fresh session remains valid after repeat restore');
select ok((select count(*)=2 and count(distinct action)=2 and bool_and(not (new_values ?| array['pin','pin_credential_ref','permissions']))
    from public.audit_events where action in ('staff.suspended','staff.reactivated')
    and new_values->>'employee_profile_id'=(select id::text from people where n=1)),
    'only actual transitions audited and no credentials');
select * from finish();
rollback;
