-- BIZBOT-ADMIN-OPS-DB-002
-- Hosted safeupdate rejects even the unrestricted writes to the former
-- scratch table. Keep intermediate data local to a single SQL statement.
-- Replace only the inner function, preserving its grants and public wrapper.
begin;

create or replace function app.platform_admin_restaurant_operations(
  p_reason     text,
  p_limit      integer default 50,
  p_offset     integer default 0,
  p_search     text    default null,
  p_org_status text    default null,
  p_sort       text    default 'name_asc',
  p_with_sales boolean default null
)
  returns jsonb
  language plpgsql
  volatile              -- it appends an audit row
  security definer
  set search_path = ''
as $$
declare
  v_actor   uuid;
  v_limit   integer := least(greatest(coalesce(p_limit, 50), 1), 200);
  v_offset  integer := greatest(coalesce(p_offset, 0), 0);
  v_search  text    := nullif(btrim(coalesce(p_search, '')), '');
  v_sort    text    := coalesce(nullif(btrim(coalesce(p_sort, '')), ''), 'name_asc');
  v_candidates integer;
  v_total   integer;
  v_rows    jsonb;
  v_totals  jsonb;
begin
  v_actor := app.platform_admin_guard(p_reason);

  if p_org_status is not null and p_org_status not in ('active', 'suspended') then
    raise exception 'platform admin: unknown organization status %', p_org_status
      using errcode = '22023';
  end if;
  if v_sort not in ('name_asc', 'name_desc', 'organization_asc', 'organization_desc',
                    'sales_desc', 'sales_asc', 'orders_desc', 'orders_asc') then
    raise exception 'platform admin: unknown sort %', v_sort using errcode = '22023';
  end if;

  insert into public.platform_admin_audit_events
    (actor_app_user_id, target_organization_id, action, reason, details)
  values
    (v_actor, null, 'platform.restaurant.operations.read', btrim(p_reason),
     jsonb_build_object('limit', v_limit, 'offset', v_offset, 'sort', v_sort));

  -- The marker the owner-report gate looks for. Transaction-local, so it cannot
  -- outlive this call, and it is cleared explicitly below.
  perform set_config('app.platform_report_read', 'on', true);

  -- Stop at the first excess candidate. The bound and report inputs share
  -- a snapshot, so the cap cannot change between counting and reporting.
  with candidates as materialized (
    select r.id as restaurant_id, r.name as restaurant_name,
           r.status as restaurant_status, o.id as organization_id,
           o.name as organization_name, o.status as organization_status
      from public.restaurants r
      join public.organizations o on o.id = r.organization_id
     where r.deleted_at is null
       and o.deleted_at is null
       and (p_org_status is null or o.status = p_org_status)
       and (v_search is null
            or r.name ilike '%' || v_search || '%'
            or o.name ilike '%' || v_search || '%')
     limit 201
  ), reports as materialized (
    -- Compute the owner's full report once per candidate, before paging.
    select c.*, app.owner_report_range(
             c.organization_id, c.restaurant_id, null, 'today') as report
      from candidates c
     where (select count(*) from candidates) <= 200
  ), operations as (
    select t.restaurant_id, t.restaurant_name, t.restaurant_status,
           t.organization_id, t.organization_name, t.organization_status,
           (select count(*)::integer from public.branches b
             where b.restaurant_id = t.restaurant_id and b.deleted_at is null) as branches_count,
           t.report ->> 'currency_code' as currency_code,
           t.report ->> 'range_end' as reporting_date,
           coalesce((t.report -> 'current' ->> 'order_count')::bigint, 0) as today_orders_count,
           coalesce((t.report -> 'current' ->> 'net_minor')::bigint, 0) as today_revenue_minor,
           coalesce((
             select jsonb_agg(distinct u.email order by u.email)
               from public.memberships m
               join public.app_users u on u.id = m.app_user_id
              where m.organization_id = t.organization_id
                and m.role = 'org_owner'
                and m.status = 'active'
                and m.deleted_at is null
                and u.is_active
                and coalesce(btrim(u.email), '') <> ''
           ), '[]'::jsonb) as owner_contacts
      from reports t
  ), filtered as materialized (
    select * from operations
     where p_with_sales is null or (today_revenue_minor <> 0) = p_with_sales
  ), ranked as (
    select p.*,
           row_number() over (
             order by
               case when v_sort = 'sales_desc'  then p.today_revenue_minor end desc nulls last,
               case when v_sort = 'sales_asc'   then p.today_revenue_minor end asc  nulls last,
               case when v_sort = 'orders_desc' then p.today_orders_count  end desc nulls last,
               case when v_sort = 'orders_asc'  then p.today_orders_count  end asc  nulls last,
               case when v_sort = 'organization_desc' then lower(p.organization_name) end desc,
               case when v_sort in ('organization_asc') then lower(p.organization_name) end asc,
               case when v_sort = 'name_desc' then lower(p.restaurant_name) end desc,
               -- name_asc is the tiebreaker for EVERY sort, so paging is
               -- stable: without a total order two equal-revenue restaurants
               -- could swap between page 1 and page 2 and one would vanish.
               lower(p.restaurant_name) asc,
               p.restaurant_id asc
           ) as rn
      from filtered p
  ), page_rows as (
    select coalesce(jsonb_agg(
             jsonb_build_object(
               'restaurant_id',       k.restaurant_id,
               'restaurant_name',     k.restaurant_name,
               'restaurant_status',   k.restaurant_status,
               'organization_id',     k.organization_id,
               'organization_name',   k.organization_name,
               'organization_status', k.organization_status,
               'branches_count',      k.branches_count,
               'currency_code',       k.currency_code,
               'reporting_date',      k.reporting_date,
               'today_orders_count',  k.today_orders_count,
               'today_revenue_minor', k.today_revenue_minor,
               'owner_contacts',      k.owner_contacts)
             order by k.rn), '[]'::jsonb) as items
      from ranked k
     where k.rn > v_offset and k.rn <= v_offset::bigint + v_limit
  ), currency_totals as (
    -- Totals cover all matches, not just the page. Never mix currencies.
    select coalesce(currency_code, '') as currency_code,
           count(*)::integer as n,
           sum(today_orders_count)::bigint as orders,
           sum(today_revenue_minor)::bigint as revenue
      from filtered
     group by 1
  )
  select (select count(*)::integer from candidates),
         (select count(*)::integer from filtered),
         (select items from page_rows),
         coalesce(jsonb_agg(
           jsonb_build_object(
             'currency_code',       c.currency_code,
             'restaurants_count',   c.n,
             'today_orders_count',  c.orders,
             'today_revenue_minor', c.revenue)
           order by c.currency_code), '[]'::jsonb)
    into v_candidates, v_total, v_rows, v_totals
    from currency_totals c;

  perform set_config('app.platform_report_read', '', true);

  if v_candidates > 200 then
    raise exception 'platform admin: more than 200 restaurants match; narrow the search'
      using errcode = '22023';
  end if;

  return jsonb_build_object(
    'ok', true,
    'rows', v_rows,
    'total_count', v_total,
    'totals_by_currency', v_totals,
    'limit', v_limit,
    'offset', v_offset,
    'server_ts', now());
end;
$$;

commit;
