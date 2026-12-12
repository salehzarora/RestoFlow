-- BIZBOT-WEB-FULFILLMENT-002-DB. Isolated synthetic branch fixtures.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path=extensions,public,pg_catalog;
set local timezone='UTC';
select no_plan();
create function pg_temp.p353_id(label text) returns uuid language sql immutable as $$
  select md5('bizbot-platform-353-synthetic-'||label)::uuid; $$;
create function pg_temp.p353_client(n integer) returns uuid language sql immutable as $$
  select ('35300000-0000-4000-8000-'||lpad(n::text,12,'0'))::uuid; $$;
create temp table _p353_rest as select label,
  pg_temp.p353_id(case when label='b1' then 'org-b' else 'org-a' end) org,
  pg_temp.p353_id('restaurant-'||label) restaurant,pg_temp.p353_id('branch-'||label) branch,
  pg_temp.p353_id('category-'||label) category,pg_temp.p353_id('item-'||label) item
  from unnest(array['a1','a2','b1']) label;
insert into organizations(id,name,slug,default_currency,status) values
  (pg_temp.p353_id('org-a'),'Platform A','platform-353-a','ILS','active'),
  (pg_temp.p353_id('org-b'),'Platform B','platform-353-b','ILS','active');
insert into restaurants(id,organization_id,name,timezone) select restaurant,org,'Synthetic '||label,'UTC' from _p353_rest;
insert into branches(id,organization_id,restaurant_id,name,timezone,kitchen_workflow_mode)
  select branch,org,restaurant,'Synthetic branch '||label,'UTC',case when label='a2' then 'kds' else 'printer_only' end from _p353_rest;
insert into menu_categories(id,organization_id,restaurant_id,name) select category,org,restaurant,'Synthetic Food' from _p353_rest;
insert into menu_items(id,organization_id,restaurant_id,menu_category_id,name,base_price_minor,currency_code)
  select item,org,restaurant,category,'Saved product '||label,1000,'ILS' from _p353_rest;
insert into restaurant_storefront_profiles(restaurant_id,organization_id,storefront_branch_id,slug,display_name,
  pickup_enabled,opening_hours,is_published)
select restaurant,org,branch,'platform-353-'||label,'Synthetic '||label,true,
  jsonb_build_object('weekly',(select jsonb_agg(jsonb_build_object('dow',d,'open',o,'close',c))
    from generate_series(0,6) d cross join(values('00:00','12:00'),('11:00','00:00')) w(o,c)),'exceptions','[]'::jsonb),true
  from _p353_rest;
insert into branches(id,organization_id,restaurant_id,name,timezone,kitchen_workflow_mode)
  select pg_temp.p353_id('sibling-branch'),org,restaurant,'Other branch','UTC','kds' from _p353_rest where label='a1';
create temp table _p353_staff as
  select n,r.*,pg_temp.p353_id('device-'||n) device,pg_temp.p353_id('pairing-'||n) pairing,
    pg_temp.p353_id('session-'||n) session,pg_temp.p353_id('staff-'||n) staff,
    pg_temp.p353_id('membership-'||n) membership,pg_temp.p353_id('employee-'||n) employee,
    pg_temp.p353_id('pin-'||n) pin,pg_temp.p353_id('shift-'||n) shift
  from generate_series(1,5) n join _p353_rest r on r.label=case when n=3 then 'b1' when n=4 then 'a2' else 'a1' end;
update _p353_staff set branch=pg_temp.p353_id('sibling-branch') where n=5;
insert into devices(id,organization_id,restaurant_id,branch_id,device_type) select device,org,restaurant,branch,'pos' from _p353_staff;
insert into device_pairings(id,organization_id,restaurant_id,branch_id,device_id,status) select pairing,org,restaurant,branch,device,'active' from _p353_staff;
insert into device_sessions(id,organization_id,restaurant_id,branch_id,device_id,device_pairing_id,session_token_ref,expires_at)
  select session,org,restaurant,branch,device,pairing,app.hash_provisioning_secret('synthetic-platform353-token-'||n),now()+interval '30 days' from _p353_staff;
