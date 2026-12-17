-- BIZBOT-PLATFORM-OWNER-001 / management. The existing singleton binding,
-- server-side MFA and live visit are mandatory. No change to app roles,
-- financial APIs, tenant memberships or existing payment grants.
begin;

-- The only execution route is the typed dispatcher compiled below. No schema
-- usage, table grants, role changes or temporary memberships for API users.
-- Reuse the reviewed validation, optimistic locks, retries and tenant audit.
-- Check every dependency before copying. Future changes to those definitions
-- require a reviewed refresh of the private routines, never implicit authority.
create table owner_console.management_contract (
  routine text primary key,
  body_hash text not null,
  signature_hash text,
  access_kind text not null check(access_kind in ('read','edit','helper'))
);
alter table owner_console.management_contract enable row level security;
revoke all on owner_console.management_contract from public,anon,authenticated,service_role;
insert into owner_console.management_contract(routine,body_hash,access_kind) values
    ('list_menu', 'a7f6ef9b27497c4cd98022249fa74044', 'read'),
    ('menu_guard', '35630816cae37aaf5f19c9f520a006cb', 'helper'),
    ('menu_reorder', '6b38412804359bd27b8689cddb92f8a6', 'edit'),
    ('menu_set_item_availability', 'd324b1f7b9dacfde45d4dccffbb0e0e1', 'edit'),
    ('menu_soft_delete', '67d0a8b01c854f140667f4571f214bbc', 'edit'),
    ('menu_upsert_category', 'ef0cbc260922f0a7379da59a7eab3e51', 'edit'),
    ('menu_upsert_item', 'a207efa1f5cb448aa313c7fd10b78027', 'edit'),
    ('menu_upsert_modifier', '77d4552ecf065002bd14093136c130e7', 'edit'),
    ('menu_upsert_modifier_option', '5107081ad258fce8dd4e5e191c148c88', 'edit'),
    ('menu_upsert_size', '8386719121cb9285a3a4ead3838c822c', 'edit'),
    ('menu_upsert_variant', 'edcffe57acc73b8d93145b3d1f63cfbd', 'edit');

insert into owner_console.management_contract(routine,body_hash,access_kind) values
    ('list_staff', 'b525f1ea8dd092d18bcbfe09e580b76b', 'read'),
    ('create_staff_member', 'bbbd7cc6b1ddc9307d4cc3828298b639', 'edit'),
    ('set_employee_pin', '485a4dc013eea4ac0ede07b31809f28f', 'edit'),
    ('set_staff_capabilities', 'b6cfaf559c11fe3809b4783941f3b968', 'edit'),
    ('list_devices', '29d2a4ae8eaed14b463de799b659e55f', 'read'),
    ('create_device', 'dde07c18e433543e7e47bbeccb16c560', 'edit'),
    ('issue_device_enrollment_code', '7e7f507acd999d1278ea30b1ba9d7ebf', 'edit'),
    ('revoke_device_management', '0723c588b6611ab219e9b10dcdfe8339', 'edit'),
    ('list_printers', '3e6da475aa282401b46e036a36884f88', 'read'),
    ('upsert_printer_device', 'de81b5e553f8591bc36552add08ed41f', 'edit'),
    ('soft_delete_printer_device', '9c5daf56fe5d1984312b76219defe031', 'edit'),
    ('set_printer_route', '6a0a98644fe76014f94ed6bc7f9dd650', 'edit'),
    ('list_tables', '2d3549b3d38d1d4c757c0d6d33ab3143', 'read'),
    ('set_table_visual_preset', '83a9d3e490a005a454b93c0f9419f40d', 'edit'),
    ('set_table_visual_material', '4faec1eb83c757cb1ddca79d0498227d', 'edit'),
    ('set_floor_element_style', '3ca6e37bb1a3a8a6ba090c2ec8861728', 'edit'),
    ('set_table_section_floor_preset', 'c7e55ec8aabb97a383ed49f662610dd5', 'edit'),
    ('set_table_section_room_frame_preset', 'fe409745cf2025f787efd596f144ddb4', 'edit'),
    ('upsert_table', '9545caf372897631d0bf3860f78d84ae', 'edit'),
    ('set_table_status', '1c6fcca29828c167fcb6afb502da357d', 'edit'),
    ('soft_delete_table', 'ed97c3b818e39989b645c6e6c4038ee5', 'edit'),
    ('upsert_table_section', 'b7f962be74ec25f08eb8d03909a608f2', 'edit'),
    ('soft_delete_table_section', '9c35ecba3ca544f1fbbb5f06c3171618', 'edit'),
    ('set_table_section', '86d1f8e04ff16116e4192a1e359d4b6e', 'edit'),
    ('set_table_layout_position', '77bef2c7b4056f8f05da973e4e7d396f', 'edit'),
    ('reorder_table_sections', '4d2d8165592629f0bfc9552043d5469a', 'edit'),
    ('upsert_floor_element', '3463c15d9463b4a127aee117423ab1fe', 'edit'),
    ('delete_floor_element', '2f0473c123e2731dc3200ac06ffa1c37', 'edit'),
    ('set_table_section_plan', '82f036e9748ff4bf17ad32f01cca645a', 'edit'),
    ('printer_guard', '299c10ac9c62e961d96e6b02d0e43c10', 'helper');

