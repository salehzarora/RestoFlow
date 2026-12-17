-- BIZBOT-PLATFORM-OWNER-001. A single independently provisioned principal.
-- No automatic "first admin", email heuristic, role claim or owner membership.
-- This migration grants no person access until the binding is provisioned.
begin;

create schema owner_console;
revoke all on schema owner_console from public, anon, authenticated, service_role;

create table owner_console.binding (
  singleton boolean primary key default true check (singleton),
  grant_id uuid unique not null references public.platform_admin_grants(id),
  app_user_id uuid unique not null references public.app_users(id),
  auth_user_id uuid unique not null,
  bound_at timestamptz not null default now()
);
create table owner_console.visits (
  visit_id uuid primary key references public.platform_support_sessions(id) on delete cascade,
  grant_id uuid not null,
  auth_session_id uuid not null,
  editing boolean not null default false,
  opened_at timestamptz not null default clock_timestamp()
);
alter table owner_console.binding enable row level security;
alter table owner_console.visits enable row level security;
revoke all on all tables in schema owner_console from public, anon, authenticated, service_role;

-- A verified JWT, the same live Auth session, the original grant and the two
-- immutable identities must all agree. A changed/recreated account fails closed.
create function owner_console.owner_grant()
returns uuid language sql stable security definer set search_path = '' as $$
  select g.id from owner_console.binding k
  join public.platform_admin_grants g on g.id=k.grant_id and g.app_user_id=k.app_user_id
  join public.app_users u on u.id=k.app_user_id and u.auth_user_id=k.auth_user_id
  join auth.users principal on principal.id=u.auth_user_id
  join auth.sessions a on a.user_id=u.auth_user_id and a.id=(auth.jwt()->>'session_id')::uuid
  where u.is_active and u.auth_user_id=auth.uid() and u.id=app.current_app_user_id()
    and g.status='active' and g.revoked_at is null
    and principal.deleted_at is null and not principal.is_anonymous
    and (principal.banned_until is null or principal.banned_until<=statement_timestamp())
    and app.current_auth_assurance_level()='aal2' and a.aal='aal2'
    and exists(select 1 from auth.mfa_factors f where f.user_id=u.auth_user_id and f.status='verified')
    and coalesce(auth.jwt()->>'is_anonymous','false')='false'
    and (a.not_after is null or a.not_after>statement_timestamp())
$$;

create function owner_console.current_visit(p_edit boolean)
returns public.platform_support_sessions
language sql stable security definer set search_path = '' as $$
  select s from public.platform_support_sessions s
  join owner_console.visits v on v.visit_id=s.id
  join owner_console.binding k on k.grant_id=v.grant_id and k.bound_at<=v.opened_at
  join public.organizations o on o.id=s.target_organization_id
  join public.restaurants r on r.id=s.target_restaurant_id and r.organization_id=o.id
  where v.grant_id=owner_console.owner_grant()
    and v.auth_session_id::text=auth.jwt()->>'session_id'
    and s.platform_admin_app_user_id=app.current_app_user_id()
    and s.status='active' and s.ended_at is null and s.token_consumed_at is not null
    and s.expires_at>statement_timestamp() and (v.editing or p_edit is false)
    and o.deleted_at is null and o.status='active'
    and r.deleted_at is null and r.status='active'
  order by v.opened_at desc limit 1
$$;

-- Keep the existing read contract. Owner visits additionally require the
-- original login. A different login must not inherit even the read session.
create or replace function app.current_support_session()
returns uuid language sql stable security definer set search_path = '' as $$
  select s.id from public.platform_support_sessions s
   where s.platform_admin_app_user_id=app.current_app_user_id()
     and s.status='active' and s.token_consumed_at is not null
     and s.expires_at>now()
     and (not exists(select 1 from owner_console.visits v where v.visit_id=s.id)
          or s.id=(owner_console.current_visit(false)).id)
   order by s.expires_at desc limit 1
$$;

create function owner_console.audit(s public.platform_support_sessions, event_name text, extra jsonb)
returns void language sql volatile set search_path = '' as $$
  insert into public.platform_admin_audit_events
    (actor_app_user_id,target_organization_id,action,reason,details)
  values (s.platform_admin_app_user_id,s.target_organization_id,'platform.owner.'||event_name,s.reason,
          jsonb_build_object('support_session_id',s.id,'target_restaurant_id',s.target_restaurant_id)||extra)
$$;

create function public.platform_owner_capability()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('ok',true,'platform_owner',owner_console.owner_grant() is not null)
$$;