insert into app_users(id,email) select staff,'platform353-'||n||'@example.test' from _p353_staff;
insert into memberships(id,app_user_id,organization_id,restaurant_id,branch_id,role) select membership,staff,org,restaurant,branch,'cashier' from _p353_staff;
insert into employee_profiles(id,organization_id,restaurant_id,branch_id,app_user_id,membership_id,display_name)
  select employee,org,restaurant,branch,staff,membership,'Synthetic cashier '||n from _p353_staff;
insert into pin_sessions(id,organization_id,restaurant_id,branch_id,device_session_id,employee_profile_id,resolved_membership_id,expires_at)
  select pin,org,restaurant,branch,session,employee,membership,now()+interval '6 hours' from _p353_staff;
insert into shifts(id,organization_id,restaurant_id,branch_id,device_id,opened_by_employee_profile_id,resolved_membership_id,local_operation_id,status)
  select shift,org,restaurant,branch,device,employee,membership,'platform353-open-'||n,'open' from _p353_staff;
insert into printer_devices(id,organization_id,restaurant_id,branch_id,display_name,connection_type,role,paper_width,is_enabled)
  select pg_temp.p353_id('printer-'||label),org,restaurant,branch,'Synthetic kitchen','network','kitchen','80mm',true from _p353_rest where label<>'a2';
insert into kitchen_printer_readiness_reports(organization_id,restaurant_id,branch_id,device_id,capability,app_build,
  printer_purpose,transport_kind,paper_width,printer_fingerprint,secure_spool_available,unresolved_local_jobs,
  mode_revision,printer_assignment_id,expires_at)
  select org,restaurant,branch,device,'kitchen_printer_only_v1','synthetic-platform353','kitchen_ticket','network','80mm',repeat('a',64),
    true,0,1,pg_temp.p353_id('printer-'||label),clock_timestamp()+interval '10 minutes' from _p353_staff where n<4;
create function pg_temp.p353_submit(n integer,label text default 'a1') returns jsonb language sql volatile as $$
  select public.submit_web_order_platform_request('platform-353-'||label,pg_temp.p353_client(n),repeat('a',64),
    jsonb_build_object('order_type','takeaway','customer',jsonb_build_object('name','Synthetic Guest','phone','+9725200'||lpad(n::text,5,'0')),
      'notes','Saved customer note','items',jsonb_build_array(jsonb_build_object('menu_item_id',pg_temp.p353_id('item-'||label),
        'quantity',2,'notes','Saved item note','modifiers','[]'::jsonb)))); $$;
create function pg_temp.p353_request(n integer) returns uuid language sql stable security definer set search_path='' as $$
  select id from public.web_order_requests where client_request_id=pg_temp.p353_client(n); $$;
create temp table _eta_results(label text primary key,r jsonb);
grant all on _eta_results to authenticated,service_role;
select set_config('request.jwt.claim.sub',pg_temp.p353_id('transport-user')::text,true);
create function pg_temp.eta_accept(n integer,minutes integer,device integer default 1,decision integer default null)
returns jsonb language sql volatile as $$
 select public.pos_accept_web_order_with_eta_v2(pg_temp.p353_id('pin-'||device),pg_temp.p353_id('device-'||device),
  'synthetic-platform353-token-'||device,pg_temp.p353_request(n),pg_temp.p353_client(coalesce(decision,1000+n+device)),minutes); $$;
create function pg_temp.eta_status(n integer,capability text default repeat('a',64),slug text default 'platform-353-a1')
returns jsonb language sql volatile as $$
 select public.get_web_order_request_status_v3(slug,pg_temp.p353_client(n),capability); $$;

update device_sessions set auth_user_id=pg_temp.p353_id('transport-user')
  where device_id in (select device from _p353_staff);
-- One branch configured to normally add 18% tax to pickup.
update branches set tax_enabled=true,tax_rate_bp=1800,tax_mode='exclusive'
  where id=pg_temp.p353_id('branch-a1');
