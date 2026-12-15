-- BIZBOT-CONTACT-SETTINGS-001. Owner-authored, branch-scoped POS draft text.
-- No customer contact details, message history or delivery credentials.
begin;

create function app.valid_pos_contact_config(p_config jsonb)
returns boolean language plpgsql immutable set search_path = '' as $$
declare
  template_key text;
  body text;
begin
  if jsonb_typeof(p_config) is distinct from 'object' then return false; end if;
  if jsonb_typeof(p_config->'enabled') is distinct from 'boolean'
     or jsonb_typeof(p_config->'language') is distinct from 'string'
     or p_config->>'language' not in ('ar','he','en')
     or p_config - array['enabled','language','contact_template','ready_template','dispatched_template'] <> '{}'::jsonb
  then return false; end if;
  foreach template_key in array array['contact_template','ready_template','dispatched_template'] loop
    if jsonb_typeof(p_config->template_key) is distinct from 'string' then return false; end if;
    body := p_config->>template_key;
    -- Count Unicode code points, preserve line feeds, forbid directional overrides
    -- and reject stray braces after removing only the three supported tokens.
    if char_length(body) > 500
       or body collate "C" ~ U&'[\0001-\0009\000B-\001F\007F\202A-\202E\2066-\2069]'
       or regexp_replace(body, '\{(customer|restaurant|order)\}', '', 'g') ~ '[{}]'
    then return false; end if;
  end loop;
  return true;
end;
$$;
revoke all on function app.valid_pos_contact_config(jsonb) from public,anon,authenticated,service_role;

create table app.pos_branch_contact_settings (
  organization_id uuid not null,
  restaurant_id uuid not null,
  branch_id uuid not null,
  revision uuid not null default gen_random_uuid(),
  config jsonb not null check (app.valid_pos_contact_config(config)),
  primary key (organization_id,restaurant_id,branch_id),
  foreign key (organization_id,restaurant_id,branch_id)
    references public.branches(organization_id,restaurant_id,id)
);
alter table app.pos_branch_contact_settings enable row level security;
alter table app.pos_branch_contact_settings force row level security;
create policy pos_branch_contact_settings_deny on app.pos_branch_contact_settings
  for all using(false) with check(false);
revoke all on app.pos_branch_contact_settings from public,anon,authenticated,service_role;

-- Same owner and branch checks as the Dashboard ring controls. The locks keep
-- the signed-in user's scope and the branch valid through the write.
create function app.pos_contact_owner(p_org uuid,p_restaurant uuid,p_branch uuid)
returns boolean language plpgsql volatile set search_path = '' as $$
begin
  if auth.uid() is null or coalesce(app.current_auth_assurance_level(),'') not in ('aal1','aal2')
     or coalesce(auth.jwt()->>'is_anonymous','false') <> 'false' then return false; end if;
  perform 1
    from public.branches b
    join public.restaurants r on (r.organization_id,r.id)=(b.organization_id,b.restaurant_id)
    join public.organizations o on o.id=b.organization_id
    join public.memberships m on m.organization_id=b.organization_id
    join public.app_users u on u.id=m.app_user_id
   where (b.organization_id,b.restaurant_id,b.id)=(p_org,p_restaurant,p_branch)
     and b.status='active' and b.deleted_at is null
     and r.status='active' and r.deleted_at is null and o.status='active' and o.deleted_at is null
     and u.id=app.current_app_user_id() and u.is_active and u.auth_user_id=auth.uid()
     and m.role in ('org_owner','restaurant_owner') and m.status='active' and m.deleted_at is null
     and (m.restaurant_id is null or m.restaurant_id=b.restaurant_id)
     and (m.branch_id is null or m.branch_id=b.id)
   for share of b,r,o,m,u;
  return found;
end;
$$;
revoke all on function app.pos_contact_owner(uuid,uuid,uuid) from public,anon,authenticated,service_role;

create function app.pos_contact_payload(p_org uuid,p_restaurant uuid,p_branch uuid)
returns jsonb language sql stable set search_path = '' as $$
  select coalesce(
    (select s.config || jsonb_build_object('branch_id',s.branch_id,'revision',s.revision)
       from app.pos_branch_contact_settings s
      where (s.organization_id,s.restaurant_id,s.branch_id)=(p_org,p_restaurant,p_branch)),
    jsonb_build_object('branch_id',p_branch,'revision',null,'enabled',true,'language','ar',
                       'contact_template','','ready_template','','dispatched_template','')
  );
$$;
revoke all on function app.pos_contact_payload(uuid,uuid,uuid) from public,anon,authenticated,service_role;

create function app.get_pos_contact_settings(p_org uuid,p_restaurant uuid,p_branch uuid)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
begin
  if not app.pos_contact_owner(p_org,p_restaurant,p_branch) then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  return app.pos_contact_payload(p_org,p_restaurant,p_branch);
end;
$$;

