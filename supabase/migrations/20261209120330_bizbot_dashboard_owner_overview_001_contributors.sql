-- BIZBOT-DASHBOARD-OWNER-OVERVIEW-001. Read-only, branch-local owner analytics.
-- Use the same membership allowlist as the financial reports. Aggregates can
-- be viewed during scoped support, individual order/payment rows require a
-- covering tenant membership (the same boundary as owner_order_history).
create function app.overview_read_currency(
  p_organization_id uuid, p_restaurant_id uuid, p_branch_id uuid, p_allow_support boolean
) returns text language plpgsql stable security invoker set search_path = '' as $$
declare
  actor_id uuid := app.current_app_user_id();
  currency text;
begin
  if actor_id is null or p_organization_id is null then
    raise exception 'Dashboard access denied' using errcode = '42501';
  end if;
  if not (p_allow_support and coalesce(app.platform_support_can_read_scope(
      p_organization_id, p_restaurant_id, p_branch_id), false))
     and not exists (
       select 1 from public.memberships m
       where m.organization_id = p_organization_id and m.app_user_id = actor_id
         and m.status = 'active' and m.deleted_at is null
         and m.role in ('cashier','manager','restaurant_owner','org_owner','accountant')
         and (m.restaurant_id is null or m.restaurant_id = p_restaurant_id)
         and (m.branch_id is null or m.branch_id = p_branch_id)
     ) then
    raise exception 'Dashboard access denied' using errcode = '42501';
  end if;

  select coalesce(r.currency_override, org.default_currency) into currency
    from public.organizations org
    left join public.restaurants r on r.organization_id = org.id
      and r.id = p_restaurant_id and r.deleted_at is null
    where org.id = p_organization_id and org.deleted_at is null
      and (p_restaurant_id is null or r.id is not null)
      and (p_branch_id is null or exists (
        select 1 from public.branches b where b.id = p_branch_id
          and b.organization_id = org.id and b.deleted_at is null
          and (p_restaurant_id is null or b.restaurant_id = p_restaurant_id)
      ));
  if not found then
    raise exception 'Dashboard access denied' using errcode = '42501';
  end if;
  return currency;
end;
$$;

-- Compute both windows as local calendar days before converting to instants;
-- the elapsed hours can change across a daylight-saving transition.
create function app.overview_branch_windows(
  p_organization_id uuid, p_restaurant_id uuid, p_branch_id uuid,
  p_range text, p_start date, p_end date
) returns table (restaurant_id uuid, branch_id uuid, branch_name text, zone text,
                 previous_start timestamptz, current_start timestamptz, current_until timestamptz)
language plpgsql stable security invoker set search_path = '' as $$
declare
  days integer;
begin
  if p_start is not null or p_end is not null then
    if p_start is null or p_end is null or p_end - p_start not between 0 and 91 then
      raise exception 'Invalid inclusive dashboard date range' using errcode = '22023';
    end if;
    days := p_end - p_start + 1;
  else
    days := case p_range when 'today' then 1 when 'yesterday' then 1 when 'last7' then 7
                         when 'last30' then 30 when 'last60' then 60 when 'last90' then 90 end;
    if days is null then
      raise exception 'Invalid dashboard range' using errcode = '22023';
    end if;
  end if;
  return query
    select b.restaurant_id, b.id, b.name, z.tz,
           (dates.end_day + 1 - 2 * days)::timestamp at time zone z.tz,
           (dates.end_day + 1 - days)::timestamp at time zone z.tz,
           (dates.end_day + 1)::timestamp at time zone z.tz
    from public.branches b
    join public.restaurants r on r.id = b.restaurant_id and r.organization_id = b.organization_id
    cross join lateral (select coalesce(b.timezone, r.timezone) as tz) z
    cross join lateral (select coalesce(p_end, (now() at time zone z.tz)::date
                                       - case when p_range = 'yesterday' then 1 else 0 end) as end_day) dates
    where b.organization_id = p_organization_id and b.deleted_at is null and r.deleted_at is null
      and (p_restaurant_id is null or b.restaurant_id = p_restaurant_id)
      and (p_branch_id is null or b.id = p_branch_id) and z.tz is not null;
end;
$$;

-- These two private relations back both the breakdowns and the drill-downs.
-- Keep indexed timestamps bare in the predicates. The request is the evidence
-- for web origin, because accepting a Storefront request uses a POS device.
create function app.overview_orders(
  org_id uuid, rest_id uuid, branch_filter uuid, range_name text, date_start date, date_end date,
  with_previous boolean
) returns table (id uuid, status text, order_type text, receipt_number text,
                 currency_code text, subtotal_minor bigint, discount_total_minor bigint, grand_total_minor bigint,
                 branch_id uuid, branch_name text, zone text, occurred timestamptz,
                 in_period boolean, channel text)
