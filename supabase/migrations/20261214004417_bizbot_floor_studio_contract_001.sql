-- BIZBOT-FLOOR-STUDIO-CONTRACT-001 / D-079
-- Optional centimetre plans. A clear retains the revision so that a delayed
-- save cannot resurrect an old plan. No writes to legacy layouts or orders.
begin;

create table app.table_section_plans (
  section_id uuid primary key,
  organization_id uuid not null,
  restaurant_id uuid not null,
  branch_id uuid not null,
  revision integer not null check (revision > 0),
  plan jsonb check (jsonb_typeof(plan) = 'object'),
  updated_at timestamptz not null default now(),
  foreign key (organization_id, restaurant_id, branch_id, section_id)
    references public.table_sections (organization_id, restaurant_id, branch_id, id)
    on delete cascade
);
create index table_section_plans_branch_idx
  on app.table_section_plans (organization_id, restaurant_id, branch_id);
alter table app.table_section_plans enable row level security;
revoke all on app.table_section_plans from public, anon, authenticated, service_role;

-- Closed schema. Each range is inclusive. Missing keys, text-encoded numbers,
-- decimals and additional payload (including live table state) are refused.
create function app.floor_plan_fields(p_body jsonb, p_limits jsonb, p_other text[])
  returns boolean language plpgsql immutable security invoker set search_path = ''
as $$
declare
  k text;
  bounds jsonb;
  n jsonb;
begin
  if jsonb_typeof(p_body) is distinct from 'object' then return false; end if;
  if not (p_body ?& p_other) or
     (p_body - p_other - array(select jsonb_object_keys(p_limits))) <> '{}'::jsonb
    then return false; end if;
  for k, bounds in select * from jsonb_each(p_limits) loop
    n := p_body->k;
    if jsonb_typeof(n) is distinct from 'number' or n::text !~ '^-?[0-9]{1,8}$'
      then return false; end if;
    if (n::text)::int not between (bounds->>0)::int and (bounds->>1)::int
      then return false; end if;
  end loop;
  return true;
end;
$$;

create function app.valid_floor_plan(p jsonb)
  returns boolean language plpgsql immutable security invoker set search_path = ''
as $$
declare
  w int;
  h int;
  base_w int;
  base_h int;
  shape int;
  span_cm int;
  depth_cm int;
  start_cm int;
  item jsonb;
  table_id text;
  x int;
  y int;
  len int;
  thickness int;
begin
  if not app.floor_plan_fields(p,
    '{"v":[1,1],"w":[200,5000],"h":[200,5000],"shape":[0,3],"turn":[0,3],
      "span":[0,5000],"depth":[0,5000],"offset":[0,5000],"floor":[0,11]}',
    array['depth3d','walls','objects','tables'])
    or jsonb_typeof(p->'depth3d') <> 'boolean'
    or jsonb_typeof(p->'walls') <> 'array'
    or jsonb_typeof(p->'objects') <> 'array'
    or jsonb_typeof(p->'tables') <> 'object'
    then return false; end if;
  if jsonb_array_length(p->'walls') > 20 or jsonb_array_length(p->'objects') > 80 or
     (select count(*) from jsonb_object_keys(p->'tables')) > 150
    then return false; end if;

  w := (p->>'w')::int;
  h := (p->>'h')::int;
  if (p->>'turn')::int % 2 = 1 then
    base_w := h; base_h := w;
  else
    base_w := w; base_h := h;
  end if;
  shape := (p->>'shape')::int;
  span_cm := (p->>'span')::int;
  depth_cm := (p->>'depth')::int;
  start_cm := (p->>'offset')::int;
  if shape > 0 and (
    span_cm not between 30 and base_w - 30 or
    depth_cm not between 30 and base_h - 30 or
    (shape = 1 and start_cm <> 0) or
    (shape > 1 and (start_cm < 30 or start_cm + span_cm > base_w - 30)))
    then return false; end if;

  -- Walls use their centre line. Object footprints and collisions are handled
  -- by the common renderer. Parked objects and tables keep the origin (0,0).
  for item in select value from jsonb_array_elements(p->'walls') loop
    if not app.floor_plan_fields(item,
      '{"x":[0,5000],"y":[0,5000],"l":[30,5000],"t":[6,40],"v":[0,1]}', '{}')
      then return false; end if;
    x := (item->>'x')::int; y := (item->>'y')::int;
    len := (item->>'l')::int; thickness := (item->>'t')::int;
    if item->>'v' = '0' then
      if x + len > w or 2 * least(y, h - y) < thickness then return false; end if;
    else
      if y + len > h or 2 * least(x, w - x) < thickness then return false; end if;
    end if;
  end loop;
  for item in select value from jsonb_array_elements(p->'objects') loop
    if not app.floor_plan_fields(item,
      '{"k":[0,30],"x":[0,5000],"y":[0,5000],"rot":[0,3],"z":[50,160],
        "power":[0,100],"tone":[0,2],"angle":[-50,50],"reach":[80,480]}', array['label'])
      then return false; end if;
    if (item->>'x')::int > w or (item->>'y')::int > h
      or jsonb_typeof(item->'label') <> 'string'
      or char_length(item->>'label') > 12 or (item->>'label') ~ '[[:cntrl:]]'
      or (item->>'k' <> '14' and item->>'label' <> '')
      then return false; end if;
  end loop;
  for table_id, item in select * from jsonb_each(p->'tables') loop
    if table_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      or not app.floor_plan_fields(item,
       '{"x":[0,5000],"y":[0,5000],"rot":[0,3],"a":[0,8],"m":[0,11],"chair":[0,3],
         "tint":[0,16777215],"leather":[0,16777215]}', '{}')
      then return false; end if;
    if (item->>'x')::int > w or (item->>'y')::int > h then return false; end if;
  end loop;
  return true;