insert into app.web_delivery_settings(organization_id,restaurant_id,branch_id,enabled,changed_by,zones)
select org,restaurant,branch,true,staff,jsonb_build_array(jsonb_build_object(
  'id',pg_temp.p353_client(8000),'name','Synthetic zone','enabled',true,'fee_minor',1000,
  'minimum_minor',10000,'free_from_minor',12000,'transit_minutes',15))
from _p353_staff where n=1;

create function pg_temp.destination_order(qty integer default 10,fee integer default 1000)
returns jsonb language sql stable security definer set search_path='' as $$
  select jsonb_build_object('order_type','takeaway','notes','',
    'customer',jsonb_build_object('name','Synthetic Guest','phone','+972520000001'),
    'items',jsonb_build_array(jsonb_build_object('menu_item_id',pg_temp.p353_id('item-a1'),
      'quantity',qty,'modifiers','[]'::jsonb,'notes','')),
    'delivery',jsonb_build_object('zone_id',pg_temp.p353_client(8000),'address','Synthetic Street 7',
      'instructions','Ring once'),
    'reviewed_quote',jsonb_build_object('profile_version',version::text,
      'subtotal_minor',qty*1000,'tax_total_minor',0,'delivery_fee_minor',fee,'grand_total_minor',qty*1000+fee,
      'lines',jsonb_build_array(jsonb_build_object('base_minor',1000,'option_minor','[]'::jsonb,
        'line_total_minor',qty*1000))))
  from public.restaurant_storefront_profiles where slug='platform-353-a1';
$$;
create function pg_temp.send_delivery(n integer,cart jsonb default pg_temp.destination_order()) returns jsonb
language sql volatile as $$
  select public.submit_web_delivery_request('platform-353-a1',pg_temp.p353_client(n),repeat('a',64),cart);
$$;
create function pg_temp.inbox(n integer,req uuid default null) returns jsonb language sql volatile as $$
  select public.pos_web_order_inbox_v2(pg_temp.p353_id('pin-'||n),pg_temp.p353_id('device-'||n),
    'synthetic-platform353-token-'||n,req);
$$;
create function pg_temp.delivery(n integer,from_phase text default null,to_phase text default null)
returns jsonb language sql volatile as $$
  select case when from_phase is null then public.get_pos_delivery(pg_temp.p353_id('device-'||n),
    pg_temp.p353_id('pin-'||n),'synthetic-platform353-token-'||n,(r->>'canonical_order_id')::uuid)
  else public.advance_pos_delivery(pg_temp.p353_id('device-'||n),pg_temp.p353_id('pin-'||n),
    'synthetic-platform353-token-'||n,(r->>'canonical_order_id')::uuid,from_phase,to_phase) end
  from _eta_results where label='accepted';
$$;

create function pg_temp.queue(n integer) returns jsonb language sql volatile as $$
  select public.pos_web_fulfillment_queue(pg_temp.p353_id('device-'||n),pg_temp.p353_id('pin-'||n),
    'synthetic-platform353-token-'||n);
$$;
create function pg_temp.order_id(n integer) returns uuid language sql stable security definer set search_path='' as $$
  select canonical_order_id from public.web_order_requests where id=pg_temp.p353_request(n);
$$;
create function pg_temp.pickup(n integer,device integer,expected text,requested text) returns jsonb language sql volatile as $$
  select public.advance_pos_pickup(pg_temp.p353_id('device-'||device),pg_temp.p353_id('pin-'||device),
    'synthetic-platform353-token-'||device,pg_temp.order_id(n),expected,requested);
$$;
create function pg_temp.track(n integer,capability text default repeat('a',64),slug text default 'platform-353-a1')
returns jsonb language sql volatile as $$
  select public.get_web_order_request_status_v4(slug,pg_temp.p353_client(n),capability);
$$;
select ok(not has_table_privilege(role,'app.web_pickup_events','SELECT')
  and not has_table_privilege(role,'app.web_pickup_events','UPDATE')
  and not has_table_privilege(role,'app.web_pickup_events','INSERT')
  and not has_function_privilege(role,'app.web_pickup_phase(uuid,text)','EXECUTE'),
  role||' cannot bypass pickup RPCs') from unnest(array['anon','authenticated','service_role']) role;