-- Keep settings edits serialized with end, revoke and automatic expiry.
create function owner_console.lock_visit(p_id uuid, p_edit boolean)
returns public.platform_support_sessions language plpgsql volatile security definer set search_path = '' as $$
declare s public.platform_support_sessions;
begin
  perform 1 from owner_console.binding k
    join public.platform_admin_grants g on g.id=k.grant_id
    join public.app_users u on u.id=k.app_user_id
   where g.id=owner_console.owner_grant() for share of k,g,u;
  if not found then raise insufficient_privilege; end if;
  perform 1 from public.platform_support_sessions t join owner_console.visits v on v.visit_id=t.id
   where t.id=p_id and t.platform_admin_app_user_id=app.current_app_user_id()
   for update of t,v;
  if not found then raise insufficient_privilege; end if;
  s:=owner_console.current_visit(p_edit);
  if s.id is null or s.id is distinct from p_id or s.expires_at<=clock_timestamp()
     or s.id is distinct from app.current_support_session() then raise insufficient_privilege; end if;
  return s;
end;
$$;

create function public.platform_owner_open(p_organization_id uuid,p_restaurant_id uuid)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  g uuid;
  handoff jsonb;
  exchanged jsonb;
  sid uuid;
begin
  select grant_id into g from owner_console.binding
   where grant_id=owner_console.owner_grant() for update;
  if g is null or not exists(
    select 1 from public.organizations o join public.restaurants r on r.organization_id=o.id
    join public.branches b on b.restaurant_id=r.id and b.organization_id=o.id
    where o.id=p_organization_id and r.id=p_restaurant_id and o.status='active' and r.status='active'
      and b.status='active' and o.deleted_at is null and r.deleted_at is null and b.deleted_at is null
  ) then raise insufficient_privilege; end if;
  -- The one-use support handoff never leaves this transaction.
  handoff:=app.platform_admin_start_support_session(
    p_organization_id,p_restaurant_id,'مراجعة إعدادات المطعم من إدارة المنصة');
  exchanged:=app.platform_support_exchange(handoff->>'handoff_token');
  sid:=(exchanged->>'support_session_id')::uuid;
  if sid is null or sid is distinct from (handoff->>'support_session_id')::uuid
     or exchanged->'read_only' is distinct from 'true'::jsonb then raise insufficient_privilege; end if;
  insert into owner_console.visits(visit_id,grant_id,auth_session_id)
  values(sid,g,(auth.jwt()->>'session_id')::uuid);
  if sid is distinct from (owner_console.current_visit(false)).id then raise insufficient_privilege; end if;
  return exchanged||jsonb_build_object('platform_owner',true,'active',true,'editing',false);
end;
$$;

create function public.platform_owner_check(p_support_session_id uuid,p_renew boolean)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare s public.platform_support_sessions; response jsonb;
begin
  s:=owner_console.lock_visit(p_support_session_id,false);
  if p_renew then
    update public.platform_support_sessions
       set expires_at=greatest(expires_at,clock_timestamp()+make_interval(mins=>app.platform_support_ttl_minutes()))
     where id=s.id and status='active' and expires_at>clock_timestamp()
     returning * into s;
    if not found then raise insufficient_privilege; end if;
    perform owner_console.audit(s,'renew',jsonb_build_object('expires_at',s.expires_at));
  end if;
  response:=app.platform_support_current();
  if response->>'support_session_id' is distinct from s.id::text then raise insufficient_privilege; end if;
  return response||jsonb_build_object('platform_owner',true,'editing',
    (select editing from owner_console.visits where visit_id=s.id));
end;
$$;

create function public.platform_owner_set_edit(p_support_session_id uuid,p_enabled boolean)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare s public.platform_support_sessions;
begin
  if p_enabled is null then raise insufficient_privilege; end if;
  s:=owner_console.lock_visit(p_support_session_id,false);
  update owner_console.visits set editing=p_enabled where visit_id=s.id;
  perform owner_console.audit(s,'settings.mode',jsonb_build_object('editing',p_enabled));
  return jsonb_build_object('ok',true,'support_session_id',s.id,'editing',p_enabled);
end;
$$;


