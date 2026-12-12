-- BIZBOT-WEB-DELIVERY-001. Legacy pickup stays on its original wire contracts.
-- No address or driver instructions in the sync stream, order snapshots or print queue.
begin;

alter table public.web_order_requests
  add column fulfillment text,
  add column delivery_fee_minor bigint,
  drop constraint web_order_requests_check,
  add constraint web_request_total_with_delivery check (
    grand_total_minor between 0 and 10000000
    and grand_total_minor=subtotal_minor+tax_total_minor+coalesce(delivery_fee_minor,0)
    and ((fulfillment is null and delivery_fee_minor is null)
      or (fulfillment is not distinct from 'delivery' and delivery_fee_minor is not null
          and delivery_fee_minor between 0 and 10000000 and order_type='takeaway' and tax_total_minor=0)));

alter table public.orders
  add column fulfillment text,
  add column delivery_fee_minor bigint,
  add constraint order_total_with_delivery check (
    (fulfillment is null and delivery_fee_minor is null)
    or (fulfillment is not distinct from 'delivery' and delivery_fee_minor is not null
        and delivery_fee_minor between 0 and 10000000 and order_type='takeaway'
        and tax_total_minor=0 and discount_total_minor<=subtotal_minor
        and grand_total_minor=subtotal_minor-discount_total_minor+delivery_fee_minor));

create table app.web_order_deliveries (
  request_id uuid primary key,
  organization_id uuid not null,
  restaurant_id uuid not null,
  branch_id uuid not null,
  canonical_order_id uuid unique,
  zone_id uuid not null,
  zone_name text not null,
  address text not null check (address='' or (length(btrim(address)) between 3 and 240 and address !~ '[[:cntrl:]]')),
  instructions text not null check (length(instructions)<=140 and instructions !~ '[[:cntrl:]]'),
  transit_minutes integer not null check (transit_minutes between 1 and 240),
  phase text not null default 'pending' check (phase in
    ('pending','preparing','ready','out_for_delivery','delivered','failed')),
  updated_at timestamptz not null default clock_timestamp(),
  check ((canonical_order_id is null)=(phase='pending')),
  check (address<>'' or (instructions='' and phase in ('pending','failed','delivered'))),
  check (phase not in ('failed','delivered') or (address='' and instructions='')),
  foreign key (organization_id,restaurant_id,branch_id,request_id)
    references public.web_order_requests(organization_id,restaurant_id,branch_id,id),
  -- The server reserves the canonical ID inside the decision transaction, before sync_push.
  foreign key (organization_id,restaurant_id,branch_id,canonical_order_id)
    references public.orders(organization_id,restaurant_id,branch_id,id) deferrable initially deferred
);
create index web_order_deliveries_by_branch on app.web_order_deliveries(branch_id,updated_at desc);
create table app.web_delivery_events (
  request_id uuid not null references app.web_order_deliveries(request_id),
  phase text not null check (phase in ('ready','out_for_delivery','delivered','failed')),
  device_id uuid not null,
  pin_session_id uuid not null,
  occurred_at timestamptz not null default clock_timestamp(),
  primary key (request_id,phase)
);
alter table app.web_order_deliveries enable row level security;
alter table app.web_order_deliveries force row level security;
alter table app.web_delivery_events enable row level security;
alter table app.web_delivery_events force row level security;
create policy web_order_deliveries_deny on app.web_order_deliveries for all using(false) with check(false);
create policy web_delivery_events_deny on app.web_delivery_events for all using(false) with check(false);
revoke all on app.web_order_deliveries,app.web_delivery_events from public,anon,authenticated,service_role;

-- Narrow extensions to the existing authoritative order paths. Any upstream drift
-- at an anchor aborts the migration instead of installing a partial contract.
create function pg_temp.delivery_replace(src text, anchor text, replacement text) returns text
language plpgsql set search_path='' as $body$
begin
  anchor:=replace(anchor,chr(13),'');
  replacement:=replace(replacement,chr(13),'');
  if src is null or array_length(string_to_array(src,anchor),1) is distinct from 2 then
    raise exception 'delivery contract drift at %',left(anchor,96);
  end if;
  return replace(src,anchor,replacement);
end $body$;

-- A public capability returns the fee, progress and travel estimate only.
create function app.web_order_public_result_v3(p_request public.web_order_requests,p_replayed boolean)
returns jsonb language plpgsql stable set search_path='' as $body$
declare
  v_result jsonb:=app.web_order_public_result_v2(p_request,p_replayed);
  v_delivery app.web_order_deliveries;
begin
  if p_request.fulfillment is null then return v_result; end if;
  select * into strict v_delivery from app.web_order_deliveries
    where request_id=p_request.id and organization_id=p_request.organization_id
      and restaurant_id=p_request.restaurant_id and branch_id=p_request.branch_id;
  return jsonb_set(v_result,'{totals,delivery_fee_minor}',to_jsonb(p_request.delivery_fee_minor))
    ||jsonb_build_object('delivery',jsonb_build_object('phase',v_delivery.phase,
      'transit_minutes',v_delivery.transit_minutes));
end $body$;
revoke all on function app.web_order_public_result_v3(public.web_order_requests,boolean)
  from public,anon,authenticated,service_role;