end;
$$;

create function app.set_table_section_plan(
  p_organization_id uuid, p_client_request_id uuid, p_section_id uuid,
  p_expected_revision integer, p_plan jsonb
) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  v_actor uuid := app.current_app_user_id();
  v_rest uuid;
  v_branch uuid;
  v_rank int;
  v_fp text;
  v_replay jsonb;
  v_result jsonb;
  v_old jsonb;
  v_revision int;
  v_next int;
begin
  if v_actor is null or p_client_request_id is null or p_organization_id is null
    or p_section_id is null or p_expected_revision is null or p_expected_revision < 0
    then raise exception 'invalid section request' using errcode = '42501'; end if;

  select s.restaurant_id, s.branch_id into v_rest, v_branch
    from public.table_sections s
   where s.id = p_section_id and s.organization_id = p_organization_id and s.deleted_at is null;
  v_rank := app.actor_rank_in_scope(p_organization_id, v_rest, v_branch);
  if v_branch is null or coalesce(v_rank,0) = 0 then
    raise exception 'section unavailable' using errcode = '42501';
  end if;
  if v_rank < app.role_rank('manager') then
    perform app.management_audit(p_organization_id, v_rest, v_branch,
      'table_section.plan_denied', null, jsonb_build_object('entity','table_section','id',p_section_id));
    return jsonb_build_object('ok',false,'error','permission_denied','entity','table_section');
  end if;
  if p_plan is not null then
    if octet_length(p_plan::text) > 98304 or not app.valid_floor_plan(p_plan) then
      return jsonb_build_object('ok',false,'error','invalid_plan');
    end if;
  end if;

  -- Serialize edits including competing first writes and concurrent section deletion.
  perform 1 from public.table_sections s
   where s.id = p_section_id and s.organization_id = p_organization_id
     and s.restaurant_id = v_rest and s.branch_id = v_branch and s.deleted_at is null
   for update;
  if not found or coalesce(app.actor_rank_in_scope(p_organization_id,v_rest,v_branch),0)
      < app.role_rank('manager') then
    raise exception 'section unavailable' using errcode = '42501';
  end if;
  v_fp := md5(jsonb_build_object('org',p_organization_id,'section',p_section_id,
    'revision',p_expected_revision,'plan',p_plan)::text);
  v_replay := app.management_idem_check(v_actor,p_client_request_id,'set_table_section_plan',v_fp);
  if v_replay is not null then return v_replay; end if;

  select sp.revision, sp.plan into v_revision, v_old
    from app.table_section_plans sp where sp.section_id = p_section_id;
  v_revision := coalesce(v_revision,0);
  if p_expected_revision <> v_revision then
    return jsonb_build_object('ok',false,'error','conflict','revision',v_revision);
  end if;
  -- Only existing, non-deleted tables belonging to this section may be styled.
  if exists (
    select 1 from jsonb_object_keys(p_plan->'tables') k
    where not exists (
      select 1 from public.tables t
       where t.id = k::uuid and t.section_id = p_section_id and t.deleted_at is null
         and t.organization_id = p_organization_id and t.restaurant_id = v_rest and t.branch_id = v_branch
    )
  ) then return jsonb_build_object('ok',false,'error','invalid_plan'); end if;

  v_next := v_revision + case when v_old is distinct from p_plan then 1 else 0 end;
  v_result := jsonb_build_object('ok',true,'idempotent_replay',false,'entity','table_section',
    'id',p_section_id,'revision',v_next,'action','plan_set');
  v_replay := app.management_claim_request(v_actor,p_client_request_id,'set_table_section_plan',v_fp,v_result);
  if v_replay is not null then return v_replay; end if;
  if v_next = v_revision then return v_result; end if;

  insert into app.table_section_plans
    (section_id, organization_id, restaurant_id, branch_id, revision, plan)
  values
    (p_section_id,p_organization_id,v_rest,v_branch,v_next,p_plan)
  on conflict (section_id) do update
    set plan = excluded.plan, revision = excluded.revision, updated_at = now();
  perform app.management_audit(p_organization_id,v_rest,v_branch,'table_section.plan_set',
    jsonb_build_object('id',p_section_id,'revision',v_revision,'has_plan',v_old is not null),
    jsonb_build_object('id',p_section_id,'revision',v_next,'has_plan',p_plan is not null));
  return v_result;