-- BIZBOT-PLATFORM-OWNER-001. Owner settings use logos, web editorial images
-- and the publish-existing-item-images section. No private menu mutations
-- or product cutouts. Item publication always requires a live linked source.
-- The original stage/finalize validation, content-addressed paths and CAS stay
-- in the publisher routines. The gateway checks this narrower subset first.
create function owner_console.check_media(
  p_organization_id uuid, p_restaurant_id uuid, p_operation text, p_arguments jsonb
) returns boolean language sql stable set search_path = '' as $$
  select coalesce(case
    when p_operation = 'stage_storefront_media' then
      case p_arguments->>'p_source_bucket'
        when 'restaurant-logos' then
          not (p_arguments ? 'p_source_snapshot') and (p_arguments->>'p_variant') in ('w480','w960')
          and exists (select 1 from app.restaurant_logo_scope(p_arguments->>'p_source_key') l
                      where (l.organization_id,l.restaurant_id) = (p_organization_id,p_restaurant_id))
        when 'menu-images' then
          ( ((p_arguments->>'p_variant') = 'w960' and not (p_arguments ? 'p_source_snapshot'))
            or ((p_arguments->>'p_variant') = 'w480' and jsonb_typeof(p_arguments->'p_source_snapshot')='object') )
          and app.storefront_item_source_snapshot(p_organization_id,p_restaurant_id,
                                                  p_arguments->>'p_source_key') is not null
        else false end
    when p_operation in ('finalize_storefront_media','cancel_storefront_media','retract_storefront_media') then
      exists (select 1 from public.storefront_media m
               where m.id = (p_arguments->>'p_media_id')::uuid
                 and (m.organization_id,m.restaurant_id) = (p_organization_id,p_restaurant_id)
                 and m.product_derivative_id is null
                 and (m.source_bucket = 'restaurant-logos' or m.variant = 'w960'
                      or (p_operation='finalize_storefront_media' and m.source_bucket='menu-images'
                          and m.variant='w480' and m.item_source_snapshot is not null
                          and m.item_source_snapshot=app.storefront_item_source_snapshot(
                            p_organization_id,p_restaurant_id,m.source_key))))
    else false end, false)
$$;
revoke all on function owner_console.check_media(uuid,uuid,text,jsonb) from public,anon,authenticated,service_role;

-- No change to tenant roles or to the write gates used by UPDATE and DELETE.
-- Storage authenticates the caller's own JWT. Resolve its *current* live visit
-- on every operation. A stale browser can't reuse an upload path across tenants.
create function app.platform_owner_media_access(p_bucket text, p_name text, p_insert boolean)
returns boolean language plpgsql stable security definer set search_path = '' as $$
declare
  v_visit public.platform_support_sessions;
  v_org uuid;
  v_restaurant uuid;
begin
  if p_bucket is null or p_name is null or p_insert is null
    or p_bucket not in ('restaurant-logos','menu-images','storefront-media',
                        'storefront-welcome-video-originals','storefront-welcome-videos')
    or (p_insert and p_bucket='menu-images') then return false; end if;
  -- Reading existing receipt branding is part of viewing settings. Every
  -- upload, and all other private publication inputs, require explicit edit.
  v_visit := owner_console.current_visit(p_insert or p_bucket <> 'restaurant-logos');
  if v_visit.id is null or v_visit.target_restaurant_id is null then return false; end if;
  v_org := v_visit.target_organization_id;
  v_restaurant := v_visit.target_restaurant_id;
  case p_bucket
    when 'restaurant-logos' then
      return exists (select 1 from app.restaurant_logo_scope(p_name) l
                      where (l.organization_id,l.restaurant_id)=(v_org,v_restaurant));
    when 'menu-images' then
      -- Existing live originals can supply a hero or item image. No product
      -- candidates or stand-alone, unassigned originals.
      return not p_insert and app.storefront_item_source_snapshot(v_org,v_restaurant,p_name) is not null;
    when 'storefront-welcome-video-originals' then
      return char_length(p_name)=114
         and split_part(p_name,'/',1)=v_org::text
         and split_part(p_name,'/',2)=v_restaurant::text
         and split_part(p_name,'/',3) ~ '^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}\.mp4$';
    when 'storefront-welcome-videos' then
      return exists (
        select 1 from app.storefront_welcome_video_media m
         where (m.organization_id,m.restaurant_id)=(v_org,v_restaurant) and m.object_key=p_name
           and m.created_by=v_visit.platform_admin_app_user_id
           and (not p_insert or m.published_at is null));
    when 'storefront-media' then
      return exists (
        select 1 from public.storefront_media m
         where (m.organization_id,m.restaurant_id)=(v_org,v_restaurant) and m.object_key=p_name
           and m.product_derivative_id is null
           and (m.source_bucket='restaurant-logos' or m.variant='w960'
                or (m.source_bucket='menu-images' and m.variant='w480' and m.item_source_snapshot is not null
                    and m.item_source_snapshot=app.storefront_item_source_snapshot(v_org,v_restaurant,m.source_key)))
           and (not p_insert or m.published_at is null))
        or exists (
          select 1 from app.storefront_background_variants v
          cross join lateral app.storefront_background_context_v1(
            v.organization_id,v.restaurant_id,v.branch_id,v.base_media_id) c
           where (v.organization_id,v.restaurant_id)=(v_org,v_restaurant) and v.object_key=p_name
             and (not p_insert or v.published_at is null)
             and c.source_snapshot=v.source_snapshot and c.base_hash=v.base_hash);
    else return false;
  end case;