select ok(relrowsecurity and relforcerowsecurity,'pickup events force RLS')
  from pg_class where oid='app.web_pickup_events'::regclass;
select ok(not has_function_privilege('anon',p.oid,'EXECUTE')
  and has_function_privilege('authenticated',p.oid,'EXECUTE')
  and not has_function_privilege('service_role',p.oid,'EXECUTE'),p.oid::regprocedure||' employee proof required')
  from pg_proc p where p.pronamespace in ('public'::regnamespace,'app'::regnamespace)
    and p.proname in ('pos_web_fulfillment_queue','advance_pos_pickup');
select ok(not has_function_privilege('anon',p.oid,'EXECUTE')
  and not has_function_privilege('authenticated',p.oid,'EXECUTE')
  and has_function_privilege('service_role',p.oid,'EXECUTE'),p.oid::regprocedure||' service only')
  from pg_proc p where p.pronamespace in ('public'::regnamespace,'app'::regnamespace)
    and p.proname='get_web_order_request_status_v4';
set local role service_role;
select is(pg_temp.send_delivery(1)->>'ok','true','synthetic delivery submitted');
select is(pg_temp.p353_submit(2)->>'ok','true','synthetic pickup submitted');
select is(pg_temp.track(2),pg_temp.eta_status(2),'pending status v4 is v3-compatible');
reset role;
set local role authenticated;
select is(pg_temp.queue(1)->'orders','[]'::jsonb,'pending requests are excluded');
insert into _eta_results values('accepted',pg_temp.eta_accept(1,20));
select is(r->>'ok','true','delivery accepted') from _eta_results where label='accepted';
select is(pg_temp.eta_accept(2,20)->>'ok','true','pickup accepted');
select is(public.pos_web_fulfillment_queue(pg_temp.p353_id('device-1'),pg_temp.p353_id('pin-2'),
  'synthetic-platform353-token-1')->>'error','invalid_session','cannot combine sessions');
select is(public.pos_web_fulfillment_queue(pg_temp.p353_id('device-1'),pg_temp.p353_id('pin-1'),
  'incorrect')->>'error','invalid_session','wrong device token rejected');
select is(pg_temp.queue(n)->'orders','[]'::jsonb,'other scope cannot read queue '||n)
  from generate_series(3,5) n;
select is(pg_temp.pickup(2,n,'preparing','ready')->>'error','not_found','other scope cannot change pickup '||n)
  from generate_series(3,5) n;
select is(pg_temp.delivery(5,'preparing','ready')->>'error','not_found','sibling branch cannot advance a delivery');
select is(pg_temp.pickup(1,1,'preparing','ready')->>'error','not_found','delivery cannot be advanced as pickup');
select is(pg_temp.pickup(2,1,'ready','picked_up')->>'error','decision_conflict','pickup cannot skip ready');
select is(pg_temp.pickup(2,1,'preparing','picked_up')->>'error','invalid_request','invalid transition denied');
select is(pg_temp.pickup(2,1,null,'ready')->>'error','invalid_request','null prior phase denied');
insert into _eta_results values('queue',pg_temp.queue(2));
select ok((r->>'server_now')::timestamptz is not null and jsonb_array_length(r->'orders')=2
  and r#>>'{orders,0,fulfillment}'='delivery' and r#>>'{orders,1,fulfillment}'='pickup'
  and r#>>'{orders,0,phase}'='preparing' and r#>>'{orders,1,phase}'='preparing'
  and r#>>'{orders,1,payment_status}'='unpaid' and r#>>'{orders,1,grand_total_minor}'='2360'
  and r#>>'{orders,0,customer_name}'='Synthetic Guest'
  and r#>>'{orders,0,order_number}'='#'||upper(right(replace(pg_temp.order_id(1)::text,'-',''),6))
  and r#>>'{orders,0,request_id}'=pg_temp.p353_request(1)::text
  and r::text !~ 'Synthetic Street|Ring once|9725200|token|payload|hash|instructions|customer_phone',
  'second till sees safe accepted rows, including printer-only pickup without a false ready signal')
  from _eta_results where label='queue';