end;
$$;

create function public.set_table_section_plan(
  p_organization_id uuid, p_client_request_id uuid, p_section_id uuid,
  p_expected_revision integer, p_plan jsonb
) returns jsonb language sql security invoker set search_path = ''
as $$
  select app.set_table_section_plan(p_organization_id,p_client_request_id,p_section_id,p_expected_revision,p_plan);
$$;

-- Project the table IDs from this read, never from another device or from
-- an obsolete plan. Tables can move, be archived or become unavailable.
create function app.project_floor_plan(p_plan jsonb, p_section uuid, p_tables jsonb)
  returns jsonb language sql immutable strict security invoker set search_path = ''
as $$
  select jsonb_set(p_plan,'{tables}',coalesce((
    select jsonb_object_agg(t->>'id', p_plan->'tables'->(t->>'id'))
      from jsonb_array_elements(p_tables) t
     where t->>'section_id' = p_section::text and (p_plan->'tables') ? (t->>'id')
  ),'{}'::jsonb));
$$;

create function app.device_floor_plans(p_org uuid, p_rest uuid, p_branch uuid, p_tables jsonb)
  returns jsonb language sql stable security invoker set search_path = ''
as $$
  select coalesce(jsonb_object_agg(sp.section_id,app.project_floor_plan(sp.plan,sp.section_id,p_tables)),'{}'::jsonb)
    from app.table_section_plans sp
    join public.table_sections s on s.id = sp.section_id and s.deleted_at is null
   where sp.organization_id = p_org and sp.restaurant_id = p_rest and sp.branch_id = p_branch
     and sp.plan is not null
     and exists (select 1 from jsonb_array_elements(p_tables) t where t->>'section_id' = sp.section_id::text);
$$;

revoke all on function app.floor_plan_fields(jsonb,jsonb,text[]),
  app.valid_floor_plan(jsonb), app.project_floor_plan(jsonb,uuid,jsonb),
  app.device_floor_plans(uuid,uuid,uuid,jsonb),
  app.set_table_section_plan(uuid,uuid,uuid,integer,jsonb),
  public.set_table_section_plan(uuid,uuid,uuid,integer,jsonb)
  from public, anon, authenticated, service_role;
grant execute on function app.set_table_section_plan(uuid,uuid,uuid,integer,jsonb),
  public.set_table_section_plan(uuid,uuid,uuid,integer,jsonb) to authenticated;