create function app.set_pos_contact_settings(
  p_org uuid,p_restaurant uuid,p_branch uuid,p_revision uuid,p_config jsonb
) returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  saved jsonb;
begin
  if not app.pos_contact_owner(p_org,p_restaurant,p_branch) then
    return jsonb_build_object('ok',false,'error','unauthorized');
  end if;
  if not app.valid_pos_contact_config(p_config) then
    return jsonb_build_object('ok',false,'error','invalid_request');
  end if;
  -- A null revision can only create, and an existing revision can only update.
  -- The unique constraint and the conditional UPDATE serialize competing saves.
  if p_revision is null then
    insert into app.pos_branch_contact_settings(organization_id,restaurant_id,branch_id,config)
      values(p_org,p_restaurant,p_branch,p_config)
      on conflict (organization_id,restaurant_id,branch_id) do nothing;
  else
    update app.pos_branch_contact_settings
       set config=p_config, revision=gen_random_uuid()
     where (organization_id,restaurant_id,branch_id,revision)=(p_org,p_restaurant,p_branch,p_revision);
  end if;
  if not found then return jsonb_build_object('ok',false,'error','stale'); end if;
  saved := app.pos_contact_payload(p_org,p_restaurant,p_branch);
  -- Record a successful change without copying owner-entered text to the audit log.
  perform app.management_audit(p_org,p_restaurant,p_branch,'settings.pos_contact.updated',
    jsonb_build_object('revision',p_revision),jsonb_build_object('revision',saved->'revision'));
  return saved;
end;
$$;

create function app.pos_contact_settings(
  p_pin_session_id uuid,p_device_id uuid,p_order_id uuid default null
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  actor record;
  manual_pickup boolean := false;
begin
  begin
    select * into strict actor from app.pos_customer_directory_actor(p_pin_session_id);
  exception when insufficient_privilege then
    return jsonb_build_object('ok',false,'error','invalid_session');
  end;
  if actor.device is distinct from p_device_id then
    return jsonb_build_object('ok',false,'error','invalid_session');
  end if;
  -- No customer details or order identifier in the result. A missing web feed
  -- is never evidence that a request was entered manually at the till.
  if p_order_id is not null then
    select exists(
      select 1 from public.orders o
      join public.devices d on d.id=o.device_id and d.device_type='pos'
      where o.id=p_order_id
        and (o.organization_id,o.restaurant_id,o.branch_id)=(actor.org,actor.rest,actor.station_branch)
        and o.order_type='takeaway' and o.fulfillment is null and o.delivery_fee_minor is null
        and o.pin_session_id is not null and o.opened_by_employee_profile_id is not null
        and o.resolved_membership_id is not null and o.deleted_at is null
        and o.status in ('submitted','accepted','preparing','ready','served')
        and not exists (select 1 from public.web_order_requests w where w.canonical_order_id=o.id)
    ) into manual_pickup;
  end if;
  return app.pos_contact_payload(actor.org,actor.rest,actor.station_branch)
         || jsonb_build_object('manual_pickup',manual_pickup);
end;
$$;

create function public.get_pos_contact_settings(p_org uuid,p_restaurant uuid,p_branch uuid)
returns jsonb language sql volatile security invoker set search_path = '' as $$
  select app.get_pos_contact_settings(p_org,p_restaurant,p_branch);
$$;
create function public.set_pos_contact_settings(
  p_org uuid,p_restaurant uuid,p_branch uuid,p_revision uuid,p_config jsonb
) returns jsonb language sql volatile security invoker set search_path = '' as $$
  select app.set_pos_contact_settings(p_org,p_restaurant,p_branch,p_revision,p_config);
$$;
create function public.pos_contact_settings(
  p_pin_session_id uuid,p_device_id uuid,p_order_id uuid default null
) returns jsonb language sql stable security invoker set search_path = '' as $$
  select app.pos_contact_settings(p_pin_session_id,p_device_id,p_order_id);
$$;
revoke all on function app.get_pos_contact_settings(uuid,uuid,uuid),public.get_pos_contact_settings(uuid,uuid,uuid),
  app.set_pos_contact_settings(uuid,uuid,uuid,uuid,jsonb),public.set_pos_contact_settings(uuid,uuid,uuid,uuid,jsonb),
  app.pos_contact_settings(uuid,uuid,uuid),public.pos_contact_settings(uuid,uuid,uuid)
  from public,anon,authenticated,service_role;
grant execute on function app.get_pos_contact_settings(uuid,uuid,uuid),public.get_pos_contact_settings(uuid,uuid,uuid),
  app.set_pos_contact_settings(uuid,uuid,uuid,uuid,jsonb),public.set_pos_contact_settings(uuid,uuid,uuid,uuid,jsonb),
  app.pos_contact_settings(uuid,uuid,uuid),public.pos_contact_settings(uuid,uuid,uuid)
  to authenticated;
commit;