-- Erase only the handoff fields. The commercial record, event history and frozen
-- fee remain intact for reconciliation and reprinting.
create function app.clear_declined_web_delivery() returns trigger
language plpgsql security definer set search_path='' as $body$
begin
  update app.web_order_deliveries set address='',instructions='',updated_at=clock_timestamp()
    where request_id=new.id and organization_id=new.organization_id
      and restaurant_id=new.restaurant_id and branch_id=new.branch_id and phase='pending';
  return new;
end $body$;
revoke all on function app.clear_declined_web_delivery() from public,anon,authenticated,service_role;
create trigger clear_declined_web_delivery after update of status on public.web_order_requests
  for each row when (new.fulfillment='delivery' and new.status in ('rejected','expired'))
  execute function app.clear_declined_web_delivery();

-- Pending expiry is normally evaluated at read time; it does not require an
-- UPDATE of the request. Redaction in the view is unconditional at expiry.
-- Also physically clear expired destinations on branch activity. SKIP LOCKED
-- leaves an in-flight acceptance to resolve before a later sweep.
create index web_delivery_pending_cleanup on app.web_order_deliveries(branch_id,request_id)
  where phase='pending' and address<>'';
create function app.scrub_expired_web_deliveries(p_branch_id uuid) returns void
language plpgsql set search_path='' as $body$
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
end $body$;
revoke all on function app.scrub_expired_web_deliveries(uuid) from public,anon,authenticated,service_role;


