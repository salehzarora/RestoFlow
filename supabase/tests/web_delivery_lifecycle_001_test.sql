-- BIZBOT-WEB-DELIVERY-001: synthetic real authority/canonical writer; rollback-only, no HTTP or printer transport.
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
create temp table _p353_staff as
  select n,r.*,pg_temp.p353_id('device-'||n) device,pg_temp.p353_id('pairing-'||n) pairing,
    pg_temp.p353_id('session-'||n) session,pg_temp.p353_id('staff-'||n) staff,
    pg_temp.p353_id('membership-'||n) membership,pg_temp.p353_id('employee-'||n) employee,
    pg_temp.p353_id('pin-'||n) pin,pg_temp.p353_id('shift-'||n) shift
  from generate_series(1,4) n join _p353_rest r on r.label=case when n=3 then 'b1' when n=4 then 'a2' else 'a1' end;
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
create function pg_temp.p353_inbox(n integer) returns jsonb language sql volatile as $$
  select public.pos_web_order_inbox(pg_temp.p353_id('pin-'||n),pg_temp.p353_id('device-'||n),'synthetic-platform353-token-'||n); $$;
create function pg_temp.p353_accept(n integer,device integer default 1) returns jsonb language sql volatile as $$
  select public.pos_accept_web_order(pg_temp.p353_id('pin-'||device),pg_temp.p353_id('device-'||device),
    'synthetic-platform353-token-'||device,pg_temp.p353_request(n),pg_temp.p353_client(1000+n+device)); $$;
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
  where device_id=pg_temp.p353_id('device-2');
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
  select jsonb_build_object('order_type','takeaway','notes','Sauce separately',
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
select ok(not has_table_privilege(role,'app.web_order_deliveries','SELECT')
  and not has_table_privilege(role,'app.web_order_deliveries','UPDATE')
  and not has_table_privilege(role,'app.web_delivery_events','INSERT'),
  role||' has no direct handoff data access')
  from unnest(array['anon','authenticated','service_role']) role;
select ok(not has_function_privilege('anon',p.oid,'EXECUTE')
  and not has_function_privilege('authenticated',p.oid,'EXECUTE')
  and has_function_privilege('service_role',p.oid,'EXECUTE'),p.oid::regprocedure||' restricted to service')
  from pg_proc p where p.pronamespace='public'::regnamespace
    and p.proname in ('submit_web_delivery_request','get_web_order_request_status_v3');
select ok(not has_function_privilege('anon',p.oid,'EXECUTE')
  and has_function_privilege('authenticated',p.oid,'EXECUTE')
  and not has_function_privilege('service_role',p.oid,'EXECUTE'),p.oid::regprocedure||' cashier route')
  from pg_proc p where p.pronamespace='public'::regnamespace
    and p.proname in ('get_pos_delivery','advance_pos_delivery','pos_accept_web_order_with_eta_v2','pos_web_order_inbox_v2');
set local role service_role;
select is(pg_temp.send_delivery(1,pg_temp.destination_order(9))->>'error','ordering_unavailable','minimum enforced on food');
select is(pg_temp.send_delivery(1,pg_temp.destination_order()#-'{delivery,address}')->>'error','invalid_request','missing address');
select is(pg_temp.send_delivery(1,jsonb_set(pg_temp.destination_order(),'{delivery,address}',to_jsonb('Road'||chr(8238))))->>'error',
  'invalid_request','bidi override rejected in address');
select is(pg_temp.send_delivery(1,jsonb_set(pg_temp.destination_order(),'{delivery,instructions}',to_jsonb('Ring'||chr(8294))))->>'error',
  'invalid_request','bidi isolate rejected in instructions');
select is(pg_temp.send_delivery(1,pg_temp.destination_order()-'reviewed_quote')->>'error','invalid_request','reviewed totals required');
select is(pg_temp.send_delivery(1,jsonb_set(pg_temp.destination_order(),'{delivery,zone_id}',to_jsonb(pg_temp.p353_client(8001))))->>'error',
  'ordering_unavailable','foreign zone fails closed');
select is(pg_temp.send_delivery(1,pg_temp.destination_order(10,0))#>>'{quote,delivery_fee_minor}','1000','forged fee prompts fresh consent');
select is(pg_temp.send_delivery(1,jsonb_set(pg_temp.destination_order(),'{reviewed_quote,tax_total_minor}','1800'))->>'error',
  'price_changed','additive tax refused for delivery');
select is(pg_temp.p353_request(1),null::uuid,'failed comparisons create no request');
insert into _eta_results values ('submit',pg_temp.send_delivery(1));
select is(r#>>'{totals,grand_total_minor}','11000','100 food + 10 fee = 110 with branch tax on') from _eta_results where label='submit';
select is(r#>>'{totals,tax_total_minor}','0','no double tax') from _eta_results where label='submit';
select is(r#>>'{delivery,phase}','pending','receipt carries pending phase') from _eta_results where label='submit';
select is(pg_temp.send_delivery(1)->>'replayed','true','same delivery retries exactly once');
select is(pg_temp.send_delivery(1,jsonb_set(pg_temp.destination_order(),'{delivery,address}','"Another street"'))->>'error',
  'idempotency_conflict','replay cannot replace the address');
select is(pg_temp.send_delivery(2,pg_temp.destination_order(12,0))#>>'{totals,delivery_fee_minor}','0','free threshold inclusive');
select is(pg_temp.eta_status(1,repeat('b',64))->>'error','not_found','wrong capability has no status');
select is(pg_temp.eta_status(1,repeat('a',64),'platform-353-b1')->>'error','not_found','foreign slug has no status');
select is(pg_temp.p353_submit(10)#>>'{totals,tax_total_minor}','360','legacy pickup pricing unchanged');
reset role;
update app.web_delivery_settings set enabled=false,zones='[]'::jsonb where branch_id=pg_temp.p353_id('branch-a1');
set local role service_role;
select is(pg_temp.send_delivery(3)->>'error','ordering_unavailable','new request blocked after disabling');
select is(pg_temp.send_delivery(1)->>'replayed','true','retry works after disabling');
reset role;
set local role authenticated;
select is(jsonb_array_length(pg_temp.p353_inbox(1)->'requests'),1,'old tills see pickup only');
select is(pg_temp.p353_accept(1)->>'error','not_found','old till cannot accept delivery');
select is(pg_temp.inbox(3,pg_temp.p353_request(1))->>'error','not_found','other tenant cannot read');
select is(pg_temp.inbox(4,pg_temp.p353_request(1))->>'error','not_found','other restaurant cannot read');
select is(pg_temp.inbox(2,pg_temp.p353_request(1))#>>'{requests,0,delivery,address}','Synthetic Street 7','same branch cashier sees address');
select is(pg_temp.inbox(2,pg_temp.p353_request(1))#>>'{requests,0,totals,delivery_fee_minor}','1000','same branch cashier sees fee');
insert into _eta_results values ('accepted',pg_temp.eta_accept(1,20));
select is(r->>'ok','true','acceptance succeeds after disabling and preserves original fee') from _eta_results where label='accepted';
select is(pg_temp.eta_accept(1,20)->>'replayed','true','decision retries never reauthorize printing');
select is(pg_temp.eta_accept(1,20,2)->>'error','decision_conflict','other cashier cannot claim same order');
reset role;
select is((select count(*) from orders where fulfillment='delivery' and delivery_fee_minor=1000
  and grand_total_minor=11000 and tax_total_minor=0),1::bigint,'exactly one canonical order with fee and tax included');


select is((select count(*) from web_order_print_attempts where request_id=pg_temp.p353_request(1)),1::bigint,
  'one print target after replay');
select ok(money_free_payload->>'fulfillment'='delivery'
  and money_free_payload->>'customer_display_name'='Synthetic Guest'
  and money_free_payload->>'order_note'='Sauce separately'
  and not money_free_payload ?| array['customer_phone','delivery_fee_minor','address','instructions']
  and money_free_payload::text !~ 'Synthetic Street|Ring once|9725200',
  'delivery ticket carries the name and general note without phone, address, driver instructions or fee')
 from kitchen_print_dispatches where order_id=(select canonical_order_id from web_order_requests where id=pg_temp.p353_request(1));
select ok(not app.redact_money(to_jsonb(o)) ?| array['customer_phone','delivery_fee_minor','grand_total_minor']
  and app.redact_money(to_jsonb(o))->>'customer_name'='Synthetic Guest'
  and app.redact_money(to_jsonb(o))->>'fulfillment'='delivery','KDS can print the name without phone or money')
 from orders o where o.fulfillment='delivery';
select ok(doc->>'customer_display_name'='Synthetic Guest' and doc->>'order_note'='Sauce separately'
  and doc::text !~ 'Synthetic Street|Ring once|9725200|_minor',
  'void notices retain the delivery label, name and general note, without confidential fields')
 from orders o cross join lateral (select app.kitchen_dispatch_payload_void(o.organization_id,o.id,null) as doc) v
 where o.fulfillment='delivery';
set local role service_role;
insert into _eta_results values ('tracked',pg_temp.eta_status(1));
select ok(r#>>'{delivery,phase}'='preparing' and r#>>'{delivery,transit_minutes}'='15'
 and r ? 'acceptance_eta' and r#>>'{totals,delivery_fee_minor}'='1000'
 and r::text !~ 'Synthetic Street|Synthetic Guest|Ring once|Synthetic zone|9725200',
 'customer tracking is limited to progress and quote') from _eta_results where label='tracked';
reset role;
set local role authenticated;
select is(pg_temp.delivery(1)#>>'{delivery,instructions}','Ring once','cashier can fetch driver instructions separately');
select is(pg_temp.delivery(2)#>>'{customer_phone}','+972520000001','second cashier has handoff phone');
select is(pg_temp.delivery(2)->>'payment_status','unpaid','cash collection is explicit');
select is(pg_temp.delivery(3)->>'error','not_found','cross-tenant handoff denied');
select is(pg_temp.delivery(4,'preparing','ready')->>'error','not_found','cross-restaurant transition denied');
select is(public.get_pos_delivery(pg_temp.p353_id('device-2'),pg_temp.p353_id('pin-1'),
  'synthetic-platform353-token-2',(r->>'canonical_order_id')::uuid)->>'ok','false',
  'mismatched device and PIN denied') from _eta_results where label='accepted';
select is(public.pos_order_detail(pg_temp.p353_id('pin-1'),pg_temp.p353_id('device-1'),
  (r->>'canonical_order_id')::uuid)#>>'{order,delivery_fee_minor}','1000','POS receipt can reprint the saved fee')
  from _eta_results where label='accepted';
select is(public.pos_order_board_page(pg_temp.p353_id('pin-2'),pg_temp.p353_id('device-2'),'open')
  #>>'{orders,0,fulfillment}','delivery','other till sees delivery marker');
select is(public.pos_order_snapshots(pg_temp.p353_id('pin-2'),pg_temp.p353_id('device-2'))
  #>>'{orders,0,delivery_fee_minor}','1000','other till sees the frozen fee');
reset role;
select is(app.apply_discount(pg_temp.p353_id('pin-1'),id,pg_temp.p353_id('device-1'),
  'synthetic-delivery-discount','order',null,'fixed',1000,'Synthetic',revision)->>'grand_total_minor',
  '10000','discount does not erase fee or add tax') from orders where fulfillment='delivery';
select is(app.apply_discount(pg_temp.p353_id('pin-1'),o.id,pg_temp.p353_id('device-1'),
  'synthetic-delivery-line-discount','order_item',i.id,'fixed',1000,'Synthetic',o.revision)->>'grand_total_minor',
  '9000','line discounts also leave fee intact') from orders o join order_items i on i.order_id=o.id where o.fulfillment='delivery';
select is((select count(*) from orders where fulfillment='delivery' and delivery_fee_minor=1000 and tax_total_minor=0
  and grand_total_minor=9000),1::bigint,'recomputed canonical order matches receipt');
set local role authenticated;
select is(pg_temp.delivery(1,'preparing','delivered')->>'error','invalid_request','no skipping delivery phases');
select is(pg_temp.delivery(1,'preparing','ready')#>>'{delivery,phase}','ready','ready');
select is(pg_temp.delivery(2,'preparing','ready')->>'replayed','true','another cashier retry does not duplicate an event');
select is(pg_temp.delivery(2,'ready','out_for_delivery')#>>'{delivery,phase}','out_for_delivery','out for delivery');
select is(pg_temp.delivery(1,'preparing','ready')->>'error','decision_conflict','stale update cannot regress');
select is(pg_temp.delivery(2,'out_for_delivery','delivered')#>>'{delivery,phase}','delivered','delivered');
select is(pg_temp.delivery(2,'out_for_delivery','failed')->>'error','decision_conflict','terminal handoff is immutable');
reset role;
select is((select count(*) from app.web_delivery_events),3::bigint,'one event per cashier transition');
select is((select count(*) from payments),0::bigint,'handoff does not create a payment');
set local role service_role;
select is(pg_temp.eta_status(1)#>>'{delivery,phase}','delivered','customer sees delivery completion');
select is(pg_temp.eta_status(1)#>>'{totals,grand_total_minor}','11000','original customer consent remains frozen');
reset role;


-- Delivery-only branch does not widen the pickup endpoint.
update app.web_delivery_settings set enabled=true,zones=jsonb_build_array(jsonb_build_object(
  'id',pg_temp.p353_client(8000),'name','Synthetic zone','enabled',true,'fee_minor',1000,
  'minimum_minor',10000,'free_from_minor',12000,'transit_minutes',15))
  where branch_id=pg_temp.p353_id('branch-a1');
update restaurant_storefront_profiles set pickup_enabled=false where slug='platform-353-a1';
set local role authenticated;
select is(pg_temp.inbox(1)->>'ordering_open','true','delivery only is open on the cashier');
reset role;
set local role service_role;
select is(pg_temp.p353_submit(11)->>'error','ordering_unavailable','delivery does not bypass pickup gate');
select is(pg_temp.send_delivery(4)#>>'{totals,grand_total_minor}','11000','new delivery when pickup is off');
reset role;

set local role authenticated;
select is(pg_temp.eta_accept(4,15)->>'ok','true','delivery only branch can accept');
reset role;
update orders set status='ready',ready_at=now() where id=(
  select canonical_order_id from web_order_requests where id=pg_temp.p353_request(4));
set local role service_role;
select is(pg_temp.eta_status(4)#>>'{delivery,phase}','ready','kitchen ready does not complete the delivery');
reset role;
update orders set status='cancelled' where id=(
  select canonical_order_id from web_order_requests where id=pg_temp.p353_request(4));
set local role service_role;
select is(pg_temp.eta_status(4)#>>'{delivery,phase}','failed','cancelled canonical order ends delivery');
reset role;
set local role authenticated;
select is(public.pos_reject_web_order(pg_temp.p353_id('pin-1'),pg_temp.p353_id('device-1'),
  'synthetic-platform353-token-1',pg_temp.p353_request(2),pg_temp.p353_client(7000),'Synthetic reason')->>'ok',
  'true','free delivery may be rejected without creating a canonical order');
reset role;
set local role service_role;
select is(pg_temp.eta_status(2)#>>'{totals,delivery_fee_minor}','0','rejection still shows original free quote');
select is(pg_temp.eta_status(2)->>'status','rejected','rejected delivery is terminal');
reset role;
update restaurant_storefront_profiles set is_published=false where slug='platform-353-a1';
set local role service_role;
select is(pg_temp.send_delivery(5)->>'ok','false','unpublished menu cannot accept deliveries');
reset role;

-- Completion/rejection erase private handoff data in the deciding transaction.
select is((select count(*) from app.web_order_deliveries
  where request_id in (pg_temp.p353_request(1),pg_temp.p353_request(2),pg_temp.p353_request(4))
    and address='' and instructions=''),3::bigint,'delivered, rejected and cancelled addresses erased');
set local role authenticated;
select is(pg_temp.delivery(2)#>>'{delivery,address}','','terminal reprint cannot fetch address');
select is(pg_temp.inbox(1,pg_temp.p353_request(2))#>>'{requests,0,delivery,instructions}','','rejected address notes no longer returned');
reset role;
-- Two synthetic expiry clocks, with no wait or modification of immutable quotes.
insert into web_order_requests(organization_id,restaurant_id,branch_id,client_request_id,status_token_hash,payload_hash,
  customer_name,customer_phone,notes,priced_items,currency_code,subtotal_minor,tax_total_minor,grand_total_minor,
  fulfillment,delivery_fee_minor,created_at,expires_at,status_until)
select organization_id,restaurant_id,branch_id,pg_temp.p353_client(i),status_token_hash,payload_hash,
  customer_name,customer_phone,notes,priced_items,currency_code,subtotal_minor,tax_total_minor,grand_total_minor,
  fulfillment,delivery_fee_minor,now()-interval '16 minutes',now()-interval '1 minute',now()+interval '1 hour'
from web_order_requests cross join generate_series(70,71) i where id=pg_temp.p353_request(2);
insert into app.web_order_deliveries(request_id,organization_id,restaurant_id,branch_id,zone_id,zone_name,
  address,instructions,transit_minutes)
select pg_temp.p353_request(i),organization_id,restaurant_id,branch_id,zone_id,zone_name,
  'Expired fixture','Private instructions',transit_minutes
from app.web_order_deliveries cross join generate_series(70,71) i where request_id=pg_temp.p353_request(2);
select is(app.pos_web_order_view_v2(w,clock_timestamp())#>>'{delivery,address}','','expired address hidden before sweeping')
 from web_order_requests w where id=pg_temp.p353_request(70);
update web_order_requests set status='expired' where id=pg_temp.p353_request(70);
select is((select address from app.web_order_deliveries where request_id=pg_temp.p353_request(70)),'','explicit expiry scrubs immediately');
set local role authenticated;
select is(pg_temp.inbox(3)->>'ok','true','sibling poll succeeds');
reset role;
select is((select address from app.web_order_deliveries where request_id=pg_temp.p353_request(71)),'Expired fixture','sibling poll cannot mutate this branch');
set local role authenticated;
select is(pg_temp.inbox(2,pg_temp.p353_request(71))#>>'{requests,0,delivery,address}','','branch poll returns no expired address');
reset role;
select ok(address='' and instructions='','branch poll clears pending expired address and instructions')
 from app.web_order_deliveries where request_id=pg_temp.p353_request(71);
set local role service_role;
select is(pg_temp.eta_status(71)->>'status','expired','expired status still recoverable after scrubbing');
reset role;

set constraints all immediate;
set constraints all deferred;
select * from finish();
rollback;
