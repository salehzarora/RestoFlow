-- STOREFRONT-PRICE-CONSENT-001. Optional checkout guard inside existing admission and replay boundaries.
create or replace function app.submit_web_order_request(
  p_slug text,p_client_request_id uuid,p_status_token_hash text,p_order jsonb
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_profile public.restaurant_storefront_profiles;
  v_channel public.web_order_channel_settings;
  v_request public.web_order_requests;
  v_now timestamptz:=clock_timestamp(); v_day date; v_payload_hash text;
  v_normalized jsonb;
  v_reviewed jsonb; v_consent_quote jsonb;
  v_quote jsonb; v_customer jsonb; v_existing boolean; v_branch uuid; v_public_menu jsonb;
begin
  if p_slug is null or length(p_slug) not between 3 and 48
     or p_slug !~ '^[a-z0-9]+(-[a-z0-9]+)*$' or p_client_request_id is null
     or p_client_request_id::text !~ '^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
     or p_status_token_hash is null or p_status_token_hash !~ '^[0-9a-f]{64}$'
     or jsonb_typeof(p_order) is distinct from 'object' then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  -- The comparison is an assertion only. Idempotency still hashes the original order.
  v_reviewed:=p_order->'reviewed_quote';
  p_order:=p_order-'reviewed_quote';
  if not (p_order ?& array['order_type','customer','items','notes'])
     or exists(select 1 from jsonb_object_keys(p_order) k
               where k not in ('order_type','customer','items','notes'))
     or (p_order->>'order_type') is distinct from 'takeaway'
     or jsonb_typeof(p_order->'customer') is distinct from 'object'
     or jsonb_typeof(p_order->'notes') is distinct from 'string'
     or length(p_order->>'notes')>500 or replace(p_order->>'notes',E'\n','')~'[[:cntrl:]]'
     or octet_length(p_order::text)>32768 then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  v_normalized:=app.normalize_web_order_item_notes(p_order->'items');
  if (v_normalized->>'ok') is distinct from 'true' then return v_normalized; end if;
  p_order:=jsonb_set(p_order,'{items}',v_normalized->'items');
  v_customer:=p_order->'customer';
  if not (v_customer ?& array['name','phone'])
     or exists(select 1 from jsonb_object_keys(v_customer) k where k not in ('name','phone'))
     or jsonb_typeof(v_customer->'name') is distinct from 'string'
     or jsonb_typeof(v_customer->'phone') is distinct from 'string'
     or length(btrim(v_customer->>'name')) not between 1 and 80
     or (v_customer->>'name')~'[[:cntrl:]]'
     or (v_customer->>'phone') !~ '^\+[1-9][0-9]{7,14}$' then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  select * into v_profile from public.restaurant_storefront_profiles
    where slug=p_slug and deleted_at is null;
  if not found then return jsonb_build_object('ok',false,'error','not_found'); end if;
  -- Shared ordering of locks: identity, then branch. The UNIQUE key is a backstop.
  perform pg_advisory_xact_lock(hashtextextended(v_profile.restaurant_id::text||':'||p_client_request_id::text,0));
  v_payload_hash:=encode(sha256(convert_to(p_order::text,'UTF8')),'hex');
  select * into v_request from public.web_order_requests
    where restaurant_id=v_profile.restaurant_id and client_request_id=p_client_request_id;
  v_existing:=found;
  -- Do not reveal a private/unpublished slug through channel or quota errors.
  -- Original capability replays remain recoverable after unpublishing.
  if not v_existing then
    if v_reviewed is not null then
      select p.* into v_profile from public.restaurant_storefront_profiles p
        where p.slug=p_slug and p.deleted_at is null
          and p.organization_id=v_profile.organization_id and p.restaurant_id=v_profile.restaurant_id
          and p.storefront_branch_id=v_profile.storefront_branch_id and p.version::text=v_reviewed->>'profile_version'
        for share;
      if not found then return jsonb_build_object('ok',false,'error','menu_unavailable'); end if;
    end if;
    v_public_menu:=public.storefront_menu(p_slug);
    if (v_public_menu->>'ok') is distinct from 'true' then
      return jsonb_build_object('ok',false,'error','not_found');
    end if;
  end if;
  v_branch:=case when v_existing then v_request.branch_id else v_profile.storefront_branch_id end;
  select * into v_channel from public.web_order_channel_settings
    where organization_id=v_profile.organization_id and restaurant_id=v_profile.restaurant_id
      and branch_id=v_branch for update;
  if not found then
    return jsonb_build_object('ok',false,'error','ordering_unavailable');
  end if;
  -- Clock is sampled AFTER waiting for the channel lock: expiry/quotas cannot
  -- be backdated by a slow concurrent request.
  v_now:=clock_timestamp(); v_day:=(v_now at time zone 'UTC')::date;
  if v_channel.submit_window_started_at<=v_now-interval '1 minute' then
    v_channel.submit_window_started_at:=v_now;
    v_channel.submit_attempt_count:=0; v_channel.submitted_in_window:=0;
  end if;
  if v_channel.submit_day<>v_day then v_channel.submit_day:=v_day; v_channel.submitted_today:=0; end if;
  if v_channel.submit_attempt_count>=60 then
    return jsonb_build_object('ok',false,'error','rate_limited');
  end if;
  update public.web_order_channel_settings set
    submit_window_started_at=v_channel.submit_window_started_at,
    submit_attempt_count=v_channel.submit_attempt_count+1,
    submitted_in_window=v_channel.submitted_in_window,
    submit_day=v_channel.submit_day,submitted_today=v_channel.submitted_today,updated_at=v_now
    where branch_id=v_channel.branch_id;
  -- Replays use the original branch and quote, even after a channel is paused.
  -- They consume the attempt budget, but never the new-request quota/capacity.
  if v_existing then
    if v_request.status_token_hash<>p_status_token_hash or v_request.payload_hash<>v_payload_hash then
      return jsonb_build_object('ok',false,'error','idempotency_conflict');
    end if;
    if v_request.status_until<=v_now then return jsonb_build_object('ok',false,'error','not_found'); end if;
    return app.web_order_public_result(v_request,true);
  end if;
  if not v_channel.submission_enabled then
    return jsonb_build_object('ok',false,'error','ordering_unavailable');
  end if;
  if v_channel.submitted_in_window>=10 or v_channel.submitted_today>=1000 then
    return jsonb_build_object('ok',false,'error','rate_limited');
  end if;
  if (select count(*) from public.web_order_requests where branch_id=v_channel.branch_id
        and status='pending' and expires_at>v_now)>=50
     or (select count(*) from public.web_order_requests where branch_id=v_channel.branch_id
        and customer_phone=v_customer->>'phone' and status='pending' and expires_at>v_now)>=3 then
    return jsonb_build_object('ok',false,'error','capacity_reached');
  end if;
  v_quote:=app.price_web_order(p_slug,p_order->'items');
  if (v_quote->>'ok') is distinct from 'true' then return v_quote; end if;
  if v_quote->>'organization_id'<>v_channel.organization_id::text
     or v_quote->>'restaurant_id'<>v_channel.restaurant_id::text
     or v_quote->>'branch_id'<>v_channel.branch_id::text then
    return jsonb_build_object('ok',false,'error','ordering_unavailable');
  end if;
  -- Project the exact quote used below. A second price read could observe a later menu.
  if v_reviewed is not null then
    select jsonb_build_object(
      'profile_version',v_profile.version::text,
      'subtotal_minor',v_quote->'subtotal_minor','tax_total_minor',v_quote->'tax_total_minor',
      'grand_total_minor',v_quote->'grand_total_minor',
      'lines',jsonb_agg(jsonb_build_object(
        'base_minor',item->'unit_price_minor_snapshot','line_total_minor',item->'line_total_minor',
        'option_minor',coalesce((select jsonb_agg(opt->'price_minor_snapshot' order by opt_pos)
          from jsonb_array_elements(item->'modifiers') with ordinality as options(opt,opt_pos)), '[]'::jsonb)
      ) order by item_pos))
      into v_consent_quote from jsonb_array_elements(v_quote->'priced_items') with ordinality as items(item,item_pos);
    if v_consent_quote is distinct from v_reviewed then
      return jsonb_build_object('ok',false,'error','price_changed','quote',v_consent_quote);
    end if;
  end if;
  insert into public.web_order_requests (
    organization_id,restaurant_id,branch_id,client_request_id,status_token_hash,payload_hash,
    customer_name,customer_phone,notes,priced_items,currency_code,
    subtotal_minor,tax_total_minor,grand_total_minor,created_at,expires_at,status_until
  ) values (
    v_channel.organization_id,v_channel.restaurant_id,v_channel.branch_id,p_client_request_id,
    p_status_token_hash,v_payload_hash,btrim(v_customer->>'name'),v_customer->>'phone',p_order->>'notes',
    v_quote->'priced_items',v_quote->>'currency_code',(v_quote->>'subtotal_minor')::bigint,
    (v_quote->>'tax_total_minor')::bigint,(v_quote->>'grand_total_minor')::bigint,
    v_now,v_now+interval '15 minutes',v_now+interval '24 hours'
  ) returning * into v_request;
  insert into public.web_order_request_events(organization_id,restaurant_id,branch_id,request_id,event_type)
    values(v_request.organization_id,v_request.restaurant_id,v_request.branch_id,v_request.id,'received');
  update public.web_order_channel_settings set submitted_in_window=submitted_in_window+1,
    submitted_today=submitted_today+1 where branch_id=v_channel.branch_id;
  return app.web_order_public_result(v_request,false);
end;
$$;