-- Reuse the menu, modifier, quantity and line-price checks. Delivery prices include tax.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.price_web_order(text,jsonb)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$app.price_web_order(p_slug text, p_items jsonb)$old$,
    $new$app.price_delivery_cart(p_slug text, p_items jsonb, p_zone jsonb, p_locked_fee bigint)$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_tax bigint;$old$,
    $new$v_fee bigint;$new$);
  src:=pg_temp.delivery_replace(src,
    $old$if (v_menu#>>'{service,state}') is distinct from 'open'
     or not v_profile.pickup_enabled then$old$,
    $new$if (v_menu#>>'{service,state}') is distinct from 'open' then$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_tax:=app.edit_tax_minor(v_subtotal,(v_menu#>>'{tax,enabled}')::boolean,
    (v_menu#>>'{tax,rate_bp}')::integer,v_menu#>>'{tax,mode}');
  if v_tax is null or v_subtotal+v_tax>10000000 then$old$,
    $new$-- The basket minimum and free threshold apply to the actual items, never to a client quote.
  -- The original fee remains binding while the kitchen decides a submitted request.
  if p_locked_fee is not null then
    v_fee:=p_locked_fee;
  elsif p_zone is null or v_subtotal<(p_zone->>'minimum_minor')::bigint then
    return jsonb_build_object('ok',false,'error','ordering_unavailable');
  elsif v_subtotal>=(p_zone->>'free_from_minor')::bigint then
    v_fee:=0;
  else
    v_fee:=(p_zone->>'fee_minor')::bigint;
  end if;
  if v_fee is null or v_fee<0 or v_subtotal+v_fee>10000000 then$new$);
  src:=pg_temp.delivery_replace(src,
    $old$'tax_total_minor',v_tax,'grand_total_minor',v_subtotal+v_tax$old$,
    $new$'delivery_fee_minor',v_fee,'tax_total_minor',0,'grand_total_minor',v_subtotal+v_fee$new$);
  execute src;
end $patch$;

revoke all on function app.price_delivery_cart(text,jsonb,jsonb,bigint) from public,anon,authenticated,service_role;

-- Preserve the status capability checks, replay window and rate limits for both modes.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.get_web_order_request_status_v2(text,uuid,text)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$app.get_web_order_request_status_v2($old$,
    $new$app.get_web_order_request_status_v3($new$);
  src:=pg_temp.delivery_replace(src,
    $old$app.web_order_public_result_v2(v_request,false)$old$,
    $new$app.web_order_public_result_v3(v_request,false)$new$);
  src:=pg_temp.delivery_replace(src,
    $old$return app.web_order_public_result_v3(v_request,false);$old$,
    $new$perform app.scrub_expired_web_deliveries(v_request.branch_id);
  return app.web_order_public_result_v3(v_request,false);$new$);
  execute src;
end $patch$;

create function public.get_web_order_request_status_v3(p_slug text,p_client_request_id uuid,p_status_token_hash text)
returns jsonb language sql security invoker set search_path='' as $body$
  select app.get_web_order_request_status_v3(p_slug,p_client_request_id,p_status_token_hash);
$body$;
revoke all on function app.get_web_order_request_status_v3(text,uuid,text),
  public.get_web_order_request_status_v3(text,uuid,text)
  from public,anon,authenticated,service_role;
grant execute on function app.get_web_order_request_status_v3(text,uuid,text),
  public.get_web_order_request_status_v3(text,uuid,text)
  to service_role;


-- Delivery has a separate service endpoint. Keep existing identity, quotas and consent comparisons.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.submit_web_order_request(text,uuid,text,jsonb)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$app.submit_web_order_request($old$,
    $new$app.submit_web_delivery_request($new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_public_menu jsonb;$old$,
    $new$v_public_menu jsonb;
  v_cfg app.online_order_settings; v_dest jsonb; v_zone jsonb;$new$);
  src:=pg_temp.delivery_replace(src,
    $old$if not (p_order ?& array['order_type','customer','items','notes'])$old$,
    $new$v_dest:=p_order->'delivery';
  p_order:=p_order-'delivery';
  if jsonb_typeof(v_dest) is distinct from 'object' or jsonb_typeof(v_reviewed) is distinct from 'object'
     or octet_length(v_reviewed::text)>32768 then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  if not (v_dest ?& array['zone_id','address','instructions'])
     or exists(select 1 from jsonb_object_keys(v_dest) k where k not in ('zone_id','address','instructions'))
     or jsonb_typeof(v_dest->'zone_id') is distinct from 'string'
     or (v_dest->>'zone_id') !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
     or jsonb_typeof(v_dest->'address') is distinct from 'string'
     or length(btrim(v_dest->>'address'))<3 or length(v_dest->>'address')>240
     or (v_dest->>'address')~'[[:cntrl:]]'
     or (v_dest->>'address')~U&'[\202A-\202E\2066-\2069]'
     or jsonb_typeof(v_dest->'instructions') is distinct from 'string'
     or length(v_dest->>'instructions')>140 or (v_dest->>'instructions')~'[[:cntrl:]]'
     or (v_dest->>'instructions')~U&'[\202A-\202E\2066-\2069]' then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  if not (p_order ?& array['order_type','customer','items','notes'])$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_payload_hash:=encode(sha256(convert_to(p_order::text,'UTF8')),'hex');$old$,
    $new$perform app.lock_kitchen_print_containment(v_profile.storefront_branch_id,false);
  p_order:=p_order||jsonb_build_object('delivery',v_dest);
  v_payload_hash:=encode(sha256(convert_to(p_order::text,'UTF8')),'hex');$new$);
  src:=pg_temp.delivery_replace(src,
    $old$if not v_existing then$old$,
    $new$if not v_existing then
    select * into v_cfg from app.online_order_settings
      where branch_id=v_profile.storefront_branch_id and organization_id=v_profile.organization_id
        and restaurant_id=v_profile.restaurant_id for share;
    if not found then return jsonb_build_object('ok',false,'error','ordering_unavailable'); end if;
    perform 1 from app.web_delivery_settings
      where branch_id=v_profile.storefront_branch_id and organization_id=v_profile.organization_id
        and restaurant_id=v_profile.restaurant_id for share;
    if not found then return jsonb_build_object('ok',false,'error','ordering_unavailable'); end if;$new$);
  src:=pg_temp.delivery_replace(src,
    $old$return app.web_order_public_result(v_request,true);$old$,
    $new$perform app.scrub_expired_web_deliveries(v_request.branch_id);
    return app.web_order_public_result_v3(v_request,true);$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_quote:=app.price_web_order(p_slug,p_order->'items');$old$,
    $new$perform app.scrub_expired_web_deliveries(v_branch);
  select value into v_zone from jsonb_array_elements(app.web_delivery_zones(v_branch))
    where value->>'id'=v_dest->>'zone_id';
  if not found then return jsonb_build_object('ok',false,'error','ordering_unavailable'); end if;
  v_quote:=app.price_delivery_cart(p_slug,p_order->'items',v_zone,null);$new$);
  src:=pg_temp.delivery_replace(src,
    $old$'grand_total_minor',v_quote->'grand_total_minor',$old$,
    $new$'grand_total_minor',v_quote->'grand_total_minor','delivery_fee_minor',v_quote->'delivery_fee_minor',$new$);
  src:=pg_temp.delivery_replace(src,
    $old$subtotal_minor,tax_total_minor,grand_total_minor,created_at,expires_at,status_until$old$,
    $new$subtotal_minor,tax_total_minor,grand_total_minor,fulfillment,delivery_fee_minor,created_at,expires_at,status_until$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_now,v_now+interval '15 minutes',v_now+interval '24 hours'$old$,
    $new$'delivery',(v_quote->>'delivery_fee_minor')::bigint,
    v_now,v_now+interval '15 minutes',v_now+interval '24 hours'$new$);
  src:=pg_temp.delivery_replace(src,
    $old$return app.web_order_public_result(v_request,false);$old$,
    $new$insert into app.web_order_deliveries(request_id,organization_id,restaurant_id,branch_id,
    zone_id,zone_name,address,instructions,transit_minutes)
  values(v_request.id,v_request.organization_id,v_request.restaurant_id,v_request.branch_id,
    (v_zone->>'id')::uuid,v_zone->>'name',btrim(v_dest->>'address'),btrim(v_dest->>'instructions'),
    (v_zone->>'transit_minutes')::integer);
  insert into app.online_order_live_requests(request_id,organization_id,restaurant_id,branch_id,print_generation)
  values(v_request.id,v_request.organization_id,v_request.restaurant_id,v_request.branch_id,v_cfg.print_generation);
  return app.web_order_public_result_v3(v_request,false);$new$);
  execute src;
end $patch$;

create function public.submit_web_delivery_request(p_slug text,p_client_request_id uuid,p_status_token_hash text,p_order jsonb)
returns jsonb language sql security invoker set search_path='' as $body$
  select app.submit_web_delivery_request(p_slug,p_client_request_id,p_status_token_hash,p_order);
$body$;
revoke all on function app.submit_web_delivery_request(text,uuid,text,jsonb),
  public.submit_web_delivery_request(text,uuid,text,jsonb)
  from public,anon,authenticated,service_role;
grant execute on function app.submit_web_delivery_request(text,uuid,text,jsonb),
  public.submit_web_delivery_request(text,uuid,text,jsonb)
  to service_role;


-- Only an authenticated cashier context scoped by the inbox may read this view.
create function app.pos_web_order_view_v2(p_request public.web_order_requests,p_now timestamptz)
returns jsonb language plpgsql stable set search_path='' as $body$
declare
  v_result jsonb:=app.pos_web_order_view(p_request,p_now);
  v_delivery app.web_order_deliveries;
begin
  if p_request.fulfillment is null then return v_result; end if;
  select * into strict v_delivery from app.web_order_deliveries
    where request_id=p_request.id and organization_id=p_request.organization_id
      and restaurant_id=p_request.restaurant_id and branch_id=p_request.branch_id;
  if p_request.status in ('rejected','expired')
      or (p_request.status='pending' and p_request.expires_at<=clock_timestamp()) then
    v_delivery.address:='';
    v_delivery.instructions:='';
  end if;
  return jsonb_set(v_result,'{totals,delivery_fee_minor}',to_jsonb(p_request.delivery_fee_minor))
    ||jsonb_build_object('fulfillment','delivery','delivery',jsonb_build_object(
      'phase',v_delivery.phase,'zone_name',v_delivery.zone_name,'address',v_delivery.address,
      'instructions',v_delivery.instructions,'transit_minutes',v_delivery.transit_minutes));
end $body$;
revoke all on function app.pos_web_order_view_v2(public.web_order_requests,timestamptz)
  from public,anon,authenticated,service_role;

do $patch$
declare
  src text:=replace(pg_get_functiondef('app.pos_web_order_inbox(uuid,uuid,text,uuid,timestamptz,uuid,integer)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$app.pos_web_order_inbox($old$,
    $new$app.pos_web_order_inbox_v2($new$);
  src:=pg_temp.delivery_replace(src,
    $old$app.pos_web_order_view(v_request,v_now)$old$,
    $new$app.pos_web_order_view_v2(v_request,v_now)$new$);
  src:=pg_temp.delivery_replace(src,
    $old$app.pos_web_order_view(q.r,v_now)$old$,
    $new$app.pos_web_order_view_v2(q.r,v_now)$new$);
  src:=pg_temp.delivery_replace(src,
    $old$'ordering_open',coalesce(v_ordering_open,false),$old$,
    $new$'ordering_open',coalesce(v_ordering_open,false)
      or jsonb_array_length(app.web_delivery_zones((v_context->>'branch_id')::uuid))>0,$new$);
  src:=pg_temp.delivery_replace(src,
    $old$if p_request_id is not null then$old$,
    $new$perform app.scrub_expired_web_deliveries((v_context->>'branch_id')::uuid);
  if p_request_id is not null then$new$);
  execute src;
end $patch$;

create function public.pos_web_order_inbox_v2(p_pin_session_id uuid,p_device_id uuid,p_device_session_token text,p_request_id uuid default null,p_before_created_at timestamptz default null,p_before_id uuid default null,p_limit integer default 50)
returns jsonb language sql security invoker set search_path='' as $body$
  select app.pos_web_order_inbox_v2(p_pin_session_id,p_device_id,p_device_session_token,p_request_id,p_before_created_at,p_before_id,p_limit);
$body$;
revoke all on function app.pos_web_order_inbox_v2(uuid,uuid,text,uuid,timestamptz,uuid,integer),
  public.pos_web_order_inbox_v2(uuid,uuid,text,uuid,timestamptz,uuid,integer)
  from public,anon,authenticated,service_role;
grant execute on function app.pos_web_order_inbox_v2(uuid,uuid,text,uuid,timestamptz,uuid,integer),
  public.pos_web_order_inbox_v2(uuid,uuid,text,uuid,timestamptz,uuid,integer)
  to authenticated;

-- A cashier on older software must not mistake a delivery request for pickup.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.pos_web_order_inbox(uuid,uuid,text,uuid,timestamptz,uuid,integer)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$where w.id=p_request_id and w.organization_id=$old$,
    $new$where w.fulfillment is null and w.id=p_request_id and w.organization_id=$new$);
  src:=pg_temp.delivery_replace(src,
    $old$and w.status='pending' and w.expires_at>v_now$old$,
    $new$and w.fulfillment is null and w.status='pending' and w.expires_at>v_now$new$);
  execute src;
end $patch$;


-- Internal acceptance still uses the same device, PIN, decision and print-generation locks.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.pos_accept_web_order(uuid,uuid,text,uuid,uuid)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$app.pos_accept_web_order($old$,
    $new$app.accept_web_order_including_delivery($new$);
  execute src;
end $patch$;

revoke all on function app.accept_web_order_including_delivery(uuid,uuid,text,uuid,uuid)
  from public,anon,authenticated,service_role;

do $patch$
declare
  src text:=replace(pg_get_functiondef('app.pos_accept_web_order_with_eta(uuid,uuid,text,uuid,uuid,integer)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$app.pos_accept_web_order_with_eta($old$,
    $new$app.pos_accept_web_order_with_eta_v2($new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_result:=app.pos_accept_web_order($old$,
    $new$v_result:=app.accept_web_order_including_delivery($new$);
  execute src;
end $patch$;

create function public.pos_accept_web_order_with_eta_v2(p_pin_session_id uuid,p_device_id uuid,p_device_session_token text,p_request_id uuid,p_decision_id uuid,p_preparation_minutes integer)
returns jsonb language sql security invoker set search_path='' as $body$
  select app.pos_accept_web_order_with_eta_v2(p_pin_session_id,p_device_id,p_device_session_token,p_request_id,p_decision_id,p_preparation_minutes);
$body$;
revoke all on function app.pos_accept_web_order_with_eta_v2(uuid,uuid,text,uuid,uuid,integer),
  public.pos_accept_web_order_with_eta_v2(uuid,uuid,text,uuid,uuid,integer)
  from public,anon,authenticated,service_role;
grant execute on function app.pos_accept_web_order_with_eta_v2(uuid,uuid,text,uuid,uuid,integer),
  public.pos_accept_web_order_with_eta_v2(uuid,uuid,text,uuid,uuid,integer)
  to authenticated;

-- Legacy acceptance is pickup-only even on direct calls with a valid request UUID.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.pos_accept_web_order(uuid,uuid,text,uuid,uuid)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$select * into v_request from public.web_order_requests where id=p_request_id$old$,
    $new$select * into v_request from public.web_order_requests where id=p_request_id and fulfillment is null$new$);
  execute src;
end $patch$;

-- Reserve the server-generated order ID in the same rollback boundary as sync, decision and printing.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.decide_pos_web_order(uuid,uuid,text,uuid,uuid,text,text)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$v_quote:=app.price_web_order(v_profile.slug,v_items);$old$,
    $new$if v_request.fulfillment='delivery' then
      v_quote:=app.price_delivery_cart(v_profile.slug,v_items,null,v_request.delivery_fee_minor);
    else
      v_quote:=app.price_web_order(v_profile.slug,v_items);
    end if;$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_sync:=app.sync_push($old$,
    $new$if v_request.fulfillment='delivery' then
        update app.web_order_deliveries set canonical_order_id=v_order_id,
          phase='preparing',updated_at=clock_timestamp()
          where request_id=p_request_id and canonical_order_id is null and phase='pending'
            and organization_id=v_request.organization_id and restaurant_id=v_request.restaurant_id
            and branch_id=v_request.branch_id;
        if not found then raise exception 'delivery reservation failed' using errcode='23514'; end if;
      end if;
      v_sync:=app.sync_push($new$);
  src:=pg_temp.delivery_replace(src,
    $old$where o.id=v_order_id
        and o.organization_id=v_request.organization_id$old$,
    $new$where o.id=v_order_id
        and o.fulfillment is not distinct from v_request.fulfillment
        and o.delivery_fee_minor is not distinct from v_request.delivery_fee_minor
        and o.grand_total_minor=v_request.grand_total_minor
        and o.organization_id=v_request.organization_id$new$);
  execute src;
end $patch$;

-- No new payload fields accepted by sync. Only the uncommitted private reservation can provide a fee.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.submit_order(uuid,uuid,uuid,text,text,uuid,uuid,text,text,jsonb,bigint,bigint,bigint,bigint,timestamptz)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$v_grand         bigint;$old$,
    $new$v_grand         bigint;
  v_delivery_fee  bigint;$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_grand := v_subtotal - p_client_discount_total_minor + p_client_tax_total_minor;$old$,
    $new$select w.delivery_fee_minor into v_delivery_fee
    from app.web_order_deliveries d join public.web_order_requests w on w.id=d.request_id
    where d.canonical_order_id=p_order_id and d.phase='preparing'
      and w.status='pending' and w.fulfillment='delivery'
      and w.organization_id=v_org and w.restaurant_id=v_rest and w.branch_id=v_branch;
  v_grand := v_subtotal - p_client_discount_total_minor + p_client_tax_total_minor
    + coalesce(v_delivery_fee,0);$new$);
  src:=pg_temp.delivery_replace(src,
    $old$subtotal_minor, discount_total_minor, tax_total_minor, grand_total_minor,$old$,
    $new$subtotal_minor, discount_total_minor, tax_total_minor, grand_total_minor,
    fulfillment, delivery_fee_minor,$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_subtotal, p_client_discount_total_minor, p_client_tax_total_minor, v_grand,$old$,
    $new$v_subtotal, p_client_discount_total_minor, p_client_tax_total_minor, v_grand,
    case when v_delivery_fee is not null then 'delivery' end, v_delivery_fee,$new$);
  execute src;
end $patch$;


-- Discounts act on food. Preserve negative/full-comp guards before putting back the frozen fee.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.apply_discount(uuid,uuid,uuid,text,text,uuid,text,bigint,text,integer)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$v_tax          bigint;$old$,
    $new$v_tax          bigint;
  v_delivery_fee bigint;$new$);
  src:=pg_temp.delivery_replace(src,
    $old$o.subtotal_minor, o.discount_total_minor, o.tax_total_minor$old$,
    $new$o.subtotal_minor, o.discount_total_minor, o.tax_total_minor, coalesce(o.delivery_fee_minor,0)$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_subtotal, v_discount, v_tax$old$,
    $new$v_subtotal, v_discount, v_tax, v_delivery_fee$new$);
  src:=pg_temp.delivery_replace(src,
    $old$update public.orders
      set discount_total_minor = v_disc_amount$old$,
    $new$v_new_grand:=v_new_grand+v_delivery_fee;
    update public.orders
      set discount_total_minor = v_disc_amount$new$);
  src:=pg_temp.delivery_replace(src,
    $old$update public.orders
      set subtotal_minor = v_new_subtotal$old$,
    $new$v_new_grand:=v_new_grand+v_delivery_fee;
    update public.orders
      set subtotal_minor = v_new_subtotal$new$);
  src:=pg_temp.delivery_replace(src,
    $old$'scope', 'order', 'revision', v_o_rev, 'discount_total_minor', v_discount, 'grand_total_minor', v_subtotal - v_discount + v_tax$old$,
    $new$'scope', 'order', 'revision', v_o_rev, 'discount_total_minor', v_discount, 'grand_total_minor', v_subtotal - v_discount + v_tax + v_delivery_fee$new$);
  src:=pg_temp.delivery_replace(src,
    $old$'line_discount_minor', v_old_line_disc, 'subtotal_minor', v_subtotal, 'grand_total_minor', v_subtotal - v_discount + v_tax$old$,
    $new$'line_discount_minor', v_old_line_disc, 'subtotal_minor', v_subtotal, 'grand_total_minor', v_subtotal - v_discount + v_tax + v_delivery_fee$new$);
  execute src;
end $patch$;

-- Edits retain tax-inclusive prices even for free delivery. add_order_items already rejects all takeaway.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.edit_order(uuid,uuid,uuid,text,jsonb,timestamptz)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$v_o_tax        bigint;$old$,
    $new$v_o_tax        bigint;
  v_delivery_fee bigint;$new$);
  src:=pg_temp.delivery_replace(src,
    $old$o.tax_total_minor, o.grand_total_minor, o.dispatch_mode, o.edit_count$old$,
    $new$o.tax_total_minor, o.grand_total_minor, o.dispatch_mode, o.edit_count, o.delivery_fee_minor$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_o_tax, v_o_grand, v_o_dispatch, v_o_edit_count$old$,
    $new$v_o_tax, v_o_grand, v_o_dispatch, v_o_edit_count, v_delivery_fee$new$);
  src:=pg_temp.delivery_replace(src,
    $old$v_new_tax := app.edit_tax_minor(v_new_sub - v_o_disc, v_b_tax_on, v_b_tax_bp, v_b_tax_mode);$old$,
    $new$v_new_tax := case when v_delivery_fee is not null then 0
    else app.edit_tax_minor(v_new_sub - v_o_disc, v_b_tax_on, v_b_tax_bp, v_b_tax_mode) end;$new$);
  src:=pg_temp.delivery_replace(src,
    $old$if v_exp_sub is distinct from v_new_sub or v_exp_tax is distinct from v_new_tax$old$,
    $new$v_new_grand:=v_new_grand+coalesce(v_delivery_fee,0);
  if v_exp_sub is distinct from v_new_sub or v_exp_tax is distinct from v_new_tax$new$);
  execute src;
end $patch$;


-- Keep the pickup schema identical. Never put addresses or handoff notes in replicated objects.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.pos_order_detail(uuid,uuid,uuid)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$into v_order
    from public.orders o$old$,
    $new$|| case when o.fulfillment='delivery'
         then jsonb_build_object('fulfillment',o.fulfillment,'delivery_fee_minor',o.delivery_fee_minor)
         else '{}'::jsonb end
    into v_order
    from public.orders o$new$);
  execute src;
end $patch$;

do $patch$
declare
  src text:=replace(pg_get_functiondef('app.pos_order_snapshots(uuid,uuid,timestamptz,uuid,timestamptz,uuid,uuid[],integer,integer)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$o.order_type,$old$,
    $new$o.order_type, o.fulfillment, o.delivery_fee_minor,$new$);
  src:=pg_temp.delivery_replace(src,
    $old$'has_active_round',         p.has_active_round
      ) || case$old$,
    $new$'has_active_round',         p.has_active_round
      ) || case when p.fulfillment='delivery'
                then jsonb_build_object('fulfillment',p.fulfillment,'delivery_fee_minor',p.delivery_fee_minor)
                else '{}'::jsonb end
        || case$new$);
  execute src;
end $patch$;

do $patch$
declare
  src text:=replace(pg_get_functiondef('app.pos_order_board_page(uuid,uuid,text,timestamptz,uuid,integer)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$to_jsonb(p) order by p.sort_at desc$old$,
    $new$to_jsonb(p)||coalesce(
    (select jsonb_build_object('fulfillment',o.fulfillment,'delivery_fee_minor',o.delivery_fee_minor)
     from public.orders o where o.id=p.order_id and o.fulfillment='delivery'
       and (o.organization_id,o.restaurant_id,o.branch_id)=(actor.org,actor.rest,actor.station_branch)),
     '{}'::jsonb) order by p.sort_at desc$new$);
  execute src;
end $patch$;

-- KDS sync must not receive delivery contact details.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.redact_money(jsonb)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$where k !~ '(^|_)minor($|_)'$old$,
    $new$where k !~ '(^|_)minor($|_)'
       and not (coalesce(p_row->>'fulfillment','')='delivery' and k in ('customer_name','customer_phone'))$new$);
  execute src;
end $patch$;

do $patch$
declare
  src text:=replace(pg_get_functiondef('app.kitchen_dispatch_payload_initial(uuid,uuid)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$'order_type', o.order_type,$old$,
    $new$'order_type', o.order_type,
    'fulfillment', o.fulfillment,$new$);
  src:=pg_temp.delivery_replace(src,
    $old$'customer_display_name', nullif(left(btrim(coalesce(o.customer_name, '')), 80), ''),$old$,
    $new$'customer_display_name', case when o.fulfillment is null
      then nullif(left(btrim(coalesce(o.customer_name, '')), 80), '') end,$new$);
  execute src;
end $patch$;

do $patch$
declare
  src text:=replace(pg_get_functiondef('app.kitchen_dispatch_payload_round(uuid,uuid,uuid)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$'order_type', o.order_type,$old$,
    $new$'order_type', o.order_type,
    'fulfillment', o.fulfillment,$new$);
  execute src;
end $patch$;

do $patch$
declare
  src text:=replace(pg_get_functiondef('app.kitchen_dispatch_payload_void(uuid,uuid,text)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$'order_type', o.order_type,$old$,
    $new$'order_type', o.order_type,
    'fulfillment', o.fulfillment,$new$);
  execute src;
end $patch$;

do $patch$
declare
  src text:=replace(pg_get_functiondef('app.kitchen_dispatch_payload_order_edit(uuid,uuid,uuid,jsonb)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$'order_type', o.order_type,$old$,
    $new$'order_type', o.order_type,
    'fulfillment', o.fulfillment,$new$);
  src:=pg_temp.delivery_replace(src,
    $old$'customer_display_name', nullif(left(btrim(coalesce(o.customer_name, '')), 80), ''),$old$,
    $new$'customer_display_name', case when o.fulfillment is null
      then nullif(left(btrim(coalesce(o.customer_name, '')), 80), '') end,$new$);
  execute src;
end $patch$;

-- Also strip delivery contact and money from manager sessions on KDS devices.
do $patch$
declare
  src text:=replace(pg_get_functiondef('app.sync_pull(uuid,uuid,text[],jsonb,integer)'::regprocedure),chr(13),'');
begin
  src:=pg_temp.delivery_replace(src,
    $old$select jsonb_agg(r)
                       from jsonb_array_elements(val -> 'rows') as r
                      where coalesce(r ->> 'dispatch_mode', 'kds') <> 'direct_print'$old$,
    $new$select jsonb_agg(case when r->>'fulfillment'='delivery'
                         then app.redact_money(r) else r end)
                       from jsonb_array_elements(val -> 'rows') as r
                      where coalesce(r ->> 'dispatch_mode', 'kds') <> 'direct_print'$new$);
  execute src;
end $patch$;


-- Kitchen readiness can move the preparation marker once, never complete a
-- delivery. Cash collection and ordinary order closing are independent.
create function app.delivery_order_transition() returns trigger
language plpgsql security definer set search_path='' as $body$
begin
  if old.fulfillment is distinct from new.fulfillment
      or old.delivery_fee_minor is distinct from new.delivery_fee_minor then
    raise exception 'delivery snapshot immutable' using errcode='23514';
  end if;
  if new.fulfillment='delivery' and new.status is distinct from old.status then
    if new.status in ('cancelled','voided') then
      update app.web_order_deliveries set phase='failed',address='',instructions='',updated_at=clock_timestamp()
        where canonical_order_id=new.id and phase in ('preparing','ready','out_for_delivery');
    elsif new.status='ready' then
      update app.web_order_deliveries set phase='ready',updated_at=clock_timestamp()
        where canonical_order_id=new.id and phase='preparing';
    end if;
  end if;
  return new;
end $body$;
revoke all on function app.delivery_order_transition() from public,anon,authenticated,service_role;
create trigger delivery_order_transition after update of fulfillment,delivery_fee_minor,status on public.orders
  for each row when (old.fulfillment is not null or new.fulfillment is not null)
  execute function app.delivery_order_transition();

-- Full address is intentionally fetched on demand. Lock order follows canonical
-- order -> delivery, like the kitchen trigger. Repeat the expiry check after waits.
create function app.pos_delivery_action(p_device_id uuid,p_pin_session_id uuid,p_device_session_token text,
  p_order_id uuid,p_expected_status text,p_status text,p_advance boolean)
returns jsonb language plpgsql security definer set search_path='' as $body$
declare
  ctx jsonb;
  o public.orders;
  d app.web_order_deliveries;
  checked_at timestamptz;
  replay boolean:=false;
begin
  ctx:=app.pos_web_order_context(p_pin_session_id,p_device_id,p_device_session_token);
  if ctx->>'ok' is distinct from 'true' then return ctx; end if;
  select * into o from public.orders
    where id=p_order_id and organization_id=(ctx->>'organization_id')::uuid
      and restaurant_id=(ctx->>'restaurant_id')::uuid and branch_id=(ctx->>'branch_id')::uuid
      and deleted_at is null and fulfillment='delivery' for share;
  if not found then return jsonb_build_object('ok',false,'error','not_found'); end if;
  select x.* into d from app.web_order_deliveries x
    join public.web_order_requests w on w.id=x.request_id and w.canonical_order_id=x.canonical_order_id
    where x.canonical_order_id=o.id and x.organization_id=o.organization_id
      and x.restaurant_id=o.restaurant_id and x.branch_id=o.branch_id
      and w.status='accepted' and w.fulfillment='delivery' and w.delivery_fee_minor=o.delivery_fee_minor
    for update of x;
  if not found then return jsonb_build_object('ok',false,'error','not_found'); end if;
  checked_at:=clock_timestamp();
  if (ctx->>'pin_expires_at')::timestamptz<=checked_at
     or (ctx->>'session_expires_at')::timestamptz<=checked_at then
    return jsonb_build_object('ok',false,'error','invalid_session');
  end if;
  if p_advance then
    if p_expected_status is null or p_status is null or not (
         (p_expected_status='preparing' and p_status='ready')
      or (p_expected_status='ready' and p_status in ('out_for_delivery','failed'))
      or (p_expected_status='out_for_delivery' and p_status in ('delivered','failed'))) then
      return jsonb_build_object('ok',false,'error','invalid_request');
    end if;
    if o.status in ('voided','cancelled') or d.phase not in (p_expected_status,p_status) then
      return jsonb_build_object('ok',false,'error','decision_conflict');
    end if;
    replay:=d.phase=p_status;
    if not replay then
      update app.web_order_deliveries set phase=p_status,updated_at=checked_at,
          address=case when p_status in ('delivered','failed') then '' else address end,
          instructions=case when p_status in ('delivered','failed') then '' else instructions end
        where request_id=d.request_id and phase=p_expected_status returning * into strict d;
      insert into app.web_delivery_events(request_id,phase,device_id,pin_session_id,occurred_at)
        values(d.request_id,d.phase,p_device_id,p_pin_session_id,checked_at);
    end if;
  end if;
  return jsonb_build_object('ok',true,'order_id',o.id,'replayed',replay,
    'delivery',jsonb_build_object('phase',d.phase,'zone_name',d.zone_name,
      'address',d.address,'instructions',d.instructions,'transit_minutes',d.transit_minutes),
    'delivery_fee_minor',o.delivery_fee_minor,'grand_total_minor',o.grand_total_minor,
    'customer_name',o.customer_name,'customer_phone',o.customer_phone,
    'payment_status',case when o.grand_total_minor=0 or o.status in ('voided','cancelled') then 'not_chargeable'
      when app.order_is_fully_settled(o.organization_id,o.id) then 'paid' else 'unpaid' end);
end $body$;
revoke all on function app.pos_delivery_action(uuid,uuid,text,uuid,text,text,boolean)
  from public,anon,authenticated,service_role;

create function app.get_pos_delivery(p_device_id uuid,p_pin_session_id uuid,p_device_session_token text,p_order_id uuid)
returns jsonb language sql security definer set search_path='' as $body$
  select app.pos_delivery_action(p_device_id,p_pin_session_id,p_device_session_token,p_order_id,null,null,false);
$body$;

create function public.get_pos_delivery(p_device_id uuid,p_pin_session_id uuid,p_device_session_token text,p_order_id uuid)
returns jsonb language sql security invoker set search_path='' as $body$
  select app.get_pos_delivery(p_device_id,p_pin_session_id,p_device_session_token,p_order_id);
$body$;
revoke all on function app.get_pos_delivery(uuid,uuid,text,uuid),
  public.get_pos_delivery(uuid,uuid,text,uuid)
  from public,anon,authenticated,service_role;
grant execute on function app.get_pos_delivery(uuid,uuid,text,uuid),
  public.get_pos_delivery(uuid,uuid,text,uuid)
  to authenticated;

create function app.advance_pos_delivery(p_device_id uuid,p_pin_session_id uuid,p_device_session_token text,
  p_order_id uuid,p_expected_status text,p_status text)
returns jsonb language sql security definer set search_path='' as $body$
  select app.pos_delivery_action(p_device_id,p_pin_session_id,p_device_session_token,p_order_id,p_expected_status,p_status,true);
$body$;

create function public.advance_pos_delivery(p_device_id uuid,p_pin_session_id uuid,p_device_session_token text,p_order_id uuid,p_expected_status text,p_status text)
returns jsonb language sql security invoker set search_path='' as $body$
  select app.advance_pos_delivery(p_device_id,p_pin_session_id,p_device_session_token,p_order_id,p_expected_status,p_status);
$body$;
revoke all on function app.advance_pos_delivery(uuid,uuid,text,uuid,text,text),
  public.advance_pos_delivery(uuid,uuid,text,uuid,text,text)
  from public,anon,authenticated,service_role;
grant execute on function app.advance_pos_delivery(uuid,uuid,text,uuid,text,text),
  public.advance_pos_delivery(uuid,uuid,text,uuid,text,text)
  to authenticated;

drop function pg_temp.delivery_replace(text,text,text);

commit;
