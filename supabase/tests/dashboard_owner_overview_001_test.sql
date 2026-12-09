-- Synthetic ledger. All fixtures and the emulated tenant sessions roll back.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = extensions, public, pg_catalog;
set local timezone = 'UTC';
select no_plan();

create function pg_temp.f(label text) returns uuid language sql immutable as $$
  select md5('dashboard-owner-overview-001/' || label)::uuid;
$$;

create temp table sites as
select pg_temp.f(tenant) as org, pg_temp.f('restaurant/' || tenant) as rest, pg_temp.f(site) as branch,
       pg_temp.f('pos/' || site) as pos, pg_temp.f('pin/' || site) as pin, site, zone
  from (values ('alpha','north','Asia/Jerusalem'), ('alpha','south','America/Chicago'),
               ('beta','foreign','UTC')) f(tenant,site,zone);
grant select on sites to authenticated;
insert into organizations(id, name, slug, default_currency)
  select distinct org, 'Synthetic tenant', 'overview-' || org, 'ILS' from sites;
insert into restaurants(id, organization_id, name, timezone)
  select distinct rest, org, 'Synthetic restaurant', 'UTC' from sites;
insert into branches(id, organization_id, restaurant_id, name, timezone)
  select branch, org, rest, site, zone from sites;
insert into app_users(id,email) select pg_temp.f(label), label || '@example.test'
  from (values ('owner'),('cashier'),('line-cook'),('support'),('foreign-owner')) u(label);
insert into memberships(id,organization_id,app_user_id,role)
  select pg_temp.f('member/' || actor),pg_temp.f(tenant),pg_temp.f(actor),'org_owner'
  from (values ('alpha','owner'),('beta','foreign-owner')) u(tenant,actor);
insert into memberships(id,organization_id,restaurant_id,branch_id,app_user_id,role)
  select pg_temp.f('member/' || actor),org,rest,branch,pg_temp.f(actor),staff_role
    from sites cross join (values ('cashier','cashier'),('line-cook','kitchen_staff')) u(actor,staff_role)
    where site='north';
insert into employee_profiles(id,organization_id,app_user_id,membership_id,display_name)
  select pg_temp.f('employee/' || actor),pg_temp.f(tenant),pg_temp.f(actor),pg_temp.f('member/' || actor), actor
    from (values ('alpha','owner'),('beta','foreign-owner')) u(tenant,actor);
insert into devices(id,organization_id,restaurant_id,branch_id,device_type)
  select pos,org,rest,branch,'pos' from sites
  union all select pg_temp.f('kiosk'),org,rest,branch,'kiosk' from sites where site='north';
insert into device_pairings(id,organization_id,restaurant_id,branch_id,device_id,status)
  select pg_temp.f('pair/' || site),org,rest,branch,pos,'active' from sites;
insert into device_sessions(id,organization_id,restaurant_id,branch_id,device_id,device_pairing_id)
  select pg_temp.f('session/' || site),org,rest,branch,pos,pg_temp.f('pair/' || site) from sites;
insert into pin_sessions(id,organization_id,restaurant_id,branch_id,device_session_id,
                         employee_profile_id,resolved_membership_id,expires_at)
  select pin,org,rest,branch,pg_temp.f('session/' || site),
         pg_temp.f('employee/' || actor),pg_temp.f('member/' || actor),now()+interval '1 hour'
  from sites cross join lateral (select case when site='foreign' then 'foreign-owner' else 'owner' end as actor) a;

create temp table bills as select label, site, channel, status, currency, net, discount, local_time::timestamp as local_time
from (values
  ('bill', 'north','pos',  'submitted','ILS',2130,70,'2026-05-02 00:15'),
  ('self', 'north','kiosk','submitted','ILS',500,0,  '2026-05-02 09:30'),
  ('web',  'north','web',  'completed','ILS',400,0,  '2026-05-02 09:30'),
  ('void', 'north','pos',  'voided',   'ILS',800,0,  '2026-05-02 14:30'),
  ('cancel','north','pos', 'cancelled','ILS',900,0,  '2026-05-02 14:30'),
  ('old',   'north','pos', 'completed','EUR',190,10, '2026-05-01 12:00'),
  ('other-branch','south','pos','submitted','JOD',100,0,'2026-05-02 23:59'),
  ('other-tenant','foreign','pos','submitted','GBP',991,0,'2026-05-02 10:00')
) f(label,site,channel,status,currency,net,discount,local_time);
insert into orders(id,organization_id,restaurant_id,branch_id,device_id,pin_session_id,
                   opened_by_employee_profile_id,resolved_membership_id,order_type,status,currency_code,
                   subtotal_minor,discount_total_minor,grand_total_minor,local_operation_id,created_at)
  select pg_temp.f(label),org,rest,branch,case when channel='kiosk' then pg_temp.f('kiosk') else pos end,
         case when channel<>'kiosk' then pin end, case when channel<>'kiosk' then pg_temp.f('employee/'||actor) end,
         case when channel<>'kiosk' then pg_temp.f('member/'||actor) end,
         case when label='bill' then 'dine_in' else 'takeaway' end, status,currency,net+discount,discount,net,
         label,local_time at time zone zone
  from bills join sites using(site)
  cross join lateral (select case when site='foreign' then 'foreign-owner' else 'owner' end as actor) a;
