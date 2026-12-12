-- BIZBOT-WEB-FULFILLMENT-002-DB. Online handoff is independent of payment.
-- A paid order is still actionable. No payment, order or kitchen write is
-- authorized by the two POS entry points below.
begin;

create table app.web_pickup_events (
  request_id uuid not null,
  organization_id uuid not null,
  restaurant_id uuid not null,
  branch_id uuid not null,
  phase text not null check (phase in ('ready','picked_up')),
  device_id uuid,
  pin_session_id uuid,
  occurred_at timestamptz not null default clock_timestamp(),
  primary key(request_id,phase),
  foreign key (organization_id,restaurant_id,branch_id,request_id)
    references public.web_order_requests(organization_id,restaurant_id,branch_id,id),
  check ((device_id is not null and pin_session_id is not null)
    or (phase='ready' and device_id is null and pin_session_id is null))
);
alter table app.web_pickup_events enable row level security;
alter table app.web_pickup_events force row level security;
create policy web_pickup_events_deny on app.web_pickup_events for all using(false) with check(false);
revoke all on app.web_pickup_events from public,anon,authenticated,service_role;

create index web_requests_fulfillment_by_branch
  on public.web_order_requests(organization_id,restaurant_id,branch_id,status_until)
  where status='accepted';

-- Keep an actual kitchen-ready transition even when a subsequent payment
-- closes the canonical order. A printer-only dispatch can set ready_at while
-- jumping to served, which must not notify the customer that food is ready.
create function app.web_pickup_kitchen_ready() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  insert into app.web_pickup_events(request_id,organization_id,restaurant_id,branch_id,phase)
    select w.id,w.organization_id,w.restaurant_id,w.branch_id,'ready'
      from public.web_order_requests w
      where w.canonical_order_id=new.id and w.status='accepted' and w.fulfillment is null
        and (w.organization_id,w.restaurant_id,w.branch_id)=(new.organization_id,new.restaurant_id,new.branch_id)
    on conflict (request_id,phase) do nothing;
  return new;
end $$;
revoke all on function app.web_pickup_kitchen_ready() from public,anon,authenticated,service_role;
create trigger web_pickup_kitchen_ready after update of status on public.orders
  for each row when (new.order_type='takeaway' and new.fulfillment is null and new.deleted_at is null
    and new.status='ready' and new.status is distinct from old.status)
  execute function app.web_pickup_kitchen_ready();

create function app.web_pickup_phase(p_request_id uuid,p_order_status text) returns text
language sql stable set search_path='' as $$
  select case
    when p_order_status in ('cancelled','voided') or p_order_status is null then 'cancelled'
    when exists(select 1 from app.web_pickup_events e where e.request_id=p_request_id and e.phase='picked_up') then 'picked_up'
    when p_order_status='ready' or exists(select 1 from app.web_pickup_events e
      where e.request_id=p_request_id and e.phase='ready') then 'ready'
    else 'preparing' end
$$;
revoke all on function app.web_pickup_phase(uuid,text) from public,anon,authenticated,service_role;