insert into owner_console.management_contract(routine,body_hash,access_kind) values
 ('storefront_product_authorize_v1','67048e040f0537437f8c1b63c0956e17','helper'),
 ('get_storefront_product_original_v1','4c652c221d578a57c611a9093661fab2','edit'),
 ('register_storefront_product_derivative_v1','6204be126c0a04b87a730ec5f32a9680','edit'),
 ('get_storefront_product_source_v1','1f24ff5c13d89c963ee101f40544f88a','edit'),
 ('stage_storefront_product_media_v1','326505e282b823e9f44d908ada72f20e','edit'),
 ('finalize_storefront_product_media_v1','2b04d92b511e598a57863145e6af3ece','edit'),
 ('select_storefront_product_derivative_v1','3f9fb9f16b20a1e24a82072b6dde858b','edit');


-- Pin typed signatures and defaults too. No client input forms part of DDL.
update owner_console.management_contract c set signature_hash=h.digest
  from (values
    ('create_device', 'b3873e307da60111642cdd37c527fa45'),
    ('create_staff_member', 'f47bd34ca38bc113efc419f5b7d1af54'),
    ('delete_floor_element', '518f0bb7b9865ddda389c35ddfa5a94c'),
    ('finalize_storefront_product_media_v1', '287b46a28d4b78d1cabbcc154dd5666d'),
    ('get_storefront_product_original_v1', 'cebaa32fd72df52798dd5394a0ae7dae'),
    ('get_storefront_product_source_v1', 'a06c23ca02030b9e309373dd024f721c'),
    ('issue_device_enrollment_code', '9abae5f52a7ba1579896700453234f2f'),
    ('list_devices', 'af050a4bbb4cf96b63933b29c5e1ce3a'),
    ('list_menu', 'a113499fa72d4f3d58879c1abda5147d'),
    ('list_printers', 'af050a4bbb4cf96b63933b29c5e1ce3a'),
    ('list_staff', 'af050a4bbb4cf96b63933b29c5e1ce3a'),
    ('list_tables', 'a113499fa72d4f3d58879c1abda5147d'),
    ('menu_guard', '768a356d7418a5fe739f06487ef05725'),
    ('menu_reorder', '511fe161c75a8f14fc73726fe8340906'),
    ('menu_set_item_availability', '5f1d89f5dde720f2fc0defab3132eccf'),
    ('menu_soft_delete', 'bb560b2a48691a93f59b485ac77d1ba6'),
    ('menu_upsert_category', '945665ac4b30e96942c1be73914ccdbd'),
    ('menu_upsert_item', 'f7e6b42e05ce9665d5119585dd8649c7'),
    ('menu_upsert_modifier', '11186b9163ce578a4b9a9ac9d6a56ebe'),
    ('menu_upsert_modifier_option', '00b36272312fee1f9e8b21c25e347009'),
    ('menu_upsert_size', '1d72dbe12ebf913c4ac20c039715922d'),
    ('menu_upsert_variant', '1d72dbe12ebf913c4ac20c039715922d'),
    ('printer_guard', '768a356d7418a5fe739f06487ef05725'),
    ('register_storefront_product_derivative_v1', 'fa7eab86032e19c64e4577463cca7755'),
    ('reorder_table_sections', '04a5ce81bbb738e5982d062ee34bec0c'),
    ('revoke_device_management', 'cfa8deeec6b041ecb1c6eb65e7967a58'),
    ('select_storefront_product_derivative_v1', '45793b2a0ede1e2d56f3d96650a8899c'),
    ('set_employee_pin', '92ae279519307c3e24c487e714137c1c'),
    ('set_floor_element_style', '115d95be1b7886c8f7367b7a10c00269'),
    ('set_printer_route', 'c0c490e313274570326c08f35b14efee'),
    ('set_staff_capabilities', 'bf46281406c8eeb808764f4a331fa66d'),
    ('set_table_layout_position', '09b1f2dc24a8851c10f3bd0db53d06a3'),
    ('set_table_section', 'e3196373ed3b1f209237abf7edbb856d'),
    ('set_table_section_floor_preset', 'effdb72932a4b52b47522a15591cc4db'),
    ('set_table_section_plan', '72c67be151edc98f1c8d5aa1455fbe7f'),
    ('set_table_section_room_frame_preset', '54e04cf02abfe37b41692c605aaaaed3'),
    ('set_table_status', '2359ff0b7621aaeeab5764882c305cd0'),
    ('set_table_visual_material', 'f23b3a31364644dc3731be7278f1a8bb'),
    ('set_table_visual_preset', 'b65394d910b3f800c8bfdf7c685b10ff'),
    ('soft_delete_printer_device', '6f1342b86956d4e4405d0b1c8cad78a8'),
    ('soft_delete_table', '70db5bd24f11834a940b56806608e515'),
    ('soft_delete_table_section', '3b6c3641f28ed3dee82078f1132c4dec'),
    ('stage_storefront_product_media_v1', '30e82c6a2e338a137a7bede4c5aed555'),
    ('storefront_product_authorize_v1', 'c247b0c228a6a8446064e83f375fe1e4'),
    ('upsert_floor_element', '4636fe4c594dddb6120ba3e545e903f5'),
    ('upsert_printer_device', '51993107091d04d5cb044ecdcfe923e9'),
    ('upsert_table', '7e58dca8a4a6f11dfc0c8c7b5081235c'),
    ('upsert_table_section', '167aed338e3c615e167f6c4923080a67')
  ) h(routine,digest) where c.routine=h.routine;