end;
$$;
revoke all on function app.platform_owner_media_access(text,text,boolean) from public,anon,authenticated,service_role;
grant execute on function app.platform_owner_media_access(text,text,boolean) to authenticated;

create policy platform_owner_settings_media_select on storage.objects for select to authenticated
  using (app.platform_owner_media_access(bucket_id,name,false));
create policy platform_owner_settings_media_insert on storage.objects for insert to authenticated
  with check (app.platform_owner_media_access(bucket_id,name,true));


-- The only execution route is the typed dispatcher compiled below. No schema
-- usage, table grants, role changes or temporary memberships for API users.
-- Reuse the reviewed validation, optimistic locks, retries and tenant audit.
-- Check every dependency before copying. Future changes to those definitions
-- require a reviewed refresh of the private routines, never implicit authority.
create table owner_console.contract (
  routine text primary key,
  body_hash text not null,
  access_kind text not null check(access_kind in ('read','edit','helper'))
);
alter table owner_console.contract enable row level security;
revoke all on owner_console.contract from public,anon,authenticated,service_role;
insert into owner_console.contract(routine,body_hash,access_kind) values
    ('get_storefront_item_source', '977fb64c281c63bee518fe2845f594c7', 'edit'),
    ('list_timezones', 'a050f9ed19726be2cd329c1d25e2cc05', 'read'),
    ('update_branch_settings', 'b841510fabbba3bcf92cf4d0fe6972de', 'edit'),
    ('update_restaurant_settings', '9a5e9f3b2ecc8cfb8090fdc06e993b69', 'edit'),
    ('get_restaurant_receipt_logo', '408d8b2160030951da6990537e66a6b3', 'read'),
    ('set_restaurant_receipt_logo', '1213fc87e9dcfb8db7c4a9f352500da7', 'edit'),
    ('get_branch_kitchen_workflow_mode', '8b44668939bc02749c3d452cb7da1afc', 'read'),
    ('set_kitchen_workflow_mode', '8735cee5b490a7cc0872053df1a8a0b7', 'edit'),
    ('get_branch_order_edit_settings', '3aa987f5e58f6a1a50ed99715e78d125', 'read'),
    ('set_branch_order_edit_settings', '30f768862566fb4ee8a22cc45a7a203a', 'edit'),
    ('get_branch_pos_shift_close_enabled', 'ee9af975b22690a39a122c161749d02a', 'read'),
    ('set_branch_pos_shift_close_enabled', 'b180e3ae7f43adc73f53087962ed067f', 'edit'),
    ('list_quick_note_presets', 'a8eb88791871950ee589220a2723a988', 'read'),
    ('upsert_quick_note_preset', 'fb7bad2c5e2c1adb0520bac069239476', 'edit'),
    ('soft_delete_quick_note_preset', '9fc051673461d6d0c6e741361b263f64', 'edit'),
    ('reorder_quick_note_presets', 'fe1976668ddba3ac2b0dc3a72a1670f7', 'edit'),
    ('get_pos_branch_ring', 'c78d2f2d42c2580fa30ad7af8c812f38', 'read'),
    ('set_pos_branch_ring', 'd3637e9bcb6b4cc98b60ae4e49bd6ccb', 'edit'),
    ('get_pos_contact_settings', '0ac549360a1203d94eece6626eb3e4ae', 'read'),
    ('set_pos_contact_settings', '63fcae3c798a537d1fa74e25c6c3050e', 'edit'),
    ('get_web_delivery_settings', '3cedb704049332262e0822e672cb5b67', 'read'),
    ('set_web_delivery_settings', '3191d52a9e8c9cd7a18090b4678a2f9e', 'edit'),
    ('get_online_order_settings_v2', 'dcfb173a91b108223cc20c5a2bc865ae', 'read'),
    ('set_online_order_settings_v2', '5a6c039893c58c2c936964898792b5da', 'edit'),
    ('reconcile_online_order_settings_v2', '12a48e01d035cfa03b4d34c7dd2eeabe', 'read'),
    ('get_storefront_seo_consent_v1', '37141a7b2bd42179928b7a6b56fccc4b', 'read'),
    ('set_storefront_seo_consent_v1', '8dfbb9d04471a4ddb04812ce9617da8f', 'edit'),
    ('reconcile_storefront_seo_consent_v1', '16445f39b132f0d8c615312d7466e2c0', 'read'),
    ('get_restaurant_storefront_profile', 'cadfe7f669ee0e7d9b67da1748497063', 'read'),
    ('set_restaurant_storefront_profile', 'fb8d3a137765e0e381979ad0a4434868', 'edit'),
    ('set_restaurant_storefront_home_content', '507054b5d3bdce3fbc2d1f2be6fa108e', 'edit'),
    ('set_restaurant_storefront_featured_items', 'e1f9a035180da30818d4c64436000b0c', 'edit'),
    ('get_restaurant_storefront_content_v7', 'a5829f3d0af789d825a0830071552380', 'read'),
    ('set_restaurant_storefront_content_v1', '5ec4b6a8160440ae77c9269eab72ffb8', 'edit'),
    ('list_storefront_content_media_v2', 'bee4431137c3146d78878ef5b1a4e066', 'read'),
    ('list_storefront_welcome_videos_v1', 'ec0e83e254501f935d373e38157e0dba', 'read'),
    ('list_storefront_media', '1bcec53596b16994f9042af75977b08b', 'read'),
    ('retract_storefront_media', '09451303de01f774ed1268691b02840e', 'edit'),
    ('cancel_storefront_media', 'b26c665890d23512d505379c7b95027e', 'edit'),
    ('stage_storefront_media', '1f057b2e0cfad2d1e8c1788b7302cb2e', 'edit'),
    ('finalize_storefront_media', '0349fe8572a815021510e25dbdd2cf1c', 'edit'),
    ('get_storefront_background_source_v1', '90e692d1f8bcbe9152a69ac4f6e5e233', 'edit'),
    ('stage_storefront_background_variant_v1', '1429b8164a2f73a9181f800a099409de', 'edit'),
    ('finalize_storefront_background_variant_v1', 'f0456254e7659ae48514377fd6ba0a8c', 'edit'),
    ('preflight_storefront_welcome_video_v1', 'e1745a77fca40eb26793d84fac04a871', 'edit'),
    ('register_storefront_welcome_video_v1', 'd57f9ccdb2e766ec2c5bda13bcd33918', 'edit'),
    ('publish_storefront_welcome_video_v1', '8e14a6cd1b99fd1219ebe077b24235a5', 'edit'),
    ('online_order_settings_authorize_v2', '2cf2ea24ae2b0f2aee8b84eb10cc434f', 'helper'),
    ('storefront_seo_consent_authorize_v1', 'cbc7667cf64a0e21592c1fb2bf2ee26c', 'helper'),
    ('web_delivery_access', 'b0cde4b5a66d7bdd04775448132f2495', 'helper'),
    ('pos_contact_owner', 'a098f9103840ea59ae9c72db7c6a81ad', 'helper'),
    ('storefront_seo_consent_state_v1', '7e7c634c19b1fb42ac2410f9afde890c', 'helper'),
    ('storefront_content_lock_v1', '7eb409160525679ad84b7eea18b85402', 'helper'),
    ('storefront_welcome_video_can_manage_v1', '824f187b2dacebaee2c2ccd960c2d821', 'helper'),
    ('get_restaurant_storefront_content_v6', '69730fa85f720fb25bda1017be4e2741', 'helper'),
    ('get_restaurant_storefront_content_v5', '89140a8f85444c91f7cc336ade00607a', 'helper'),
    ('storefront_background_authorize_v1', '57542b2e18991ef407470262ea82802c', 'helper'),
    ('storefront_welcome_video_source_allowed_v1', '2154f972cc7ae4d93baaf948a57c9225', 'helper'),
    ('can_write_storefront_media', 'f91e3fee26170f1e0c00a850ee946247', 'helper');