-- The canonical order lock serializes KDS transitions, voids and competing
-- cashiers on different devices. Re-check both sessions after any lock wait.
create function app.advance_pos_pickup(p_device_id uuid,p_pin_session_id uuid,p_device_session_token text,
  p_order_id uuid,p_expected_status text,p_status text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  ctx jsonb;
  req public.web_order_requests;
  order_status text;
  checked_at timestamptz;
  phase_now text;
begin
  ctx:=app.pos_web_order_context(p_pin_session_id,p_device_id,p_device_session_token);
  if ctx->>'ok' is distinct from 'true' then return ctx; end if;
  if p_expected_status is null or p_status is null or not (
    (p_expected_status='preparing' and p_status='ready') or
    (p_expected_status='ready' and p_status='picked_up')) then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  select o.status into order_status from public.orders o
    where o.id=p_order_id and o.organization_id=(ctx->>'organization_id')::uuid
      and o.restaurant_id=(ctx->>'restaurant_id')::uuid and o.branch_id=(ctx->>'branch_id')::uuid
      and o.fulfillment is null and o.order_type='takeaway' and o.deleted_at is null for update;
  if not found then return jsonb_build_object('ok',false,'error','not_found'); end if;
  select w.* into req from public.web_order_requests w
    where w.canonical_order_id=p_order_id and w.status='accepted' and w.fulfillment is null
      and w.organization_id=(ctx->>'organization_id')::uuid and w.restaurant_id=(ctx->>'restaurant_id')::uuid
      and w.branch_id=(ctx->>'branch_id')::uuid;
  checked_at:=clock_timestamp();
  if (ctx->>'pin_expires_at')::timestamptz<=checked_at
      or (ctx->>'session_expires_at')::timestamptz<=checked_at then
    return jsonb_build_object('ok',false,'error','invalid_session');
  end if;
  if req.id is null or req.status_until<=checked_at then
    return jsonb_build_object('ok',false,'error','not_found');
  end if;
  phase_now:=app.web_pickup_phase(req.id,order_status);
  if phase_now not in (p_expected_status,p_status) then
    return jsonb_build_object('ok',false,'error','decision_conflict');
  end if;
  if phase_now<>p_status then
    insert into app.web_pickup_events(request_id,organization_id,restaurant_id,branch_id,
      phase,device_id,pin_session_id,occurred_at)
    values(req.id,req.organization_id,req.restaurant_id,req.branch_id,p_status,p_device_id,p_pin_session_id,checked_at);
  end if;
  return jsonb_build_object('ok',true,'order_id',p_order_id,'phase',p_status,'replayed',phase_now=p_status);
end $$;
create function public.advance_pos_pickup(p_device_id uuid,p_pin_session_id uuid,p_device_session_token text,
  p_order_id uuid,p_expected_status text,p_status text)
returns jsonb language sql security invoker set search_path='' as $$
  select app.advance_pos_pickup(p_device_id,p_pin_session_id,p_device_session_token,p_order_id,p_expected_status,p_status);
$$;
revoke all on function app.advance_pos_pickup(uuid,uuid,text,uuid,text,text),
  public.advance_pos_pickup(uuid,uuid,text,uuid,text,text) from public,anon,authenticated,service_role;
grant execute on function app.advance_pos_pickup(uuid,uuid,text,uuid,text,text),
  public.advance_pos_pickup(uuid,uuid,text,uuid,text,text) to authenticated;

-- Dispatch is the last restaurant action. Preserve the actual dispatch time
-- and the truthful out_for_delivery state. Never infer successful delivery.
alter table app.web_order_deliveries drop constraint web_order_deliveries_check1,
  add constraint web_delivery_redacted_destination check (
    address<>'' or (instructions='' and phase in ('pending','failed','delivered','out_for_delivery')));
create index web_delivery_dispatched_cleanup on app.web_order_deliveries(branch_id,updated_at)
  where phase='out_for_delivery' and address<>'';

create or replace function app.scrub_expired_web_deliveries(p_branch_id uuid) returns void
language plpgsql set search_path='' as $$
declare
  v_now timestamptz:=clock_timestamp();
begin
  with expired as (
    select d.request_id
      from app.web_order_deliveries d join public.web_order_requests w on w.id=d.request_id
     where d.branch_id=p_branch_id and d.phase='pending' and d.address<>''
       and w.branch_id=p_branch_id and w.status='pending' and w.expires_at<=v_now
     order by w.expires_at,w.id limit 100 for update of w,d skip locked
  )
  update app.web_order_deliveries d set address='',instructions='',updated_at=v_now
    from expired e where e.request_id=d.request_id and d.phase='pending';

  -- Physical cleanup follows branch activity. Detail and inbox reads below
  -- also enforce the deadline if the row is locked or this batch is full.
  with sent as (
    select d.request_id from app.web_order_deliveries d
     where d.branch_id=p_branch_id and d.phase='out_for_delivery' and d.address<>''
       and d.updated_at<=v_now-interval '5 minutes'
     order by d.updated_at,d.request_id limit 100 for update skip locked
  )
  update app.web_order_deliveries d set address='',instructions=''
    from sent s where s.request_id=d.request_id and d.phase='out_for_delivery';
end $$;
revoke all on function app.scrub_expired_web_deliveries(uuid) from public,anon,authenticated,service_role;

-- Keep existing device proof, payment read and older cashier transitions
-- exactly as before. The only change in the legacy endpoints is redaction.
do $patch$
declare
  src text;
  anchor text;
begin
  src:=replace(pg_get_functiondef('app.pos_delivery_action(uuid,uuid,text,uuid,text,text,boolean)'::regprocedure),chr(13),'');
  anchor:=$old$return jsonb_build_object('ok',true,'order_id',o.id,'replayed',replay,$old$;
  if array_length(string_to_array(src,anchor),1) is distinct from 2 then
    raise exception 'unexpected POS delivery projection';
  end if;
  src:=replace(src,anchor,$inject$if d.phase='out_for_delivery' and d.updated_at<=clock_timestamp()-interval '5 minutes'
       and d.address<>'' then
    update app.web_order_deliveries set address='',instructions=''
      where request_id=d.request_id returning * into strict d;
  end if;
  $inject$||anchor);
  anchor:=$old$else 'unpaid' end);$old$;
  if array_length(string_to_array(src,anchor),1) is distinct from 2 then
    raise exception 'unexpected POS delivery response';
  end if;
  execute replace(src,anchor,$inject$else 'unpaid' end)
    ||case when d.phase='out_for_delivery' then jsonb_build_object(
      'server_now',clock_timestamp(),'reminder_until',d.updated_at+interval '5 minutes')
      else '{}'::jsonb end;$inject$);

  src:=replace(pg_get_functiondef('app.pos_web_order_view_v2(public.web_order_requests,timestamptz)'::regprocedure),chr(13),'');
  anchor:=$old$if p_request.status in ('rejected','expired')$old$;
  if array_length(string_to_array(src,anchor),1) is distinct from 2 then
    raise exception 'unexpected POS reconciliation projection';
  end if;
  execute replace(src,anchor,anchor||$inject$
      or (v_delivery.phase='out_for_delivery' and v_delivery.updated_at<=clock_timestamp()-interval '5 minutes')$inject$);