-- Re-emit only the current private read bodies with additive projections.
-- Keep the public wrappers, device/PIN/session gates, volatility and grants.
CREATE OR REPLACE FUNCTION app.kiosk_tables(p_device_id uuid, p_session_token text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_sid      uuid;
  v_org      uuid;
  v_rest     uuid;
  v_branch   uuid;
  v_tables   jsonb;
  v_elements jsonb;
begin
  select o_session, o_org, o_rest, o_branch
    into v_sid, v_org, v_rest, v_branch
    from app.kiosk_session_context(p_device_id, p_session_token);
  if v_sid is null then
    return jsonb_build_object('ok', false, 'error', 'invalid_session', 'entity', 'kiosk_tables');
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', t.id, 'label', t.label, 'seats', t.seats, 'area', t.area,
           'section_id', t.section_id,
           'section_name', s.name,
           'section_display_order', s.display_order,
           'effective_state', app.table_effective_state(t.status, coalesce(oc.n, 0)),
           -- 118: the SAME saved placement + presentation keys the POS reads
           -- (physical room units; nullable — an unplaced table stays in the
           -- kiosk's list strip). 120: + visual_material.
           -- 121: + section_room_frame_preset (NULL = Standard room).
           'layout_x', t.layout_x,
           'layout_y', t.layout_y,
           'visual_preset', t.visual_preset,
           'visual_material', t.visual_material,
           'section_floor_preset', s.floor_preset,
           'section_room_frame_preset', s.room_frame_preset)
           order by t.label, t.id), '[]'::jsonb)
    into v_tables
    from public.tables t
    left join public.table_sections s
      on s.id = t.section_id and s.organization_id = t.organization_id
     and s.deleted_at is null
    left join (
      select o.table_id, count(*)::int as n
        from public.orders o
        where o.organization_id = v_org
          and o.branch_id       = v_branch
          and o.order_type      = 'dine_in'
          and o.table_id is not null
          and o.deleted_at is null
          and o.status in ('submitted', 'accepted', 'preparing', 'ready', 'served')
        group by o.table_id
    ) oc on oc.table_id = t.id
    where t.organization_id = v_org
      and t.restaurant_id   = v_rest
      and t.branch_id       = v_branch
      and t.is_active
      and t.deleted_at is null;

  -- 118: the branch's live VISUAL fixtures (the pos_tables catalog verbatim —
  -- walls/doors/windows/cashier/plants; decoration only, never a table).
  -- 120: + visual_style.
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', e.id, 'section_id', e.section_id, 'kind', e.kind,
           'layout_x', e.layout_x, 'layout_y', e.layout_y,
           'width_norm', e.width_norm, 'height_norm', e.height_norm,
           'orientation_quarter_turns', e.orientation_quarter_turns,
           'label', e.label,
           'visual_style', e.visual_style)
           order by e.created_at, e.id), '[]'::jsonb)
    into v_elements
    from public.table_floor_elements e
    join public.table_sections s
      on s.id = e.section_id and s.organization_id = e.organization_id
     and s.deleted_at is null
    where e.organization_id = v_org
      and e.restaurant_id   = v_rest
      and e.branch_id       = v_branch
      and e.deleted_at is null;

  return jsonb_build_object(
    'ok', true,
    'entity', 'kiosk_tables',
    'tables', v_tables,
    'floor_elements', v_elements,
    'floor_plans', app.device_floor_plans(v_org, v_rest, v_branch, v_tables),
    'server_ts', now());
end;
$function$;

