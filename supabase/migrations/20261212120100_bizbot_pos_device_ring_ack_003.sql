-- BIZBOT-POS-DEVICE-RING-003. A device receipt indicates that Android has
-- reconciled a pending ID. It neither proves audibility nor decides the order.
begin;

alter table app.pos_order_alert_deliveries add column received_at timestamptz;
create index pos_alert_unconfirmed_wakes on app.pos_order_alert_deliveries(sent_at,id)
 where kind='pending' and state='sent' and received_at is null and attempt_count<3;

create function app.pos_ack_device_order_alert(
  p_installation_id uuid, p_consent_id uuid, p_status_secret_hash text,
  p_generation uuid, p_request_ids uuid[]
) returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare
  reg app.pos_order_alert_registrations;
  seen_at timestamptz;
begin
  if p_request_ids is null or cardinality(p_request_ids) not between 1 and 50
     or array_ndims(p_request_ids)<>1
     or (select count(distinct value) from unnest(p_request_ids) value)<>cardinality(p_request_ids)
  then return jsonb_build_object('ok',false,'error','invalid_request'); end if;
  if not app.lock_pos_order_alert_writes() then
    return jsonb_build_object('ok',false,'error','unavailable');
  end if;
  seen_at:=clock_timestamp();
  select r.* into reg from app.pos_order_alert_registrations r
  join app.pos_shift_alert_consents c on c.id=r.duty_consent_id and c.device_mode
  where r.installation_id=p_installation_id and r.generation=p_generation
    and r.duty_consent_id=p_consent_id and r.status_secret_hash=p_status_secret_hash
    and r.retired_at is null and app.pos_order_alert_authority(r)>seen_at
  for update of r;
  if not found then return jsonb_build_object('ok',false,'error','unauthorized'); end if;

  -- Foreground polling or a reconnect check may see a new request before
  -- the first dispatcher claim. Keep coverage for its terminal wake while
  -- suppressing the redundant initial send. Only real eligible rows qualify.
  insert into app.pos_order_alert_deliveries
    (registration_id,generation,request_id,kind,state,received_at)
  select reg.id,reg.generation,w.id,'pending','abandoned',seen_at
    from public.web_order_requests w
    join app.online_order_notification_requests live on live.request_id=w.id
    join app.pos_order_alert_settings g on g.revision=reg.setting_revision
   where w.id=any(p_request_ids) and w.organization_id=reg.organization_id
     and w.restaurant_id=reg.restaurant_id and w.branch_id=reg.branch_id
     and w.created_at>=reg.registered_at and w.created_at>=g.created_at
     and w.status='pending' and w.expires_at>seen_at
     and exists(select 1 from public.web_order_request_events e where e.request_id=w.id and e.event_type='received')
  on conflict (registration_id,generation,request_id,kind) do nothing;

  -- A wake can beat the sender's finish call. Preserve its lease, and never
  -- report matching counts (including for unrelated or already handled IDs).
  update app.pos_order_alert_deliveries d set received_at=seen_at,
     state=case when d.state='queued' then 'abandoned' else d.state end
    from public.web_order_requests w
   where d.registration_id=reg.id and d.generation=reg.generation
     and d.request_id=any(p_request_ids) and d.kind='pending' and d.received_at is null
     and w.id=d.request_id and w.organization_id=reg.organization_id
     and w.restaurant_id=reg.restaurant_id and w.branch_id=reg.branch_id
     and w.status='pending' and w.expires_at>seen_at;
  return jsonb_build_object('ok',true,'consent_id',p_consent_id,'generation',p_generation);
end $$;
create function public.pos_ack_device_order_alert(
  p_installation_id uuid,p_consent_id uuid,p_status_secret_hash text,p_generation uuid,p_request_ids uuid[]
) returns jsonb language sql volatile security invoker set search_path='' as $$
  select app.pos_ack_device_order_alert(p_installation_id,p_consent_id,p_status_secret_hash,p_generation,p_request_ids);
$$;
revoke all on function app.pos_ack_device_order_alert(uuid,uuid,text,uuid,uuid[]),
  public.pos_ack_device_order_alert(uuid,uuid,text,uuid,uuid[]) from public,anon,authenticated,service_role;
grant execute on function app.pos_ack_device_order_alert(uuid,uuid,text,uuid,uuid[]),
  public.pos_ack_device_order_alert(uuid,uuid,text,uuid,uuid[]) to service_role;

-- Keep the existing scheduler, fanout, lease validation, transport generation,
-- branch fairness and total attempt cap. Only a continuous device opts into
-- receipt-based re-delivery. Do not claim a second lease after an early receipt.
create or replace function app.pos_claim_order_alert_deliveries(p_limit integer default 10)
returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare
  result jsonb; payload jsonb; v_now timestamptz;
begin
  if p_limit is null or p_limit not between 1 and 10 then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  if not app.lock_pos_order_alert_writes() then
    return jsonb_build_object('ok',false,'error','unavailable');
  end if;
  v_now:=clock_timestamp();
  if coalesce((select enabled from app.pos_order_alert_settings order by revision desc limit 1),false) then
    -- If a sender lost its response after Android had already received the ID,
    -- retire only the due, unowned attempt before the normal leasing pass.
    with completed as (
      select d.id from app.pos_order_alert_deliveries d
      where d.kind='pending' and d.received_at is not null and d.state in ('queued','leased')
        and (d.lease_until is null or d.lease_until<=v_now)
      order by d.next_attempt_at,d.id for update of d skip locked limit 100
    )
    update app.pos_order_alert_deliveries d set state='abandoned',lease_id=null,lease_until=null
      from completed a where d.id=a.id;

    with due as (
      select d.id from app.pos_order_alert_deliveries d
      join app.pos_order_alert_registrations r on r.id=d.registration_id and r.generation=d.generation
      join app.pos_shift_alert_consents c on c.id=r.duty_consent_id and c.device_mode
      join public.web_order_requests w on w.id=d.request_id and w.organization_id=r.organization_id
        and w.restaurant_id=r.restaurant_id and w.branch_id=r.branch_id
      join app.online_order_notification_requests n on n.request_id=w.id
      where d.kind='pending' and d.state='sent' and d.received_at is null and d.attempt_count<3
        and d.sent_at between v_now-interval '15 minutes' and v_now-interval '1 minute'
        and d.next_attempt_at<=v_now and app.pos_order_alert_authority(r)>v_now
        and w.status='pending' and w.expires_at>v_now
        and not exists(select 1 from public.web_order_decisions x where x.request_id=d.request_id)
      order by d.sent_at,d.id for update of d skip locked limit 50
    )
    update app.pos_order_alert_deliveries d set state='queued' from due where d.id=due.id;
  end if;

  result:=app.pos_claim_order_alert_deliveries_core(p_limit);
  if result->'ok' is distinct from 'true'::jsonb then return result;end if;
  select coalesce(jsonb_agg(case when r.duty_consent_id is null then item
    else item||jsonb_build_object('consent_id',r.duty_consent_id) end order by ord),'[]'::jsonb) into payload
  from jsonb_array_elements(result->'deliveries') with ordinality x(item,ord)
  join app.pos_order_alert_registrations r on r.id=(item->>'registration_id')::uuid
    and r.generation=(item->>'generation')::uuid and app.pos_order_alert_authority(r)>clock_timestamp();
  return jsonb_set(result,'{deliveries}',payload);
end $$;

commit;
