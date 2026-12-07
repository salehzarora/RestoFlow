-- POS-CUSTOMER-DIRECTORY-API-001. Derive visits from committed order snapshots.
-- A correction adds aliases in this private directory; historical receipts stay intact.
set local lock_timeout='2s';
create table app.pos_customer_edits (
  restaurant_id uuid not null references public.restaurants(id),
  id uuid not null,
  name text not null,
  phone text,
  revision integer not null check (revision > 0),
  primary key (restaurant_id, id)
);
create table app.pos_customer_aliases (
  restaurant_id uuid not null,
  source_id uuid not null,
  customer_id uuid not null,
  primary key (restaurant_id, source_id),
  foreign key (restaurant_id, customer_id) references app.pos_customer_edits(restaurant_id, id)
);
create index pos_customer_alias_target on app.pos_customer_aliases(restaurant_id, customer_id);
alter table app.pos_customer_edits enable row level security;
alter table app.pos_customer_edits force row level security;
alter table app.pos_customer_aliases enable row level security;
alter table app.pos_customer_aliases force row level security;
revoke all on app.pos_customer_edits, app.pos_customer_aliases from public, anon, authenticated, service_role;

-- Hash an unambiguous length-prefixed normalized pair. Blank phone is its own
-- identity: an order with only a name cannot establish which namesake placed it.
create function app.pos_customer_source_id(p_rest uuid, p_name text, p_phone text)
returns uuid immutable parallel safe language sql set search_path = '' as $$
  select left(encode(sha256(convert_to(p_rest::text || ':' || length(n)::text ||
      ':' || n || ':' || coalesce(app.pos_contact_phone_key(p_phone), ''), 'UTF8')), 'hex'),32)::uuid
    from (select app.pos_contact_name_key(p_name) as n) normalized;
$$;
-- Private snapshots make reads fast for established restaurants and retain an
-- accepted identity after cancellation. There are no triggers on payment or
-- settlement. Counts and contents always come from canonical orders.
create table app.pos_customer_order_contacts (
  order_id uuid primary key,organization_id uuid not null,restaurant_id uuid not null,branch_id uuid not null,
  created_at timestamptz not null,source_id uuid not null,original_name text not null,original_phone text,
  name_key text collate "C" generated always as (app.pos_contact_name_key(original_name)) stored,
  phone_key text collate "C" generated always as (app.pos_contact_phone_key(original_phone)) stored,
  foreign key (organization_id,restaurant_id,branch_id) references public.branches(organization_id,restaurant_id,id)
);
create index pos_customer_order_source on app.pos_customer_order_contacts(restaurant_id,source_id,created_at desc,order_id desc);
create index pos_customer_order_name on app.pos_customer_order_contacts(restaurant_id,name_key);
create index pos_customer_order_phone on app.pos_customer_order_contacts(restaurant_id,phone_key);

create table app.pos_customer_retained_names (
  organization_id uuid not null,restaurant_id uuid not null,source_id uuid not null,original_name text not null,original_phone text,
  name_key text collate "C" generated always as (app.pos_contact_name_key(original_name)) stored,
  phone_key text collate "C" generated always as (app.pos_contact_phone_key(original_phone)) stored,
  primary key (restaurant_id,source_id),foreign key(organization_id,restaurant_id) references public.restaurants(organization_id,id)
);
alter table app.pos_customer_order_contacts enable row level security;
alter table app.pos_customer_order_contacts force row level security;
alter table app.pos_customer_retained_names enable row level security;
alter table app.pos_customer_retained_names force row level security;
revoke all on app.pos_customer_order_contacts,app.pos_customer_retained_names from public,anon,authenticated,service_role;

insert into app.pos_customer_retained_names(organization_id,restaurant_id,source_id,original_name,original_phone)
select distinct on (c.restaurant_id,source_id) c.organization_id,c.restaurant_id,
       app.pos_customer_source_id(c.restaurant_id,c.display_name,c.display_phone) as source_id,c.display_name,c.display_phone
from app.pos_customer_contacts c order by c.restaurant_id,source_id,c.branch_id;