CREATE OR REPLACE FUNCTION app.list_tables(p_organization_id uuid, p_restaurant_id uuid, p_branch_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_actor uuid := app.current_app_user_id();
  v_rank  integer;
  v_items jsonb;
  v_sections jsonb;
  v_elements jsonb;
begin
  if v_actor is null then
    raise exception 'list_tables: authentication required' using errcode = '42501';
  end if;
  if p_organization_id is null or p_restaurant_id is null then
    raise exception 'list_tables: organization_id and restaurant_id are required' using errcode = '42501';
  end if;

  v_rank := app.actor_read_rank_in_scope(p_organization_id, p_restaurant_id, p_branch_id);
  if v_rank = 0 then
    raise exception 'list_tables: caller has no active membership covering the requested scope' using errcode = '42501';
  end if;
  if v_rank < app.role_rank('manager') then
    return jsonb_build_object('ok', false, 'error', 'permission_denied', 'entity', 'table');
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', t.id, 'label', t.label, 'seats', t.seats, 'area', t.area,
           'status', t.status, 'is_active', t.is_active, 'branch_id', t.branch_id,
           'active_order_count', coalesce(oc.n, 0),
           'effective_state', app.table_effective_state(t.status, coalesce(oc.n, 0)),
           'group_id', gm.group_id,
           'section_id', t.section_id,
           'section_name', s.name,
           'section_display_order', s.display_order,
           'layout_x', t.layout_x,
           'layout_y', t.layout_y,
           -- 118: presentation-only shape key (NULL = classic).
           'visual_preset', t.visual_preset,
           -- 120: presentation-only material key (NULL = Auto).
           'visual_material', t.visual_material)
           order by t.label, t.id), '[]'::jsonb)
    into v_items
    from public.tables t
    left join public.table_group_members gm
      on gm.organization_id = t.organization_id and gm.table_id = t.id
    left join public.table_sections s
      on s.id = t.section_id and s.organization_id = t.organization_id
     and s.deleted_at is null
    left join (
      select o.branch_id, o.table_id, count(*)::int as n
        from public.orders o
        where o.organization_id = p_organization_id
          and (p_branch_id is null or o.branch_id = p_branch_id)
          -- REVIEW CORRECTION (B1): dine-in only — see pos_tables.
          and o.order_type      = 'dine_in'
          and o.table_id is not null
          and o.deleted_at is null
          and o.status in ('submitted', 'accepted', 'preparing', 'ready', 'served')
        group by o.branch_id, o.table_id
    ) oc on oc.table_id = t.id and oc.branch_id = t.branch_id
    where t.organization_id = p_organization_id
      and t.restaurant_id   = p_restaurant_id
      and (p_branch_id is null or t.branch_id = p_branch_id)
      and t.deleted_at is null;

  -- TABLE-FLOOR-LAYOUT-021: the SECTION CATALOG rides along for the dashboard
  -- (empty sections must render as empty canvases; a per-row join cannot list
  -- them). 118: + floor_preset. 121: + room_frame_preset (NULL = Standard).
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', s.id, 'name', s.name, 'display_order', s.display_order,
           'is_active', s.is_active, 'branch_id', s.branch_id,
           'floor_preset', s.floor_preset,
           'room_frame_preset', s.room_frame_preset,
           'floor_plan', app.project_floor_plan(sp.plan,s.id,v_items),
           'floor_plan_revision', coalesce(sp.revision,0))
           order by s.display_order, s.name, s.id), '[]'::jsonb)
    into v_sections
    from public.table_sections s
    left join app.table_section_plans sp on sp.section_id = s.id
      and sp.organization_id = s.organization_id and sp.restaurant_id = s.restaurant_id
      and sp.branch_id = s.branch_id
    where s.organization_id = p_organization_id
      and s.restaurant_id   = p_restaurant_id
      and (p_branch_id is null or s.branch_id = p_branch_id)
      and s.deleted_at is null;

  -- TABLE-FLOOR-MAP-POLISH-027: the FIXTURE CATALOG rides along the same way
  -- (visual-only; the dashboard editor draws + edits them per section).
  -- 120: + visual_style (NULL = the kind's default artwork).
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', e.id, 'section_id', e.section_id, 'kind', e.kind,
           'layout_x', e.layout_x, 'layout_y', e.layout_y,
           'width_norm', e.width_norm, 'height_norm', e.height_norm,
           'orientation_quarter_turns', e.orientation_quarter_turns,
           'label', e.label,
           'visual_style', e.visual_style)
           order by e.created_at, e.id), '[]'::jsonb)
    into v_elements
    from public.table_floor_elements e
    join public.table_sections s
      on s.id = e.section_id and s.organization_id = e.organization_id
     and s.deleted_at is null
    where e.organization_id = p_organization_id
      and e.restaurant_id   = p_restaurant_id
      and (p_branch_id is null or e.branch_id = p_branch_id)
      and e.deleted_at is null;

  return jsonb_build_object('ok', true, 'entity', 'table', 'tables', v_items,
                            'sections', v_sections, 'floor_elements', v_elements);
end;
$function$;