insert into web_order_channel_settings(organization_id,restaurant_id,branch_id)
  select org,rest,branch from sites where site='north';
insert into web_order_requests(organization_id,restaurant_id,branch_id,client_request_id,status_token_hash,payload_hash,
    customer_name,customer_phone,priced_items,currency_code,subtotal_minor,tax_total_minor,grand_total_minor,
    status,canonical_order_id,decided_at,expires_at,status_until)
  select org,rest,branch,pg_temp.f('web-request'),repeat('1',64),repeat('2',64),'Synthetic','+10000000001',
    '[{}]'::jsonb,'ILS',400,0,400,'accepted',pg_temp.f('web'),now(),now()+interval '10 minutes',now()+interval '1 hour'
    from sites where site='north';

-- Ten high-revenue lines hide the 25-unit item completely from a top-ten-by-revenue list.
insert into order_items(organization_id,restaurant_id,branch_id,order_id,menu_item_id,status,quantity,
                        menu_item_name_snapshot,unit_price_minor_snapshot,line_discount_minor,line_total_minor)
select org,rest,branch,pg_temp.f(order_label),pg_temp.f(item),line_status,qty,item,unit,discount,total
from sites cross join (
  select 'bill' as order_label,'premium-' || n as item,'pending' as line_status,1 as qty,200 as unit,0 as discount,200 as total
  from generate_series(1,10) n
  union all values ('bill','water','pending',20,1,0,20), ('bill','water','pending',5,1,0,5),
    ('bill','main','pending',1,205,30,175), ('bill','dead line','voided',50,900,900,44100),
    ('web','burger','pending',1,400,0,400), ('self','meal','pending',1,500,0,500)
) items where site='north';
insert into payments(id,organization_id,restaurant_id,branch_id,order_id,device_id,taken_by_employee_profile_id,
  resolved_membership_id,method,status,amount_minor,tendered_minor,change_minor,currency_code,local_operation_id,created_at)
select pg_temp.f('pay/' || label),org,rest,branch,pg_temp.f(label),pos,pg_temp.f('employee/owner'),
       pg_temp.f('member/owner'),method,'completed',amount,amount,0,currency,'pay/' || label,
       paid_at::timestamp at time zone zone
  from sites cross join (values
    ('old','cash',190,'EUR','2026-05-02 11:00'), ('web','cash',400,'ILS','2026-05-02 10:00'),
    ('self','card',500,'ILS','2026-05-03 11:00'), ('void','cash',800,'ILS','2026-05-02 12:00')
  ) x(label,method,amount,currency,paid_at) where site='north';
insert into platform_support_sessions(platform_admin_app_user_id,target_organization_id,target_restaurant_id,
  reason,status,expires_at,token_hash,token_consumed_at)
  select pg_temp.f('support'),org,rest,'isolated test','active',now()+interval '1 hour',repeat('f',64),now()
    from sites where site='north';

create function pg_temp.page(metric text, filter_value text default null, site_name text default 'north',
 size integer default 25, cursor_value text default null, currency text default null) returns jsonb language sql as $$
  select public.owner_overview_contributors(pg_temp.f('alpha'),pg_temp.f('restaurant/alpha'),pg_temp.f(site_name),
    'today','2026-05-02','2026-05-02',metric,filter_value,size,cursor_value,currency);
$$;
create function pg_temp.total(doc jsonb) returns bigint language sql as $$
  select coalesce(sum((r->>'amount_minor')::bigint),0)::bigint from jsonb_array_elements(doc->'rows') r;
