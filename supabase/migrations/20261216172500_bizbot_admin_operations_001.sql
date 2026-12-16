-- BIZBOT-ADMIN-HUB-DB-001. Audited, paged operations for the platform
-- console. No tenant permission or write path changes.
begin;

create function app.platform_admin_operations(
  p_reason text, p_days integer default 7,
  p_offset integer default 0, p_limit integer default 50
) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare
  actor uuid := app.platform_admin_guard(p_reason);
  period_name text;
  result jsonb;
begin
  if not exists (select 1 from public.app_users u
                 where u.id = actor and u.auth_user_id = auth.uid() and u.is_active)
     or p_reason !~ '[^[:space:]]' then
    raise exception 'platform admin: active principal and reason required' using errcode = '42501';
  end if;

  if p_days is null or p_days not in (1,7,30)
     or p_offset is null or p_offset < 0 or p_limit is null or p_limit not between 1 and 100
     or char_length(p_reason) > 300 then
    raise exception 'platform admin: invalid operations request' using errcode = '22023';
  end if;
  period_name := case p_days when 1 then 'today' when 7 then 'last7' else 'last30' end;

  insert into public.platform_admin_audit_events
    (actor_app_user_id, target_organization_id, action, reason, details)
  values (actor, null, 'platform.operations.read', btrim(p_reason),
    jsonb_build_object('days',p_days,'offset',p_offset,'limit',p_limit));

  -- Same audited transaction-local report path as ADMIN-126. Limit the
  -- roster before calculating reports. Never return the report envelope.
  perform set_config('app.platform_report_read', 'on', true);
  with roster as materialized (
    select r.id, r.organization_id
      from public.restaurants r
      join public.organizations o on o.id = r.organization_id
     where r.deleted_at is null and o.deleted_at is null
  ), page as materialized (
    select * from roster order by id limit p_limit offset p_offset
  ), reports as materialized (
    select p.id, p.organization_id,
           app.owner_report_range(p.organization_id, p.id, null, period_name) as report
      from page p
  ), sites as materialized (
    select b.organization_id, b.restaurant_id, b.id, b.name, b.status,
           coalesce(b.timezone,r.timezone) as zone,
           coalesce(s.is_published,false) as published,
           case when s.is_published then s.slug end as slug,
           coalesce(cfg.ordering_enabled,false) as ordering_enabled,
           coalesce(cfg.alerts_enabled,false) as alerts_enabled,
           coalesce(del.enabled,false) as delivery_enabled,
           -- Match the POS pickup gate and the delivery admission window.
           coalesce(
             (cfg.ordering_enabled and app.online_ordering_open(s.slug)
              and coalesce(r.currency_override,o.default_currency) = 'ILS'
              and (not b.tax_enabled or b.tax_mode = 'exclusive')
              and (select h.open_now from app.storefront_service_window(
                    s.opening_hours,coalesce(b.timezone,r.timezone),statement_timestamp()) h))
             or jsonb_array_length(app.web_delivery_zones(b.id)) > 0, false
           ) as open_now
      from page p
      join public.restaurants r on r.id = p.id and r.organization_id = p.organization_id
      join public.organizations o on o.id = p.organization_id
      join public.branches b on (b.organization_id,b.restaurant_id) = (p.organization_id,p.id)
      left join public.restaurant_storefront_profiles s
        on (s.organization_id,s.restaurant_id,s.storefront_branch_id) = (b.organization_id,b.restaurant_id,b.id)
       and s.deleted_at is null
      left join app.online_order_settings cfg
        on (cfg.organization_id,cfg.restaurant_id,cfg.branch_id) = (b.organization_id,b.restaurant_id,b.id)
      left join app.web_delivery_settings del
        on (del.organization_id,del.restaurant_id,del.branch_id) = (b.organization_id,b.restaurant_id,b.id)
     where b.deleted_at is null
  ), daily as (
    -- Relative local days keep restaurants spanning multiple timezones
    -- aligned. Match the billed-order predicate in owner_report_range.
    select b.restaurant_id,
           (now() at time zone b.zone)::date - (ord.created_at at time zone b.zone)::date as age_days,
           count(*) as n
      from sites b
      join public.orders ord
        on (ord.organization_id,ord.restaurant_id,ord.branch_id) = (b.organization_id,b.restaurant_id,b.id)
     where b.zone is not null and ord.deleted_at is null
       and ord.status not in ('voided','cancelled','draft')
       and ord.created_at >= (((now() at time zone b.zone)::date - (p_days - 1))::timestamp at time zone b.zone)
       and ord.created_at < (((now() at time zone b.zone)::date + 1)::timestamp at time zone b.zone)
     group by 1,2
  ), trends as (
    select p.id, jsonb_agg(coalesce(d.n,0) order by day.age_days desc) as daily_orders
      from page p cross join generate_series(0,p_days-1) day(age_days)
      left join daily d on d.restaurant_id = p.id and d.age_days = day.age_days
     group by p.id
  ), machines as (
    select b.id as branch_id,
           jsonb_agg(jsonb_build_object(
             'device_id',d.id, 'device_type',d.device_type, 'label',d.label,
             'is_active',d.is_active, 'paired',pair.id is not null,
             'last_seen_at',greatest(d.last_seen_at,ver.reported_at),
             'version',ver.build_number::text,
             'alerts_ready',d.device_type = 'pos' and d.is_active and b.alerts_enabled and exists (
               select 1 from app.pos_order_alert_registrations reg
                where (reg.organization_id,reg.restaurant_id,reg.branch_id,reg.device_id) =
                      (d.organization_id,d.restaurant_id,d.branch_id,d.id)
                  and reg.device_session_id = sess.id and reg.enabled and reg.retired_at is null
                  and app.pos_order_alert_authority(reg) > statement_timestamp()
             )
           ) order by d.id) as devices
      from sites b
      join public.devices d
        on (d.organization_id,d.restaurant_id,d.branch_id) = (b.organization_id,b.restaurant_id,b.id)
      left join lateral (
        select dp.id,dp.status from public.device_pairings dp
         where (dp.organization_id,dp.restaurant_id,dp.branch_id,dp.device_id) =
               (d.organization_id,d.restaurant_id,d.branch_id,d.id)
           and dp.deleted_at is null and dp.revoked_at is null and dp.status in ('paired','active')
         order by dp.paired_at desc nulls last, dp.created_at desc, dp.id limit 1
      ) pair on true
      left join lateral (
        select ds.id from public.device_sessions ds
         where (ds.organization_id,ds.restaurant_id,ds.branch_id,ds.device_id) =
               (d.organization_id,d.restaurant_id,d.branch_id,d.id)
           and ds.device_pairing_id = pair.id and pair.status = 'active' and d.is_active and ds.is_active
           and ds.revoked_at is null and ds.expires_at > statement_timestamp()
         order by ds.started_at desc, ds.id limit 1
      ) sess on true
      left join app.device_build_reports ver
        on (ver.organization_id,ver.restaurant_id,ver.branch_id,ver.device_id,ver.device_session_id) =
           (d.organization_id,d.restaurant_id,d.branch_id,d.id,sess.id)
     where d.deleted_at is null
     group by b.id
  ), locations as (
    select b.restaurant_id, max(latest.created_at) as last_order_at,
           jsonb_agg(jsonb_build_object(
             'branch_id',b.id, 'branch_name',b.name, 'branch_status',b.status,
             'slug',b.slug, 'published',b.published, 'ordering_enabled',b.ordering_enabled,
             'open_now',b.open_now, 'delivery_enabled',b.delivery_enabled, 'alerts_enabled',b.alerts_enabled,
             'pending_count',w.pending, 'stalled_count',w.stalled,
             'devices',coalesce(m.devices,'[]'::jsonb)
           ) order by b.id) as branches
      from sites b
      left join machines m on m.branch_id = b.id
      -- An indexed per-branch lookup, independent of the report's date range.
      left join lateral (
        select ord.created_at from public.orders ord
         where (ord.organization_id,ord.restaurant_id,ord.branch_id) = (b.organization_id,b.restaurant_id,b.id)
           and ord.deleted_at is null and ord.status not in ('voided','cancelled','draft')
         order by ord.created_at desc,ord.id desc limit 1
      ) latest on true
      cross join lateral (
        select count(*) as pending,
               count(*) filter(where q.created_at <= statement_timestamp() - interval '10 minutes') as stalled
          from public.web_order_requests q
         where (q.organization_id,q.restaurant_id,q.branch_id) = (b.organization_id,b.restaurant_id,b.id)
           and q.status = 'pending' and q.expires_at > statement_timestamp()
      ) w
     group by b.restaurant_id
  )
  select jsonb_build_object(
    'as_of',statement_timestamp(), 'days',p_days, 'total',(select count(*) from roster),
    'roster_hash',(select md5(coalesce(string_agg(id::text,',' order by id),'')) from roster),
    'restaurants',coalesce(jsonb_agg(jsonb_build_object(
      'restaurant_id',r.id, 'restaurant_name',r.name, 'restaurant_status',r.status,
      'organization_id',o.id, 'organization_name',o.name, 'organization_status',o.status,
      'created_at',r.created_at, 'plan_code',sub.plan_code, 'subscription_status',sub.status,
      'current_period_end',sub.current_period_end,
      'currency_code',p.report->>'currency_code', 'orders_count',p.report#>'{current,order_count}',
      'revenue_minor',p.report#>'{current,net_minor}', 'daily_orders',t.daily_orders,
      'last_order_at',l.last_order_at, 'branches',coalesce(l.branches,'[]'::jsonb)
    ) order by r.id),'[]'::jsonb)
  ) into result
    from reports p
    join public.restaurants r on r.id = p.id and r.organization_id = p.organization_id
    join public.organizations o on o.id = p.organization_id
    join trends t on t.id = p.id
    left join public.organization_subscriptions sub on sub.organization_id = o.id
    left join locations l on l.restaurant_id = p.id;

  perform set_config('app.platform_report_read', '', true);
  return result;
end;
$$;

create function public.platform_admin_operations(
  p_reason text, p_days integer default 7,
  p_offset integer default 0, p_limit integer default 50
) returns jsonb
language sql volatile security invoker set search_path = '' as $$
  select app.platform_admin_operations(p_reason,p_days,p_offset,p_limit);
$$;

revoke all on function app.platform_admin_operations(text,integer,integer,integer)
  from public,anon,authenticated,service_role;
revoke all on function public.platform_admin_operations(text,integer,integer,integer)
  from public,anon,authenticated,service_role;
grant execute on function app.platform_admin_operations(text,integer,integer,integer) to authenticated;
grant execute on function public.platform_admin_operations(text,integer,integer,integer) to authenticated;

commit;
