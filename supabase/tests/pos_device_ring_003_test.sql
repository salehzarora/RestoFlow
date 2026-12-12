-- Platform onboarding and real public RPCs. Synthetic, rollback-only; no HTTP.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path=extensions,public,pg_catalog;
set local timezone='UTC';
select no_plan();
create function pg_temp.tc_id(label text) returns uuid language sql immutable as $$
  select md5('bizbot-device-ring-synthetic-'||label)::uuid; $$;
create function pg_temp.tc_client(n integer) returns uuid language sql immutable as $$
  select ('35300000-0000-4000-8000-'||lpad(n::text,12,'0'))::uuid; $$;
create temp table _tc_rest as select label,
  pg_temp.tc_id(case when label='b1' then 'org-b' else 'org-a' end) org,
  pg_temp.tc_id('restaurant-'||label) restaurant,pg_temp.tc_id('branch-'||label) branch,
  pg_temp.tc_id('category-'||label) category,pg_temp.tc_id('item-'||label) item
  from unnest(array['a1','a2','b1']) label;
insert into organizations(id,name,slug,default_currency,status) values
  (pg_temp.tc_id('org-a'),'Platform A','device-ring-a','ILS','active'),
  (pg_temp.tc_id('org-b'),'Platform B','device-ring-b','ILS','active');
insert into restaurants(id,organization_id,name,timezone) select restaurant,org,'Synthetic '||label,'UTC' from _tc_rest;
insert into branches(id,organization_id,restaurant_id,name,timezone,kitchen_workflow_mode)
  select branch,org,restaurant,'Synthetic branch '||label,'UTC',case when label='a2' then 'kds' else 'printer_only' end from _tc_rest;
insert into menu_categories(id,organization_id,restaurant_id,name) select category,org,restaurant,'Synthetic Food' from _tc_rest;
insert into menu_items(id,organization_id,restaurant_id,menu_category_id,name,base_price_minor,currency_code)
  select item,org,restaurant,category,'Saved product '||label,1000,'ILS' from _tc_rest;
insert into restaurant_storefront_profiles(restaurant_id,organization_id,storefront_branch_id,slug,display_name,
  pickup_enabled,opening_hours,is_published)
select restaurant,org,branch,'device-ring-'||label,'Synthetic '||label,true,
  jsonb_build_object('weekly',(select jsonb_agg(jsonb_build_object('dow',d,'open',o,'close',c))
    from generate_series(0,6) d cross join(values('00:00','12:00'),('11:00','00:00')) w(o,c)),'exceptions','[]'::jsonb),true
  from _tc_rest;
select is((select count(*) from app.online_order_settings where organization_id in(pg_temp.tc_id('org-a'),pg_temp.tc_id('org-b'))),3::bigint,
  'three arbitrary branches auto-provision before their storefront publication');