$$;
create function pg_temp.use_actor(actor text) returns void language sql as $$
  select set_config('app.current_app_user_id', pg_temp.f(actor)::text, true);
$$;

-- Twelve shifts share one local closing day. A thirteenth contains two
-- currencies, and the fourteenth has a single payment before midnight.
create temp table shift_sample as
select n, pg_temp.f('shift/'||n) as id,
       case when n<=12 then date '2026-06-01' when n=13 then date '2026-06-02'
            else date '2026-06-03' end as closing_date
from generate_series(1,14) n;
insert into shifts(id,organization_id,restaurant_id,branch_id,device_id,opened_by_employee_profile_id,
  resolved_membership_id,closed_by_employee_profile_id,status,expected_total_minor,counted_total_minor,
  variance_minor,opened_at,closed_at,local_operation_id)
select id,org,rest,branch,pos,pg_temp.f('employee/owner'),pg_temp.f('member/owner'),pg_temp.f('employee/owner'),
  case when n%2=0 then 'reconciled' else 'closed' end,100*n,100*n-1,-1,
  (closing_date-1+time '18:00') at time zone zone,(closing_date+time '10:00'+(n/2)*interval '1 minute') at time zone zone,
  'overview-shift/'||n from sites cross join shift_sample where site='north';
insert into shifts(id,organization_id,restaurant_id,branch_id,device_id,opened_by_employee_profile_id,
  resolved_membership_id,status,opened_at,local_operation_id)
select pg_temp.f('ongoing'),org,rest,branch,pos,pg_temp.f('employee/owner'),pg_temp.f('member/owner'),
  'open','2026-03-01 20:00'::timestamp at time zone zone,'ongoing-shift' from sites where site='north';
create temp table shift_takings as
select id, 'shift-order/'||n||'/'||cash_code as order_label, cash_code, closing_date
from shift_sample cross join (values('ILS'),('EUR')) c(cash_code)
where n<>12 and (cash_code='ILS' or n=13);
insert into orders(id,organization_id,restaurant_id,branch_id,device_id,pin_session_id,
  opened_by_employee_profile_id,resolved_membership_id,order_type,status,currency_code,subtotal_minor,
  grand_total_minor,local_operation_id,created_at)
select pg_temp.f(order_label),org,rest,branch,pos,pin,pg_temp.f('employee/owner'),pg_temp.f('member/owner'),
  'takeaway','completed',cash_code,10,10,order_label,(closing_date-1+time '21:00') at time zone zone
  from sites cross join shift_takings where site='north';
insert into payments(organization_id,restaurant_id,branch_id,order_id,device_id,taken_by_employee_profile_id,
  resolved_membership_id,shift_id,method,status,amount_minor,tendered_minor,change_minor,currency_code,local_operation_id,created_at)
select org,rest,branch,pg_temp.f(order_label),pos,pg_temp.f('employee/owner'),pg_temp.f('member/owner'),id,
  'cash','completed',10,10,0,cash_code,'pay/'||order_label,(closing_date-1+time '21:10') at time zone zone
  from sites cross join shift_takings where site='north';

create function pg_temp.shift_page(day date, page_size integer default 25, cursor_value text default null,
                                  mode text default 'closed', site_name text default 'north')
returns jsonb language sql as $$
  select public.owner_overview_shifts(org,rest,branch,'today',day,day,mode,page_size,cursor_value)
  from sites where site=site_name;
$$;
insert into order_edits(organization_id,restaurant_id,branch_id,order_id,edit_number,device_id,local_operation_id,
                         pin_session_id,employee_profile_id,membership_id,kitchen_channel,created_at)
  select org,rest,branch,pg_temp.f('old'),1,pos,'historical edit',pin,pg_temp.f('employee/owner'),
         pg_temp.f('member/owner'),'kds','2026-05-02 00:02'::timestamp at time zone zone
    from sites where site='north';

-- Clock-relative ledger for the running Today vs Yesterday comparison. Each
-- branch starts at its own midnight irrespective of the database timezone.
insert into orders(id,organization_id,restaurant_id,branch_id,device_id,pin_session_id,
                   opened_by_employee_profile_id,resolved_membership_id,order_type,status,
                   currency_code,subtotal_minor,grand_total_minor,local_operation_id,created_at)
  select pg_temp.f(label),org,rest,branch,pos,pin,pg_temp.f('employee/owner'),pg_temp.f('member/owner'),
         'takeaway','submitted',currency,amount,amount,label,
         (((now() at time zone zone)::date + day_offset)::timestamp + moment) at time zone zone
    from sites join (values ('north','live today','ILS',100,0,interval '0'),
           ('north','live yesterday','ILS',75,-1,interval '0'),
           ('south','live south yesterday','JOD',300,-1,interval '0'))
      s(site,label,currency,amount,day_offset,moment) using(site);