language sql stable security invoker as $$
  select o.id, o.status, o.order_type, o.receipt_number, o.currency_code,
         o.subtotal_minor, o.discount_total_minor, o.grand_total_minor,
         b.branch_id, b.branch_name, b.zone, o.created_at, o.created_at >= b.current_start,
         case when web.id is not null then 'web'
              when d.device_type in ('pos','kiosk') then d.device_type else 'unknown' end
  from app.overview_branch_windows(org_id, rest_id, branch_filter, range_name, date_start, date_end) b
  join public.orders o on o.organization_id = org_id and o.restaurant_id = b.restaurant_id
    and o.branch_id = b.branch_id and o.deleted_at is null
    and o.created_at >= case when with_previous then b.previous_start else b.current_start end
    and o.created_at < b.current_until
  left join public.web_order_requests web on web.canonical_order_id = o.id and web.status = 'accepted'
    and web.organization_id = org_id and web.restaurant_id = o.restaurant_id and web.branch_id = o.branch_id
  left join public.devices d on d.id = o.device_id and d.organization_id = org_id
    and d.restaurant_id = o.restaurant_id and d.branch_id = o.branch_id;
$$;

create function app.overview_payments(
  org_id uuid, rest_id uuid, branch_filter uuid, range_name text, date_start date, date_end date,
  with_previous boolean
) returns table (id uuid, order_id uuid, method text, amount_minor bigint, currency_code text,
                 receipt_number text, branch_name text, zone text, occurred timestamptz, in_period boolean)
language sql stable security invoker as $$
  select p.id, o.id, p.method, p.amount_minor, p.currency_code, o.receipt_number,
         b.branch_name, b.zone, p.created_at, p.created_at >= b.current_start
  from app.overview_branch_windows(org_id, rest_id, branch_filter, range_name, date_start, date_end) b
  join public.payments p on p.organization_id = org_id and p.restaurant_id = b.restaurant_id
    and p.branch_id = b.branch_id and p.deleted_at is null and p.status = 'completed'
    and p.created_at >= case when with_previous then b.previous_start else b.current_start end
    and p.created_at < b.current_until
  join public.orders o on o.id = p.order_id and o.organization_id = org_id
    and o.branch_id = p.branch_id and o.restaurant_id = p.restaurant_id
    and o.deleted_at is null and o.status not in ('voided','cancelled');
$$;

-- Public entry points below call only guarded implementations in app.

-- Yesterday uses the branch's wall clock, not a 24-hour subtraction. Comparing
-- local timestamps also handles a missing or repeated hour on yesterday's date.
create function app.overview_day_part(occurred timestamptz, zone text, snapshot_at timestamptz)
returns text language sql stable strict security invoker set search_path = '' as $$
  select case
    when local_event::date = local_now::date and occurred <= snapshot_at then 'today_so_far'
    when local_event::date = local_now::date - 1 and local_event::time <= local_now::time then 'yesterday_so_far'
  end
  from (select occurred at time zone zone as local_event, snapshot_at at time zone zone as local_now) clock;
$$;