create function app.pos_customer_capture_order()
returns trigger language plpgsql security definer set search_path='' set lock_timeout='100ms' as $$
begin
  insert into app.pos_customer_order_contacts as contact
    (order_id,organization_id,restaurant_id,branch_id,created_at,source_id,original_name,original_phone)
    select o.id,o.organization_id,o.restaurant_id,o.branch_id,o.created_at,
           app.pos_customer_source_id(o.restaurant_id,o.customer_name,o.customer_phone),o.customer_name,o.customer_phone
    from public.orders o where o.id=new.id and o.status<>'draft' and o.deleted_at is null
      and o.customer_name ~ '[^[:space:]]'
    on conflict(order_id) do update set source_id=excluded.source_id,
      original_name=excluded.original_name,original_phone=excluded.original_phone
    where (contact.original_name,contact.original_phone) is distinct from (excluded.original_name,excluded.original_phone);
  return null;
exception when others then
  -- The read-through below also covers historical or temporarily unavailable writes.
  raise warning 'Customer directory capture skipped (SQLSTATE %)',sqlstate;
  return null;
end;
$$;
revoke all on function app.pos_customer_capture_order() from public,anon,authenticated,service_role;
-- Name and phone may be stamped separately in one sale. Read the *final* order,
-- so an intermediate name-only stamp does not create a second identity.
create constraint trigger pos_directory_after_order_contact
after insert or update of customer_name,customer_phone on public.orders
deferrable initially deferred for each row when (new.customer_name is not null)
execute function app.pos_customer_capture_order();
create constraint trigger pos_directory_after_draft_submit
after update of status on public.orders deferrable initially deferred for each row
when (old.status='draft' and new.status<>'draft' and new.customer_name is not null)
execute function app.pos_customer_capture_order();

insert into app.pos_customer_order_contacts
  (order_id,organization_id,restaurant_id,branch_id,created_at,source_id,original_name,original_phone)
select o.id,o.organization_id,o.restaurant_id,o.branch_id,o.created_at,
  app.pos_customer_source_id(o.restaurant_id,o.customer_name,o.customer_phone),o.customer_name,o.customer_phone
from public.orders o where o.status<>'draft' and o.deleted_at is null and o.customer_name ~ '[^[:space:]]';

create function app.pos_customer_directory_actor(p_pin_session_id uuid)
returns table (org uuid, rest uuid, station_branch uuid, permitted_branch uuid, employee uuid, device uuid)
language plpgsql stable set search_path = '' as $$
begin
  return query
  select ps.organization_id, ps.restaurant_id, ps.branch_id,
         coalesce(m.branch_id,ep.branch_id), ep.id, ds.device_id
    from public.pin_sessions ps
    join public.device_sessions ds on ds.id = ps.device_session_id
    join public.device_pairings dp on dp.id = ds.device_pairing_id
    join public.devices d on d.id = ds.device_id
    join public.employee_profiles ep on ep.id = ps.employee_profile_id
    join public.memberships m on m.id = ps.resolved_membership_id
    join public.branches b on b.id = ps.branch_id
    join public.restaurants r on r.id = ps.restaurant_id
    join public.organizations org on org.id = ps.organization_id
   where ps.id = p_pin_session_id and ds.auth_user_id = (select auth.uid())
     and (ps.organization_id, ps.restaurant_id, ps.branch_id)
       = (ds.organization_id, ds.restaurant_id, ds.branch_id)
     and app.is_pin_session_valid(ps.id)
     and ds.is_active and ds.revoked_at is null and (ds.expires_at is null or ds.expires_at > now())
     and dp.status = 'active' and dp.deleted_at is null and dp.revoked_at is null
     and d.id = dp.device_id and d.branch_id = ps.branch_id
     and b.restaurant_id = r.id and r.organization_id = org.id
     and d.is_active and d.deleted_at is null and d.device_type = 'pos'
     and org.status = 'active' and org.deleted_at is null and r.status = 'active' and r.deleted_at is null
     and b.status = 'active' and b.deleted_at is null
     and ep.organization_id = ps.organization_id and ep.employment_status = 'active' and ep.deleted_at is null
     and (ep.restaurant_id is null or ep.restaurant_id = ps.restaurant_id)
     and (ep.branch_id is null or ep.branch_id = ps.branch_id)
     and m.organization_id = ps.organization_id and m.status = 'active' and m.deleted_at is null
     and (m.restaurant_id is null or m.restaurant_id = ps.restaurant_id)
     and (m.branch_id is null or m.branch_id = ps.branch_id)
     and m.role in ('cashier', 'manager', 'restaurant_owner', 'org_owner')
     and (ep.membership_id = m.id or (
       ep.membership_id is null and ep.app_user_id = m.app_user_id and not exists (
         select 1 from public.memberships other
          where other.organization_id = m.organization_id and other.app_user_id = m.app_user_id
            and other.status = 'active' and other.deleted_at is null and other.id <> m.id
       )
     ));
  if not found then raise insufficient_privilege using message = 'Invalid POS staff session'; end if;