create function owner_console.scope_rank(p_org uuid,p_restaurant uuid,p_branch uuid)
returns integer language sql stable set search_path = '' as $$
  select case when exists(
    select 1 from owner_console.current_visit(false) s
     where s.target_organization_id=p_org and s.target_restaurant_id=p_restaurant
       and (p_branch is null or exists (
         select 1 from public.branches b
         where (b.organization_id,b.restaurant_id,b.id)=(p_org,p_restaurant,p_branch)
           and b.status='active' and b.deleted_at is null))
  ) then app.role_rank('restaurant_owner') else 0 end
$$;

-- Freeze named SQL implementations inside the private schema. The only
-- modified checks are local to these copies. Do not change app.actor_rank,
-- public tenant RPCs, device pairing, member policies or payment contracts.
-- The generated call sites are fixed at migration time. Request data is never
-- executable SQL. jsonb_to_record uses each routine's actual named SQL types.
do $compile$
declare
  spec record;
  src record;
  dependency text;
  ddl text;
  arg_list text;
  columns_list text;
  arms text:='';
  key_list text;
  required_keys text;
begin
  for spec in select * from owner_console.contract order by routine loop
    select p.*,pg_get_functiondef(p.oid) as definition into strict src
      from pg_catalog.pg_proc p
     where p.pronamespace='app'::regnamespace and p.proname=spec.routine;
    if md5(replace(src.prosrc,chr(13),''))<>spec.body_hash or
       src.prokind<>'f' or src.proowner<>'postgres'::regrole or
       src.proconfig is distinct from array['search_path=""'] then
      raise exception 'Unreviewed dependency %',spec.routine;
    end if;
    ddl:=replace(src.definition,chr(13),'');
    ddl:=replace(ddl,'app.actor_rank_in_scope(', 'owner_console.scope_rank(');
    ddl:=replace(ddl,'app.actor_read_rank_in_scope(', 'owner_console.scope_rank(');
    for dependency in select routine from owner_console.contract loop
      ddl:=replace(ddl,'app.'||dependency||'(', 'owner_console.'||dependency||'(');
    end loop;
    if not starts_with(ddl,'CREATE OR REPLACE FUNCTION owner_console.'||spec.routine||'(') then
      raise exception 'Cannot isolate %',spec.routine;
    end if;

    -- Three routines use explicit member joins instead of the common rank.
    -- Only replace those joins, leaving the normal RPC bodies untouched.
    if spec.routine='get_pos_branch_ring' then
      ddl:=overlay(ddl placing
        'perform 1 from public.branches b where b.id=p_branch_id
           and owner_console.scope_rank(b.organization_id,b.restaurant_id,b.id)>=3;
          ' from strpos(ddl,'perform 1') for strpos(ddl,'if not found then')-strpos(ddl,'perform 1'));
    elsif spec.routine='pos_contact_owner' then
      ddl:=replace(ddl,replace(replace(src.prosrc,chr(13),''),'app.online_order_settings_authorize_v2(', 'owner_console.online_order_settings_authorize_v2('),'begin return owner_console.scope_rank(p_org,p_restaurant,p_branch)>=3; end');
    elsif spec.routine='web_delivery_access' then
      ddl:=replace(ddl,replace(replace(src.prosrc,chr(13),''),'app.online_order_settings_authorize_v2(', 'owner_console.online_order_settings_authorize_v2('),'begin
        if owner_console.scope_rank(p_org,p_restaurant,p_branch)>=3 and
           owner_console.online_order_settings_authorize_v2(p_org,p_restaurant,p_branch,p_lock)->>''ok''=''true''
          then return ''owner''; end if;
        return null;
      end');
    end if;
    if spec.routine in ('get_pos_branch_ring','web_delivery_access','pos_contact_owner')
       and (position('public.memberships' in ddl)>0 or position('owner_console.scope_rank(' in ddl)=0)
      then raise exception 'Unexpected settings scope check %',spec.routine; end if;
    execute ddl;

    if spec.access_kind='helper' then continue; end if;
    if src.prorettype<>'jsonb'::regtype or src.proretset then raise exception 'Unexpected return type'; end if;
    if src.pronargs=0 then
      arms:=arms||format('when %L then if args<>''{}''::jsonb then raise insufficient_privilege; end if;
                          return owner_console.%I(); ',spec.routine,spec.routine);
      continue;
    end if;
    if exists(select 1 from unnest(src.proargtypes) t
              where t not in ('uuid'::regtype,'text'::regtype,'boolean'::regtype,'jsonb'::regtype,
                'integer'::regtype,'bigint'::regtype,'uuid[]'::regtype)) then
      raise exception 'Unexpected argument type %',spec.routine;
    end if;
    select string_agg(format('%I %s',a.name,format_type(a.typ,null)),', ' order by a.pos),
           string_agg(format('x.%I',a.name),', ' order by a.pos),
           string_agg(quote_literal(a.name),',' order by a.pos),
           string_agg(quote_literal(a.name),',' order by a.pos) filter(where a.pos<=src.pronargs-src.pronargdefaults)
      into columns_list,arg_list,key_list,required_keys
      from unnest(src.proargnames,src.proargtypes::oid[]) with ordinality as a(name,typ,pos);
    arms:=arms||format('when %L then
      if (args - array[%s]::text[])<>''{}''::jsonb or not (args ?& array[%s]::text[]) then
        raise insufficient_privilege; end if;
      return (select owner_console.%I(%s) from jsonb_to_record(args) x(%s)); ',
      spec.routine,key_list,required_keys,spec.routine,arg_list,columns_list);
  end loop;
  execute 'create function owner_console.dispatch(op text,args jsonb) returns jsonb
    language plpgsql set search_path='''''||' as '||quote_literal('begin case op '||arms||
    'else raise insufficient_privilege; end case; end');
end;
$compile$;


-- Only the restaurant in the owner visit is returned, even when the
-- organization operates several locations under different brands.
create function owner_console.structure(org uuid, restaurant uuid)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('ok',true,'entity','org_structure','server_ts',now(),
    'organization',jsonb_build_object('id',o.id,'name',o.name,'default_currency',o.default_currency),
    'restaurants',jsonb_build_array(jsonb_build_object(
      'id',r.id,'name',r.name,'status',r.status,'currency_override',r.currency_override,'timezone',r.timezone,
      'branches',(select jsonb_agg(jsonb_build_object('id',b.id,'name',b.name,'timezone',b.timezone,
                 'status',b.status,'receipt_prefix',b.receipt_prefix) order by b.created_at,b.id)
                  from public.branches b where b.organization_id=o.id and b.restaurant_id=r.id
                    and b.deleted_at is null and b.status='active'))))
  from public.organizations o join public.restaurants r on r.organization_id=o.id
  where o.id=org and r.id=restaurant and r.deleted_at is null and o.deleted_at is null
$$;

create function owner_console.pending_orders(org uuid,restaurant uuid)
returns bigint language sql stable set search_path = '' as $$
  select count(*) from public.orders x
   where x.organization_id=org and x.restaurant_id=restaurant and x.deleted_at is null
     and x.status in ('submitted','accepted','preparing','ready','served')
$$;

create function public.platform_owner_settings(
  p_support_session_id uuid, p_branch_id uuid, p_operation text, p_arguments jsonb)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  s public.platform_support_sessions;
  org uuid;
  restaurant uuid;
  args jsonb:=p_arguments;
  access_type text;
  result jsonb;
begin
  if jsonb_typeof(args) is distinct from 'object' or p_branch_id is null then raise insufficient_privilege; end if;
  select access_kind into access_type from owner_console.contract where routine=p_operation;
  if p_operation in ('list_org_structure','owner_active_orders') then access_type:='read'; end if;
  if access_type is null or access_type='helper' then raise insufficient_privilege; end if;
  s:=owner_console.lock_visit(p_support_session_id,access_type='edit');
  -- Never execute a stale validation or authorization rule following a change
  -- to a shared settings implementation. Check only private copies and their
  -- helper dependencies. Installation also checks the full contract.
  if exists(
    select 1 from owner_console.contract c
    left join pg_catalog.pg_proc p on p.pronamespace='app'::regnamespace and p.proname=c.routine
    where (c.routine=p_operation or c.access_kind='helper' or c.routine in (
      'get_pos_branch_ring','get_web_delivery_settings','get_restaurant_storefront_content_v7',
      'preflight_storefront_welcome_video_v1'))
      and md5(replace(p.prosrc,chr(13),'')) is distinct from c.body_hash
  ) then raise exception 'Settings contract requires review' using errcode='55000'; end if;
  org:=s.target_organization_id;
  restaurant:=s.target_restaurant_id;
  perform 1 from public.branches b join public.restaurants r
    on (b.organization_id,b.restaurant_id)=(r.organization_id,r.id)
    join public.organizations o on o.id=r.organization_id
    where (b.organization_id,b.restaurant_id,b.id)=(org,restaurant,p_branch_id)
      and b.deleted_at is null and b.status='active' and r.deleted_at is null and r.status='active'
      and o.deleted_at is null and o.status='active' for share of b,r,o;
  if not found then raise insufficient_privilege; end if;

  if p_operation in ('get_pos_branch_ring','set_pos_branch_ring') then
    if args->>'p_branch_id' is distinct from p_branch_id::text then raise insufficient_privilege; end if;
  elsif p_operation in ('get_pos_contact_settings','set_pos_contact_settings',
                        'get_web_delivery_settings','set_web_delivery_settings') then
    if args->>'p_org' is distinct from org::text or args->>'p_restaurant' is distinct from restaurant::text
       or args->>'p_branch' is distinct from p_branch_id::text then raise insufficient_privilege; end if;
  elsif p_operation<>'list_timezones' then
    if args->>'p_organization_id' is distinct from org::text then raise insufficient_privilege; end if;
    if p_operation not in ('list_org_structure','soft_delete_quick_note_preset')
       and args->>'p_restaurant_id' is distinct from restaurant::text then raise insufficient_privilege; end if;
    if p_operation<>'owner_active_orders' and args ? 'p_branch_id'
       and args->>'p_branch_id' is distinct from p_branch_id::text then raise insufficient_privilege; end if;
  end if;

  if p_operation='soft_delete_quick_note_preset' and not exists (
    select 1 from public.quick_note_presets n where n.id=(args->>'p_preset_id')::uuid
      and n.organization_id=org and n.restaurant_id=restaurant
  ) then raise insufficient_privilege; end if;
  if p_operation='upsert_quick_note_preset' then
    if args->>'p_id' is not null and not exists (
      select 1 from public.quick_note_presets n where n.id=(args->>'p_id')::uuid
        and n.organization_id=org and n.restaurant_id=restaurant
    ) then raise insufficient_privilege; end if;
    args:=jsonb_build_object('p_is_active',true)||args;
  end if;
  if p_operation='reorder_quick_note_presets' and exists (
    select 1 from jsonb_array_elements_text(args->'p_ids') k where not exists(
      select 1 from public.quick_note_presets n where n.id=k::uuid
        and n.organization_id=org and n.restaurant_id=restaurant and n.deleted_at is null)
  ) then raise insufficient_privilege; end if;

  if p_operation='finalize_storefront_background_variant_v1' and not exists (
    select 1 from app.storefront_background_variants v
     where v.id=(args->>'p_variant_id')::uuid
       and (v.organization_id,v.restaurant_id,v.branch_id)=(org,restaurant,p_branch_id)
  ) then raise insufficient_privilege; end if;
  if p_operation in ('stage_storefront_media','finalize_storefront_media',
                     'cancel_storefront_media','retract_storefront_media')
     and owner_console.check_media(org,restaurant,p_operation,args) is not true then
    raise insufficient_privilege;
  end if;
  if p_operation in ('update_branch_settings','update_restaurant_settings') and
     (args->>'p_status' is not null or args->>'p_address' is not null or
     (p_operation='update_restaurant_settings' and args->>'p_timezone' is not null)) then
    raise insufficient_privilege;
  end if;
  if p_operation='update_restaurant_settings' and args->>'p_currency_override' is not null
     and (owner_console.pending_orders(org,restaurant)>0 or exists (
       select 1 from public.shifts f where f.organization_id=org and f.restaurant_id=restaurant
         and f.deleted_at is null and f.status in ('opening','open','closing'))) then
    raise exception 'Active orders or shifts' using errcode='42501';
  end if;

  if p_operation='list_org_structure' then
    if args<>jsonb_build_object('p_organization_id',org) then raise insufficient_privilege; end if;
    result:=owner_console.structure(org,restaurant);
  elsif p_operation='owner_active_orders' then
    -- A single count for the currency guard. No order rows or customer fields.
    if args<>jsonb_build_object('p_organization_id',org,'p_restaurant_id',restaurant,
        'p_branch_id',null,'p_limit',1,'p_cursor',null) then raise insufficient_privilege; end if;
    result:=jsonb_build_object('ok',true,'summary',
            jsonb_build_object('total',owner_console.pending_orders(org,restaurant)));
  else
    result:=owner_console.dispatch(p_operation,args);
  end if;
  -- Never log the request, credentials, free text, customer data or media.
  perform owner_console.audit(s,'settings.'||access_type,jsonb_build_object(
    'branch_id',p_branch_id,'operation',p_operation,'ok',coalesce(result->'ok',
      to_jsonb(coalesce(p_operation in ('get_pos_contact_settings','set_pos_contact_settings')
                        and result->>'branch_id'=p_branch_id::text and result ? 'enabled',false))),
    'request_id',case when (args->>'p_client_request_id') ~ '^[0-9a-f-]{36}$'
                      then args->>'p_client_request_id' end));
  return result;
end;
$$;


revoke all on all functions in schema owner_console from public,anon,authenticated,service_role;

revoke all on function public.platform_owner_capability() from public,anon,authenticated,service_role;
grant execute on function public.platform_owner_capability() to authenticated;

revoke all on function public.platform_owner_open(uuid,uuid) from public,anon,authenticated,service_role;
grant execute on function public.platform_owner_open(uuid,uuid) to authenticated;

revoke all on function public.platform_owner_check(uuid,boolean) from public,anon,authenticated,service_role;
grant execute on function public.platform_owner_check(uuid,boolean) to authenticated;

revoke all on function public.platform_owner_set_edit(uuid,boolean) from public,anon,authenticated,service_role;
grant execute on function public.platform_owner_set_edit(uuid,boolean) to authenticated;

revoke all on function public.platform_owner_settings(uuid,uuid,text,jsonb) from public,anon,authenticated,service_role;
grant execute on function public.platform_owner_settings(uuid,uuid,text,jsonb) to authenticated;

commit;