-- This operational widget exposes just the short-lived pending queue and its
-- expiry. A branch can finish outstanding requests after disabling new intake.
create function app.overview_pending_web(org_id uuid, rest_id uuid, branch_filter uuid)
returns jsonb language sql stable security invoker set search_path = '' as $$
  with channels as (
    select c.branch_id, c.restaurant_id, b.name, c.submission_enabled and s.ordering_enabled as enabled
      from public.web_order_channel_settings c
      join public.branches b on b.id=c.branch_id and b.organization_id=c.organization_id and b.restaurant_id=c.restaurant_id
      join public.restaurants r on r.id=b.restaurant_id and r.organization_id=c.organization_id
      join public.organizations org on org.id=c.organization_id
      left join app.online_order_settings s on (s.organization_id,s.restaurant_id,s.branch_id)=(c.organization_id,c.restaurant_id,c.branch_id)
      where c.organization_id=org_id and (rest_id is null or c.restaurant_id=rest_id)
        and (branch_filter is null or c.branch_id=branch_filter)
        and b.deleted_at is null and b.status='active' and r.deleted_at is null and r.status='active'
        and org.deleted_at is null and org.status='active'
  ), pending as (
    select w.id, w.created_at, w.expires_at, c.name
      from channels c join public.web_order_requests w on w.organization_id=org_id
        and w.restaurant_id=c.restaurant_id and w.branch_id=c.branch_id
      where w.status='pending' and w.expires_at > now()
  )
  select case when exists(select 1 from channels where enabled) or exists(select 1 from pending)
    then coalesce((select jsonb_agg(jsonb_build_object(
      'request_id',id, 'request_code','#' || upper(right(replace(id::text,'-',''),6)), 'branch_name',name,
      'created_at',to_char(created_at at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
      'expires_at',to_char(expires_at at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'))
      order by expires_at, id) from pending),'[]'::jsonb) end;
$$;

create function app.owner_overview_contributors(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_start date default null, p_end date default null,
  p_metric text default null, p_filter text default null, p_limit integer default 25,
  p_cursor text default null, p_currency_code text default null
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  is_payment boolean := p_metric in ('collected','cash','last_cash','tender');
  is_day_part boolean := p_metric in ('today_so_far','yesterday_so_far');
  is_prior boolean := p_metric in ('prior_completed','prior_discounts');
  order_metric text := case p_metric when 'prior_completed' then 'completed' when 'prior_discounts' then 'discounts' else p_metric end;
  snapshot_at timestamptz;
  page_size integer := least(100, greatest(1, coalesce(p_limit, 25)));
  filter_id uuid;
  cursor_ts timestamptz;
  cursor_id uuid;
  result jsonb;
begin
  perform app.overview_read_currency(p_organization_id, p_restaurant_id, p_branch_id, false);
  if p_metric is null or p_metric not in ('gross','net','orders','average','completed','open',
    'unpaid','cash','collected','last_cash','discounts','voids','tender','item','order_type','branch','channel','hour',
    'today_so_far','yesterday_so_far','edit_activity','prior_completed','prior_discounts')
    or (p_currency_code is not null and p_currency_code !~ '^[A-Z]{3}$') then
    raise exception 'Invalid dashboard metric or currency' using errcode = '22023';
  end if;
  if is_day_part then
    begin
      snapshot_at := p_filter::timestamptz;
    exception when data_exception then
      raise exception 'Invalid comparison snapshot' using errcode='22023';
    end;
    if p_range is distinct from 'today' or p_start is not null or p_end is not null or p_filter is null
       or p_filter !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}([.][0-9]{1,6})?Z$'
       or snapshot_at > now() or snapshot_at < now()-interval '24 hours' then
      raise exception 'Invalid comparison snapshot' using errcode='22023';
    end if;
  elsif p_metric in ('branch','item','channel','order_type','tender','hour') then
    if nullif(btrim(p_filter), '') is null
       or (p_metric = 'channel' and p_filter not in ('pos','kiosk','web','unknown'))
       or (p_metric = 'hour' and p_filter !~ '^([0-9]|1[0-9]|2[0-3])$') then
      raise exception 'Invalid dashboard metric filter' using errcode = '22023';
    end if;
    if p_metric in ('branch','item') then
      begin
        filter_id := p_filter::uuid;
      exception when invalid_text_representation then
        raise exception 'Invalid dashboard metric identifier' using errcode = '22023';
      end;
    end if;
  elsif p_filter is not null then
    raise exception 'Unexpected dashboard metric filter' using errcode = '22023';
  end if;
  if p_cursor is not null then
    begin
      if cardinality(string_to_array(p_cursor, '|')) <> 2 or p_metric = 'last_cash' then
        raise exception 'Invalid cursor' using errcode = '22023';
      end if;
      cursor_ts := split_part(p_cursor, '|', 1)::timestamptz;
      cursor_id := split_part(p_cursor, '|', 2)::uuid;
    exception when data_exception then
      raise exception 'Invalid dashboard cursor' using errcode = '22023';
    end;
  end if;
  if p_metric = 'last_cash' then page_size := 1; end if;

  with matched as (
    select o.occurred, o.id as row_id, o.id as order_id, null::uuid as payment_id,
           o.receipt_number, o.branch_name, o.zone, o.currency_code, null::text as method,
           case order_metric when 'gross' then coalesce(lines.gross, 0)
                         when 'discounts' then coalesce(lines.discount, 0) + o.discount_total_minor
                         when 'voids' then o.grand_total_minor
                         when 'item' then lines.item_revenue
                         else o.subtotal_minor - o.discount_total_minor end as amount_minor,
           case when p_metric = 'item' then lines.quantity end as quantity, null::integer as edit_number
    from app.overview_orders(p_organization_id, p_restaurant_id, p_branch_id,
                             case when is_day_part then 'last7' else p_range end, p_start, p_end, is_prior) o
    left join lateral (
      select sum(i.line_total_minor + i.line_discount_minor)::bigint as gross,
             sum(i.line_discount_minor)::bigint as discount, sum(i.line_total_minor)::bigint as item_revenue,
             sum(i.quantity)::bigint as quantity
      from public.order_items i where order_metric in ('gross','discounts','item')
        and i.organization_id = p_organization_id and i.order_id = o.id
        and i.deleted_at is null and i.status not in ('voided','cancelled')
        and (p_metric <> 'item' or i.menu_item_id = filter_id)
    ) lines on true
    where not is_payment and p_metric <> 'edit_activity' and (cursor_ts is null or (o.occurred, o.id) < (cursor_ts, cursor_id))
      and (not is_prior or not o.in_period)
      and (not is_day_part or app.overview_day_part(o.occurred,o.zone,snapshot_at)=p_metric)
      and (p_currency_code is null or p_currency_code = o.currency_code)
      and case when p_metric = 'voids' then o.status = 'voided'
               else o.status not in ('voided','cancelled','draft') end
      and case order_metric
        when 'completed' then o.status = 'completed'
        when 'open' then o.status <> 'completed'
        when 'unpaid' then not app.order_is_fully_settled(p_organization_id, o.id)
        when 'discounts' then coalesce(lines.discount, 0) + o.discount_total_minor <> 0
        when 'item' then lines.quantity is not null
        when 'order_type' then o.order_type = p_filter
        when 'branch' then o.branch_id = filter_id
        when 'channel' then o.channel = p_filter
        when 'hour' then extract(hour from o.occurred at time zone o.zone)::integer::text = p_filter
        else true end
    union all
    select p.occurred, p.id, p.order_id, p.id, p.receipt_number, p.branch_name, p.zone,
           p.currency_code, p.method, p.amount_minor, null::bigint, null::integer
    from app.overview_payments(p_organization_id, p_restaurant_id, p_branch_id, p_range, p_start, p_end, false) p
    where is_payment and (cursor_ts is null or (p.occurred, p.id) < (cursor_ts, cursor_id))
      and (p_currency_code is null or p_currency_code = p.currency_code)
      and case p_metric when 'tender' then p.method = p_filter when 'collected' then true else p.method = 'cash' end
    union all
    select e.created_at, e.id, o.id, null::uuid, o.receipt_number, b.branch_name, b.zone,
           o.currency_code, null::text, 0::bigint, null::bigint, e.edit_number
      from app.overview_branch_windows(p_organization_id,p_restaurant_id,p_branch_id,p_range,p_start,p_end) b
      join public.order_edits e on e.organization_id=p_organization_id and e.restaurant_id=b.restaurant_id
        and e.branch_id=b.branch_id and e.deleted_at is null and e.created_at >= b.current_start and e.created_at < b.current_until
      join public.orders o on o.id=e.order_id and o.organization_id=e.organization_id
        and o.branch_id=e.branch_id and o.restaurant_id=e.restaurant_id and o.deleted_at is null
      where p_metric='edit_activity' and (cursor_ts is null or (e.created_at,e.id)<(cursor_ts,cursor_id))
        and (p_currency_code is null or p_currency_code=o.currency_code)
  ), page as (
    select * from matched order by occurred desc, row_id desc limit page_size + 1
  ), numbered as (
    select page.*, row_number() over (order by occurred desc, row_id desc) as position from page
  )
  select jsonb_build_object('ok', true, 'rows', coalesce(jsonb_agg(
    jsonb_build_object('order_id', order_id, 'order_code', '#' || upper(right(replace(order_id::text, '-', ''), 6)),
      'payment_id', payment_id, 'receipt_number', receipt_number,
      'occurred_at', to_char(occurred at time zone zone, 'YYYY-MM-DD HH24:MI'), 'branch_name', branch_name,
      'currency_code', currency_code, 'method', method, 'amount_minor', amount_minor, 'quantity', quantity,
      'edit_number', edit_number)
    order by position) filter (where position <= page_size), '[]'::jsonb),
    'next_cursor', case when count(*) > page_size and p_metric <> 'last_cash'
      then max(occurred::text || '|' || row_id::text) filter (where position = page_size) end)
    into result from numbered;
  return result;
end;
$$;

-- The financial report counts closed shifts by their branch-local closing
-- date, but open shifts by their current status over all dates. Shifts carry
-- no currency column. Only payments explicitly stamped to that shift provide
-- currency evidence, including payments from before the closing date.
create function app.overview_shift_rows(
  org_id uuid, rest_id uuid, branch_filter uuid, range_name text, date_start date, date_end date, mode text
) returns table (id uuid, branch_id uuid, branch_name text, zone text, status text,
  opened_at timestamptz, closed_at timestamptz, occurred timestamptz, opened_by uuid, closed_by uuid,
  expected_minor bigint, counted_minor bigint, variance_minor bigint, currency_code text)
language sql stable security invoker as $$
  with branches as (
    select w.restaurant_id,w.branch_id,w.branch_name,w.zone,w.current_start,w.current_until
    from app.overview_branch_windows(org_id,rest_id,branch_filter,range_name,date_start,date_end) w where mode='closed'
    union all
    select b.restaurant_id,b.id,b.name,coalesce(b.timezone,r.timezone,'UTC'),null::timestamptz,null::timestamptz
    from public.branches b join public.restaurants r on r.id=b.restaurant_id and r.organization_id=b.organization_id
    where mode='open' and b.organization_id=org_id and (rest_id is null or b.restaurant_id=rest_id)
      and (branch_filter is null or b.id=branch_filter)
  )
  select s.id,b.branch_id,b.branch_name,b.zone,s.status,s.opened_at,s.closed_at,
    case mode when 'open' then s.opened_at else s.closed_at end,
    s.opened_by_employee_profile_id,s.closed_by_employee_profile_id,
    s.expected_total_minor,s.counted_total_minor,s.variance_minor,
    (select case when min(p.currency_code)=max(p.currency_code) then min(p.currency_code) end from public.payments p
       where p.organization_id=org_id and p.restaurant_id=b.restaurant_id and p.branch_id=b.branch_id and p.shift_id=s.id
         and p.deleted_at is null and p.status='completed')
  from branches b join public.shifts s on s.organization_id=org_id and s.restaurant_id=b.restaurant_id
    and s.branch_id=b.branch_id and s.deleted_at is null
  where (mode='open' and s.status in ('opening','open','closing'))
     or (mode='closed' and s.status in ('closed','reconciled') and s.closed_at >= b.current_start and s.closed_at < b.current_until);
$$;

create function app.owner_overview_breakdown(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_start date default null, p_end date default null
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  result jsonb;
begin
  perform app.overview_read_currency(p_organization_id, p_restaurant_id, p_branch_id, true);
  with orders as (
    select * from app.overview_orders(p_organization_id, p_restaurant_id, p_branch_id,
                                     p_range, p_start, p_end, true)
  ), payments as (
    select * from app.overview_payments(p_organization_id, p_restaurant_id, p_branch_id,
                                       p_range, p_start, p_end, true)
  ), billed as (
    select id, branch_id, branch_name, channel, order_type, currency_code, discount_total_minor,
           subtotal_minor - discount_total_minor as net_minor
    from orders where in_period and status not in ('cancelled','voided','draft')
  ), recorded_branches as (
    select branch_id, branch_name, currency_code, count(*) as order_count, sum(net_minor)::bigint as net_minor
    from billed group by branch_id, branch_name, currency_code
  ), active_branches as (
    select b.id,b.name,coalesce(r.currency_override,org.default_currency) as configured_currency
    from public.branches b join public.restaurants r on r.organization_id=b.organization_id and r.id=b.restaurant_id
      join public.organizations org on org.id=b.organization_id
    where b.organization_id=p_organization_id and (p_restaurant_id is null or b.restaurant_id=p_restaurant_id)
      and (p_branch_id is null or b.id=p_branch_id) and b.status='active' and r.status='active' and org.status='active'
      and b.deleted_at is null and r.deleted_at is null and org.deleted_at is null and coalesce(b.timezone,r.timezone) is not null
  ), branches as (
    -- Keep historically billed branches even if they have since become inactive.
    select coalesce(h.branch_id,a.id) as branch_id, coalesce(h.branch_name,a.name) as branch_name,
           coalesce(h.currency_code,a.configured_currency) as currency_code,
           coalesce(h.order_count,0) as order_count, coalesce(h.net_minor,0) as net_minor
    from active_branches a full join recorded_branches h on h.branch_id=a.id
  ), currency_sales as (
    select b.currency_code,count(*) as order_count,sum(b.net_minor)::bigint as net_minor,
           sum(b.discount_total_minor)::bigint as order_discount from billed b group by b.currency_code
  ), currency_lines as (
    select b.currency_code,sum(i.line_total_minor+i.line_discount_minor)::bigint as gross_minor,
           sum(i.line_discount_minor)::bigint as line_discount
    from billed b join public.order_items i on i.organization_id=p_organization_id and i.order_id=b.id
      and i.deleted_at is null and i.status not in ('cancelled','voided') group by b.currency_code
  ), currency_collections as (
    select p.currency_code,sum(p.amount_minor)::bigint as collected_minor,
           sum(p.amount_minor) filter (where p.method='cash') as cash_minor
    from payments p where p.in_period group by p.currency_code
  ), currency_totals as (
    select coalesce(s.currency_code,p.currency_code) as currency_code,coalesce(s.order_count,0) as order_count,
           coalesce(s.net_minor,0) as net_minor,coalesce(l.gross_minor,0) as gross_minor,
           coalesce(s.order_discount,0)+coalesce(l.line_discount,0) as discount_minor,
           coalesce(p.collected_minor,0) as collected_minor,coalesce(p.cash_minor,0)::bigint as cash_minor
    from currency_sales s full join currency_collections p on p.currency_code=s.currency_code
      left join currency_lines l on l.currency_code=s.currency_code
  ), channels as (
    select channel, currency_code, count(*) as order_count, sum(net_minor)::bigint as net_minor
    from billed group by channel, currency_code
  ), order_types as (
    select order_type, currency_code, count(*) as order_count, sum(net_minor)::bigint as net_minor
    from billed group by order_type, currency_code
  ), currencies as (
    select in_period, currency_code from orders where status not in ('cancelled','draft')
    union
    select in_period, currency_code from payments
  ), day_parts as (
    select app.overview_day_part(occurred,zone,now()) as part, currency_code,
           subtotal_minor-discount_total_minor as net_minor
      from orders where p_range='today' and p_start is null and p_end is null
        and status not in ('cancelled','voided','draft')
  ), shift_codes as materialized (
    select currency_code from app.overview_shift_rows(
      p_organization_id,p_restaurant_id,p_branch_id,p_range,p_start,p_end,'closed')
  ), running_totals as (
    select count(*) filter (where part='today_so_far') as today_orders,
           count(*) filter (where part='yesterday_so_far') as yesterday_orders,
           case when count(distinct currency_code)=1 then min(currency_code) end as currency,
           coalesce(sum(net_minor) filter (where part='today_so_far'),0) as today_net,
           coalesce(sum(net_minor) filter (where part='yesterday_so_far'),0) as yesterday_net
      from day_parts where part is not null
  )
  select jsonb_build_object('ok', true,
    'currency_totals',coalesce((select jsonb_agg(to_jsonb(c) order by c.currency_code) from currency_totals c),'[]'),
    'closed_shift_currency', (select case when count(*)=count(currency_code) and min(currency_code)=max(currency_code)
      then min(currency_code) end from shift_codes),
    'same_time', case when p_range='today' and p_start is null and p_end is null then
      (select jsonb_build_object('as_of',to_char(now() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
        'today_orders',today_orders, 'yesterday_orders',yesterday_orders, 'currency_code',currency,
        'today_net_minor',case when currency is not null then today_net end,
        'yesterday_net_minor',case when currency is not null then yesterday_net end)
        from running_totals) end,
    'pending_web',case when not app.platform_support_can_read_scope(p_organization_id,p_restaurant_id,p_branch_id)
      then app.overview_pending_web(p_organization_id,p_restaurant_id,p_branch_id) end,
    'branches', coalesce((select jsonb_agg(to_jsonb(b) order by b.branch_name, b.branch_id, b.currency_code) from branches b), '[]'),
    'channels', coalesce((select jsonb_agg(to_jsonb(c) order by c.channel, c.currency_code) from channels c), '[]'),
    'order_types', coalesce((select jsonb_agg(to_jsonb(t) order by t.order_type, t.currency_code) from order_types t), '[]'),
    'current_currencies', coalesce((select jsonb_agg(currency_code order by currency_code) from currencies where in_period), '[]'),
    'prior_currencies', coalesce((select jsonb_agg(currency_code order by currency_code) from currencies where not in_period), '[]'))
    into result;
  return result;
end;
$$;

-- Rank the full population, then take the requested number of items.
create function app.owner_top_items_by_quantity(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_start date default null, p_end date default null, p_limit integer default 10
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  currency text := app.overview_read_currency(p_organization_id, p_restaurant_id, p_branch_id, true);
  row_limit integer := least(50, greatest(1, coalesce(p_limit, 10)));
  items jsonb;
begin
  with lines as (
    select i.menu_item_id, i.order_id, i.quantity, i.line_total_minor, i.menu_item_name_snapshot, i.created_at, i.id
    from app.overview_orders(p_organization_id, p_restaurant_id, p_branch_id, p_range, p_start, p_end, false) o
    join public.order_items i on i.organization_id = p_organization_id and i.order_id = o.id
    where o.status not in ('cancelled','voided','draft') and i.deleted_at is null and i.status not in ('cancelled','voided')
  ), names as (
    select distinct on (menu_item_id) menu_item_id, menu_item_name_snapshot as name
      from lines order by menu_item_id, created_at desc, id desc
  ), counts as (
    select menu_item_id, sum(quantity)::bigint as quantity, sum(line_total_minor)::bigint as revenue_minor,
           count(distinct order_id) as order_count from lines group by menu_item_id
  ), ranked as (
    select c.menu_item_id, n.name, c.quantity, c.revenue_minor, c.order_count
      from counts c join names n using (menu_item_id)
      order by c.quantity desc, c.revenue_minor desc, n.name, c.menu_item_id limit row_limit
  )
  select coalesce(jsonb_agg(to_jsonb(r) order by r.quantity desc, r.revenue_minor desc, r.name, r.menu_item_id), '[]')
    into items from ranked r;
  return jsonb_build_object('ok', true, 'entity', 'owner_top_items_by_quantity', 'currency_code', currency,
    'range', case when p_start is not null then 'custom' else p_range end, 'limit', row_limit, 'items', items);
end;
$$;

create function public.owner_overview_contributors(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_start date default null, p_end date default null,
  p_metric text default null, p_filter text default null, p_limit integer default 25,
  p_cursor text default null, p_currency_code text default null
) returns jsonb language sql stable security invoker set search_path = '' as $$
  select app.owner_overview_contributors(
    p_organization_id, p_restaurant_id, p_branch_id, p_range, p_start, p_end,
    p_metric, p_filter, p_limit, p_cursor, p_currency_code);
$$;

create function public.owner_overview_breakdown(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_start date default null, p_end date default null
) returns jsonb language sql stable security invoker set search_path = '' as $$
  select app.owner_overview_breakdown(
    p_organization_id, p_restaurant_id, p_branch_id, p_range, p_start, p_end);
$$;

create function public.owner_top_items_by_quantity(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_start date default null, p_end date default null,
  p_limit integer default 10
) returns jsonb language sql stable security invoker set search_path = '' as $$
  select app.owner_top_items_by_quantity(
    p_organization_id, p_restaurant_id, p_branch_id, p_range, p_start, p_end,
    p_limit);
$$;

revoke all on function app.overview_read_currency(uuid, uuid, uuid, boolean),
  app.overview_shift_rows(uuid, uuid, uuid, text, date, date, text),
  app.overview_day_part(timestamptz, text, timestamptz),
  app.overview_pending_web(uuid, uuid, uuid),
  app.overview_branch_windows(uuid, uuid, uuid, text, date, date),
  app.overview_orders(uuid, uuid, uuid, text, date, date, boolean),
  app.overview_payments(uuid, uuid, uuid, text, date, date, boolean)
  from public, anon, authenticated, service_role;

revoke all on function app.owner_overview_contributors(uuid, uuid, uuid, text, date, date, text, text, integer, text, text),
  public.owner_overview_contributors(uuid, uuid, uuid, text, date, date, text, text, integer, text, text)
  from public, anon, authenticated, service_role;
grant execute on function app.owner_overview_contributors(uuid, uuid, uuid, text, date, date, text, text, integer, text, text),
  public.owner_overview_contributors(uuid, uuid, uuid, text, date, date, text, text, integer, text, text) to authenticated;

revoke all on function app.owner_overview_breakdown(uuid, uuid, uuid, text, date, date),
  public.owner_overview_breakdown(uuid, uuid, uuid, text, date, date)
  from public, anon, authenticated, service_role;
grant execute on function app.owner_overview_breakdown(uuid, uuid, uuid, text, date, date),
  public.owner_overview_breakdown(uuid, uuid, uuid, text, date, date) to authenticated;

revoke all on function app.owner_top_items_by_quantity(uuid, uuid, uuid, text, date, date, integer),
  public.owner_top_items_by_quantity(uuid, uuid, uuid, text, date, date, integer)
  from public, anon, authenticated, service_role;
grant execute on function app.owner_top_items_by_quantity(uuid, uuid, uuid, text, date, date, integer),
  public.owner_top_items_by_quantity(uuid, uuid, uuid, text, date, date, integer) to authenticated;

-- Preserve the existing history access check, filtering, amounts and ordering.
-- Enrich only the small returned page, without a separate call for each order.
create function app.owner_overview_recent_orders(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_search text default null, p_status text default null, p_order_type text default null,
  p_payment text default null, p_limit integer default 8, p_cursor text default null, p_start date default null, p_end date default null
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  page jsonb := app.owner_order_history(p_organization_id, p_restaurant_id, p_branch_id,
    p_range, p_search, p_status, p_order_type, p_payment, least(8, greatest(1, coalesce(p_limit, 8))),
    p_cursor, p_start, p_end);
  enriched jsonb;
begin
  if page->'ok' is distinct from 'true'::jsonb then return page; end if;
  select coalesce(jsonb_agg(r.doc || jsonb_build_object('branch_name', b.name) order by r.ord), '[]')
    into enriched
    from jsonb_array_elements(page->'orders') with ordinality as r(doc, ord)
    join public.orders o on o.id = (r.doc->>'order_id')::uuid and o.organization_id = p_organization_id
    join public.branches b on b.id = o.branch_id and b.restaurant_id = o.restaurant_id and b.organization_id = o.organization_id
    where (p_restaurant_id is null or o.restaurant_id = p_restaurant_id)
      and (p_branch_id is null or o.branch_id = p_branch_id);
  return jsonb_set(page, '{orders}', enriched);
end;
$$;

create function public.owner_overview_recent_orders(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_search text default null, p_status text default null, p_order_type text default null,
  p_payment text default null, p_limit integer default 8, p_cursor text default null, p_start date default null, p_end date default null
) returns jsonb language sql stable security invoker set search_path = '' as $$
  select app.owner_overview_recent_orders(p_organization_id, p_restaurant_id, p_branch_id,
    p_range, p_search, p_status, p_order_type, p_payment, p_limit, p_cursor, p_start, p_end);
$$;

revoke all on function app.owner_overview_recent_orders(uuid, uuid, uuid, text, text, text, text, text, integer, text, date, date),
  public.owner_overview_recent_orders(uuid, uuid, uuid, text, text, text, text, text, integer, text, date, date)
  from public, anon, authenticated, service_role;
grant execute on function app.owner_overview_recent_orders(uuid, uuid, uuid, text, text, text, text, text, integer, text, date, date),
  public.owner_overview_recent_orders(uuid, uuid, uuid, text, text, text, text, text, integer, text, date, date) to authenticated;

create function app.owner_overview_shifts(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_start date default null, p_end date default null,
  p_mode text default 'closed', p_limit integer default 25, p_cursor text default null
) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare
  page_size integer := least(100,greatest(1,coalesce(p_limit,25)));
  cursor_time timestamptz;
  cursor_id uuid;
  show_staff boolean;
  result jsonb;
begin
  perform app.overview_read_currency(p_organization_id,p_restaurant_id,p_branch_id,false);
  if p_mode is null or p_mode not in ('closed','open') then
    raise exception 'Invalid shift mode' using errcode='22023';
  end if;
  if p_cursor is not null then
    begin
      if cardinality(string_to_array(p_cursor,'|'))<>2 then raise exception 'Invalid cursor' using errcode='22023'; end if;
      cursor_time := split_part(p_cursor,'|',1)::timestamptz;
      cursor_id := split_part(p_cursor,'|',2)::uuid;
    exception when data_exception then raise exception 'Invalid shift cursor' using errcode='22023';
    end;
  end if;
  select exists(select 1 from public.memberships m where m.organization_id=p_organization_id
    and m.app_user_id=app.current_app_user_id() and m.status='active' and m.deleted_at is null
    and m.role in ('manager','restaurant_owner','org_owner')
    and (m.restaurant_id is null or m.restaurant_id=p_restaurant_id)
    and (m.branch_id is null or m.branch_id=p_branch_id)) into show_staff;
  with page as (
    select * from app.overview_shift_rows(p_organization_id,p_restaurant_id,p_branch_id,p_range,p_start,p_end,p_mode) s
    where cursor_time is null or (s.occurred,s.id)<(cursor_time,cursor_id)
    order by s.occurred desc,s.id desc limit page_size+1
  ), numbered as (
    select p.*,row_number() over(order by p.occurred desc,p.id desc) as n from page p
  )
  select jsonb_build_object('ok',true,'rows',coalesce(jsonb_agg(jsonb_build_object(
      'shift_id',s.id,'branch_id',s.branch_id,'branch_name',s.branch_name,'status',s.status,
      'opened_at',to_char(s.opened_at at time zone s.zone,'YYYY-MM-DD HH24:MI'),
      'closed_at',to_char(s.closed_at at time zone s.zone,'YYYY-MM-DD HH24:MI'),
      'opened_by_name',op.display_name,'closed_by_name',cl.display_name,
      'expected_cash_minor',s.expected_minor,'counted_cash_minor',s.counted_minor,
      'cash_variance_minor',s.variance_minor,'currency_code',s.currency_code)
      order by s.n) filter(where s.n<=page_size),'[]'::jsonb),
    'next_cursor',case when count(*)>page_size then max(s.occurred::text||'|'||s.id::text) filter(where s.n=page_size) end)
  into result from numbered s
  left join public.employee_profiles op on show_staff and op.id=s.opened_by and op.organization_id=p_organization_id
  left join public.employee_profiles cl on show_staff and cl.id=s.closed_by and cl.organization_id=p_organization_id;
  return result;
end;
$$;

create function public.owner_overview_shifts(
  p_organization_id uuid, p_restaurant_id uuid default null, p_branch_id uuid default null,
  p_range text default 'today', p_start date default null, p_end date default null,
  p_mode text default 'closed', p_limit integer default 25, p_cursor text default null
) returns jsonb language sql stable security invoker set search_path='' as $$
  select app.owner_overview_shifts(p_organization_id,p_restaurant_id,p_branch_id,p_range,p_start,p_end,p_mode,p_limit,p_cursor);
$$;

revoke all on function app.owner_overview_shifts(uuid, uuid, uuid, text, date, date, text, integer, text), public.owner_overview_shifts(uuid, uuid, uuid, text, date, date, text, integer, text)
  from public, anon, authenticated, service_role;
grant execute on function app.owner_overview_shifts(uuid, uuid, uuid, text, date, date, text, integer, text), public.owner_overview_shifts(uuid, uuid, uuid, text, date, date, text, integer, text) to authenticated;