end;
$$;

-- Compute missing identities only AFTER the indexed equality check. The SQL
-- function's local search path keeps a caller's prefix predicate from being
-- pushed inside the anti-join and normalizing every order on every keystroke.
create function app.pos_customer_uncaptured(p_rest uuid)
returns table (branch_id uuid,order_id uuid,created_at timestamptz,original_name text,original_phone text,
               source_id uuid,name_key text,phone_key text,is_purchase boolean)
language sql stable set search_path='' rows 10 as $$
  select u.branch_id,u.id,u.created_at,u.customer_name,u.customer_phone,
    app.pos_customer_source_id(p_rest,u.customer_name,u.customer_phone),
    app.pos_contact_name_key(u.customer_name),app.pos_contact_phone_key(u.customer_phone),
    u.status not in ('cancelled','voided')
  from (
    select o.branch_id,o.id,o.created_at,o.customer_name,o.customer_phone,o.status
    from public.orders o
    where o.restaurant_id=p_rest and o.status<>'draft' and o.deleted_at is null and o.customer_name is not null
      and not exists (select 1 from app.pos_customer_order_contacts s where s.order_id=o.id and s.restaurant_id=p_rest
        and (s.original_name,s.original_phone) is not distinct from (o.customer_name,o.customer_phone))
    offset 0
  ) u where u.customer_name ~ '[^[:space:]]';
$$;
revoke all on function app.pos_customer_uncaptured(uuid) from public,anon,authenticated,service_role;

create view app.pos_customer_directory_orders with (security_invoker=true) as
select s.organization_id,s.restaurant_id,s.branch_id,s.order_id,s.created_at,s.original_name,s.original_phone,
       s.source_id,s.name_key,s.phone_key,
       (o.id is not null and o.deleted_at is null and o.status not in ('draft','cancelled','voided')) as is_purchase
from app.pos_customer_order_contacts s
left join public.orders o on o.id=s.order_id and o.organization_id=s.organization_id and o.restaurant_id=s.restaurant_id
where o.id is null or o.deleted_at is not null or o.customer_name is null
   or (s.original_name,s.original_phone) is not distinct from (o.customer_name,o.customer_phone)
union all
-- Recover a missing or stale projection from the real order, even inside the
-- submitting transaction before the deferred trigger runs. No retry job is required.
select r.organization_id,r.id,u.* from public.restaurants r
cross join lateral app.pos_customer_uncaptured(r.id) u;
revoke all on app.pos_customer_directory_orders from public, anon, authenticated, service_role;

create view app.pos_customer_directory_entries with (security_invoker=true) as
select f.* from app.pos_customer_directory_orders f
union all
select h.organization_id,h.restaurant_id,null::uuid,null::uuid,null::timestamptz,h.original_name,h.original_phone,
       h.source_id,h.name_key,h.phone_key,false from app.pos_customer_retained_names h
union all
select r.organization_id,e.restaurant_id,null::uuid,null::uuid,null::timestamptz,e.name,e.phone,e.id,
       app.pos_contact_name_key(e.name),app.pos_contact_phone_key(e.phone),false
from app.pos_customer_edits e join public.restaurants r on r.id=e.restaurant_id;
revoke all on app.pos_customer_directory_entries from public,anon,authenticated,service_role;

create function app.pos_customer_directory(p_pin_session_id uuid, p_query text, p_cursor jsonb, p_limit integer)
returns jsonb language plpgsql stable security definer set search_path = ''
set plan_cache_mode='force_custom_plan' as $$
declare
  actor record;
  phrase text := app.pos_contact_name_key(coalesce(p_query,''));
  digits text := app.pos_contact_phone_key(coalesce(p_query,''));
  found_page jsonb;