insert into web_order_channel_settings(organization_id,restaurant_id,branch_id,submission_enabled)
  select org,rest,branch,true from sites where site='south';
insert into web_order_requests(id,organization_id,restaurant_id,branch_id,client_request_id,status_token_hash,payload_hash,
    customer_name,customer_phone,priced_items,currency_code,subtotal_minor,tax_total_minor,grand_total_minor,
    status,decided_at,created_at,expires_at,status_until)
  select pg_temp.f(label),org,rest,branch,pg_temp.f('request/' || label),repeat('8',64),repeat('9',64),
    'Synthetic','+10000000001','[{}]'::jsonb,'ILS',400,0,400,status,
    case when status='rejected' then now() end,now()+created,now()+expiry,now()+interval '1 hour'
    from sites cross join (values
      ('pending request','pending',interval '-1 minutes',interval '9 minutes'),
      ('expired pending','pending',interval '-20 minutes',interval '-10 minutes'),
      ('rejected request','rejected',interval '-1 minutes',interval '9 minutes'),
      ('expired request','expired',interval '-20 minutes',interval '-10 minutes'))
      f(label,status,created,expiry) where site='north';

select is(app.overview_day_part('2026-03-08 07:10Z','America/New_York','2026-03-09 06:30Z'),null,
  'spring forward: yesterday 03:10 does not precede a nonexistent local 02:30 cutoff');
select is(app.overview_day_part('2026-11-01 06:10Z','America/New_York','2026-11-02 06:30Z'),'yesterday_so_far',
  'fall back: second occurrence of yesterday 01:10 is included through local 01:30');
select is(app.overview_day_part('2026-11-01 06:40Z','America/New_York','2026-11-02 06:30Z'),null,
  'fall back: a later local minute is excluded');
set local role authenticated;
select pg_temp.use_actor('owner');

create temp table shift_pages as
with a as (select pg_temp.shift_page('2026-06-01',8) as page)
  select a.page as first, pg_temp.shift_page('2026-06-01',8,a.page->>'next_cursor') as second,
    public.owner_report_range(org,rest,branch,p_start=>'2026-06-01',p_end=>'2026-06-01')->'shift_cash' as summary
    from a,sites where site='north';
select ok((select jsonb_array_length(summary->'recent_closed_shifts')=8 and jsonb_array_length(first->'rows')=8
              and jsonb_array_length(second->'rows')=4 and second->'next_cursor'='null'::jsonb
              and summary->>'closed_shift_count'='12' from shift_pages),
  'shift page drains all 12 closed/reconciled shifts even though the legacy summary lists only 8');
select ok((select count(distinct r->>'shift_id')=12 and sum((r->>'expected_cash_minor')::bigint)=(summary->>'expected_cash_minor')::bigint
         and sum((r->>'counted_cash_minor')::bigint)=(summary->>'counted_cash_minor')::bigint
         and sum((r->>'cash_variance_minor')::bigint)=(summary->>'cash_variance_minor')::bigint
         from shift_pages,jsonb_array_elements((first->'rows')||(second->'rows')) r group by summary),
  'all rows across stable timestamp ties add up to the exact stored cash expected, counted, and variance');
select is(pg_temp.shift_page('2026-06-01',mode=>'open')#>>'{rows,0,opened_at}','2026-03-01 20:00',
  'the open-shift drill includes a currently open shift started long before the selected range');