reset role;
set local role service_role;
select is(pg_temp.track(2,repeat('b',64))->>'error','not_found','incorrect capability rejected');
select is(pg_temp.track(2,repeat('a',64),'platform-353-b1')->>'error','not_found','other restaurant rejected');
select ok(not (pg_temp.eta_status(2) ? 'pickup'),'v3 pickup contract unchanged');
select is(pg_temp.track(2)#>>'{pickup,phase}','preparing','accepted pickup starts preparing');
select is(pg_temp.track(2)-'pickup',pg_temp.eta_status(2),'pickup extension preserves original totals and ETA');
reset role;

-- Simulate settled cash receipts on the canonical rows. No app under test
-- writes or changes a payment to advance fulfillment.
insert into payments(organization_id,restaurant_id,branch_id,order_id,device_id,
  taken_by_employee_profile_id,resolved_membership_id,shift_id,method,status,amount_minor,
  tendered_minor,change_minor,currency_code,local_operation_id)
select organization_id,restaurant_id,branch_id,id,device_id,opened_by_employee_profile_id,
       resolved_membership_id,shift_id,'cash','completed',grand_total_minor,grand_total_minor,0,'ILS','synthetic-pay-'||id
from orders where id in (pg_temp.order_id(1),pg_temp.order_id(2));
update orders set status='completed' where id in (pg_temp.order_id(1),pg_temp.order_id(2));
set local role authenticated;
insert into _eta_results values('paid',pg_temp.queue(1));
select ok(jsonb_array_length(r->'orders')=2 and r#>>'{orders,0,payment_status}'='paid'
  and r#>>'{orders,1,payment_status}'='paid' and r#>>'{orders,1,phase}'='preparing',
  'closed paid orders remain active on the accepting till') from _eta_results where label='paid';
select is(pg_temp.pickup(2,2,'preparing','ready')->>'replayed','false','second till marks paid pickup ready');
select is(pg_temp.pickup(2,1,'preparing','ready')->>'replayed','true','replay from another till is harmless');
select is(pg_temp.queue(1)#>>'{orders,1,phase}','ready','first till sees readiness');
reset role;
set local role service_role;
insert into _eta_results values('ready',pg_temp.track(2));
select ok(r->'pickup'='{"phase":"ready"}'::jsonb
    and r::text !~ 'Synthetic|9725200|phone|customer_name|order_id|payment|address|instructions|branch_id',
    'customer sees ready without internal or contact data') from _eta_results where label='ready';
reset role;
set local role authenticated;
select is(pg_temp.pickup(2,1,'ready','picked_up')->>'phase','picked_up','customer collects at first till');
select is(pg_temp.pickup(2,2,'ready','picked_up')->>'replayed','true','second till retry does not duplicate collection');
select is(pg_temp.pickup(2,2,'preparing','ready')->>'error','decision_conflict','stale request cannot reopen');
select is(jsonb_array_length(pg_temp.queue(2)->'orders'),1,'collected pickup removed on both tills');
select is(pg_temp.delivery(1,'preparing','ready')#>>'{delivery,phase}','ready','closed delivery can be prepared');
insert into _eta_results values('dispatch',pg_temp.delivery(2,'ready','out_for_delivery'));
select ok(r#>>'{delivery,phase}'='out_for_delivery' and r#>>'{delivery,address}'='Synthetic Street 7'
  and (r->>'reminder_until')::timestamptz-(r->>'server_now')::timestamptz between interval '4 minutes 58 seconds' and interval '5 minutes',
  'driver address remains briefly and deadline comes from server') from _eta_results where label='dispatch';
select is(pg_temp.delivery(1,'ready','out_for_delivery')->>'reminder_until',r->>'reminder_until',
  'handoff replay never restarts reminder') from _eta_results where label='dispatch';
select is(pg_temp.queue(1)#>>'{orders,0,reminder_until}',r->>'reminder_until',
  'queue and detail use the same deadline') from _eta_results where label='dispatch';
reset role;
set local role service_role;
select is(pg_temp.track(2)#>>'{pickup,phase}','picked_up','collection reaches the customer');
select is(pg_temp.track(1)#>>'{delivery,reminder_until}',r->>'reminder_until',
  'customer status shares dispatch deadline') from _eta_results where label='dispatch';
select ok(not ((pg_temp.eta_status(1)->'delivery')?'reminder_until'),'v3 delivery contract unchanged');
reset role;

-- Expire an active reminder and exercise redaction independently of the sweep.
update app.web_order_deliveries set updated_at=clock_timestamp()-interval '5 minutes' where request_id=pg_temp.p353_request(1);
select is(app.pos_web_order_view_v2(w,now())#>>'{delivery,address}','','reconciliation redacts before sweep')
  from web_order_requests w where id=pg_temp.p353_request(1);
set local role authenticated;
select is(pg_temp.delivery(1)#>>'{delivery,address}','','elapsed address inaccessible in details');
select is(pg_temp.delivery(2,'ready','out_for_delivery')#>>'{delivery,instructions}','','retries cannot restore driver notes');
select is(pg_temp.queue(2)->'orders','[]'::jsonb,'elapsed reminder disappears without delivered action');
reset role;
select ok(address='' and instructions='' and phase='out_for_delivery',
  'destination cleared with no fabricated delivered event') from app.web_order_deliveries where request_id=pg_temp.p353_request(1);
select is((select count(*) from app.web_pickup_events),2::bigint,'one pickup event per phase');
select is((select count(*) from app.web_delivery_events),2::bigint,'one delivery event per phase');
select is((select count(*) from payments where status='completed'),2::bigint,'settlements unchanged');
select is((select count(*) from orders where status='completed'),2::bigint,'canonical closure unchanged');
select is((select count(*) from web_order_print_attempts),2::bigint,'handoff never creates new print attempts');
set local role service_role;
select is(pg_temp.track(1)#>>'{delivery,phase}','out_for_delivery','customer status never asserts completed delivery');
select is(pg_temp.p353_submit(3)->>'ok','true','second synthetic pickup');
select is(pg_temp.send_delivery(4)->>'ok','true','second synthetic delivery');
reset role;
set local role authenticated;
select is(pg_temp.eta_accept(3,20)->>'ok','true','second pickup accepted');
select is(pg_temp.eta_accept(4,20)->>'ok','true','second delivery accepted');
reset role;
update orders set status='ready',ready_at=clock_timestamp() where id=pg_temp.order_id(3);
update orders set status='completed' where id=pg_temp.order_id(3);
set local role service_role;
select is(pg_temp.track(3)#>>'{pickup,phase}','ready','actual KDS readiness persists through closure');
reset role;
update orders set status='cancelled' where id=pg_temp.order_id(3);
set local role authenticated;
select is(pg_temp.pickup(3,1,'ready','picked_up')->>'error','decision_conflict','cancelled cannot be collected');
reset role;
set local role service_role;
select is(pg_temp.track(3)#>>'{pickup,phase}','cancelled','cancellation overrides readiness');
reset role;
update app.web_order_deliveries set phase='out_for_delivery',updated_at=clock_timestamp()-interval '10 minutes'
  where request_id=pg_temp.p353_request(4);
set local role authenticated;
select is(pg_temp.queue(1)->'orders','[]'::jsonb,'cancelled + dispatched excluded');
reset role;
select ok(address='' and instructions='','ordinary poll scrubs stale address')
  from app.web_order_deliveries where request_id=pg_temp.p353_request(4);
update pin_sessions set is_active=false,ended_at=now() where id=pg_temp.p353_id('pin-1');
set local role authenticated;
select is(pg_temp.queue(1)->>'error','invalid_session','ended shift PIN cannot read queue');
select is(pg_temp.pickup(2,1,'ready','picked_up')->>'error','invalid_session','ended shift PIN cannot replay');
reset role;
select * from finish();
rollback;
