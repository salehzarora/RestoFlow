-- Synthetic ledger. All fixtures and the emulated tenant sessions roll back.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = extensions, public, pg_catalog;
set local timezone = 'UTC';
select no_plan();

create function pg_temp.f(label text) returns uuid language sql immutable as $$
  select md5('web-delivery-reporting-001/' || label)::uuid;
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
insert into orders(id,organization_id,restaurant_id,branch_id,device_id,pin_session_id,
 opened_by_employee_profile_id,resolved_membership_id,order_type,status,currency_code,subtotal_minor,
 discount_total_minor,grand_total_minor,local_operation_id,fulfillment,delivery_fee_minor)
 select pg_temp.f(label),org,rest,branch,pos,pin,pg_temp.f('employee/owner'),pg_temp.f('member/owner'),
 'takeaway',state,'ILS',subtotal,0,subtotal+coalesce(fee,0),label,
 case when fee is not null then 'delivery' end,fee
 from sites join (values ('meal','north','completed',10000,1000), ('collection','north','submitted',500,null::int),
 ('cancel','north','cancelled',1000,500),('free','south','submitted',3000,0),
 ('pending','south','submitted',4000,500)) v(label,location,state,subtotal,fee) on v.location=site;
insert into payments(id,organization_id,restaurant_id,branch_id,order_id,device_id,taken_by_employee_profile_id,
 resolved_membership_id,method,status,amount_minor,tendered_minor,change_minor,currency_code,local_operation_id)
 select pg_temp.f('paid'),org,rest,branch,pg_temp.f('meal'),pos,pg_temp.f('employee/owner'),
 pg_temp.f('member/owner'),'cash','completed',11000,11000,0,'ILS','cash-1' from sites where site='north';
set local role authenticated;
select set_config('app.current_app_user_id',pg_temp.f('owner')::text,true);
create function pg_temp.summary(site text) returns jsonb language sql as $$
 select public.owner_overview_breakdown(pg_temp.f('alpha'),pg_temp.f('restaurant/alpha'),pg_temp.f(site));
$$;
select is(pg_temp.summary('north')#>>'{currency_totals,0,net_minor}','10500','food sales exclude fees including mixed pickup and delivery');
select is(pg_temp.summary('north')#>>'{currency_totals,0,collected_minor}','11000','cash collections include the fee');
select is(pg_temp.summary('north')#>>'{order_types,0,order_type}','delivery','distinct order type');
select is(pg_temp.summary('north')#>>'{order_types,0,net_minor}','10000','100 in restaurant sales');
select is(pg_temp.summary('north')#>>'{order_types,0,delivery_fee_minor}','1000','10 in delivery fees with cancellation excluded');
select is(pg_temp.summary('north')#>>'{order_types,0,delivery_total_minor}','11000','110 on invoice');
select is(pg_temp.summary('south')#>>'{order_types,0,order_count}','2','free delivery still counts');
select is(pg_temp.summary('south')#>>'{order_types,0,delivery_fee_minor}','500','fees are scoped by branch');
select is(public.owner_order_history(pg_temp.f('alpha'),pg_temp.f('restaurant/alpha'),pg_temp.f('north'),
 p_order_type=>'delivery',p_status=>'completed')#>>'{orders,0,delivery_fee_minor}','1000','owner history delivery filter and fee');
select is(public.owner_order_detail(pg_temp.f('alpha'),pg_temp.f('restaurant/alpha'),pg_temp.f('north'),pg_temp.f('meal'))#>>'{order,delivery_fee_minor}','1000','delivery receipt includes fee');
select is(public.owner_active_orders(pg_temp.f('alpha'),pg_temp.f('restaurant/alpha'),pg_temp.f('south'),
 p_order_type=>'delivery')#>>'{orders,0,order_type}','delivery','active board identifies delivery');
select is(public.owner_overview_contributors(pg_temp.f('alpha'),pg_temp.f('restaurant/alpha'),pg_temp.f('north'),
 'today',null,null,'order_type','delivery',10,null,'ILS')#>>'{rows,0,amount_minor}','10000','delivery drilldown omits fees');
select is(public.owner_overview_breakdown(pg_temp.f('alpha'),pg_temp.f('restaurant/alpha'),pg_temp.f('north'),
 'yesterday')#>'{order_types}','[]'::jsonb,'unrelated period excludes today');
select set_config('app.current_app_user_id',pg_temp.f('foreign-owner')::text,true);
select throws_ok($$select pg_temp.summary('north')$$,'42501',null,'another tenant cannot see delivery revenue');
select * from finish();
rollback;