end $patch$;

alter function app.pos_delivery_action(uuid,uuid,text,uuid,text,text,boolean) set timezone='UTC';

-- Use the ordinary inbox's device and staff proof. The selection is scoped
-- by the server, never a caller-supplied branch, shift or accepting cashier.
create function app.pos_web_fulfillment_queue(p_device_id uuid,p_pin_session_id uuid,p_device_session_token text)
returns jsonb language plpgsql security definer set search_path='' set timezone='UTC' as $$
declare
  ctx jsonb;
  now_at timestamptz;
  result jsonb;
begin
  ctx:=app.pos_web_order_context(p_pin_session_id,p_device_id,p_device_session_token);
  if ctx->>'ok' is distinct from 'true' then return ctx; end if;
  perform app.scrub_expired_web_deliveries((ctx->>'branch_id')::uuid);
  now_at:=clock_timestamp();
  with active as materialized (
    select o.organization_id,o.id as order_id,w.id as request_id,
      coalesce(nullif(btrim(o.customer_name),''),w.customer_name) as customer_name,
      '#'||upper(right(replace(o.id::text,'-',''),6)) as order_number,
      o.receipt_number,o.receipt_provisional_id,w.decided_at as accepted_at,
      coalesce(w.fulfillment,'pickup') as fulfillment,
      case when w.fulfillment is null then app.web_pickup_phase(w.id,o.status) else d.phase end as phase,
      o.grand_total_minor,
      case when d.phase='out_for_delivery' then d.updated_at+interval '5 minutes' end as reminder_until
      from public.web_order_requests w join public.orders o
        on o.id=w.canonical_order_id and (o.organization_id,o.restaurant_id,o.branch_id)
          =(w.organization_id,w.restaurant_id,w.branch_id)
        and o.fulfillment is not distinct from w.fulfillment and o.order_type='takeaway'
        and o.deleted_at is null and o.status not in ('voided','cancelled')
      left join app.web_order_deliveries d
        on w.fulfillment='delivery' and d.request_id=w.id and d.canonical_order_id=o.id
          and (d.organization_id,d.restaurant_id,d.branch_id)=(w.organization_id,w.restaurant_id,w.branch_id)
      where w.organization_id=(ctx->>'organization_id')::uuid and w.restaurant_id=(ctx->>'restaurant_id')::uuid
        and w.branch_id=(ctx->>'branch_id')::uuid and w.status='accepted' and w.status_until>now_at
  )
  select coalesce(jsonb_agg(jsonb_build_object(
      'order_id',a.order_id,'request_id',a.request_id,'customer_name',a.customer_name,
      'order_number',a.order_number,'receipt_number',a.receipt_number,'receipt_provisional_id',a.receipt_provisional_id,
      'accepted_at',a.accepted_at,'fulfillment',a.fulfillment,'phase',a.phase,
      'payment_status',case when a.grand_total_minor=0 then 'not_chargeable'
        when app.order_is_fully_settled(a.organization_id,a.order_id) then 'paid' else 'unpaid' end,
      'grand_total_minor',a.grand_total_minor,'reminder_until',a.reminder_until)
      order by a.accepted_at,a.order_id),'[]'::jsonb)
    into result from active a
    where a.phase in ('preparing','ready') or (a.phase='out_for_delivery' and a.reminder_until>now_at);
  now_at:=clock_timestamp();
  if (ctx->>'pin_expires_at')::timestamptz<=now_at
      or (ctx->>'session_expires_at')::timestamptz<=now_at then
    return jsonb_build_object('ok',false,'error','invalid_session');
  end if;
  return jsonb_build_object('ok',true,'server_now',now_at,'orders',result);