begin
  select * into strict actor from app.pos_customer_directory_actor(p_pin_session_id);
  if length(coalesce(p_query,'')) > 80 or p_limit is null or p_limit not between 1 and 50 then
    raise invalid_parameter_value using message = 'Invalid directory query';
  end if;
  -- Prefixes are literal; every query and ordering key is scoped to this restaurant.
  -- Restaurant contacts are shared, but counts/dates only describe orders this employee may read.
  with candidates as (
    select o.source_id as id,o.branch_id,o.created_at,o.is_purchase,o.original_name as name,o.original_phone as phone,
           o.name_key,o.phone_key
      from app.pos_customer_directory_entries o
     where o.organization_id=actor.org and o.restaurant_id=actor.rest
       and (phrase='' or starts_with(o.name_key collate "C",phrase)
         or (digits ~ '^[0-9]+$' and starts_with(o.phone_key collate "C",digits)))
       and not exists (select 1 from app.pos_customer_aliases a where a.restaurant_id=o.restaurant_id and a.source_id=o.source_id)
    union all
    select e.id,o.branch_id,o.created_at,o.is_purchase,e.name,e.phone,
           app.pos_contact_name_key(e.name), app.pos_contact_phone_key(e.phone)
      from app.pos_customer_edits e
      join app.pos_customer_aliases a on a.restaurant_id=e.restaurant_id and a.customer_id=e.id
      join app.pos_customer_directory_entries o on o.restaurant_id=a.restaurant_id and o.source_id=a.source_id
     where e.restaurant_id=actor.rest and o.organization_id=actor.org
       and (phrase='' or starts_with(app.pos_contact_name_key(e.name),phrase)
         or (digits ~ '^[0-9]+$' and starts_with(app.pos_contact_phone_key(e.phone),digits)))
  ), grouped as (
    select c.id,min(c.name collate "C") as name,min(c.phone collate "C") as phone,
      max(case when phrase<>'' and (c.name_key=phrase or c.phone_key=digits) then 1 else 0 end) as exact,
      count(*) filter (where c.is_purchase and (actor.permitted_branch is null or c.branch_id=actor.permitted_branch)) as order_count,
      max(c.created_at) filter (where c.is_purchase and (actor.permitted_branch is null or c.branch_id=actor.permitted_branch)) as last_order_at
    from candidates c
    group by c.id
  ), ranked as (
    select g.*,coalesce(e.revision,0) as revision
      from grouped g left join app.pos_customer_edits e on e.restaurant_id=actor.rest and e.id=g.id
  ), page as (
    select r.*,jsonb_build_object('exact',exact,'count',order_count,'at',last_order_at,'id',id) as cursor_key
      from ranked r
     where p_cursor is null or (exact,order_count,coalesce(last_order_at,'-infinity'::timestamptz),id)
       < ((p_cursor->>'exact')::integer,(p_cursor->>'count')::bigint,
          coalesce((p_cursor->>'at')::timestamptz,'-infinity'::timestamptz),(p_cursor->>'id')::uuid)
     order by exact desc,order_count desc,last_order_at desc nulls last,id desc limit p_limit+1
  ), numbered as (
    select p.*,row_number() over (order by exact desc,order_count desc,last_order_at desc nulls last,id desc) as n from page p
  )
  select jsonb_build_object('rows',coalesce(jsonb_agg(to_jsonb(x)-'exact'-'cursor_key'-'n' order by n)
      filter (where n<=p_limit),'[]'::jsonb),
      'next_cursor',case when count(*)>p_limit then (jsonb_agg(cursor_key order by n)->(p_limit-1)) end)
    into found_page from numbered x;
  return found_page;
end;
$$;

-- Membership in a profile is always resolved on the server. This helper only
-- runs inside the three authenticated entry points; callers cannot supply a restaurant.
create function app.pos_customer_sources(p_rest uuid, p_id uuid)
returns setof uuid language sql stable set search_path='' as $$
  select p_id where not exists (
    select 1 from app.pos_customer_aliases a where a.restaurant_id=p_rest and a.source_id=p_id)
  union all
  select a.source_id from app.pos_customer_aliases a where a.restaurant_id=p_rest and a.customer_id=p_id;
$$;

create function app.pos_customer_history(p_pin_session_id uuid,p_customer_id uuid,p_cursor jsonb,p_limit integer)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare
  actor record;
  found_page jsonb;
