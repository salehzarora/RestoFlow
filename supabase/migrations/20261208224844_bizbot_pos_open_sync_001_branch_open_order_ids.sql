-- BIZBOT-POS-OPEN-SYNC-001. Discover active orders separately from recent
-- history. The existing by-ID snapshot remains authoritative for each order.
create function app.pos_open_order_ids(
  p_pin_session_id uuid,
  p_device_id uuid,
  p_after_id uuid default null,
  p_limit integer default 100
) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  actor record;
  ids uuid[];
  more boolean;
begin
  -- The same principal-bound POS staff identity used by the customer directory.
  -- Scope and device come exclusively from the live server-side PIN session.
  begin
    select * into strict actor from app.pos_customer_directory_actor(p_pin_session_id);
  exception when insufficient_privilege then
    return jsonb_build_object('ok', false, 'error', 'invalid_session');
  end;
  if actor.device is distinct from p_device_id then
    return jsonb_build_object('ok', false, 'error', 'invalid_session');
  end if;
  if p_limit is null or p_limit not between 1 and 100 then
    return jsonb_build_object('ok', false, 'error', 'invalid_limit');
  end if;

  select coalesce(array_agg(page.id order by page.id), '{}'::uuid[]) into ids
    from (
      select o.id
        from public.orders o
       where o.organization_id = actor.org and o.restaurant_id = actor.rest
         and o.branch_id = actor.station_branch and o.deleted_at is null
         and o.status in ('submitted', 'accepted', 'preparing', 'ready', 'served')
         and (p_after_id is null or o.id > p_after_id)
       order by o.id
       limit p_limit + 1
    ) page;

  more := cardinality(ids) > p_limit;
  return jsonb_build_object(
    'ok', true,
    'order_ids', ids[1:p_limit],
    'has_more', more,
    'next_after_id', case when more then ids[p_limit] end
  );
end;
$$;

create function public.pos_open_order_ids(
  p_pin_session_id uuid,
  p_device_id uuid,
  p_after_id uuid default null,
  p_limit integer default 100
) returns jsonb
language sql stable security invoker set search_path = '' as $$
  select app.pos_open_order_ids(p_pin_session_id, p_device_id, p_after_id, p_limit);
$$;

revoke all on function app.pos_open_order_ids(uuid,uuid,uuid,integer),
  public.pos_open_order_ids(uuid,uuid,uuid,integer) from public, anon, authenticated, service_role;
grant execute on function app.pos_open_order_ids(uuid,uuid,uuid,integer),
  public.pos_open_order_ids(uuid,uuid,uuid,integer) to authenticated;
