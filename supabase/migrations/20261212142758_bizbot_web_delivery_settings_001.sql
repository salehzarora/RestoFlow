-- BIZBOT-WEB-DELIVERY-001. Optional first-party delivery per published branch.
-- No rows are seeded. A disabled branch keeps the existing pickup menu.
begin;
create table app.web_delivery_settings (
  branch_id uuid primary key,
  organization_id uuid not null,
  restaurant_id uuid not null,
  revision uuid not null default gen_random_uuid(),
  enabled boolean not null default false,
  paused_until timestamptz,
  starts_at time,
  ends_at time,
  zones jsonb not null default '[]'::jsonb,
  changed_by uuid not null references public.app_users(id),
  changed_at timestamptz not null default clock_timestamp(),
  foreign key(organization_id,restaurant_id,branch_id) references public.branches(organization_id,restaurant_id,id),
  check ((starts_at is null and ends_at is null) or
    (starts_at is not null and ends_at is not null and starts_at<>ends_at)),
  check (jsonb_typeof(zones)='array' and jsonb_array_length(zones)<=60)
);
alter table app.web_delivery_settings enable row level security;
alter table app.web_delivery_settings force row level security;
revoke all on app.web_delivery_settings from public,anon,authenticated,service_role;
create policy web_delivery_settings_deny on app.web_delivery_settings for all using(false) with check(false);