CREATE OR REPLACE FUNCTION app.pos_tables(p_pin_session_id uuid, p_device_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_org        uuid;
  v_rest       uuid;
  v_branch     uuid;
  v_dsid       uuid;
  v_emp        uuid;
  v_membership uuid;
  v_ds_device  uuid;
  v_ds_active  boolean;
  v_ds_revoked timestamptz;
  v_pairing    text;
  v_role       text;
  v_m_status   text;
  v_m_deleted  timestamptz;
  v_tables     jsonb;
  v_elements   jsonb;
  v_kitchen_mode text;  -- STALE-TABLE-ORDER-RECOVERY-001: for kitchen_work_open
begin
  -- (a) PIN session + backing device session/pairing active; device match (A8).
  --     Scope (org/restaurant/branch) + actor + role are derived HERE, never from payload.
  select ps.organization_id, ps.restaurant_id, ps.branch_id, ps.device_session_id,
         ps.employee_profile_id, ps.resolved_membership_id
    into v_org, v_rest, v_branch, v_dsid, v_emp, v_membership
    from public.pin_sessions ps where ps.id = p_pin_session_id;
  if not found then
    raise exception 'pos_tables: PIN session not found' using errcode = '42501';
  end if;
  if not app.is_pin_session_valid(p_pin_session_id) then
    raise exception 'pos_tables: PIN session is not valid (inactive/ended/expired)' using errcode = '42501';
  end if;
  select ds.device_id, ds.is_active, ds.revoked_at, dp.status
    into v_ds_device, v_ds_active, v_ds_revoked, v_pairing
    from public.device_sessions ds join public.device_pairings dp on dp.id = ds.device_pairing_id
    where ds.id = v_dsid;
  if not found or not (v_ds_active and v_ds_revoked is null and v_pairing = 'active') then
    raise exception 'pos_tables: backing device session/pairing is not active' using errcode = '42501';
  end if;
  if v_ds_device <> p_device_id then
    raise exception 'pos_tables: device_id does not match the PIN session device' using errcode = '42501';
  end if;
  select m.role, m.status, m.deleted_at
    into v_role, v_m_status, v_m_deleted
    from public.memberships m where m.id = v_membership and m.organization_id = v_org;
  if not found or v_m_status <> 'active' or v_m_deleted is not null then
    raise exception 'pos_tables: resolved membership is not active' using errcode = '42501';
  end if;

  -- (b) the SESSION branch's live, active tables. Money-free by nature â€” every
  --     PIN role (kitchen included) receives the same rows (no redaction).
  --     RESTAURANT-OPERATIONS-V1-001: active_order_count = DERIVED occupancy.
  --     TABLE-FLOOR-LAYOUT-021: section_id/section_name/section_display_order
  --     + layout_x/layout_y ADDED (all nullable; a legacy row simply carries
  --     nulls and the client keeps its area-text fallback zone). The joined
  --     section is live-only: a tombstoned section can no longer be referenced
  --     (delete detaches), so the join is belt-and-braces.
  --     118: visual_preset + section_floor_preset (nullable presentation keys).
  --     120: visual_material (nullable; NULL = Auto).
  --     121: section_room_frame_preset (nullable; NULL = Standard room).
  -- STALE-TABLE-ORDER-RECOVERY-001: the branch's kitchen workflow mode, read
  -- ONCE; a missing row fails CLOSED to 'kds' (the historical behavior).
  select b.kitchen_workflow_mode into v_kitchen_mode
    from public.branches b
    where b.id = v_branch and b.organization_id = v_org and b.deleted_at is null;
  v_kitchen_mode := coalesce(v_kitchen_mode, 'kds');

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', t.id, 'label', t.label, 'seats', t.seats, 'area', t.area, 'status', t.status,
           'active_order_count', coalesce(oc.n, 0),
           'effective_state', app.table_effective_state(t.status, coalesce(oc.n, 0)),
           'group_id', gm.group_id,
           'section_id', t.section_id,
           'section_name', s.name,
           'section_display_order', s.display_order,
           'layout_x', t.layout_x,
           'layout_y', t.layout_y,
           'visual_preset', t.visual_preset,
           'visual_material', t.visual_material,
           'section_floor_preset', s.floor_preset,
           'section_room_frame_preset', s.room_frame_preset,
           -- STALE-TABLE-ORDER-RECOVERY-001: the SAME rows that make
           -- active_order_count, projected so a cashier can IDENTIFY and OPEN
           -- them. MONEY-FREE on purpose (every PIN role reads pos_tables):
           -- ids/codes/state only; amounts come from pos_order_snapshots.
           'active_orders', coalesce(ao.orders, '[]'::jsonb))
           order by t.label, t.id), '[]'::jsonb)
    into v_tables
    from public.tables t
    left join public.table_group_members gm
      on gm.organization_id = t.organization_id and gm.table_id = t.id
    left join public.table_sections s
      on s.id = t.section_id and s.organization_id = t.organization_id
     and s.deleted_at is null
    left join (
      select o.table_id, count(*)::int as n
        from public.orders o
        where o.organization_id = v_org
          and o.branch_id       = v_branch
          -- REVIEW CORRECTION (B1): only DINE-IN orders occupy a table.
          -- Historical takeaway rows may carry a table_id from the pre-phase
          -- contract; they must never count toward floor occupancy.
          and o.order_type      = 'dine_in'
          and o.table_id is not null
          and o.deleted_at is null
          and o.status in ('submitted', 'accepted', 'preparing', 'ready', 'served')
        group by o.table_id
    ) oc on oc.table_id = t.id
    left join (
      -- STALE-TABLE-ORDER-RECOVERY-001: byte-identical occupancy predicate to
      -- `oc` above (dine-in, table set, live, ACTIVE status; NO age cutoff).
      select o.table_id,
             jsonb_agg(jsonb_build_object(
               'order_id',   o.id,
               'order_code', '#' || upper(right(replace(o.id::text, '-', ''), 6)),
               'status',     o.status,
               'order_type', o.order_type,
               'revision',   o.revision,
               'created_at', to_char(o.created_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
               -- the ONE settlement predicate (never a client flag); the three
               -- honest states owner_active_orders already uses
               'payment_status', case when not (o.grand_total_minor > 0) then 'not_chargeable'
                                      when app.order_is_fully_settled(o.organization_id, o.id) then 'paid'
                                      else 'unpaid' end,
               -- originating shift state (NULL: no shift, e.g. a kiosk order);
               -- record_payment settles under the paying device's CURRENT open
               -- shift, so a closed originating shift never blocks recovery
               -- normalized to the documented tri-state: closed|reconciled -> 'closed';
               -- opening|open|closing -> 'open'; no shift -> null (review: the raw
               -- 5-value enum let a RECONCILED shift silently read as not-closed)
               'shift_status', case when sh.status in ('closed', 'reconciled') then 'closed'
                                    when sh.status is null then null
                                    else 'open' end,
               -- is the kitchen still holding this order? kds mode: any
               -- in-progress status is a live KDS ticket; any mode: an
               -- unresolved print dispatch or a service round not yet served
               'kitchen_work_open',
                 (v_kitchen_mode = 'kds' and o.status in ('submitted', 'accepted', 'preparing', 'ready'))
                 or exists (select 1 from public.kitchen_print_dispatches k
                             where k.organization_id = o.organization_id and k.order_id = o.id
                               and k.completed_at is null and k.superseded_by_dispatch_id is null)
                 or exists (select 1 from public.order_service_rounds r
                             where r.organization_id = o.organization_id and r.order_id = o.id
                               and r.deleted_at is null and r.status not in ('served', 'voided')))
               order by o.created_at, o.id) as orders
        from public.orders o
        left join public.shifts sh
          on sh.organization_id = o.organization_id and sh.id = o.shift_id
        where o.organization_id = v_org
          and o.branch_id       = v_branch
          and o.order_type      = 'dine_in'
          and o.table_id is not null
          and o.deleted_at is null
          and o.status in ('submitted', 'accepted', 'preparing', 'ready', 'served')
        group by o.table_id
    ) ao on ao.table_id = t.id
    where t.organization_id = v_org
      and t.restaurant_id   = v_rest
      and t.branch_id       = v_branch
      and t.is_active
      and t.deleted_at is null;

  -- TABLE-FLOOR-MAP-POLISH-027: the branch's live fixtures ride along as a
  -- CATALOG array (visual-only; money-free; same rows for every PIN role).
  -- Live-section join is belt-and-braces: section delete tombstones fixtures.
  -- 120: + visual_style.
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', e.id, 'section_id', e.section_id, 'kind', e.kind,
           'layout_x', e.layout_x, 'layout_y', e.layout_y,
           'width_norm', e.width_norm, 'height_norm', e.height_norm,
           'orientation_quarter_turns', e.orientation_quarter_turns,
           'label', e.label,
           'visual_style', e.visual_style)
           order by e.created_at, e.id), '[]'::jsonb)
    into v_elements
    from public.table_floor_elements e
    join public.table_sections s
      on s.id = e.section_id and s.organization_id = e.organization_id
     and s.deleted_at is null
    where e.organization_id = v_org
      and e.restaurant_id   = v_rest
      and e.branch_id       = v_branch
      and e.deleted_at is null;

  return jsonb_build_object(
    'ok', true,
    'entity', 'tables',
    'tables', v_tables,
    'floor_elements', v_elements,
    'floor_plans', app.device_floor_plans(v_org, v_rest, v_branch, v_tables),
    'server_ts', now());
end;
$function$;

commit;
