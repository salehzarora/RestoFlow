-- Synthetic checkout through the same public RPC called by the live Edge route.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path=extensions,public,pg_catalog;
select no_plan();
create function pg_temp.pc_id(label text) returns uuid language sql immutable as $$
  select md5('sf-price-consent-test-'||label)::uuid $$;
insert into organizations(id,name,slug,default_currency,status)
values(pg_temp.pc_id('org'),'Consent Test','sf-price-consent','ILS','active');
insert into restaurants(id,organization_id,name,timezone)
values(pg_temp.pc_id('rest'),pg_temp.pc_id('org'),'Consent Test','UTC');
insert into branches(id,organization_id,restaurant_id,name,timezone,kitchen_workflow_mode,tax_enabled,tax_rate_bp,tax_mode)
values(pg_temp.pc_id('branch'),pg_temp.pc_id('org'),pg_temp.pc_id('rest'),'Pickup','UTC','kds',true,1800,'exclusive');
insert into menu_categories(id,organization_id,restaurant_id,name)
values(pg_temp.pc_id('cat'),pg_temp.pc_id('org'),pg_temp.pc_id('rest'),'Example category');
insert into menu_items(id,organization_id,restaurant_id,menu_category_id,name,base_price_minor,currency_code)
values(pg_temp.pc_id('item'),pg_temp.pc_id('org'),pg_temp.pc_id('rest'),pg_temp.pc_id('cat'),'Example meal',1000,'ILS');
insert into modifiers(id,organization_id,restaurant_id,menu_item_id,name,selection_type,min_select,max_select,is_required,allow_quantity,max_quantity)
values(pg_temp.pc_id('group'),pg_temp.pc_id('org'),pg_temp.pc_id('rest'),pg_temp.pc_id('item'),'Extras','multiple',1,1,true,true,3);
insert into modifier_options(id,organization_id,restaurant_id,modifier_id,name,price_delta_minor)
values(pg_temp.pc_id('extra'),pg_temp.pc_id('org'),pg_temp.pc_id('rest'),pg_temp.pc_id('group'),'Extra',100);
insert into restaurant_storefront_profiles(restaurant_id,organization_id,storefront_branch_id,slug,display_name,pickup_enabled,opening_hours,is_published)
values(pg_temp.pc_id('rest'),pg_temp.pc_id('org'),pg_temp.pc_id('branch'),'sf-price-consent','Consent Test',true,
  jsonb_build_object('weekly',(select jsonb_agg(jsonb_build_object('dow',d,'open',o,'close',c))
    from generate_series(0,6) d cross join(values('00:00','12:00'),('11:00','00:00')) w(o,c)),'exceptions','[]'::jsonb),true);
create function pg_temp.pc_submit(n integer, guard jsonb, note text default '') returns jsonb language sql volatile as $$
  select public.submit_web_order_platform_request('sf-price-consent',('90100000-0000-4000-8000-'||lpad(n::text,12,'0'))::uuid,repeat('a',64),
    jsonb_build_object('order_type','takeaway','customer',jsonb_build_object('name','Guest','phone','+972520000001'),
    'notes',note,'items',jsonb_build_array(jsonb_build_object('menu_item_id',pg_temp.pc_id('item'),'quantity',2,
      'modifiers',jsonb_build_array(jsonb_build_object('modifier_option_id',pg_temp.pc_id('extra'),'quantity',2)))))
    || case when guard is null then '{}'::jsonb else jsonb_build_object('reviewed_quote',guard) end) $$;
create temp table pc(key text primary key, val jsonb);
grant all on pc to service_role;
insert into pc values('shown', jsonb_build_object('profile_version',split_part(storefront_menu('sf-price-consent')->>'menu_version','.',1),
  'lines','[{"base_minor":800,"option_minor":[200],"line_total_minor":2400}]'::jsonb,
  'subtotal_minor',2400,'tax_total_minor',432,'grand_total_minor',2832));
set local role service_role;
insert into pc select 'change',pg_temp.pc_submit(1,val) from pc where key='shown';
reset role;
select is((select val->>'error' from pc where key='change'),'price_changed','base and duplicate extras move despite unchanged total');
select is((select val#>'{quote,lines,0}' from pc where key='change'),'{"base_minor":1000,"option_minor":[100],"line_total_minor":2400}'::jsonb,'canonical breakdown respects repeated extras');
select is((select count(*) from web_order_requests where restaurant_id=pg_temp.pc_id('rest')),0::bigint,'no pending request');
select is((select count(*) from web_order_request_events where restaurant_id=pg_temp.pc_id('rest')),0::bigint,'no inbox event');
select is((select count(*) from app.online_order_live_requests where restaurant_id=pg_temp.pc_id('rest')),0::bigint,'no notification enrollment');
select is((select submitted_today from web_order_channel_settings where branch_id=pg_temp.pc_id('branch')),0,'no new-request quota consumed');
update branches set tax_rate_bp=1000 where id=pg_temp.pc_id('branch');
set local role service_role;
insert into pc select 'retax',pg_temp.pc_submit(1,val->'quote') from pc where key='change';
select is((select val#>>'{quote,tax_total_minor}' from pc where key='retax'),'240','another change before explicit acceptance requotes tax');
select is(pg_temp.pc_submit(1,jsonb_set((select val->'quote' from pc where key='retax'),'{profile_version}','"999999"'))->>'error','menu_unavailable','stale serving profile denied');
insert into pc select 'accepted-quote',pg_temp.pc_submit(1,val->'quote') from pc where key='retax';
select is((select val->>'status' from pc where key='accepted-quote'),'pending','matching correction creates a pending request');
select is((select val#>>'{totals,grand_total_minor}' from pc where key='accepted-quote'),'2640','stored total equals the consented quote');
select is(pg_temp.pc_submit(1,(select val from pc where key='shown'))->>'replayed','true','known identity replays original stored amount');
select is(pg_temp.pc_submit(1,null,'Different notes')->>'error','idempotency_conflict','replay still enforces canonical order');
reset role;
select is((select count(*) from web_order_request_events where restaurant_id=pg_temp.pc_id('rest')),1::bigint,'one event after consent and replay');
select is((select count(*) from app.online_order_live_requests where restaurant_id=pg_temp.pc_id('rest')),1::bigint,'one enrollment after consent and replay');
set local role service_role;
select is(pg_temp.pc_submit(2,null)->>'status','pending','legacy order remains compatible');
reset role;
select * from finish();
rollback;