alter table owner_console.management_contract alter column signature_hash set not null;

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
  for spec in select * from owner_console.management_contract order by routine loop
    select p.*,pg_get_functiondef(p.oid) as definition into strict src
      from pg_catalog.pg_proc p
     where p.pronamespace='app'::regnamespace and p.proname=spec.routine;
    if spec.signature_hash is distinct from md5(pg_get_function_arguments(src.oid)||' -> '||pg_get_function_result(src.oid)) or
       md5(replace(src.prosrc,chr(13),''))<>spec.body_hash or
       src.prokind<>'f' or src.proowner<>'postgres'::regrole or
       src.proconfig is distinct from array['search_path=""'] then
      raise exception 'Unreviewed dependency %',spec.routine;
    end if;
    ddl:=replace(src.definition,chr(13),'');
    ddl:=replace(ddl,'app.actor_rank_in_scope(', 'owner_console.scope_rank(');
    ddl:=replace(ddl,'app.actor_read_rank_in_scope(', 'owner_console.scope_rank(');
    for dependency in select routine from owner_console.management_contract loop
      ddl:=replace(ddl,'app.'||dependency||'(', 'owner_console.'||dependency||'(');
    end loop;
    if not starts_with(ddl,'CREATE OR REPLACE FUNCTION owner_console.'||spec.routine||'(') then
      raise exception 'Cannot isolate %',spec.routine;
    end if;

    -- Staff edits cannot add payment privileges or touch web identities.
    -- Do not normalize, reserialize or change any financial override, including
    -- legacy explicit defaults. Retain only the two operational assignments.
    if spec.routine='set_staff_capabilities' then
      ddl:=overlay(ddl placing '' from strpos(ddl,'v_new_perms := case when p_apply_discount')
        for strpos(ddl,'v_new_perms := case when p_manage_menu_availability')
          - strpos(ddl,'v_new_perms := case when p_apply_discount'));
      ddl:=overlay(ddl placing '' from strpos(ddl,'if p_open_cash_drawer is not null then')
        for strpos(ddl,'v_result := jsonb_build_object(''ok'', true')
          - strpos(ddl,'if p_open_cash_drawer is not null then'));
      if strpos(ddl,'v_new_perms := case when p_manage_table_operations')=0
          or strpos(ddl,'v_new_perms := case when p_manage_menu_availability')=0
          or strpos(ddl,'v_new_perms := case when p_apply_')>0
          or strpos(ddl,'v_new_perms := case when p_open_cash_drawer')>0 then
        raise exception 'Unexpected staff override implementation';
      end if;
    end if;
    if spec.routine='list_staff' then
      ddl:=replace(ddl,'where ep.organization_id = p_organization_id',
        'where ep.organization_id = p_organization_id
           and (m.restaurant_id,m.branch_id,m.app_user_id)=(ep.restaurant_id,ep.branch_id,ep.app_user_id)
           and m.role in (''cashier'',''kitchen_staff'',''manager'')
           and exists(select 1 from public.app_users u
                       where u.id=ep.app_user_id and u.is_active and u.auth_user_id is null
                         and u.email ~ ''^staff-[a-f0-9]{32}@pin[.]restoflow[.]invalid$'')');
      if strpos(ddl,'u.auth_user_id is null')=0 then
        raise exception 'Unexpected staff list implementation';
      end if;
    end if;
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
                'integer'::regtype,'bigint'::regtype,'uuid[]'::regtype,'interval'::regtype)) then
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
  execute 'create function owner_console.dispatch_management(op text,args jsonb) returns jsonb
    language plpgsql set search_path='''''||' as '||quote_literal('begin case op '||arms||
    'else raise insufficient_privilege; end case; end');
end;
$compile$;

-- Menu sources stay private. An owner visit may INSERT a fresh path after
-- registration. It never grants overwrite/delete or general list permissions.
create table owner_console.menu_image_uploads (
  object_key text primary key,
  visit_id uuid not null references owner_console.visits(visit_id) on delete cascade,
  branch_id uuid not null,
  item_id uuid not null,
  purpose text not null check(purpose in ('original','cutout')),
  expires_at timestamptz not null
);
create table owner_console.product_publications (
  derivative_id uuid primary key references app.storefront_product_derivatives(id) on delete cascade,
  visit_id uuid not null references owner_console.visits(visit_id) on delete cascade,
  branch_id uuid not null
);
alter table owner_console.menu_image_uploads enable row level security;
alter table owner_console.product_publications enable row level security;
revoke all on owner_console.menu_image_uploads,owner_console.product_publications from public,anon,authenticated,service_role;

-- Called only by platform_owner_manage after its branch and edit checks.
create function owner_console.prepare_menu_image_upload(
  p_org uuid,p_restaurant uuid,p_branch uuid,p_visit uuid,args jsonb
) returns jsonb language plpgsql set search_path='' as $$
declare
  k text:=args->>'p_object_key';
  purpose_name text:=args->>'p_purpose';
  item uuid;
begin
  if (args-array['p_organization_id','p_restaurant_id','p_object_key','p_purpose'])<>'{}'::jsonb
     or k is null or length(k)>512 or purpose_name is null or purpose_name not in ('original','cutout')
     or (purpose_name='cutout' and right(k,4)<>'.png') then raise insufficient_privilege; end if;
  select i.id into item from app.menu_image_scope(k) x
    join public.menu_items i on (i.organization_id,i.restaurant_id,i.id)=(x.organization_id,x.restaurant_id,x.menu_item_id)
       and i.branch_id is not distinct from x.branch_id
    where (i.organization_id,i.restaurant_id)=(p_org,p_restaurant)
      and (i.branch_id is null or i.branch_id=p_branch) and i.deleted_at is null
      and i.image_path is distinct from k
      and (purpose_name='original' or (i.is_active and i.image_path is not null));
  if item is null then raise insufficient_privilege; end if;
  -- A lost acknowledgement may cause the same visit to retry its deterministic
  -- candidate key. Only that visit can read back and compare the existing bytes.
  if exists(select 1 from storage.objects o where o.bucket_id='menu-images' and o.name=k)
     and not exists(select 1 from owner_console.menu_image_uploads u
       where (u.object_key,u.visit_id,u.branch_id,u.item_id,u.purpose)=(k,p_visit,p_branch,item,purpose_name))
    then raise insufficient_privilege; end if;
  insert into owner_console.menu_image_uploads as u(object_key,visit_id,branch_id,item_id,purpose,expires_at)
    values(k,p_visit,p_branch,item,purpose_name,clock_timestamp()+interval '5 minutes')
    on conflict(object_key) do update set expires_at=excluded.expires_at
      where (u.visit_id,u.branch_id,u.item_id,u.purpose)=(p_visit,p_branch,item,purpose_name);
  if not found then raise insufficient_privilege; end if;
  return jsonb_build_object('ok',true,'object_key',k);
end;
$$;

-- Derivatives stay usable after a page refresh within this visit. A later
-- visit can review the selected photo, but cannot finish a prior partial job.
create function owner_console.bind_product_visit(p_visit uuid,p_branch uuid,p_derivative uuid)
returns void language plpgsql set search_path='' as $$
begin
  insert into owner_console.product_publications(derivative_id,visit_id,branch_id)
    values(p_derivative,p_visit,p_branch) on conflict do nothing;
  if not exists(select 1 from owner_console.product_publications d
     where (d.derivative_id,d.visit_id,d.branch_id)=(p_derivative,p_visit,p_branch))
    then raise insufficient_privilege; end if;
end;
$$;

create function app.platform_owner_product_access(p_bucket text,p_name text,p_insert boolean)
returns boolean language plpgsql stable security definer set search_path='' as $$
declare v public.platform_support_sessions;
begin
  if p_bucket is null or p_name is null or p_insert is null
    or p_bucket not in ('menu-images','storefront-media') then return false; end if;
  v:=owner_console.current_visit(true);
  if v.id is null then return false; end if;
  if p_bucket='menu-images' then
    if exists(
      select 1 from owner_console.menu_image_uploads u
      join public.menu_items i on i.id=u.item_id
      join public.branches b on b.id=u.branch_id and (b.organization_id,b.restaurant_id)=(i.organization_id,i.restaurant_id)
      where (u.object_key,u.visit_id)=(p_name,v.id) and u.expires_at>statement_timestamp()
        and (i.organization_id,i.restaurant_id)=(v.target_organization_id,v.target_restaurant_id)
        and i.deleted_at is null and (i.branch_id is null or i.branch_id=b.id)
        and (u.purpose='original' or (i.is_active and i.image_path is not null))
        and b.status='active' and b.deleted_at is null
    ) then return true; end if;
    if p_insert then return false; end if;
    -- Also allow preview of a linked original on an inactive item, so the
    -- owner can edit it before reactivating it. No orphaned private objects.
    if exists(
      select 1 from app.menu_image_scope(p_name) x
      join public.menu_items i on (i.organization_id,i.restaurant_id,i.id)=(x.organization_id,x.restaurant_id,x.menu_item_id)
       and i.branch_id is not distinct from x.branch_id
      where (i.organization_id,i.restaurant_id)=(v.target_organization_id,v.target_restaurant_id)
        and i.deleted_at is null and i.image_path=p_name
        and (i.branch_id is null or exists(select 1 from public.branches b
          where (b.organization_id,b.restaurant_id,b.id)=(i.organization_id,i.restaurant_id,i.branch_id)
            and b.status='active' and b.deleted_at is null))
    ) then return true; end if;
    return exists(
      select 1 from app.storefront_product_derivatives d
      where (d.organization_id,d.restaurant_id)=(v.target_organization_id,v.target_restaurant_id)
        and d.candidate_key=p_name and d.treatment='cutout'
        and (exists(select 1 from owner_console.product_publications p where p.derivative_id=d.id and p.visit_id=v.id)
          or exists(select 1 from app.storefront_product_selections c where c.derivative_id=d.id))
        and app.storefront_product_current_v1(d.id,d.organization_id,d.restaurant_id));
  end if;
  -- The product pipeline writes only an explicitly staged, current WebP.
  return exists(
    select 1 from public.storefront_media m
    join owner_console.product_publications p on p.derivative_id=m.product_derivative_id and p.visit_id=v.id
    join public.branches b on (b.organization_id,b.restaurant_id,b.id)=(m.organization_id,m.restaurant_id,p.branch_id)
    where (m.organization_id,m.restaurant_id)=(v.target_organization_id,v.target_restaurant_id)
      and b.status='active' and b.deleted_at is null and m.object_key=p_name
      and (not p_insert or m.published_at is null)
      and app.storefront_product_current_v1(p.derivative_id,m.organization_id,m.restaurant_id));
end;
$$;
revoke all on function owner_console.prepare_menu_image_upload(uuid,uuid,uuid,uuid,jsonb),
                       owner_console.bind_product_visit(uuid,uuid,uuid),
                       app.platform_owner_product_access(text,text,boolean)
  from public,anon,authenticated,service_role;
grant execute on function app.platform_owner_product_access(text,text,boolean) to authenticated;
create policy platform_owner_product_select on storage.objects for select to authenticated
  using (app.platform_owner_product_access(bucket_id,name,false));
create policy platform_owner_product_insert on storage.objects for insert to authenticated
  with check (app.platform_owner_product_access(bucket_id,name,true));


-- Only a whitelisted operation is dispatchable. No grant, user, order, money
-- or payment operation is compiled here. Recheck live access on every call.
create function public.platform_owner_manage(
  p_support_session_id uuid,p_branch_id uuid,p_operation text,p_arguments jsonb)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  s public.platform_support_sessions;
  org uuid;
  restaurant uuid;
  args jsonb:=p_arguments;
  access_type text;
  result jsonb;
begin
  if jsonb_typeof(args) is distinct from 'object' or p_branch_id is null then
    raise insufficient_privilege;
  end if;
  select access_kind into access_type from owner_console.management_contract where routine=p_operation;
  if p_operation='prepare_menu_image_upload' then access_type:='edit'; end if;
  if access_type is null or access_type='helper' then raise insufficient_privilege; end if;
  s:=owner_console.lock_visit(p_support_session_id,access_type='edit');
  org:=s.target_organization_id;
  restaurant:=s.target_restaurant_id;
  if (args ? 'p_organization_id' and args->>'p_organization_id' is distinct from org::text)
    or (args ? 'p_restaurant_id' and args->>'p_restaurant_id' is distinct from restaurant::text)
    or (args ? 'p_branch_id' and args->>'p_branch_id' is distinct from p_branch_id::text) then
    raise insufficient_privilege;
  end if;

  perform 1 from public.branches b join public.restaurants r
    on (b.organization_id,b.restaurant_id)=(r.organization_id,r.id)
    join public.organizations o on o.id=r.organization_id
    where (b.organization_id,b.restaurant_id,b.id)=(org,restaurant,p_branch_id)
      and b.deleted_at is null and b.status='active' and r.deleted_at is null and r.status='active'
      and o.deleted_at is null and o.status='active' for share of b,r,o;
  if not found then raise insufficient_privilege; end if;

  if exists(
    select 1 from owner_console.management_contract c
    left join pg_catalog.pg_proc p on p.pronamespace='app'::regnamespace and p.proname=c.routine
    where (c.routine=p_operation or c.access_kind='helper')
      and (md5(replace(p.prosrc,chr(13),'')) is distinct from c.body_hash
        or md5(pg_get_function_arguments(p.oid)||' -> '||pg_get_function_result(p.oid))
           is distinct from c.signature_hash)
  ) then raise exception 'Owner operation requires review' using errcode='55000'; end if;

  -- Do not widen a branch-scoped read via a missing optional branch parameter.
  -- Native menu upserts also validate target, parent, currency and station
  -- before applying the full item state. Preserve their checks and audit.
  if p_operation='menu_soft_delete' then
    declare
      target uuid:=(args->>'p_id')::uuid;
      in_scope boolean;
    begin
      select case args->>'p_entity'
        when 'menu_category' then exists(select 1 from public.menu_categories x
          where (x.organization_id,x.restaurant_id,x.branch_id,x.id)=(org,restaurant,p_branch_id,target)
            and x.deleted_at is null for update)
        when 'menu_item' then exists(select 1 from public.menu_items x
          where (x.organization_id,x.restaurant_id,x.branch_id,x.id)=(org,restaurant,p_branch_id,target)
            and x.deleted_at is null for update)
        when 'item_size' then exists(select 1 from public.item_sizes x
          where (x.organization_id,x.restaurant_id,x.branch_id,x.id)=(org,restaurant,p_branch_id,target)
            and x.deleted_at is null for update)
        when 'item_variant' then exists(select 1 from public.item_variants x
          where (x.organization_id,x.restaurant_id,x.branch_id,x.id)=(org,restaurant,p_branch_id,target)
            and x.deleted_at is null for update)
        when 'modifier' then exists(select 1 from public.modifiers x
          where (x.organization_id,x.restaurant_id,x.branch_id,x.id)=(org,restaurant,p_branch_id,target)
            and x.deleted_at is null for update)
        when 'modifier_option' then exists(select 1 from public.modifier_options x
          where (x.organization_id,x.restaurant_id,x.branch_id,x.id)=(org,restaurant,p_branch_id,target)
            and x.deleted_at is null for update)
        else false end into in_scope;
      if not in_scope then raise insufficient_privilege; end if;
    end;
  elsif p_operation='list_menu' or starts_with(p_operation,'menu_') then
    if not (args ?& array['p_organization_id','p_restaurant_id','p_branch_id']) then
      raise insufficient_privilege;
    end if;
    if p_operation='menu_upsert_item' and (
       not (args ?& array['p_menu_category_id','p_name','p_base_price_minor','p_currency_code',
         'p_display_order','p_is_active','p_image_path','p_item_type','p_tags','p_prep_minutes',
         'p_sku','p_kitchen_note','p_attributes','p_description','p_default_station_id'])
       or jsonb_typeof(args->'p_base_price_minor') is distinct from 'number'
       or (args->>'p_base_price_minor') !~ '^[0-9]+$') then raise insufficient_privilege; end if;
    if p_operation in ('menu_upsert_size','menu_upsert_variant','menu_upsert_modifier_option')
      and (jsonb_typeof(args->'p_price_delta_minor') is distinct from 'number'
        or (args->>'p_price_delta_minor') !~ '^-?[0-9]+$') then raise insufficient_privilege; end if;
  end if;

  -- jsonb_to_record represents omitted arguments as null. Supply native
  -- non-null defaults before dispatching. Existing explicit values win.
  args:=(case
    when p_operation in ('upsert_table','upsert_table_section') then '{"p_is_active":true}'
    when p_operation='upsert_floor_element' then '{"p_orientation_quarter_turns":0}'
    when p_operation='set_printer_route' then '{"p_is_enabled":true}'
    when p_operation='upsert_printer_device' then
      '{"p_is_enabled":true,"p_paper_width":"80mm","p_connection_config":{}}'
    when p_operation='menu_upsert_modifier' then
      '{"p_is_active":true,"p_display_order":0,"p_selection_type":"single","p_min_select":0,"p_is_required":false,"p_allow_quantity":false}'
    when starts_with(p_operation,'menu_upsert_') then '{"p_is_active":true,"p_display_order":0}'
    else '{}' end)::jsonb || args;

  -- Every list must have a branch, including RPCs whose normal tenant API
  -- permits omitted/null restaurant or branch arguments for wider scopes.
  if p_operation in ('list_staff','list_devices','list_tables','list_printers',
      'create_staff_member','create_device','upsert_printer_device','soft_delete_printer_device',
      'set_printer_route','upsert_table','upsert_table_section','reorder_table_sections','upsert_floor_element')
      and (args->>'p_organization_id' is distinct from org::text
        or args->>'p_restaurant_id' is distinct from restaurant::text
        or args->>'p_branch_id' is distinct from p_branch_id::text) then
    raise insufficient_privilege;
  end if;

  if p_operation='create_staff_member' then
    -- Native provisioning creates a new PIN-only branch operator. There is no
    -- existing account selector, privilege assignment or finance override.
    if coalesce(args->>'p_role','') not in ('cashier','kitchen_staff')
       or (args ? 'p_capabilities' and jsonb_typeof(args->'p_capabilities') is distinct from 'object') then
      raise insufficient_privilege;
    end if;
    if args->>'p_role'='cashier' then
      -- Every cashier default that could authorize a financial action is
      -- explicitly denied. The ordinary cashier role would otherwise allow
      -- discounts, voids and shift close when their keys are absent.
      if exists(select 1 from jsonb_each(args->'p_capabilities') e
                 where e.key not in ('manage_menu_availability','manage_table_operations',
                                     'apply_discount','void_order','close_shift')
                    or e.value is distinct from '"false"'::jsonb)
        then raise insufficient_privilege; end if;
      args:=args||jsonb_build_object('p_capabilities',
        coalesce(args->'p_capabilities','{}'::jsonb)
        ||'{"apply_discount":"false","void_order":"false","close_shift":"false"}'::jsonb);
    elsif coalesce(args->'p_capabilities','{}'::jsonb)<>'{}'::jsonb then
      raise insufficient_privilege;
    end if;
  elsif p_operation in ('set_employee_pin','set_staff_capabilities') then
    -- Authorize by the locked profile AND its current authoritative membership.
    -- Never rotate credentials for an account that can sign in to the web.
    perform 1 from public.employee_profiles ep
      join public.memberships m on (m.id,m.app_user_id,m.organization_id,m.restaurant_id,m.branch_id)
        =(ep.membership_id,ep.app_user_id,ep.organization_id,ep.restaurant_id,ep.branch_id)
      join public.app_users u on u.id=ep.app_user_id
      where ep.id=(args->>'p_employee_profile_id')::uuid
        and (ep.organization_id,ep.restaurant_id,ep.branch_id)=(org,restaurant,p_branch_id)
        and ep.deleted_at is null and ep.employment_status='active'
        and m.status='active' and m.deleted_at is null
        and m.role in ('cashier','kitchen_staff')
        and (p_operation<>'set_employee_pin' or m.role='kitchen_staff' or (
          jsonb_typeof(m.permissions)='object'
          and not app.cashier_capability_allowed(m.role,m.permissions,'apply_discount')
          and not app.cashier_capability_allowed(m.role,m.permissions,'void_order')
          and not app.cashier_capability_allowed(m.role,m.permissions,'close_shift')
          and not app.cashier_capability_granted(m.role,m.permissions,'apply_full_comp')
          and not app.cashier_capability_granted(m.role,m.permissions,'open_cash_drawer')))
        and u.is_active and u.auth_user_id is null
        and u.email ~ '^staff-[a-f0-9]{32}@pin[.]restoflow[.]invalid$'
        and not exists(select 1 from public.platform_admin_grants g where g.app_user_id=u.id)
        and (p_operation='set_employee_pin' or (
          m.role='cashier' and jsonb_typeof(m.permissions)='object'
          and args->'p_apply_discount'=to_jsonb(app.cashier_capability_allowed(m.role,m.permissions,'apply_discount'))
          and args->'p_void_order'=to_jsonb(app.cashier_capability_allowed(m.role,m.permissions,'void_order'))
          and args->'p_close_shift'=to_jsonb(app.cashier_capability_allowed(m.role,m.permissions,'close_shift'))
          and args->'p_apply_full_comp'=to_jsonb(app.cashier_capability_granted(m.role,m.permissions,'apply_full_comp'))
          and (not (args ? 'p_open_cash_drawer')
               or args->'p_open_cash_drawer'=to_jsonb(app.cashier_capability_granted(m.role,m.permissions,'open_cash_drawer')))
          and jsonb_typeof(args->'p_manage_table_operations')='boolean'
          and jsonb_typeof(args->'p_manage_menu_availability')='boolean'))
      for update of ep,m for share of u;
    if not found then raise insufficient_privilege; end if;
    if p_operation='set_employee_pin' and
       (jsonb_typeof(args->'p_pin') is distinct from 'string' or args->>'p_pin' !~ '^[0-9]{4,8}$') then
      raise insufficient_privilege;
    end if;
  elsif p_operation='create_device' then
    if coalesce(args->>'p_device_type','') not in ('pos','kds','kiosk') then
      raise insufficient_privilege;
    end if;
  elsif p_operation in ('issue_device_enrollment_code','revoke_device_management') then
    -- Enrollment uses the fixed server TTL. The native RPC returns a code once,
    -- never in a replay, a management audit or a platform event.
    if args ? 'p_ttl' then raise insufficient_privilege; end if;
    perform 1 from public.devices d
     where d.id=(args->>'p_device_id')::uuid
       and (d.organization_id,d.restaurant_id,d.branch_id)=(org,restaurant,p_branch_id)
       and d.device_type in ('pos','kds','kiosk') and d.deleted_at is null for update;
    if not found then raise insufficient_privilege; end if;
    if p_operation='revoke_device_management' then
      args:=args||jsonb_build_object('p_reason',s.reason);
    end if;
  end if;

  if p_operation in ('upsert_printer_device','soft_delete_printer_device','set_printer_route') then
    if p_operation<>'upsert_printer_device' or args->>'p_id' is not null then
      perform 1 from public.printer_devices d
       where d.id=(case when p_operation='set_printer_route' then args->>'p_printer_device_id'
                        else args->>'p_id' end)::uuid
         and (d.organization_id,d.restaurant_id,d.branch_id)=(org,restaurant,p_branch_id)
         and d.deleted_at is null for update;
      if not found then raise insufficient_privilege; end if;
    end if;
    if p_operation='set_printer_route' then
      perform 1 from public.stations st where st.id=(args->>'p_station_id')::uuid
         and (st.organization_id,st.restaurant_id,st.branch_id)=(org,restaurant,p_branch_id)
         and st.deleted_at is null and st.is_active for share;
      if not found then raise insufficient_privilege; end if;
    end if;
  end if;

  -- Several floor RPCs accept only an org and a row ID. Resolve these IDs
  -- against the selected restaurant and branch before any replay or mutation.
  if p_operation in ('soft_delete_table_section','set_table_section_floor_preset',
       'set_table_section_room_frame_preset','set_table_section_plan','upsert_floor_element')
      or (p_operation='upsert_table_section' and args->>'p_id' is not null)
      or (p_operation='set_table_section' and args->>'p_section_id' is not null) then
    perform 1 from public.table_sections sec
     where sec.id=(case when p_operation='upsert_table_section' then args->>'p_id'
                        else args->>'p_section_id' end)::uuid
       and (sec.organization_id,sec.restaurant_id,sec.branch_id)=(org,restaurant,p_branch_id)
       and sec.deleted_at is null for update;
    if not found then raise insufficient_privilege; end if;
  elsif p_operation='reorder_table_sections' then
    if jsonb_typeof(args->'p_ids') is distinct from 'array' or exists(
      select 1 from jsonb_array_elements_text(args->'p_ids') proposed(id)
       where not exists (select 1 from public.table_sections sec
         where sec.id=proposed.id::uuid
           and (sec.organization_id,sec.restaurant_id,sec.branch_id)=(org,restaurant,p_branch_id)
           and sec.deleted_at is null)
    ) then raise insufficient_privilege; end if;
  end if;

  if p_operation in ('set_table_status','soft_delete_table','set_table_section','set_table_layout_position',
                     'set_table_visual_preset','set_table_visual_material')
      or (p_operation='upsert_table' and args->>'p_id' is not null) then
    declare
      target_id uuid:=(case when p_operation='upsert_table' then args->>'p_id'
                            else args->>'p_table_id' end)::uuid;
    begin
      perform 1 from public.tables t where t.id=target_id
        and (t.organization_id,t.restaurant_id,t.branch_id)=(org,restaurant,p_branch_id)
        and t.deleted_at is null for update;
      if not found then raise insufficient_privilege; end if;
      if (p_operation in ('soft_delete_table','set_table_status')
           or (p_operation='upsert_table' and (args->>'p_is_active')::boolean is false))
         and (exists (select 1 from public.table_group_members gm
             where gm.organization_id=org and gm.table_id=target_id)
           or exists (select 1 from public.orders o
             where (o.organization_id,o.restaurant_id,o.branch_id,o.table_id)=(org,restaurant,p_branch_id,target_id)
               and o.deleted_at is null and o.order_type='dine_in'
               and o.status in ('submitted','accepted','preparing','ready','served'))) then
        raise insufficient_privilege;
      end if;
    end;
  end if;

  if p_operation in ('set_floor_element_style','delete_floor_element')
      or (p_operation='upsert_floor_element' and args->>'p_id' is not null) then
    perform 1 from public.table_floor_elements el
      where el.id=(case when p_operation='upsert_floor_element' then args->>'p_id'
                        else args->>'p_element_id' end)::uuid
        and (el.organization_id,el.restaurant_id,el.branch_id)=(org,restaurant,p_branch_id)
        and (p_operation<>'upsert_floor_element' or el.section_id=(args->>'p_section_id')::uuid)
        and el.deleted_at is null for update;
    if not found then raise insufficient_privilege; end if;
  end if;

-- Menu image changes either preserve an existing pointer, clear it, or
  -- bind a fresh original uploaded in this exact owner visit for this item.
  if p_operation='menu_upsert_item' and nullif(btrim(args->>'p_image_path'),'') is not null
     and not exists(
       select 1 from public.menu_items i
       where (i.organization_id,i.restaurant_id,i.id)=(org,restaurant,(args->>'p_id')::uuid)
         and i.deleted_at is null and (i.branch_id is null or i.branch_id=p_branch_id)
         and i.branch_id is not distinct from (args->>'p_branch_id')::uuid
         and (i.image_path=args->>'p_image_path' or exists(
           select 1 from owner_console.menu_image_uploads u
           join storage.objects o on o.bucket_id='menu-images' and o.name=u.object_key
           where (u.visit_id,u.branch_id,u.item_id,u.purpose)=(s.id,p_branch_id,i.id,'original')
             and u.object_key=args->>'p_image_path' and u.expires_at>statement_timestamp()
             and coalesce(o.owner_id,o.owner::text)=auth.uid()::text))
     ) then raise insufficient_privilege; end if;

  if p_operation in ('get_storefront_product_original_v1','register_storefront_product_derivative_v1')
    and not exists(
      select 1 from public.menu_items i
       where (i.organization_id,i.restaurant_id,i.id)=(org,restaurant,(args->>'p_item_id')::uuid)
         and i.deleted_at is null and i.is_active and (i.branch_id is null or i.branch_id=p_branch_id)
    ) then raise insufficient_privilege; end if;
  if p_operation='register_storefront_product_derivative_v1' and args->>'p_treatment'='cutout'
    and not exists(
      select 1 from owner_console.menu_image_uploads u
        join storage.objects o on o.bucket_id='menu-images' and o.name=u.object_key
       where (u.visit_id,u.branch_id,u.item_id,u.purpose)=(s.id,p_branch_id,(args->>'p_item_id')::uuid,'cutout')
         and u.object_key=args->>'p_candidate_key' and u.expires_at>statement_timestamp()
         and coalesce(o.owner_id,o.owner::text)=auth.uid()::text
    ) then raise insufficient_privilege; end if;
  if p_operation in ('get_storefront_product_source_v1','select_storefront_product_derivative_v1',
                     'stage_storefront_product_media_v1','finalize_storefront_product_media_v1')
    and not exists(
      select 1 from app.storefront_product_derivatives d
      join public.menu_items i on (i.organization_id,i.restaurant_id,i.id)=(d.organization_id,d.restaurant_id,d.item_id)
       where (d.organization_id,d.restaurant_id)=(org,restaurant)
         and i.deleted_at is null and i.is_active and (i.branch_id is null or i.branch_id=p_branch_id)
         and d.id=case when p_operation='finalize_storefront_product_media_v1' then
           (select m.product_derivative_id from public.storefront_media m
             where (m.organization_id,m.restaurant_id,m.id)=(org,restaurant,(args->>'p_media_id')::uuid))
           else (args->>'p_derivative_id')::uuid end
         and (exists(select 1 from owner_console.product_publications p
                     where (p.derivative_id,p.visit_id,p.branch_id)=(d.id,s.id,p_branch_id))
              or (p_operation='get_storefront_product_source_v1' and exists(
                    select 1 from app.storefront_product_selections c where c.derivative_id=d.id)))
    ) then raise insufficient_privilege; end if;


  if p_operation='prepare_menu_image_upload' then
    result:=owner_console.prepare_menu_image_upload(org,restaurant,p_branch_id,s.id,args);
  else
    result:=owner_console.dispatch_management(p_operation,args);
  end if;
  if p_operation='register_storefront_product_derivative_v1' and result->>'ok'='true' then
    perform owner_console.bind_product_visit(s.id,p_branch_id,(result->>'derivative_id')::uuid);
  end if;
  -- Never copy names, staff PINs, enrollment codes or settings payloads to
  -- the platform log. Native management audit semantics remain intact.
  perform owner_console.audit(s,'management.'||access_type,jsonb_build_object(
    'branch_id',p_branch_id,'operation',p_operation,'ok',coalesce(result->'ok'='true'::jsonb,false),
    'request_id',case when args->>'p_client_request_id' ~ '^[0-9a-f-]{36}$'
                       then args->>'p_client_request_id' end));
  return result;
end;
$$;

revoke all on all functions in schema owner_console from public,anon,authenticated,service_role;
revoke all on function public.platform_owner_manage(uuid,uuid,text,jsonb) from public,anon,authenticated,service_role;
grant execute on function public.platform_owner_manage(uuid,uuid,text,jsonb) to authenticated;

commit;