end $$;
create function public.pos_web_fulfillment_queue(p_device_id uuid,p_pin_session_id uuid,p_device_session_token text)
returns jsonb language sql security invoker set search_path='' as $$
  select app.pos_web_fulfillment_queue(p_device_id,p_pin_session_id,p_device_session_token);
$$;
revoke all on function app.pos_web_fulfillment_queue(uuid,uuid,text),
  public.pos_web_fulfillment_queue(uuid,uuid,text) from public,anon,authenticated,service_role;
grant execute on function app.pos_web_fulfillment_queue(uuid,uuid,text),
  public.pos_web_fulfillment_queue(uuid,uuid,text) to authenticated;

-- The service-only v4 lookup adds the pickup state or the handoff
-- reminder deadline to the customer's single capability-authorized read.
-- Do not publish order IDs, customer details, payment state or delivery address.
create function app.web_order_public_result_v4(p_request public.web_order_requests,p_replayed boolean)
returns jsonb language plpgsql stable set search_path='' set timezone='UTC' as $$
declare
  result jsonb:=app.web_order_public_result_v3(p_request,p_replayed);
  order_status text;
  sent_at timestamptz;
begin
  if p_request.status<>'accepted' then return result; end if;
  if p_request.fulfillment is null then
    select o.status into order_status from public.orders o
      where o.id=p_request.canonical_order_id and o.organization_id=p_request.organization_id
        and o.restaurant_id=p_request.restaurant_id and o.branch_id=p_request.branch_id
        and o.deleted_at is null and o.fulfillment is null and o.order_type='takeaway';
    return result||jsonb_build_object('pickup',jsonb_build_object(
      'phase',app.web_pickup_phase(p_request.id,order_status)));
  elsif result#>>'{delivery,phase}'='out_for_delivery' then
    select d.updated_at into strict sent_at from app.web_order_deliveries d
      where d.request_id=p_request.id and d.canonical_order_id=p_request.canonical_order_id
        and d.organization_id=p_request.organization_id and d.restaurant_id=p_request.restaurant_id
        and d.branch_id=p_request.branch_id and d.phase='out_for_delivery';
    return jsonb_set(result,'{delivery,reminder_until}',to_jsonb(sent_at+interval '5 minutes'));
  end if;
  return result;
end $$;
revoke all on function app.web_order_public_result_v4(public.web_order_requests,boolean)
  from public,anon,authenticated,service_role;

-- Preserve the v3 slug, token, post-lock expiry, quota and cleanup path
-- verbatim. Only change the result projection. Do not change older clients.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.get_web_order_request_status_v3(text,uuid,text)'::regprocedure),chr(13),'');
  name_anchor text:='FUNCTION app.get_web_order_request_status_v3(';
  result_anchor text:='app.web_order_public_result_v3(v_request,false)';
begin
  if array_length(string_to_array(src,name_anchor),1) is distinct from 2
      or array_length(string_to_array(src,result_anchor),1) is distinct from 2 then
    raise exception 'unexpected customer status contract';
  end if;
  execute replace(replace(src,name_anchor,'FUNCTION app.get_web_order_request_status_v4('),
    result_anchor,'app.web_order_public_result_v4(v_request,false)');
end $patch$;
create function public.get_web_order_request_status_v4(p_slug text,p_client_request_id uuid,p_status_token_hash text)
returns jsonb language sql security invoker set search_path='' as $$
  select app.get_web_order_request_status_v4(p_slug,p_client_request_id,p_status_token_hash);
$$;
revoke all on function app.get_web_order_request_status_v4(text,uuid,text),
  public.get_web_order_request_status_v4(text,uuid,text) from public,anon,authenticated,service_role;
grant execute on function app.get_web_order_request_status_v4(text,uuid,text),
  public.get_web_order_request_status_v4(text,uuid,text) to service_role;

notify pgrst,'reload schema';
commit;