-- Branch-local daily window. An overnight window is intersected with the
-- storefront hours, never used to extend them. Both endpoints are optional together.
create function app.web_delivery_zones(p_branch_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare
  v_now timestamptz := statement_timestamp();
  v_zones jsonb;
begin
  select (select jsonb_agg(z.v-'enabled' order by z.n)
            from jsonb_array_elements(d.zones) with ordinality z(v,n) where z.v->'enabled'='true'::jsonb)
    into v_zones
    from app.web_delivery_settings d
    join public.restaurant_storefront_profiles s on (s.organization_id,s.restaurant_id,s.storefront_branch_id)=(d.organization_id,d.restaurant_id,d.branch_id)
    join app.online_order_settings cfg on (cfg.organization_id,cfg.restaurant_id,cfg.branch_id)=(d.organization_id,d.restaurant_id,d.branch_id)
    join public.web_order_channel_settings c on (c.organization_id,c.restaurant_id,c.branch_id)=(d.organization_id,d.restaurant_id,d.branch_id)
    join public.branches b on (b.organization_id,b.restaurant_id,b.id)=(d.organization_id,d.restaurant_id,d.branch_id)
    join public.restaurants r on (r.organization_id,r.id)=(b.organization_id,b.restaurant_id)
    join public.organizations o on o.id=b.organization_id
    cross join lateral (select (v_now at time zone coalesce(b.timezone,r.timezone))::time as local_time) t
   where d.branch_id=p_branch_id and d.enabled and (d.paused_until is null or d.paused_until<=v_now)
     and s.deleted_at is null and s.is_published and (s.paused_until is null or s.paused_until<=v_now)
     and cfg.ordering_enabled and c.submission_enabled and b.status='active' and b.deleted_at is null
     and r.status='active' and r.deleted_at is null and o.status='active' and o.deleted_at is null
     and coalesce(r.currency_override,o.default_currency)='ILS'
     and (not b.tax_enabled or b.tax_mode='exclusive')
     and (select h.open_now from app.storefront_service_window(s.opening_hours,coalesce(b.timezone,r.timezone),v_now) h)
     and (d.starts_at is null or case when d.starts_at<d.ends_at
       then t.local_time>=d.starts_at and t.local_time<d.ends_at
       else t.local_time>=d.starts_at or t.local_time<d.ends_at end);
  return coalesce(v_zones,'[]'::jsonb);
exception when invalid_parameter_value or invalid_datetime_format then return '[]'::jsonb;
end $$;
revoke all on function app.web_delivery_zones(uuid) from public,anon,authenticated,service_role;

create function public.storefront_menu_v13(p_slug text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare menu jsonb:=public.storefront_menu_v12(p_slug); zones jsonb;
begin
  if menu->>'ok' is distinct from 'true' or menu#>>'{restaurant,slug}' is distinct from p_slug then return menu; end if;
  if menu#>>'{service,state}'='open' then
    select app.web_delivery_zones(s.storefront_branch_id) into zones
      from public.restaurant_storefront_profiles s where s.slug=p_slug and s.deleted_at is null and s.is_published;
  end if;
  if jsonb_array_length(zones)>0 then
    menu:=jsonb_set(jsonb_set(menu,'{service,delivery_enabled}','true'),'{service,ordering_enabled}','true');
  end if;
  return menu||jsonb_build_object('delivery_zones',coalesce(zones,'[]'::jsonb));
end $$;
revoke all on function public.storefront_menu_v13(text) from public,anon,authenticated,service_role;
grant execute on function public.storefront_menu_v13(text) to anon,authenticated;

-- Zone IDs have a stable meaning only within the selected branch. Reject extra
-- keys (including accidental customer data), duplicate names and floating point prices.
create function app.valid_web_delivery_zones(p_zones jsonb) returns boolean
language plpgsql immutable set search_path='' as $$
declare item jsonb; ids uuid[]:='{}'; labels text[]:='{}'; label text; k text;
begin
  if jsonb_typeof(p_zones) is distinct from 'array' or jsonb_array_length(p_zones)>60 then return false; end if;
  for item in select value from jsonb_array_elements(p_zones) loop
    if jsonb_typeof(item)<>'object' or not (item ?& array['id','name','enabled','fee_minor','minimum_minor','free_from_minor','transit_minutes'])
       or item-array['id','name','enabled','fee_minor','minimum_minor','free_from_minor','transit_minutes']<>'{}'
       or (item->>'id') is null or (item->>'id') !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       or (item->>'id')::uuid=any(ids) or jsonb_typeof(item->'enabled')<>'boolean'
       or jsonb_typeof(item->'name')<>'string' or char_length(item->>'name') not between 1 and 60
       or item->>'name'<>btrim(item->>'name') or item->>'name' ~ '[[:cntrl:]]'
       or item->>'name' ~ U&'[\202A-\202E\2066-\2069]' then return false; end if;
    label:=lower(regexp_replace(item->>'name','[[:space:]]+',' ','g'));
    if btrim(label)='' or label=any(labels) then return false; end if;
    ids:=array_append(ids,(item->>'id')::uuid); labels:=array_append(labels,label);
    foreach k in array array['fee_minor','minimum_minor','free_from_minor','transit_minutes'] loop
      if k='free_from_minor' and item->k='null' then continue; end if;
      if jsonb_typeof(item->k)<>'number' or item->>k !~ '^[0-9]{1,8}$'
        or (item->>k)::int>10000000 then return false; end if;
    end loop;
    if (item->>'transit_minutes')::int not between 1 and 240 or
       (item->>'free_from_minor')::int<(item->>'minimum_minor')::int then return false; end if;
  end loop;
  return true;
exception when invalid_text_representation or invalid_parameter_value then return false;
end $$;
revoke all on function app.valid_web_delivery_zones(jsonb) from public,anon,authenticated,service_role;

-- The existing Dashboard hierarchy check covers managers and owners. Only an
-- owner changes zones and prices, managers can apply a temporary pause.
create function app.web_delivery_access(p_org uuid,p_restaurant uuid,p_branch uuid,p_lock boolean)
returns text language plpgsql volatile security definer set search_path='' as $$
declare gate jsonb;
begin
  gate:=app.online_order_settings_authorize_v2(p_org,p_restaurant,p_branch,p_lock);
  if gate->>'ok' is distinct from 'true' or auth.uid() is null or
     coalesce(auth.jwt()->>'is_anonymous','false')<>'false' then return null; end if;
  perform 1 from public.app_users u where u.id=app.current_app_user_id()
    and u.auth_user_id=auth.uid() and u.is_active for share;
  if not found then return null; end if;
  if exists(select 1 from public.memberships m where m.app_user_id=app.current_app_user_id()
    and m.organization_id=p_org and m.status='active' and m.deleted_at is null
    and m.role in ('org_owner','restaurant_owner') and (m.restaurant_id is null or m.restaurant_id=p_restaurant)
    and (m.branch_id is null or m.branch_id=p_branch)) then return 'owner'; end if;
  return 'manager';
end $$;
revoke all on function app.web_delivery_access(uuid,uuid,uuid,boolean) from public,anon,authenticated,service_role;

create function app.get_web_delivery_settings(p_org uuid,p_restaurant uuid,p_branch uuid)
returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare access_level text:=app.web_delivery_access(p_org,p_restaurant,p_branch,false);
  d app.web_delivery_settings; profile public.restaurant_storefront_profiles; tz text;
  available boolean; reason text; local_now time;
begin
  if access_level is null then return jsonb_build_object('ok',false,'error','unauthorized'); end if;
  select * into d from app.web_delivery_settings where (organization_id,restaurant_id,branch_id)=(p_org,p_restaurant,p_branch);
  select * into profile from public.restaurant_storefront_profiles where (organization_id,restaurant_id,storefront_branch_id)=(p_org,p_restaurant,p_branch)
    and deleted_at is null;
  select coalesce(b.timezone,r.timezone) into tz from public.branches b join public.restaurants r on r.id=b.restaurant_id where b.id=p_branch;
  available:=jsonb_array_length(app.web_delivery_zones(p_branch))>0;
  local_now:=(statement_timestamp() at time zone tz)::time;
  if not available then
    reason:=case
      when profile.storefront_branch_id is null then 'wrong_branch'
      when not coalesce(d.enabled,false) then 'disabled'
      when d.paused_until>statement_timestamp() then 'paused'
      when not profile.is_published then 'unpublished'
      when profile.paused_until>statement_timestamp() then 'site_paused'
      when not exists(select 1 from app.online_order_settings cfg join public.web_order_channel_settings c
        using(organization_id,restaurant_id,branch_id) where (cfg.organization_id,cfg.restaurant_id,cfg.branch_id)=(p_org,p_restaurant,p_branch)
        and cfg.ordering_enabled and c.submission_enabled) then 'ordering_disabled'
      when not coalesce((select h.open_now from app.storefront_service_window(profile.opening_hours,tz,statement_timestamp()) h),false)
        then 'site_closed'
      when d.starts_at is not null and not (case when d.starts_at<d.ends_at then
        local_now>=d.starts_at and local_now<d.ends_at else local_now>=d.starts_at or local_now<d.ends_at end) then 'delivery_closed'
      else 'unavailable'
    end;
  end if;
  return jsonb_build_object('ok',true,'branch_id',p_branch,'owner',access_level='owner',
    'selected',profile.storefront_branch_id is not null,'pickup_enabled',coalesce(profile.pickup_enabled,false),
    'published',coalesce(profile.is_published,false),'enabled',coalesce(d.enabled,false),
    'open_now',available,'closed_reason',reason,
    'revision',d.revision,'paused',coalesce(d.paused_until>statement_timestamp(),false),
    'paused_until',case when d.paused_until>statement_timestamp() then to_char(d.paused_until at time zone tz,'YYYY-MM-DD HH24:MI') end,
    'starts_at',to_char(d.starts_at,'HH24:MI'),'ends_at',to_char(d.ends_at,'HH24:MI'),'zones',coalesce(d.zones,'[]'::jsonb));
end $$;
create function public.get_web_delivery_settings(p_org uuid,p_restaurant uuid,p_branch uuid)
returns jsonb language sql volatile security invoker set search_path='' as $$
  select app.get_web_delivery_settings(p_org,p_restaurant,p_branch);
$$;

create function app.set_web_delivery_settings(p_org uuid,p_restaurant uuid,p_branch uuid,
  p_revision uuid,p_config jsonb,p_pause text)
returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare access_level text; old app.web_delivery_settings; revised app.web_delivery_settings;
  start_time time; end_time time; until_time timestamptz; tz text; enabled_next boolean; zones_next jsonb;
  now_at timestamptz:=statement_timestamp(); invalid constant jsonb:='{"ok":false,"error":"invalid_request"}';
begin
  access_level:=app.web_delivery_access(p_org,p_restaurant,p_branch,true);
  if access_level is null or (access_level<>'owner' and p_config is not null) then
    return jsonb_build_object('ok',false,'error','unauthorized'); end if;
  perform 1 from public.restaurant_storefront_profiles where
    (organization_id,restaurant_id,storefront_branch_id)=(p_org,p_restaurant,p_branch) and deleted_at is null for share;
  if not found then return jsonb_build_object('ok',false,'error','wrong_branch'); end if;
  select * into old from app.web_delivery_settings where branch_id=p_branch for update;
  if old.revision is distinct from p_revision then return jsonb_build_object('ok',false,'error','stale'); end if;
  if p_config is null then
    if old.branch_id is null or not old.enabled or p_pause='keep' then return invalid; end if;
    start_time:=old.starts_at;end_time:=old.ends_at;zones_next:=old.zones;enabled_next:=old.enabled;
  else
    if jsonb_typeof(p_config)<>'object' or not (p_config ?& array['enabled','starts_at','ends_at','zones'])
       or p_config-array['enabled','starts_at','ends_at','zones','devices_confirmed']<>'{}' or jsonb_typeof(p_config->'enabled')<>'boolean'
       or not app.valid_web_delivery_zones(p_config->'zones') then return invalid; end if;
    enabled_next:=(p_config->>'enabled')::boolean; zones_next:=p_config->'zones';
    -- An old checkout names the zone by ID. Never reassign a retired ID
    -- to a different destination or travel time. Fee-only changes keep their
    -- identity and go through the existing price-change consent flow.
    select coalesce(jsonb_agg(case when prev.zone is null
        or prev.zone->>'name' is distinct from incoming.zone->>'name'
        or prev.zone->'transit_minutes' is distinct from incoming.zone->'transit_minutes'
      then jsonb_set(incoming.zone,'{id}',to_jsonb(gen_random_uuid()))
      else incoming.zone end order by incoming.position),'[]'::jsonb)
      into zones_next
      from jsonb_array_elements(zones_next) with ordinality as incoming(zone,position)
      left join jsonb_array_elements(old.zones) as prev(zone)
        on prev.zone->>'id'=incoming.zone->>'id';
    if enabled_next and not coalesce(old.enabled,false) and p_config->'devices_confirmed' is distinct from 'true'::jsonb
       then return invalid; end if;
    if enabled_next and not exists(select 1 from jsonb_array_elements(zones_next) z where z->'enabled'='true') then return invalid; end if;
    if p_config->'starts_at'<>'null' or p_config->'ends_at'<>'null' then
      if coalesce(p_config->>'starts_at','') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' or
         coalesce(p_config->>'ends_at','') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' then return invalid; end if;
      start_time:=(p_config->>'starts_at')::time; end_time:=(p_config->>'ends_at')::time;
      if start_time=end_time then return invalid; end if;
    end if;
  end if;
  select coalesce(b.timezone,r.timezone) into tz from public.branches b join public.restaurants r on r.id=b.restaurant_id where b.id=p_branch;
  case p_pause
    when 'keep' then until_time:=old.paused_until;
    when 'resume' then until_time:=null;
    when '30','60','120' then until_time:=now_at+make_interval(mins=>p_pause::int);
    when 'today' then until_time:=(((now_at at time zone tz)::date+1)::timestamp at time zone tz);
    when 'manual' then until_time:=timestamptz '2099-01-01 00:00:00+00';
    else return invalid;
  end case;
  if not enabled_next then until_time:=null; end if;
  insert into app.web_delivery_settings as d (organization_id,restaurant_id,branch_id,enabled,zones,starts_at,ends_at,paused_until,changed_by)
    values(p_org,p_restaurant,p_branch,enabled_next,zones_next,start_time,end_time,until_time,app.current_app_user_id())
    on conflict(branch_id) do update set revision=gen_random_uuid(),enabled=excluded.enabled,zones=excluded.zones,
      starts_at=excluded.starts_at,ends_at=excluded.ends_at,paused_until=excluded.paused_until,
      changed_by=excluded.changed_by,changed_at=clock_timestamp() where d.revision=p_revision returning * into revised;
  if not found then return jsonb_build_object('ok',false,'error','stale'); end if;
  perform app.management_audit(p_org,p_restaurant,p_branch,'settings.web_delivery.updated',to_jsonb(old),to_jsonb(revised));
  return app.get_web_delivery_settings(p_org,p_restaurant,p_branch);
end $$;
create function public.set_web_delivery_settings(p_org uuid,p_restaurant uuid,p_branch uuid,
  p_revision uuid,p_config jsonb,p_pause text) returns jsonb language sql volatile security invoker set search_path='' as $$
  select app.set_web_delivery_settings(p_org,p_restaurant,p_branch,p_revision,p_config,p_pause);
$$;
revoke all on function app.get_web_delivery_settings(uuid,uuid,uuid),public.get_web_delivery_settings(uuid,uuid,uuid),
 app.set_web_delivery_settings(uuid,uuid,uuid,uuid,jsonb,text),public.set_web_delivery_settings(uuid,uuid,uuid,uuid,jsonb,text)
 from public,anon,authenticated,service_role;
grant execute on function app.get_web_delivery_settings(uuid,uuid,uuid),public.get_web_delivery_settings(uuid,uuid,uuid),
 app.set_web_delivery_settings(uuid,uuid,uuid,uuid,jsonb,text),public.set_web_delivery_settings(uuid,uuid,uuid,uuid,jsonb,text) to authenticated;
commit;