select is(pg_temp.shift_page('2026-06-01')#>>'{rows,0,closed_by_name}','owner','covered owner can read the closing employee');
select is(pg_temp.shift_page('2026-06-02')#>'{rows,0,currency_code}','null'::jsonb,'a shift with mixed payment currencies has no safe combined currency');
select is(pg_temp.shift_page('2026-06-03')#>>'{rows,0,currency_code}','ILS','shift currency proof includes stamped payments from the prior day');
select is((select public.owner_overview_breakdown(org,rest,branch,p_start=>'2026-06-01',p_end=>'2026-06-01')->'closed_shift_currency'
  from sites where site='north'),'null'::jsonb,'one shift without payment evidence blocks a combined cash currency even across multiple pages');
select is((select public.owner_overview_breakdown(org,rest,branch,p_start=>'2026-06-03',p_end=>'2026-06-03')->>'closed_shift_currency'
  from sites where site='north'),'ILS','the aggregate currency is available when every closed shift has the same evidenced currency');

create temp table running as
select public.owner_overview_breakdown(org,rest,branch,'today') as scoped,
       public.owner_overview_breakdown(org,rest,null,'today') as all_branches from sites where site='north';
select ok((select scoped#>>'{same_time,today_net_minor}'='100' and scoped#>>'{same_time,yesterday_net_minor}'='75'
                and scoped#>>'{same_time,today_orders}'='1' and scoped#>>'{same_time,yesterday_orders}'='1'
                and scoped#>>'{same_time,currency_code}'='ILS' from running),
  'today and yesterday compare each branch through its local time using billed sales and order count');
select ok((select all_branches#>'{same_time,currency_code}'='null'::jsonb
                and all_branches#>'{same_time,yesterday_net_minor}'='null'::jsonb
                and all_branches#>>'{same_time,yesterday_orders}'='2' from running),
  'different currencies across both day parts hide net amounts while preserving order counts');
select is((select pg_temp.total(public.owner_overview_contributors(org,rest,branch,p_metric=>'yesterday_so_far',
     p_filter=>scoped#>>'{same_time,as_of}')) from sites,running where site='north'),75::bigint,
  'comparison drill-down uses the exact snapshot returned with the authoritative card');
select is((select public.owner_overview_breakdown(org,rest,branch,p_range=>'last7')->'same_time'
    from sites where site='north'),'null'::jsonb,'same-time comparison is limited to Today');
select ok((select jsonb_array_length(scoped->'pending_web')=1
         and scoped#>>'{pending_web,0,request_id}'=pg_temp.f('pending request')::text
         and scoped#>>'{pending_web,0,branch_name}'='north'
         and scoped#>>'{pending_web,0,expires_at}' like '%Z'
         and (select count(*) from jsonb_object_keys(scoped#>'{pending_web,0}'))=5 from running),
  'only an unexpired pending request remains after intake is paused; five allowlisted fields contain no customer data');
select is((select public.owner_overview_breakdown(org,rest,branch)->'pending_web' from sites where site='south'),
  '[]'::jsonb,'enabled sibling branch has an empty queue with no request from north');
select ok(jsonb_array_length(pg_temp.page('edit_activity')->'rows')=1
  and pg_temp.page('edit_activity')#>>'{rows,0,order_id}'=pg_temp.f('old')::text
  and pg_temp.page('edit_activity')#>>'{rows,0,edit_number}'='1'
  and pg_temp.page('edit_activity')#>>'{rows,0,occurred_at}'='2026-05-02 00:02',
  'edit activity uses the time of the amendment even when the order was opened the previous day');

-- All assertions execute the public wrappers, through the actual authenticated role.
create temp table reports as
select public.owner_report_range(org,rest,branch,'today','2026-05-02','2026-05-02') as report,
       public.owner_overview_breakdown(org,rest,null,'today','2026-05-02','2026-05-02') as breakdown,
       public.owner_top_items(org,rest,branch,'today','2026-05-02','2026-05-02',10) as revenue,
       public.owner_top_items_by_quantity(org,rest,branch,'today','2026-05-02','2026-05-02',10) as units
from sites where site='north';
select is(pg_temp.total(pg_temp.page('gross')),3130::bigint,'gross ignores cancelled and voided lines');
select is(pg_temp.total(pg_temp.page('discounts')),100::bigint,'combines live line and order-level discounts');
select is(pg_temp.total(pg_temp.page('prior_discounts')),10::bigint,'previous-period discounts use the same line and order formula in the preceding dates');
select is(pg_temp.page('prior_completed')#>>'{rows,0,order_id}',pg_temp.f('old')::text,'previous-period completed row belongs to yesterday');
select is(pg_temp.total(pg_temp.page('net')),3030::bigint,'net uses billed order subtotals minus order discounts');
select is(pg_temp.total(pg_temp.page('net')), (select (report#>>'{current,net_minor}')::bigint from reports),
  'net drill-down reconciles to the existing financial report');
select is(pg_temp.total(pg_temp.page('gross')) - pg_temp.total(pg_temp.page('discounts')),
          pg_temp.total(pg_temp.page('net')), 'gross minus discounts equals net in the detail');
select is(jsonb_array_length(pg_temp.page('average')->'rows'),3,'average uses the same three billed orders as orders');
select is(pg_temp.page('orders'),pg_temp.page('average'),'average numerator and denominator use the same records');
select is(jsonb_array_length(pg_temp.page('open')->'rows'),2,'open in period excludes the completed order');
select is(pg_temp.page('completed')#>>'{rows,0,order_id}',pg_temp.f('web')::text,'completed is the one billed completed order');
select is(jsonb_array_length(pg_temp.page('unpaid')->'rows'),1,'void, cancellation, and payment after the window are excluded from unpaid');
select is(pg_temp.page('unpaid')#>>'{rows,0,order_id}',pg_temp.f('bill')::text,'unpaid detail contains the still-outstanding order');
select is(pg_temp.total(pg_temp.page('voids')),800::bigint,'voids include the voided grand total exactly once');
select is(pg_temp.total(pg_temp.page('cash')),590::bigint,'cash includes a previous-day order paid in the window and excludes payment for a void order');
select is(pg_temp.total(pg_temp.page('collected')),(select (report#>>'{current,collected_minor}')::bigint from reports),
  'collected detail equals the canonical collected amount by payment date');
select is(pg_temp.page('last_cash')#>>'{rows,0,payment_id}',pg_temp.f('pay/old')::text,
  'last cash uses the latest eligible payment, not the latest order');
select is(pg_temp.page('last_cash')->'next_cursor','null'::jsonb,'latest cash cannot page into earlier transactions');
select is(pg_temp.page('last_cash')#>>'{rows,0,occurred_at}','2026-05-02 11:00','payment displays local payment date/time');
select is(pg_temp.page('tender','cash'),pg_temp.page('cash'),'cash tender filter and cash card list the same two payments');
select is(pg_temp.total(pg_temp.page('cash',currency=>'ILS')),400::bigint,'payment currency narrows a mixed cash card');
select is(pg_temp.page('hour','0')#>>'{rows,0,occurred_at}','2026-05-02 00:15','midnight hour uses branch calendar day crossing UTC midnight');
select is(pg_temp.total(pg_temp.page('order_type','dine_in')),2130::bigint,'order type filters the full billed population');
select is(pg_temp.total(pg_temp.page('branch',pg_temp.f('south')::text,site_name=>null,currency=>'JOD')),100::bigint,
 'branch contribution respects its own local end date and currency');
select is(pg_temp.total(pg_temp.page('branch',pg_temp.f('south')::text,site_name=>null,currency=>'ILS')),0::bigint,
 'unrelated currencies contribute no rows');
select is(pg_temp.page('channel','web')#>>'{rows,0,order_id}',pg_temp.f('web')::text,
  'accepted Storefront order is web even though the cashier accepted it on POS');
select is(pg_temp.page('channel','kiosk')#>>'{rows,0,order_id}',pg_temp.f('self')::text,'kiosk derives from the originating device');
select is(pg_temp.page('channel','pos')#>>'{rows,0,order_id}',pg_temp.f('bill')::text,'POS excludes accepted web orders');
select is(pg_temp.page('item',pg_temp.f('water')::text)#>>'{rows,0,quantity}','25','item drill-down combines multiple matching lines of the same order');
select is(pg_temp.total(pg_temp.page('item',pg_temp.f('water')::text)),25::bigint,'item amount counts only those lines');
select ok(not exists(select from reports,jsonb_array_elements(revenue->'items') i where i->>'name'='water')
          and (select units#>>'{items,0,name}'='water' and units#>>'{items,0,quantity}'='25' from reports),
  'quantity ranking covers all sold items, including one outside the revenue top ten');
select is((select breakdown->'current_currencies' from reports),'["EUR","ILS","JOD"]'::jsonb,
 'current currency evidence includes previous-day sales paid now and a second branch');
select is((select breakdown->'prior_currencies' from reports),'["EUR"]'::jsonb,'prior currency evidence is computed from the immediately preceding period');
select is((select c from reports,jsonb_array_elements(breakdown->'currency_totals') c where c->>'currency_code'='ILS'),
  '{"currency_code":"ILS","order_count":3,"gross_minor":3130,"discount_minor":100,"net_minor":3030,"collected_minor":400,"cash_minor":400}'::jsonb,
  'scoped currency split retains the exact gross, discounts, net, order count, cash and completed collections');
select is((select c from reports,jsonb_array_elements(breakdown->'currency_totals') c where c->>'currency_code'='EUR'),
  '{"currency_code":"EUR","order_count":0,"gross_minor":0,"discount_minor":0,"net_minor":0,"collected_minor":190,"cash_minor":190}'::jsonb,
  'a currency appearing only on an earlier order paid in-period carries collections and zero sales');
select is((select count(*)::int from reports,jsonb_array_elements(breakdown->'branches')),2,'only the tenant branches with billed sales appear');
select is((select sum((b->>'order_count')::int)::int from reports,jsonb_array_elements(breakdown->'channels') b),4,
  'the two branches and all three channels count four billed orders without duplicates');
select is((select sum((b->>'net_minor')::bigint)::bigint from reports,jsonb_array_elements(breakdown->'order_types') b where b->>'currency_code'='ILS'),
  3030::bigint,'service type breakdown by currency reconciles to the contributing orders');

create temp table pages as
with a as (select pg_temp.page('orders',size=>1) as doc),
     b as (select pg_temp.page('orders',size=>1,cursor_value=>a.doc->>'next_cursor') as doc from a),
     c as (select pg_temp.page('orders',size=>1,cursor_value=>b.doc->>'next_cursor') as doc from b)
select a.doc as first,b.doc as second,c.doc as third from a,b,c;
select ok((select first#>>'{rows,0,order_id}' <> second#>>'{rows,0,order_id}' and
                  first#>>'{rows,0,occurred_at}' = second#>>'{rows,0,occurred_at}' and
                  third#>>'{rows,0,order_id}'=pg_temp.f('bill')::text and third->'next_cursor'='null'::jsonb from pages),
  'keyset pagination drains rows with the same timestamp exactly once, then stops');
select throws_ok($q$select pg_temp.page('orders',cursor_value=>'bad')$q$,'22023',null,'malformed cursor is rejected');
select throws_ok($q$select pg_temp.page('branch','not-an-id')$q$,'22023',null,'malformed branch identifier is rejected');
select throws_ok($q$select pg_temp.page('hour','24')$q$,'22023',null,'invalid local hour is rejected');
select throws_ok($q$select public.owner_overview_breakdown(pg_temp.f('alpha'),p_start=>'2026-01-01',p_end=>'2026-06-01')$q$,
  '22023',null,'overlong date ranges fail closed');

create temp table recent as
select public.owner_order_history(org,rest,null,p_limit=>3,p_start=>'2026-05-02',p_end=>'2026-05-02') as history,
       public.owner_overview_recent_orders(org,rest,null,p_limit=>3,p_start=>'2026-05-02',p_end=>'2026-05-02') as enriched
  from sites where site='north';
select ok((select enriched#>>'{orders,0,branch_name}'='south' and enriched#>>'{orders,1,branch_name}'='north'
       and (select jsonb_agg(r.doc-'branch_name' order by r.ord)
              from jsonb_array_elements(enriched->'orders') with ordinality r(doc,ord))=history->'orders'
       and enriched-'orders'=history-'orders' from recent),
  'recent orders retain exact history pagination, ordering and amounts, adding the branch of each order');
select pg_temp.use_actor('cashier');
select is(pg_temp.shift_page('2026-06-01')#>'{rows,0,closed_by_name}','null'::jsonb,'staff names are redacted for cashiers');
select throws_ok($q$select pg_temp.shift_page('2026-06-01',site_name=>'south')$q$,'42501',null,'shift detail blocks sibling branches');
select is(jsonb_array_length(pg_temp.page('orders')->'rows'),3,'branch cashier can inspect own branch details');
select throws_ok($q$select pg_temp.page('orders',site_name=>'south')$q$,'42501',null,'branch cashier cannot inspect a sibling branch');
select throws_ok($q$select pg_temp.page('orders',site_name=>null)$q$,'42501',null,'branch cashier cannot broaden to restaurant scope');
select pg_temp.use_actor('foreign-owner');
select throws_ok($q$select pg_temp.page('orders')$q$,'42501',null,'another tenant cannot read the order rows');
select throws_ok($q$select public.owner_overview_breakdown(pg_temp.f('alpha'))$q$,'42501',null,'another tenant cannot read aggregates');
select pg_temp.use_actor('line-cook');
select throws_ok($q$select pg_temp.page('cash')$q$,'42501',null,'kitchen membership cannot read financial detail');
select pg_temp.use_actor('support');
select is((select public.owner_overview_breakdown(org,rest,branch)->'pending_web' from sites where site='north'),
  'null'::jsonb,'support sessions cannot see pending request identifiers');
select is((select public.owner_overview_breakdown(org,rest,branch,'today','2026-05-02','2026-05-02')->>'ok' from sites where site='north'),
  'true','a restaurant-scoped support session may see aggregate data within its restaurant');
select throws_ok($q$select pg_temp.page('orders')$q$,'42501',null,'support session cannot open individual order or payment rows');
select throws_ok($q$select public.owner_overview_breakdown(pg_temp.f('alpha'))$q$,'42501',null,'restaurant support cannot broaden to the organization');
reset role;

-- These civil dates always differ by at least one calendar day. The south
-- branch's tomorrow must never be counted using the north branch's today.
update branches b set timezone=case s.site when 'north' then 'Pacific/Kiritimati' else 'Pacific/Pago_Pago' end
  from sites s where b.id=s.branch and s.site in ('north','south');
insert into restaurants(id,organization_id,name,timezone,currency_override)
  values(pg_temp.f('empty restaurant'),pg_temp.f('alpha'),'No activity','UTC','CAD');
insert into branches(id,organization_id,restaurant_id,name)
  values(pg_temp.f('empty branch'),pg_temp.f('alpha'),pg_temp.f('empty restaurant'),'New branch');
insert into orders(id,organization_id,restaurant_id,branch_id,device_id,pin_session_id,
  opened_by_employee_profile_id,resolved_membership_id,order_type,status,currency_code,subtotal_minor,
  grand_total_minor,local_operation_id,created_at)
select pg_temp.f(label),s.org,s.rest,s.branch,s.pos,s.pin,pg_temp.f('employee/owner'),pg_temp.f('member/owner'),
  'takeaway','submitted','JPY',amount,amount,label,
  (((now() at time zone b.timezone)::date + day_offset) + time '12:00') at time zone b.timezone
from sites s join public.branches b on b.id=s.branch
join (values('north','zone east today',0,100),('south','zone west today',0,50),('south','zone west tomorrow',1,999))
  x(site,label,day_offset,amount) on x.site=s.site;
set local role authenticated;
select pg_temp.use_actor('owner');
create temp table timezones as select public.owner_overview_breakdown(pg_temp.f('alpha')) as breakdown;
select ok((select c->>'order_count'='2' and c->>'net_minor'='150'
  from timezones,jsonb_array_elements(breakdown->'currency_totals') c where c->>'currency_code'='JPY'),
  'rolling Today includes each branch civil day separately and excludes tomorrow from the western branch');
select ok((select b->>'order_count'='0' and b->>'net_minor'='0' and b->>'currency_code'='CAD'
  and not (breakdown->'current_currencies' ? 'CAD')
  and not exists(select from jsonb_array_elements(breakdown->'currency_totals') c where c->>'currency_code'='CAD')
  from timezones,jsonb_array_elements(breakdown->'branches') b where b->>'branch_id'=pg_temp.f('empty branch')::text),
  'permitted active branch with no billed orders appears once in its configured currency without creating currency evidence');
reset role;

select ok((select count(*)=5 and bool_and(not p.prosecdef and not has_function_privilege('anon',p.oid,'execute')
  and not has_function_privilege('service_role',p.oid,'execute') and has_function_privilege('authenticated',p.oid,'execute'))
  from pg_proc p where p.pronamespace='public'::regnamespace and p.proname in
  ('owner_overview_breakdown','owner_overview_contributors','owner_top_items_by_quantity','owner_overview_recent_orders','owner_overview_shifts')),
  'all five public wrappers are invokers executable only by authenticated clients');
select ok((select count(*)=7 and bool_and(not has_function_privilege('authenticated',p.oid,'execute')
  and not has_function_privilege('anon',p.oid,'execute') and not has_function_privilege('service_role',p.oid,'execute'))
  from pg_proc p where p.pronamespace='app'::regnamespace and p.proname in
  ('overview_read_currency','overview_branch_windows','overview_orders','overview_payments','overview_day_part','overview_pending_web','overview_shift_rows')),
  'client roles cannot call unguarded internal fact or scope readers');
select * from finish();
rollback;