begin
  select * into strict actor from app.pos_customer_directory_actor(p_pin_session_id);
  if p_limit is null or p_limit not between 1 and 50 then
    raise invalid_parameter_value using message='Invalid history page';
  end if;
  if not exists (select 1 from app.pos_customer_directory_entries o
    where o.restaurant_id=actor.rest and o.organization_id=actor.org
      and o.source_id in (select app.pos_customer_sources(actor.rest,p_customer_id))) then
    raise no_data_found using message='Customer unavailable';
  end if;
  with page as (
    select f.order_id, f.created_at from app.pos_customer_directory_orders f
    where f.restaurant_id=actor.rest and f.organization_id=actor.org and f.is_purchase
      and (actor.permitted_branch is null or f.branch_id=actor.permitted_branch)
      and f.source_id in (select app.pos_customer_sources(actor.rest,p_customer_id))
      and (p_cursor is null or (f.created_at,f.order_id) < ((p_cursor->>'at')::timestamptz,(p_cursor->>'id')::uuid))
    order by f.created_at desc,f.order_id desc limit p_limit+1
  ), visible as (
    select p.*,row_number() over (order by p.created_at desc,p.order_id desc) as n from page p
  ), details as (
    select v.n,jsonb_build_object('order_id',o.id,'order_code','#'||upper(right(replace(o.id::text,'-',''),6)),
        'created_at',o.created_at,'status',o.status,'order_type',o.order_type,'grand_total_minor',o.grand_total_minor,
        'currency_code',o.currency_code,'items',coalesce(items.rows,'[]'::jsonb)) as row
      from visible v join public.orders o on o.id=v.order_id and o.organization_id=actor.org and o.restaurant_id=actor.rest
      left join lateral (
        select jsonb_agg(jsonb_build_object('name',i.menu_item_name_snapshot,'quantity',i.quantity,
                   'note',i.notes,'modifiers',coalesce(modifiers.rows,'[]'::jsonb))
                   order by i.category_display_order_snapshot,i.item_display_order_snapshot,i.line_position,i.created_at,i.id) as rows
          from public.order_items i
          left join lateral (
            select jsonb_agg(jsonb_build_object('name',coalesce(m.option_name_snapshot,m.modifier_name_snapshot),'quantity',m.quantity)
                     order by m.modifier_group_display_order_snapshot,m.modifier_option_display_order_snapshot,m.line_position,m.id) as rows
              from public.order_item_modifiers m
             where m.organization_id=i.organization_id and m.order_item_id=i.id and m.deleted_at is null
          ) modifiers on true
         where i.organization_id=o.organization_id and i.order_id=o.id and i.deleted_at is null and i.status not in ('voided','cancelled')
      ) items on true
    where v.n<=p_limit
  )
  select jsonb_build_object('rows',coalesce((select jsonb_agg(row order by n) from details),'[]'::jsonb),
      'next_cursor',(select jsonb_build_object('at',v.created_at,'id',v.order_id) from visible v
                     where n=p_limit and exists(select 1 from visible more where more.n>p_limit)))
    into found_page;
  return found_page;
end;
$$;

create function app.pos_customer_update(p_pin_session_id uuid,p_customer_id uuid,p_expected_revision integer,p_name text,p_phone text)
returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare
  actor record;
  clean_name text := btrim(regexp_replace(p_name,'[[:space:]]+',' ','g'));
  clean_phone text := nullif(btrim(translate(p_phone,'٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹','01234567890123456789')),'');
  prior_name text;
  prior_phone text;
  prior_revision integer;
  target_id uuid;
