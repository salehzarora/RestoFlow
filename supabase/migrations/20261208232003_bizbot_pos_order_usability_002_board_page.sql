-- Membership and display metadata for the cashier's two order lists. The
-- existing snapshot remains the authority for amounts, actions and status.
create function app.pos_order_board_page(
  p_pin_session_id uuid, p_device_id uuid, p_section text,
  p_before_at timestamptz default null, p_before_id uuid default null,
  p_limit integer default 100
) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  actor record;
  cutoff timestamptz := now() - interval '120 hours';
  rows jsonb;
  more boolean;
begin
  begin
    select * into strict actor from app.pos_customer_directory_actor(p_pin_session_id);
  exception when insufficient_privilege then
    return jsonb_build_object('ok', false, 'error', 'invalid_session');
  end;
  if actor.device is distinct from p_device_id then
    return jsonb_build_object('ok', false, 'error', 'invalid_session');
  end if;
  if p_section is null or p_section not in ('open','closed') then
    return jsonb_build_object('ok', false, 'error', 'invalid_section');
  end if;
  if (p_before_at is null) <> (p_before_id is null) then
    return jsonb_build_object('ok', false, 'error', 'invalid_cursor');
  end if;
  if p_limit is null or p_limit not between 1 and 100 then
    return jsonb_build_object('ok', false, 'error', 'invalid_limit');
  end if;

  with candidates as materialized (
    -- The orders_set_updated_at trigger stamps every transition, so rows
    -- last touched before the cutoff cannot have closed inside the window.
    select o.id, o.created_at, o.updated_at, o.voided_at, o.status, o.revision
      from public.orders o
     where p_section = 'closed'
       and (o.organization_id, o.restaurant_id, o.branch_id) =
           (actor.org, actor.rest, actor.station_branch)
       and o.deleted_at is null and o.status in ('completed','cancelled','voided')
       and o.updated_at >= cutoff
  ), transitions as materialized (
    -- The normal path reads only five days of the indexed audit timeline.
    select c.id, min(a.occurred_at) as closed_at
      from candidates c
      join public.audit_events a on a.new_values->>'order_id' = c.id::text
        and a.new_values->>'status' = c.status
     where (a.organization_id, a.restaurant_id, a.branch_id) =
           (actor.org, actor.rest, actor.station_branch)
       and a.action = 'order.status_updated' and c.status in ('completed','cancelled')
       and a.occurred_at >= cutoff
     group by c.id
  ), ambiguous as materialized (
    -- An older order updated recently with no recent terminal event might
    -- be a legacy import or a correction to an already expired order.
    select c.id, c.created_at, c.status from candidates c
     where c.created_at < cutoff and c.status in ('completed','cancelled')
       and not exists (select from transitions t where t.id=c.id)
  ), expired as (
    -- Only inspect older audit data when an ambiguous candidate exists.
    select distinct c.id from ambiguous c
      join public.audit_events a on a.new_values->>'order_id'=c.id::text
        and a.new_values->>'status'=c.status
     where (a.organization_id, a.restaurant_id, a.branch_id) =
           (actor.org, actor.rest, actor.station_branch)
       and a.action='order.status_updated' and a.occurred_at < cutoff
       and a.occurred_at >= (select min(created_at) from ambiguous)
  ), closed as (
    select c.id, c.revision, coalesce(c.voided_at, t.closed_at,
      case when c.status = 'voided' then (
        -- Older voids predate orders.voided_at; the successful operation has
        -- an immutable timestamp and an indexed organization/order lookup.
        select min(op.created_at) from public.order_operations op
         where (op.organization_id, op.restaurant_id, op.branch_id, op.order_id) =
               (actor.org, actor.rest, actor.station_branch, c.id)
           and op.action = 'void_order' and op.result->>'ok' = 'true'
      ) end,
      -- A historical import can have neither transition nor void provenance.
      -- Its own last update is the only terminal timestamp available.
      c.updated_at) as sort_at
      from candidates c left join transitions t using (id)
     where not exists (select from expired e where e.id=c.id)
  ), page as (
    (select o.id as order_id, o.created_at as sort_at, o.revision,
            nullif(btrim(o.customer_name), '') as customer_name
       from public.orders o
      where p_section = 'open'
        and (o.organization_id, o.restaurant_id, o.branch_id) =
            (actor.org, actor.rest, actor.station_branch)
        and o.deleted_at is null
        and o.status in ('submitted','accepted','preparing','ready','served')
        and (p_before_at is null or (o.created_at, o.id) < (p_before_at, p_before_id))
      order by o.created_at desc, o.id desc limit p_limit+1)
    union all
    (select c.id, c.sort_at, c.revision, null::text from closed c
      where c.sort_at >= cutoff
        and (p_before_at is null or (c.sort_at, c.id) < (p_before_at, p_before_id))
      order by c.sort_at desc, c.id desc limit p_limit+1)
  )
  select coalesce(jsonb_agg(to_jsonb(p) order by p.sort_at desc, p.order_id desc), '[]'::jsonb)
    into rows from page p;

  more := jsonb_array_length(rows) > p_limit;
  if more then rows := rows - p_limit; end if;
  return jsonb_build_object('ok', true, 'orders', rows, 'has_more', more,
    'next_before_at', case when more then rows->-1->'sort_at' end,
    'next_before_id', case when more then rows->-1->'order_id' end);
end;
$$;

create function public.pos_order_board_page(
  p_pin_session_id uuid, p_device_id uuid, p_section text,
  p_before_at timestamptz default null, p_before_id uuid default null,
  p_limit integer default 100
) returns jsonb
language sql stable security invoker set search_path = '' as $$
  select app.pos_order_board_page(p_pin_session_id, p_device_id, p_section, p_before_at, p_before_id, p_limit);
$$;

revoke all on function app.pos_order_board_page(uuid,uuid,text,timestamptz,uuid,integer),
  public.pos_order_board_page(uuid,uuid,text,timestamptz,uuid,integer) from public, anon, authenticated, service_role;
grant execute on function app.pos_order_board_page(uuid,uuid,text,timestamptz,uuid,integer),
  public.pos_order_board_page(uuid,uuid,text,timestamptz,uuid,integer) to authenticated;