select is((select count(*) from web_order_channel_settings where submission_enabled),3::bigint,'channels automatically enabled without backend operator');
select ok((public.storefront_menu('device-ring-'||label)#>>'{service,ordering_enabled}')::boolean,label||' published Pickup checkout enabled') from _tc_rest;
select ok(not exists(select 1 from app.online_order_live_requests),'onboarding never backfills old requests');
select ok(not exists(select 1 from public.web_order_print_attempts),'onboarding never creates print attempts');
create temp table _tc_staff as
  select n,r.*,pg_temp.tc_id('device-'||n) device,pg_temp.tc_id('pairing-'||n) pairing,
    pg_temp.tc_id('session-'||n) session,pg_temp.tc_id('staff-'||n) staff,
    pg_temp.tc_id('membership-'||n) membership,pg_temp.tc_id('employee-'||n) employee,
    pg_temp.tc_id('pin-'||n) pin,pg_temp.tc_id('shift-'||n) shift
  from generate_series(1,4) n join _tc_rest r on r.label=case when n=3 then 'b1' when n=4 then 'a2' else 'a1' end;
insert into devices(id,organization_id,restaurant_id,branch_id,device_type) select device,org,restaurant,branch,'pos' from _tc_staff;
insert into device_pairings(id,organization_id,restaurant_id,branch_id,device_id,status) select pairing,org,restaurant,branch,device,'active' from _tc_staff;
insert into device_sessions(id,organization_id,restaurant_id,branch_id,device_id,device_pairing_id,session_token_ref,expires_at)
  select session,org,restaurant,branch,device,pairing,app.hash_provisioning_secret('synthetic-platform353-token-'||n),now()+interval '30 days' from _tc_staff;
insert into app_users(id,email) select staff,'platform353-'||n||'@example.test' from _tc_staff;
insert into memberships(id,app_user_id,organization_id,restaurant_id,branch_id,role) select membership,staff,org,restaurant,branch,'cashier' from _tc_staff;
insert into employee_profiles(id,organization_id,restaurant_id,branch_id,app_user_id,membership_id,display_name)
  select employee,org,restaurant,branch,staff,membership,'Synthetic cashier '||n from _tc_staff;
insert into pin_sessions(id,organization_id,restaurant_id,branch_id,device_session_id,employee_profile_id,resolved_membership_id,expires_at)
  select pin,org,restaurant,branch,session,employee,membership,now()+interval '6 hours' from _tc_staff;
-- No shifts are opened on the paired tills.
insert into printer_devices(id,organization_id,restaurant_id,branch_id,display_name,connection_type,role,paper_width,is_enabled)
  select pg_temp.tc_id('printer-'||label),org,restaurant,branch,'Synthetic kitchen','network','kitchen','80mm',true from _tc_rest where label<>'a2';
insert into kitchen_printer_readiness_reports(organization_id,restaurant_id,branch_id,device_id,capability,app_build,
  printer_purpose,transport_kind,paper_width,printer_fingerprint,secure_spool_available,unresolved_local_jobs,
  mode_revision,printer_assignment_id,expires_at)
  select org,restaurant,branch,device,'kitchen_printer_only_v1','synthetic-platform353','kitchen_ticket','network','80mm',repeat('a',64),
    true,0,1,pg_temp.tc_id('printer-'||label),clock_timestamp()+interval '10 minutes' from _tc_staff where n<4;
create function pg_temp.tc_submit(n integer,label text default 'a1') returns jsonb language sql volatile as $$
  select public.submit_web_order_platform_request('device-ring-'||label,pg_temp.tc_client(n),repeat('a',64),
    jsonb_build_object('order_type','takeaway','customer',jsonb_build_object('name','Synthetic Guest','phone','+9725200'||lpad(n::text,5,'0')),
      'notes','Saved customer note','items',jsonb_build_array(jsonb_build_object('menu_item_id',pg_temp.tc_id('item-'||label),
        'quantity',2,'notes','Saved item note','modifiers','[]'::jsonb)))); $$;
create function pg_temp.tc_request(n integer) returns uuid language sql stable security definer set search_path='' as $$
  select id from public.web_order_requests where client_request_id=pg_temp.tc_client(n); $$;
create function pg_temp.tc_inbox(n integer) returns jsonb language sql volatile as $$
  select public.pos_web_order_inbox(pg_temp.tc_id('pin-'||n),pg_temp.tc_id('device-'||n),'synthetic-platform353-token-'||n); $$;

create function pg_temp.tc_register(n integer) returns jsonb language sql volatile as $$
  select public.pos_register_order_alert(pg_temp.tc_id('installation-'||n),'synthetic-platform353-fcm-token-'||n,repeat('a',64),
    pg_temp.tc_id('device-'||n),pg_temp.tc_id('pin-'||n),'synthetic-platform353-token-'||n); $$;
create temp table _tc_results(label text primary key,r jsonb);
grant all on _tc_results to authenticated,service_role;
select set_config('request.jwt.claim.sub',pg_temp.tc_id('transport-user')::text,true);

-- Use actor identities separate from the four POS transport principals.
select app.set_pos_order_alerts(true,'Synthetic duty fixtures','local regression');
insert into auth.users(id) values(pg_temp.tc_id('owner-auth')), (pg_temp.tc_id('manager-auth'));
insert into public.app_users(id,auth_user_id,email) values
 (pg_temp.tc_id('owner'),pg_temp.tc_id('owner-auth'),'owner-shift@example.test'),
 (pg_temp.tc_id('manager'),pg_temp.tc_id('manager-auth'),'manager-shift@example.test');
insert into public.memberships(id,organization_id,restaurant_id,branch_id,app_user_id,role)
select pg_temp.tc_id('owner-m'),org,restaurant,branch,pg_temp.tc_id('owner'),'restaurant_owner' from _tc_rest where label='a1'
union all select pg_temp.tc_id('manager-m'),org,restaurant,branch,pg_temp.tc_id('manager'),'manager' from _tc_rest where label='a1';
create function pg_temp.actor(n text,aal text default 'aal2') returns void language plpgsql as $$
begin
 perform set_config('request.jwt.claim.sub',pg_temp.tc_id(n)::text,true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pg_temp.tc_id(n),'aal',aal)::text,true);
end $$;
create function pg_temp.digest(v text) returns text language sql immutable as $$
 select encode(sha256(convert_to(v,'UTF8')),'hex'); $$;
create function pg_temp.preview(k text,n integer default 1) returns jsonb language sql volatile as $$
 select public.pos_preview_cashier_order_alert(pg_temp.tc_id('installation-'||n),pg_temp.tc_id('device-'||n),pg_temp.tc_id('pin-'||n),
 'synthetic-platform353-token-'||n,pg_temp.tc_id('duty-'||k),pg_temp.digest('synthetic-revoke-'||k)); $$;
create function pg_temp.issue(k text,flag jsonb default 'true'::jsonb,n integer default 1) returns jsonb language sql volatile as $$
 select public.pos_register_device_order_alert(pg_temp.tc_id('installation-'||n),pg_temp.tc_id('device-'||n),pg_temp.tc_id('pin-'||n),
 'synthetic-platform353-token-'||n,pg_temp.tc_id('duty-'||k),(r->>'policy_revision')::uuid,
 (r->>'authority_expires_at')::timestamptz,pg_temp.digest('status-'||k),'synthetic-duty-token-for-device-'||n,flag)
 from _tc_results where label='preview-'||k; $$;
create function pg_temp.status(k text,n integer default 1) returns jsonb language sql stable as $$
 select public.pos_shift_order_alert_status(pg_temp.tc_id('installation-'||n),pg_temp.tc_id('duty-'||k),
 pg_temp.digest(pg_temp.digest('status-'||k))); $$;
create function pg_temp.revoke(k text,n integer default 1) returns jsonb language sql volatile as $$
 select public.pos_revoke_shift_order_alert(pg_temp.tc_id('installation-'||n),pg_temp.tc_id('duty-'||k),pg_temp.digest('synthetic-revoke-'||k)); $$;

create function pg_temp.mode(choice text,initial_cap integer default null) returns jsonb language sql volatile as $$
 select public.set_pos_branch_ring(pg_temp.tc_id('branch-a1'),
  (public.get_pos_branch_ring(pg_temp.tc_id('branch-a1'))->>'revision')::uuid,choice,initial_cap); $$;
select ok(not has_function_privilege('anon','public.pos_preview_cashier_order_alert(uuid,uuid,uuid,text,uuid,text)','execute'),
 'anonymous clients cannot reserve');
select ok(not has_function_privilege('authenticated','app.pos_order_alert_authority(app.pos_order_alert_registrations)','execute'),
 'internal proof inaccessible');
-- BIZBOT-DASHBOARD-RING-OWNER-004. Only the two branch mode RPCs use the normal owner session.
select ok(not has_function_privilege('anon','public.get_pos_branch_ring(uuid)','execute')
 and not has_function_privilege('anon','public.set_pos_branch_ring(uuid,uuid,text,integer)','execute'),
 'anonymous callers have no access to branch ring settings');
set local role authenticated;
select is(pg_temp.preview('A')->>'error','no_approved_duty','unset branch follows existing shift path');
select is(public.get_pos_branch_ring(pg_temp.tc_id('branch-a1'))->>'error','unauthorized','POS transport cannot read owner settings');
select is(pg_temp.mode('device')->>'error','unauthorized','POS transport cannot opt in the branch');
select pg_temp.actor('manager-auth');
select is(public.get_pos_branch_ring(pg_temp.tc_id('branch-a1'))->>'error','unauthorized','even an AAL2 manager cannot read owner settings');
select is(pg_temp.mode('device')->>'error','unauthorized','manager cannot opt in the branch');
select pg_temp.actor('owner-auth',null);
select is(public.get_pos_branch_ring(pg_temp.tc_id('branch-a1'))->>'error','unauthorized','missing assurance is not an owner session');
select set_config('request.jwt.claims',jsonb_build_object('sub',pg_temp.tc_id('owner-auth'),'aal','aal1','is_anonymous',true)::text,true);
select is(pg_temp.mode('device')->>'error','unauthorized','anonymous sign-in cannot act as the owner');
select pg_temp.actor('owner-auth','aal1');
select is(public.get_pos_cashier_shift_ring(pg_temp.tc_id('branch-a1'))->>'error','unauthorized','legacy shift settings still require AAL2');
select is(public.set_pos_cashier_shift_ring(pg_temp.tc_id('branch-a1'),null,true,720)->>'error','unauthorized','legacy shift writer still requires AAL2');
select is(public.set_pos_shift_alert_policy(pg_temp.tc_id('branch-a1'),null,'true',720)->>'error','unauthorized','direct shift policy writer still requires AAL2');
select is(public.get_pos_branch_ring(pg_temp.tc_id('branch-a1'))->>'mode','temporary','AAL1 owner can read the existing default');
select is(public.get_pos_branch_ring(pg_temp.tc_id('branch-b1'))->>'error','unauthorized','different organization');
select is(public.set_pos_branch_ring(pg_temp.tc_id('branch-b1'),null,'device')->>'error','unauthorized','cannot write another organization');
select is(public.get_pos_branch_ring(pg_temp.tc_id('branch-a2'))->>'error','unauthorized','cannot read another restaurant in the same organization');
select is(public.set_pos_branch_ring(pg_temp.tc_id('branch-a2'),null,'device')->>'error','unauthorized','cannot write another restaurant in the same organization');
select is(pg_temp.mode('unknown')->>'error','invalid_request','unknown mode refused');
select is(pg_temp.mode('device',720)->>'error','invalid_request','device cannot accept a shift cap');
select is(pg_temp.mode('shift')->>'error','invalid_request','first shift choice needs a cap');
select is(pg_temp.mode('shift',720)->>'mode','shift','AAL1 owner can select the existing cashier shift path');
select is(pg_temp.mode('temporary')->>'mode','temporary','AAL1 owner can select temporary');
insert into _tc_results values ('policy',pg_temp.mode('device'));
select is((select r->>'mode' from _tc_results where label='policy'),'device','AAL1 owner can select device mode');
select is(pg_temp.mode('device')->>'revision',(select r->>'revision' from _tc_results where label='policy'),'idempotent save preserves CAS');
select is(public.set_pos_branch_ring(pg_temp.tc_id('branch-a1'),null,'temporary')->>'error','stale_policy','stale save refused');
reset role;
update public.memberships set status='revoked' where id=pg_temp.tc_id('owner-m');
set local role authenticated;
select is(public.get_pos_branch_ring(pg_temp.tc_id('branch-a1'))->>'error','unauthorized','revoked owner can no longer read');
select is(public.set_pos_branch_ring(pg_temp.tc_id('branch-a1'),
 (select (r->>'revision')::uuid from _tc_results where label='policy'),'temporary')->>'error',
 'unauthorized','revoked owner cannot save with a previously valid revision');
reset role;
update public.memberships set status='active' where id=pg_temp.tc_id('owner-m');
set local role authenticated;
select is(public.get_pos_branch_ring(pg_temp.tc_id('branch-a1')),(select r from _tc_results where label='policy'),
 'stale and unauthorized requests leave the policy and revision unchanged');
select pg_temp.actor('transport-user');
select is(pg_temp.preview('outside',3)->>'error','no_approved_duty','another tenant did not opt in');
select is(pg_temp.preview('other',4)->>'error','no_approved_duty','another branch did not opt in');
select is(public.pos_preview_cashier_order_alert(pg_temp.tc_id('installation-1'),pg_temp.tc_id('device-1'),
 pg_temp.tc_id('pin-2'),'synthetic-platform353-token-1',pg_temp.tc_id('duty-A'),pg_temp.digest('synthetic-revoke-A'))->>'error',
 'unauthorized','cannot use a peer PIN to activate');
-- Old clients may not accidentally turn a device preview into a shift.
select is(public.pos_preview_shift_order_alert(pg_temp.tc_id('installation-1'),pg_temp.tc_id('device-1'),
 pg_temp.tc_id('pin-1'),'synthetic-platform353-token-1',pg_temp.tc_id('duty-old'),pg_temp.digest('synthetic-revoke-old'))->>'error',
 'no_approved_duty','old client does not receive a device preview');
insert into _tc_results values ('preview-cancel',pg_temp.preview('cancel'));
reset role;
set local role service_role;
select is(pg_temp.revoke('cancel')->>'ok','true','OFF can cancel a reserved device grant');
reset role;
set local role authenticated;
select is(pg_temp.issue('cancel')->>'error','stale_consent','delayed activation cannot undo OFF');
insert into _tc_results values ('preview-stale',pg_temp.preview('stale'));
select pg_temp.actor('owner-auth');
select is(pg_temp.mode('temporary')->>'mode','temporary','owner can cancel a reservation');
select is(pg_temp.mode('device')->>'mode','device','owner restores only the policy');
select pg_temp.actor('transport-user');
select is(pg_temp.issue('stale')->>'error','stale_consent','old policy preview cannot outlive a mode transition');
select is(pg_temp.preview('stale')->>'error','stale_consent','old consent id cannot be allocated again');
insert into _tc_results values ('preview-A',pg_temp.preview('A')),('preview-B',pg_temp.preview('B',2));
select is((select r->>'mode' from _tc_results where label='preview-A'),'device','new preview explicitly identifies device mode');
select is(pg_temp.preview('A')->>'device_id',pg_temp.tc_id('device-1')::text,'preview repeats only for exact device');
select is(pg_temp.preview('other')->>'error','busy','concurrent consent cannot displace reservation');
select is(pg_temp.issue('A',v)->>'error','invalid_request','strict confirmation required')
 from unnest(array[null::jsonb,'null'::jsonb,'"true"'::jsonb,'false'::jsonb]) x(v);
select is(pg_temp.issue('A','true',2)->>'error','stale_consent','peer cannot use reservation');
insert into _tc_results values ('issue-A',pg_temp.issue('A')),('issue-B',pg_temp.issue('B','true',2));
select is((select r->>'mode' from _tc_results where label='issue-A'),'device','cashier can enroll without a shift');
select is((select r->>'device_id' from _tc_results where label='issue-B'),pg_temp.tc_id('device-2')::text,'peer enrolls independently');
select is(pg_temp.issue('A')->>'generation',(select r->>'generation' from _tc_results where label='issue-A'),'idempotent retry preserves generation');
select is(pg_temp.tc_register(1)->>'error','invalid_request','legacy invocation cannot replace the active grant');
reset role;
select is((select count(*) from public.shifts where branch_id=pg_temp.tc_id('branch-a1')),0::bigint,'no financial shift created');
update public.pin_sessions set expires_at=now()-interval '1 minute' where id=pg_temp.tc_id('pin-1');
update public.pin_sessions set is_active=false,ended_at=now() where id=pg_temp.tc_id('pin-2');
update app.pos_order_alert_registrations set registered_at=now()-interval '9 hours',refreshed_at=now()-interval '9 hours',
 authority_expires_at=now()-interval '1 hour' where duty_consent_id in(pg_temp.tc_id('duty-A'),pg_temp.tc_id('duty-B'));
set local role authenticated;
select is(pg_temp.tc_inbox(1)->>'ok','false','expired PIN cannot read a cashier inbox');
select is(pg_temp.tc_inbox(2)->>'ok','false','ended PIN cannot read a cashier inbox');
reset role;
set local role service_role;
select is(pg_temp.status('A')->>'ok','true','device status works after PIN expiry');
select is(pg_temp.status('B',2)->>'ok','true','device status works after employee logout');
select is(pg_temp.status('A',2)->>'error','unauthorized','wrong installation');
select is(public.pos_order_alert_status(pg_temp.tc_id('installation-1'),pg_temp.digest(pg_temp.digest('status-A')))->>'error','unauthorized','legacy client denied');
select is(public.pos_shift_order_alert_status(pg_temp.tc_id('installation-1'),pg_temp.tc_id('duty-A'),pg_temp.digest('synthetic-revoke-A'))->>'error','unauthorized','revoke credential cannot read');
select is(pg_temp.tc_submit(1)->>'ok','true','synthetic customer submission');
insert into _tc_results values('claims',public.pos_claim_order_alert_deliveries());
select is((select count(*) from _tc_results,jsonb_array_elements(r->'deliveries') d where label='claims' and d->>'consent_id' in
 (pg_temp.tc_id('duty-A')::text,pg_temp.tc_id('duty-B')::text)),2::bigint,'both tills receive an independent pending hint after staff sessions end');
select is((pg_temp.status('A')->'requests'->0->>'request_id')::uuid,pg_temp.tc_request(1),'status carries current pending ID');
select ok((select bool_and((select count(*) from jsonb_object_keys(item))=2) from jsonb_array_elements(pg_temp.status('A')->'requests') item),
 'only IDs and deadlines, never customer details');
reset role;

-- Two tills can hear the same pending request. Each has to acknowledge its own
-- transport generation. Android receives the response before the sender finishes.
select ok(not has_function_privilege('anon','public.pos_ack_device_order_alert(uuid,uuid,text,uuid,uuid[])','execute')
  and not has_function_privilege('authenticated','public.pos_ack_device_order_alert(uuid,uuid,text,uuid,uuid[])','execute'),
  'a cashier session is not a delivery receipt');
create function pg_temp.receive_on_a(ids uuid[], generation_id uuid default null, proof text default null)
returns jsonb language sql as $$
  select public.pos_ack_device_order_alert(pg_temp.tc_id('installation-1'),pg_temp.tc_id('duty-A'),
    coalesce(proof,pg_temp.digest(pg_temp.digest('status-A'))),
    coalesce(generation_id,(select (r->>'generation')::uuid from _tc_results where label='issue-A')),ids);
$$;
set local role service_role;
select is(pg_temp.receive_on_a(array[pg_temp.tc_request(1)],pg_temp.tc_id('wrong-generation'))->>'error',
 'unauthorized','stale receipt generation rejected');
select is(pg_temp.receive_on_a(array[pg_temp.tc_request(1)],null,pg_temp.digest(pg_temp.digest('status-B')))->>'error',
 'unauthorized','another till cannot stop retry');
select is(pg_temp.receive_on_a(array[pg_temp.tc_request(1),pg_temp.tc_request(1)])->>'error',
 'invalid_request','duplicate IDs rejected');
select is(pg_temp.receive_on_a(array[pg_temp.tc_id('unknown-request')])->>'ok','true','unknown IDs leak no receipt matches');
reset role;
select ok(not exists(select 1 from app.pos_order_alert_deliveries where received_at is not null),'no other order acknowledged');
set local role service_role;
select is(pg_temp.receive_on_a(array[pg_temp.tc_request(1)])->>'ok','true','early receipt accepted');
select is(pg_temp.receive_on_a(array[pg_temp.tc_request(1)])->>'ok','true','same receipt is idempotent');
select is(public.pos_finish_order_alert_delivery((d->>'delivery_id')::uuid,(d->>'lease_id')::uuid,'sent')->>'ok',
 'true','sender finishes the original lease') from _tc_results,jsonb_array_elements(r->'deliveries') d where label='claims';
select is(jsonb_array_length(public.pos_claim_order_alert_deliveries()->'deliveries'),0,'no immediate retry');
reset role;
select is((select count(*) from app.pos_order_alert_deliveries where received_at is not null),1::bigint,'only till A acknowledged');
update app.pos_order_alert_deliveries set sent_at=now()-interval '70 seconds',next_attempt_at=now()-interval '10 seconds'
  where kind='pending';
set local role service_role;
insert into _tc_results values('second-wake',public.pos_claim_order_alert_deliveries());
select is((select jsonb_array_length(r->'deliveries') from _tc_results where label='second-wake'),1,'one independent retry');
select is((select r#>>'{deliveries,0,consent_id}' from _tc_results where label='second-wake'),
  pg_temp.tc_id('duty-B')::text,'only till B retried');
select is(public.pos_finish_order_alert_delivery((d->>'delivery_id')::uuid,(d->>'lease_id')::uuid,'sent')->>'ok',
 'true','second attempt accepted by transport') from _tc_results,jsonb_array_elements(r->'deliveries') d where label='second-wake';
reset role;
update app.pos_order_alert_deliveries set sent_at=now()-interval '70 seconds',next_attempt_at=now()-interval '10 seconds'
  where kind='pending';
set local role service_role;
insert into _tc_results values('last-wake',public.pos_claim_order_alert_deliveries());
select is((select jsonb_array_length(r->'deliveries') from _tc_results where label='last-wake'),1,'one last unconfirmed wake');
select is(public.pos_finish_order_alert_delivery((d->>'delivery_id')::uuid,(d->>'lease_id')::uuid,'sent')->>'ok',
 'true','third attempt accepted by transport') from _tc_results,jsonb_array_elements(r->'deliveries') d where label='last-wake';
reset role;
update app.pos_order_alert_deliveries set sent_at=now()-interval '70 seconds',next_attempt_at=now()-interval '10 seconds'
  where kind='pending';
set local role service_role;
select is(jsonb_array_length(public.pos_claim_order_alert_deliveries()->'deliveries'),0,'hard cap of three includes the original wake');
reset role;
select is((select count(*) from app.pos_order_alert_deliveries where kind='pending'),2::bigint,'no duplicate per-device rows');
select ok(not exists(select 1 from public.web_order_decisions),'delivery never changes restaurant decisions');
select ok(not exists(select 1 from public.web_order_print_attempts),'receipt and retries cannot print');

-- Roll back the extra submission inside the helper before testing rotation.
create function pg_temp.early_device_check() returns boolean language plpgsql as $$
declare ack jsonb; claimed jsonb; verified boolean:=false;
begin
 begin
   if pg_temp.tc_submit(2)->'ok' is distinct from 'true'::jsonb then return false; end if;
   ack:=pg_temp.receive_on_a(array[pg_temp.tc_request(2)]);
   claimed:=public.pos_claim_order_alert_deliveries();
   verified:=ack->'ok'='true'::jsonb and jsonb_array_length(claimed->'deliveries')=1
     and claimed#>>'{deliveries,0,consent_id}'=pg_temp.tc_id('duty-B')::text
     and claimed#>>'{deliveries,0,request_id}'=pg_temp.tc_request(2)::text;
   raise exception sqlstate 'ZX201' using message='undo test-only submission';
 exception when sqlstate 'ZX201' then null;
 end;
 return verified;
end $$;
select ok(pg_temp.early_device_check(),'early device receipt before dispatch still leaves the peer eligible');



-- New PIN on the same paired device, now for the peer cashier. It can
-- operate a normal inbox with its own credential but gets no new grant.
insert into public.pin_sessions(id,organization_id,restaurant_id,branch_id,device_session_id,employee_profile_id,
 resolved_membership_id,expires_at)
select pg_temp.tc_id('pin-new'),org,restaurant,branch,pg_temp.tc_id('session-1'),employee,membership,now()+interval '6 hours'
from _tc_staff where n=2;
set local role authenticated;
select is(public.pos_web_order_inbox(pg_temp.tc_id('pin-new'),pg_temp.tc_id('device-1'),
 'synthetic-platform353-token-1')->>'ok','true','a new eligible cashier can unlock the till independently');
select is(public.pos_register_order_alert(pg_temp.tc_id('installation-1'),'synthetic-platform353-fcm-token-1',
 repeat('a',64),pg_temp.tc_id('device-1'),pg_temp.tc_id('pin-new'),'synthetic-platform353-token-1')->>'error',
 'invalid_request','a new employee cannot displace the device grant with the legacy API');
reset role;
set local role service_role;
select is(pg_temp.status('A')->>'generation',(select r->>'generation' from _tc_results where label='issue-A'),
 'cashier switch preserves the prior device generation');
reset role;

-- Consumption never renews a credential and does not grant access to checkout.
create temp table _clock_before as
 select ds.expires_at as ds_end,ps.expires_at as pin_end
 from public.device_sessions ds join public.pin_sessions ps on ps.device_session_id=ds.id
 where ds.id=pg_temp.tc_id('session-1') and ps.id=pg_temp.tc_id('pin-1');
set local role service_role;
insert into _tc_results values('rotated',public.pos_refresh_shift_order_alert_token(
 pg_temp.tc_id('installation-1'),pg_temp.tc_id('duty-A'),pg_temp.digest(pg_temp.digest('status-A')),
 'synthetic-new-device-ring-address',(select (r->>'generation')::uuid from _tc_results where label='issue-A')));
select is((select r->>'ok' from _tc_results where label='rotated'),'true','refresh after PIN expiry');
select is((select r->>'authority_expires_at' from _tc_results where label='rotated'),
 (select r->>'authority_expires_at' from _tc_results where label='issue-A'),'device protocol deadline remains stable');
select is((pg_temp.status('A')->>'authority_expires_at')::timestamptz,timestamptz '2099-01-01 00:00:00+00',
 'status matches the device wire ceiling');
select is(public.pos_refresh_shift_order_alert_token(
 pg_temp.tc_id('installation-1'),pg_temp.tc_id('duty-A'),pg_temp.digest(pg_temp.digest('status-A')),
 'synthetic-stale-device-ring-address',(select (r->>'generation')::uuid from _tc_results where label='issue-A'))->>'error',
 'unauthorized','stale token generation fenced');
reset role;
select ok((select ds.expires_at=b.ds_end and ps.expires_at=b.pin_end
 from public.device_sessions ds join public.pin_sessions ps on ps.device_session_id=ds.id cross join _clock_before b
 where ds.id=pg_temp.tc_id('session-1') and ps.id=pg_temp.tc_id('pin-1')),'status and token rotation do not renew sessions');

-- Each reversible scenario starts with valid authority and observes the new
-- transport generation, which does not yet have a delivery for the pending ID.
create function pg_temp.fenced_after(k text) returns boolean language plpgsql as $$
declare verified boolean:=false; rot jsonb; claimed jsonb;
begin
 if pg_temp.status('A')->'ok' is distinct from 'true'::jsonb then return false; end if;
 begin
  case k
    when 'unpair' then
      update public.device_pairings set status='revoked',revoked_at=now() where id=pg_temp.tc_id('pairing-1');
    when 'session revoked' then
      update public.device_sessions set is_active=false,revoked_at=now() where id=pg_temp.tc_id('session-1');
    when 'session expiration' then
      update public.device_sessions set expires_at=now()-interval '1 minute' where id=pg_temp.tc_id('session-1');
    when 'alert disabled and restored' then
      update app.online_order_settings set alerts_enabled=false where branch_id=pg_temp.tc_id('branch-a1');
      update app.online_order_settings set alerts_enabled=true where branch_id=pg_temp.tc_id('branch-a1');
    when 'branch suspended and restored' then
      update public.branches set status='suspended' where id=pg_temp.tc_id('branch-a1');
      update public.branches set status='active' where id=pg_temp.tc_id('branch-a1');
    when 'staff account disabled and restored' then
      update public.app_users set is_active=false where id=pg_temp.tc_id('staff-1');
      update public.app_users set is_active=true where id=pg_temp.tc_id('staff-1');
    when 'membership revoked and restored' then
      update public.memberships set status='revoked' where id=pg_temp.tc_id('membership-1');
      update public.memberships set status='active' where id=pg_temp.tc_id('membership-1');
    when 'legacy owner policy changed' then
      perform pg_temp.actor('owner-auth');
      perform public.set_pos_shift_alert_policy(pg_temp.tc_id('branch-a1'),
        (public.get_pos_branch_ring(pg_temp.tc_id('branch-a1'))->>'policy_revision')::uuid,'true',720);
    when 'transport invalidated' then
      update app.pos_order_alert_registrations set enabled=false where duty_consent_id=pg_temp.tc_id('duty-A');
    when 'owner disabled and restored device mode' then
      perform pg_temp.actor('owner-auth');
      if pg_temp.mode('temporary')->>'mode' is distinct from 'temporary'
        or pg_temp.mode('device')->>'mode' is distinct from 'device' then raise exception 'unexpected owner response'; end if;
    when 'global gate advanced' then
      perform app.set_pos_order_alerts(false,'Synthetic pause','device ring tests');
      perform app.set_pos_order_alerts(true,'Synthetic resume','device ring tests');
    else raise exception 'unknown scenario';
  end case;
  rot:=public.pos_refresh_shift_order_alert_token(pg_temp.tc_id('installation-1'),pg_temp.tc_id('duty-A'),
    pg_temp.digest(pg_temp.digest('status-A')),'synthetic-nonreviving-token',
    (select (r->>'generation')::uuid from _tc_results where label='rotated'));
  claimed:=public.pos_claim_order_alert_deliveries();
  verified:=pg_temp.status('A')->>'error'='unauthorized' and rot->>'error'='unauthorized'
    and claimed->'ok'='true'::jsonb and not exists(
      select 1 from jsonb_array_elements(claimed->'deliveries') d where d->>'consent_id'=pg_temp.tc_id('duty-A')::text);
  raise exception using errcode='T0001',message='rollback fixture mutation';
 exception when sqlstate 'T0001' then null; end;
 return verified and pg_temp.status('A')->'ok'='true'::jsonb;
end $$;
select ok(pg_temp.fenced_after(k),k||' fences device status, rotation and dispatch')
from unnest(array['unpair','session revoked','session expiration','alert disabled and restored',
 'staff account disabled and restored','membership revoked and restored','legacy owner policy changed',
 'branch suspended and restored','transport invalidated','owner disabled and restored device mode','global gate advanced']) x(k);
set local role service_role;
select is(pg_temp.revoke('A')->>'ok','true','explicit OFF ends exactly this consent');
select is(pg_temp.revoke('A')->>'ok','true','OFF is idempotent');
select is(pg_temp.status('A')->>'error','unauthorized','no stale notification access after OFF');
select is(pg_temp.status('B',2)->>'ok','true','peer stays active');
reset role;
select pg_temp.actor('owner-auth');
set local role authenticated;
select is(pg_temp.mode('shift',720)->>'mode','shift','owner may return to capped shift alerts');
select is(pg_temp.mode('device')->>'mode','device','owner may restore device mode');
reset role;
set local role service_role;
select is(pg_temp.status('B',2)->>'error','unauthorized','no inherited device grants after mode changes');
reset role;
set local role authenticated;
select pg_temp.actor('transport-user');
insert into _tc_results values('preview-new',public.pos_preview_cashier_order_alert(
 pg_temp.tc_id('installation-1'),pg_temp.tc_id('device-1'),pg_temp.tc_id('pin-new'),'synthetic-platform353-token-1',
 pg_temp.tc_id('duty-new'),pg_temp.digest('synthetic-revoke-new')));
select is(public.pos_register_device_order_alert(pg_temp.tc_id('installation-1'),pg_temp.tc_id('device-1'),
 pg_temp.tc_id('pin-new'),'synthetic-platform353-token-1',pg_temp.tc_id('duty-new'),
 (r->>'policy_revision')::uuid,(r->>'authority_expires_at')::timestamptz,pg_temp.digest('status-A'),
 'synthetic-new-device-ring-address','true')->>'error','invalid_request','a prior status credential cannot be recycled')
 from _tc_results where label='preview-new';
select is(public.pos_register_device_order_alert(pg_temp.tc_id('installation-1'),pg_temp.tc_id('device-1'),
 pg_temp.tc_id('pin-new'),'synthetic-platform353-token-1',pg_temp.tc_id('duty-new'),
 (r->>'policy_revision')::uuid,(r->>'authority_expires_at')::timestamptz,pg_temp.digest('status-new'),
 'synthetic-new-device-ring-address','true')->>'mode','device','fresh enrollment after policy rotation')
 from _tc_results where label='preview-new';
reset role;
set local role service_role;
select is(pg_temp.revoke('A')->>'ok','true','old revoke proof is idempotent');
select is(pg_temp.status('new')->>'ok','true','old revoke proof cannot cancel the new device activation');
select is(pg_temp.status('A')->>'error','unauthorized','old consent cannot read after reenrollment');
reset role;
select is((select count(*) from public.web_order_print_attempts),0::bigint,'no printing effects');
select ok(exists(select 1 from public.audit_events where branch_id=pg_temp.tc_id('branch-a1')
 and action='pos_alert.branch_ring_mode_changed' and actor_app_user_id=pg_temp.tc_id('owner')
 and new_values->>'mode'='device'),'explicit device mode change is attributable to the owner');

-- A second branch of the same restaurant distinguishes restaurant scope from branch scope.
insert into public.branches(id,organization_id,restaurant_id,name,timezone,kitchen_workflow_mode)
 select pg_temp.tc_id('sibling'),org,restaurant,'Synthetic sibling','UTC','printer_only' from _tc_rest where label='a1';
insert into auth.users(id) values(pg_temp.tc_id('org-owner-auth'));
insert into public.app_users(id,auth_user_id,email) values
 (pg_temp.tc_id('org-owner'),pg_temp.tc_id('org-owner-auth'),'ring-org-owner@example.test');
insert into public.memberships(id,organization_id,app_user_id,role)
 values(pg_temp.tc_id('org-owner-m'),pg_temp.tc_id('org-a'),pg_temp.tc_id('org-owner'),'org_owner');
insert into public.shifts(id,organization_id,restaurant_id,branch_id,device_id,opened_by_employee_profile_id,resolved_membership_id,local_operation_id,status)
 select shift,org,restaurant,branch,device,employee,membership,'ring-open-'||n,'open' from _tc_staff where n=4;
set local role authenticated;
select pg_temp.actor('owner-auth','aal1');
select is(public.get_pos_branch_ring(pg_temp.tc_id('sibling'))->>'error','unauthorized','branch-scoped owner cannot read a sibling branch');
select is(public.set_pos_branch_ring(pg_temp.tc_id('sibling'),null,'device')->>'error','unauthorized','branch-scoped owner cannot write a sibling branch');
select pg_temp.actor('org-owner-auth','aal1');
select is(public.get_pos_branch_ring(pg_temp.tc_id('sibling'))->>'mode','temporary','AAL1 organization owner can read any branch in scope');
select is(public.set_pos_branch_ring(pg_temp.tc_id('branch-b1'),null,'device')->>'error','unauthorized','organization owner cannot write outside their organization');
select is(public.set_pos_branch_ring(pg_temp.tc_id('branch-a2'),null,'shift',720)->>'mode','shift','AAL1 organization owner can set branch mode');
select is(public.approve_pos_shift_alert_end(pg_temp.tc_id('shift-4'),
 (public.get_pos_branch_ring(pg_temp.tc_id('branch-a2'))->>'policy_revision')::uuid,now()+interval '1 hour')->>'error',
 'unauthorized','an AAL1 owner cannot approve the end time of an existing shift');
select pg_temp.actor('org-owner-auth','aal2');
select is(public.approve_pos_shift_alert_end(pg_temp.tc_id('shift-4'),
 (public.get_pos_branch_ring(pg_temp.tc_id('branch-a2'))->>'policy_revision')::uuid,now()+interval '1 hour')->>'ok',
 'true','the same owner with AAL2 can approve the same shift');
reset role;
select * from finish();
rollback;