begin
  select * into strict actor from app.pos_customer_directory_actor(p_pin_session_id);
  if clean_name is null or length(clean_name) not between 1 and 80 or clean_name ~ '[[:cntrl:]]'
     or (clean_phone is not null and not app.is_valid_customer_phone(clean_phone))
     or p_expected_revision is null or p_expected_revision<0 then
    raise invalid_parameter_value using message='Invalid contact';
  end if;
  -- Only concurrent directory edits for this restaurant serialize. This lock
  -- is never taken by order, payment, printing, or synchronization writers.
  perform pg_advisory_xact_lock(hashtextextended('pos-directory:'||actor.rest::text,0));
  select min(f.original_name collate "C"),min(f.original_phone collate "C") into prior_name,prior_phone
    from app.pos_customer_directory_entries f where f.organization_id=actor.org and f.restaurant_id=actor.rest
      and f.source_id in (select app.pos_customer_sources(actor.rest,p_customer_id));
  if prior_name is null then raise no_data_found using message='Customer unavailable'; end if;
  if exists (select 1 from app.pos_customer_edits where restaurant_id=actor.rest and id=p_customer_id) then
    select name,phone,revision into prior_name,prior_phone,prior_revision
      from app.pos_customer_edits where restaurant_id=actor.rest and id=p_customer_id;
  else prior_revision:=0;
  end if;
  if (prior_name,prior_phone) is not distinct from (clean_name,clean_phone) then
    return jsonb_build_object('ok',true,'revision',prior_revision);
  end if;
  if p_expected_revision<>prior_revision then
    raise serialization_failure using message='Contact changed; reload';
  end if;
  target_id:=app.pos_customer_source_id(actor.rest,clean_name,clean_phone);
  if exists (select 1 from app.pos_customer_aliases a where a.restaurant_id=actor.rest
          and a.source_id=target_id and a.customer_id<>p_customer_id)
     or (target_id<>p_customer_id and exists(select 1 from app.pos_customer_directory_entries f
        where f.restaurant_id=actor.rest and f.organization_id=actor.org and f.source_id=target_id)
        and not exists (select 1 from app.pos_customer_aliases a where a.restaurant_id=actor.rest
          and a.source_id=target_id and a.customer_id=p_customer_id)) then
    raise unique_violation using message='This name and phone are already assigned';
  end if;
  insert into app.pos_customer_edits (restaurant_id,id,name,phone,revision)
    values (actor.rest,p_customer_id,clean_name,clean_phone,prior_revision+1)
    on conflict (restaurant_id,id) do update set name=excluded.name,phone=excluded.phone,revision=excluded.revision;
  insert into app.pos_customer_aliases (restaurant_id,source_id,customer_id)
    select actor.rest,source_id,p_customer_id from (select p_customer_id as source_id union select target_id) keys
    on conflict (restaurant_id,source_id) do nothing;
  insert into public.audit_events (organization_id,restaurant_id,branch_id,actor_employee_profile_id,device_id,action,new_values)
    values (actor.org,actor.rest,actor.station_branch,actor.employee,actor.device,'pos.customer.update',
            jsonb_build_object('customer_id',p_customer_id,'revision',prior_revision+1));
  return jsonb_build_object('ok',true,'revision',prior_revision+1);
end;
$$;

create function public.pos_customer_directory(p_pin_session_id uuid,p_query text default '',p_cursor jsonb default null,p_limit integer default 25)
returns jsonb language sql stable security invoker set search_path='' as $$
  select app.pos_customer_directory(p_pin_session_id,p_query,p_cursor,p_limit);
$$;
create function public.pos_customer_history(p_pin_session_id uuid,p_customer_id uuid,p_cursor jsonb default null,p_limit integer default 25)
returns jsonb language sql stable security invoker set search_path='' as $$
  select app.pos_customer_history(p_pin_session_id,p_customer_id,p_cursor,p_limit);
$$;
create function public.pos_customer_update(p_pin_session_id uuid,p_customer_id uuid,p_expected_revision integer,p_name text,p_phone text)
returns jsonb language sql volatile security invoker set search_path='' as $$
  select app.pos_customer_update(p_pin_session_id,p_customer_id,p_expected_revision,p_name,p_phone);
$$;

revoke all on function app.pos_customer_source_id(uuid,text,text), app.pos_customer_directory_actor(uuid),
  app.pos_customer_sources(uuid,uuid),app.pos_customer_directory(uuid,text,jsonb,integer),app.pos_customer_history(uuid,uuid,jsonb,integer),
  app.pos_customer_update(uuid,uuid,integer,text,text),public.pos_customer_directory(uuid,text,jsonb,integer),
  public.pos_customer_history(uuid,uuid,jsonb,integer),public.pos_customer_update(uuid,uuid,integer,text,text)
  from public, anon, authenticated, service_role;
grant execute on function app.pos_customer_directory(uuid,text,jsonb,integer),app.pos_customer_history(uuid,uuid,jsonb,integer),
  app.pos_customer_update(uuid,uuid,integer,text,text),public.pos_customer_directory(uuid,text,jsonb,integer),
  public.pos_customer_history(uuid,uuid,jsonb,integer),public.pos_customer_update(uuid,uuid,integer,text,text) to authenticated;
