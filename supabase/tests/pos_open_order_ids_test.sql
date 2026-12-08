-- BIZBOT-POS-OPEN-SYNC-001. Same branch across tills, after the recent history
-- window, across multiple pages, and with the actual authenticated device role.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = extensions, public, pg_catalog;
select no_plan();

create function pg_temp.fixture_id(label text) returns uuid language sql immutable as $$
  select md5('pos-open-sync-test/' || label)::uuid;
$$;
create temp table tills as
select name, kind, staff_role,
  pg_temp.fixture_id('org/' || tenant) as org,
  pg_temp.fixture_id('restaurant/' || restaurant) as rest,
  pg_temp.fixture_id('branch/' || branch) as branch,
  pg_temp.fixture_id('device/' || name) as device,
  pg_temp.fixture_id('pairing/' || name) as pairing,
  pg_temp.fixture_id('session/' || name) as session,
  pg_temp.fixture_id('principal/' || name) as principal,
  pg_temp.fixture_id('user/' || name) as app_user,
  pg_temp.fixture_id('member/' || name) as member,
  pg_temp.fixture_id('employee/' || name) as employee,
  pg_temp.fixture_id('pin/' || name) as pin
from (values
  ('first',   'a', 'a1', 'a1-north', 'pos', 'cashier'),
  ('second',  'a', 'a1', 'a1-north', 'pos', 'cashier'),
  ('south',   'a', 'a1', 'a1-south', 'pos', 'cashier'),
  ('sibling', 'a', 'a2', 'a2-north', 'pos', 'cashier'),
  ('other',   'b', 'b1', 'b1-north', 'pos', 'cashier'),
  ('kds',     'a', 'a1', 'a1-north', 'kds', 'cashier'),
  ('kitchen', 'a', 'a1', 'a1-north', 'pos', 'kitchen_staff')
) f(name,tenant,restaurant,branch,kind,staff_role);
grant select on tills to authenticated;
insert into organizations(id,name,slug,default_currency)
  select distinct org,'Open orders test','open-sync-' || org,'ILS' from tills;
insert into restaurants(id,organization_id,name)
  select distinct rest,org,'Synthetic Restaurant' from tills;
insert into branches(id,organization_id,restaurant_id,name)
  select distinct branch,org,rest,'Synthetic Branch' from tills;
insert into devices(id,organization_id,restaurant_id,branch_id,device_type)
  select device,org,rest,branch,kind from tills;
insert into device_pairings(id,organization_id,restaurant_id,branch_id,device_id,status)
  select pairing,org,rest,branch,device,'active' from tills;
insert into device_sessions(id,organization_id,restaurant_id,branch_id,device_id,device_pairing_id,auth_user_id,expires_at)
  select session,org,rest,branch,device,pairing,principal,now()+interval '3 hours' from tills;
insert into app_users(id,email)
  select app_user,name || '@open-sync.example.test' from tills;
insert into memberships(id,organization_id,restaurant_id,branch_id,app_user_id,role,permissions)
  select member,org,rest,branch,app_user,staff_role,'{"void_order":false}'::jsonb from tills;
insert into employee_profiles(id,organization_id,restaurant_id,branch_id,app_user_id,membership_id,display_name)
  select employee,org,rest,branch,app_user,member,name from tills;
insert into pin_sessions(id,organization_id,restaurant_id,branch_id,device_session_id,employee_profile_id,resolved_membership_id,expires_at)
  select pin,org,rest,branch,session,employee,member,now()+interval '2 hours' from tills;

-- 205 open POS orders on one till, with five statuses, dated well before the
-- second till's pairing. Newer completed, voided, and soft-deleted records
-- must never displace them. Neighboring scopes each have a separate open row.
create temp table samples as
select 'first'::text as till, 'open-' || n as label,
       (array['submitted','accepted','preparing','ready','served'])[(n % 5)+1] as status,
       case when n % 2=0 then 'takeaway' else 'dine_in' end as order_type,
       now()-interval '40 days' as created, null::timestamptz as deleted, true as expected
  from generate_series(1,205) n
union all
select 'first','closed-' || n,'completed','takeaway',now(),null,false from generate_series(1,55) n
union all select 'first','void','voided','takeaway',now(),null,false
union all select 'first','deleted','submitted','takeaway',now(),now(),false
union all select name,'other-' || name,'submitted','takeaway',now(),null,false
  from tills where name in ('south','sibling','other');
insert into orders(id,organization_id,restaurant_id,branch_id,device_id,pin_session_id,
                   opened_by_employee_profile_id,resolved_membership_id,order_type,status,
                   currency_code,subtotal_minor,grand_total_minor,local_operation_id,created_at,deleted_at)
  select pg_temp.fixture_id(s.label),t.org,t.rest,t.branch,t.device,t.pin,t.employee,t.member,
         s.order_type,s.status,'ILS',700,700,s.label,s.created,s.deleted
    from samples s join tills t on t.name=s.till;
grant select on samples to authenticated;
create function pg_temp.use_till(till text) returns void language sql as $$
  select set_config('request.jwt.claim.sub',principal::text,true) from tills where name=till;
$$;
create function pg_temp.page(till text, after_id uuid default null, page_size integer default 100) returns jsonb language sql as $$
  select public.pos_open_order_ids(pin,device,after_id,page_size) from tills where name=till;
$$;

select ok(not has_function_privilege('anon','public.pos_open_order_ids(uuid,uuid,uuid,integer)','EXECUTE')
       and not has_function_privilege('anon','app.pos_open_order_ids(uuid,uuid,uuid,integer)','EXECUTE'),
  'anonymous API role cannot execute public or private function');
set local role authenticated;
select pg_temp.use_till('first');
create temp table pages(n int primary key, payload jsonb);
insert into pages values (1,pg_temp.page('first'));
insert into pages select 2,pg_temp.page('first',(payload->>'next_after_id')::uuid) from pages where n=1;
insert into pages select 3,pg_temp.page('first',(payload->>'next_after_id')::uuid) from pages where n=2;
select is((select array_agg(jsonb_array_length(payload->'order_ids') order by n) from pages),
          array[100,100,5], 'same ordinary cashier drains 205 old active orders over three pages');
select is((select array_agg((payload->>'has_more')::boolean order by n) from pages),
          array[true,true,false], 'only non-final pages report more');
select is((select jsonb_agg(id order by n,ord) from pages
           cross join lateral jsonb_array_elements(payload->'order_ids') with ordinality item(id,ord)),
          (select jsonb_agg(pg_temp.fixture_id(label) order by pg_temp.fixture_id(label)) from samples where expected),
          'UUID cursor returns every expected open ID exactly once and no closed, deleted or out-of-scope rows');
select ok((select bool_and(case when n<3 then payload->>'next_after_id'=payload#>>'{order_ids,99}'
                                else payload->'next_after_id'='null'::jsonb end) from pages),
          'cursor equals last displayed row only when another page exists');
select is(pg_temp.page('first','ffffffff-ffff-ffff-ffff-ffffffffffff'),
          '{"ok":true,"order_ids":[],"has_more":false,"next_after_id":null}'::jsonb,
          'empty tail succeeds with an empty list');
select is(pg_temp.page('first',null,101)->>'error','invalid_limit','rejects oversized page');
select is(pg_temp.page('first',null,0)->>'error','invalid_limit','rejects zero limit');
select is(pg_temp.page('first',null,null)->>'error','invalid_limit','rejects null limit');
select is(pg_temp.page('second')->>'error','invalid_session','a different principal cannot borrow a valid cashier PIN');
select is((select public.pos_open_order_ids(a.pin,b.device)->>'error' from tills a,tills b where a.name='first' and b.name='second'),
          'invalid_session','PIN with wrong device is refused even inside same branch');
select pg_temp.use_till('second');
select is(pg_temp.page('second'),(select payload from pages where n=1),'newly paired cashier sees same orders as originator');
select pg_temp.use_till('south');
select is(pg_temp.page('south',null,1),
          jsonb_build_object('ok',true,'order_ids',array[pg_temp.fixture_id('other-south')],'has_more',false,'next_after_id',null),
          'sibling branch sees only its own orders, exact-full page has no more');
select pg_temp.use_till('other');
select is(pg_temp.page('other')->'order_ids',to_jsonb(array[pg_temp.fixture_id('other-other')]),'another tenant sees its own order');
select pg_temp.use_till('kds');
select is(pg_temp.page('kds')->>'error','invalid_session','KDS cannot read the POS index');
select pg_temp.use_till('kitchen');
select is(pg_temp.page('kitchen')->>'error','invalid_session','kitchen-only profile cannot enumerate POS orders');
select pg_temp.use_till('first');
reset role;
update orders set status='completed' where id=pg_temp.fixture_id('open-1');
set local role authenticated;
select ok(not (pg_temp.page('first',(
                 select pg_temp.fixture_id(label) from samples where expected
                   and pg_temp.fixture_id(label) < pg_temp.fixture_id('open-1')
                  order by pg_temp.fixture_id(label) desc limit 1
               ),1)->'order_ids' ? pg_temp.fixture_id('open-1')::text),
          'closed order disappears on the next active scan');
select is((select public.pos_order_snapshots(pin,device,p_order_ids=>array[pg_temp.fixture_id('open-1')]) #>> '{orders,0,status}'
           from tills where name='first'), 'completed', 'targeted snapshot confirms a concurrent closure');
reset role;

-- Newer cashiers use this POS scope for the customer name on open cards and
-- for the rolling, closure-time-based five-day history.
create function pg_temp.board(till text, section text, before_at timestamptz default null,
                              before_id uuid default null, page_size integer default 100)
returns jsonb language sql as $$
  select public.pos_order_board_page(pin, device, section, before_at, before_id, page_size)
    from tills where name=till;
$$;
update orders set customer_name = '  اختبار العميل  ', customer_phone = '000000000'
  where id = pg_temp.fixture_id('open-2');
create temp table terminal_cases(label text, status text, close_age interval, provenance text);
insert into terminal_cases values
  ('at-boundary', 'completed', interval '120 hours', 'audit'),
  ('expired', 'completed', interval '120 hours 0.000001 seconds', 'audit'),
  ('cancel', 'cancelled', interval '3 days', 'audit'),
  ('recent-void', 'voided', interval '4 days', 'void'),
  ('expired-void', 'voided', interval '7 days', 'void'),
  ('legacy-void', 'voided', interval '4 days', 'ledger'),
  ('expired-legacy-void', 'voided', interval '6 days', 'ledger'),
  ('import', 'completed', interval '2 days', 'import');
insert into terminal_cases select 'busy-' || i, 'completed', interval '1 hour', 'audit'
  from generate_series(1,205) i;
insert into public.orders(id,organization_id,restaurant_id,branch_id,device_id,pin_session_id,
       opened_by_employee_profile_id,resolved_membership_id,order_type,status,currency_code,
       subtotal_minor,grand_total_minor,local_operation_id,created_at,updated_at,voided_at,voided_from_status,customer_name)
select pg_temp.fixture_id(c.label),t.org,t.rest,t.branch,t.device,t.pin,t.employee,t.member,
       'takeaway',c.status,'ILS',0,0,c.label,now()-interval '40 days',
       case when provenance='import' then now()-close_age else now() end,
       case when provenance='void' then now()-close_age end,
       case when provenance='void' then 'submitted' end, 'Private test name'
  from terminal_cases c cross join tills t where t.name='first';
insert into public.audit_events(organization_id,restaurant_id,branch_id,actor_employee_profile_id,
       action,new_values,occurred_at)
select org,rest,branch,employee,'order.status_updated',
       jsonb_build_object('order_id',pg_temp.fixture_id(c.label),'status',c.status),now()-c.close_age
  from terminal_cases c cross join tills t where c.provenance='audit' and t.name='first';
insert into public.order_operations(organization_id,restaurant_id,branch_id,device_id,local_operation_id,
       action,order_id,result,created_at)
select org,rest,branch,device,c.label,'void_order',pg_temp.fixture_id(c.label),
       '{"ok":true,"status":"voided"}',now()-c.close_age
  from terminal_cases c cross join tills t where c.provenance='ledger' and t.name='first';
set local role authenticated;
select pg_temp.use_till('second');
create temp table board_pages as
with recursive pages(section,n,payload) as (
  select s,1,pg_temp.board('second',s) from (values('open'),('closed')) initial(s)
  union all
  select section,n+1,pg_temp.board('second',section,(payload->>'next_before_at')::timestamptz,
                                  (payload->>'next_before_id')::uuid)
    from pages where (payload->>'has_more')::boolean and n<10
) select * from pages;
create temp table board_rows as
select section, n, item, idx, item->>'order_id' as id, (item->>'sort_at')::timestamptz as sort_at
  from board_pages cross join lateral jsonb_array_elements(payload->'orders') with ordinality js(item,idx);
select ok(not has_function_privilege('anon','public.pos_order_board_page(uuid,uuid,text,timestamptz,uuid,integer)','execute')
   and not has_function_privilege('anon','app.pos_order_board_page(uuid,uuid,text,timestamptz,uuid,integer)','execute'),
   'anonymous cannot access either board entry point');
select is((select item->>'customer_name' from board_rows where id=pg_temp.fixture_id('open-2')::text),
   'اختبار العميل','a newly paired till reads the original open customer name');
select ok((select bool_and((item - array['order_id','sort_at','revision','customer_name'])='{}'::jsonb
          and item ?& array['order_id','sort_at','revision','customer_name']) from board_rows),
   'board rows expose only id, timestamp, revision and display name');
select ok((select bool_and(item->'customer_name'='null'::jsonb) from board_rows where section='closed'),
   'closed receipts do not disclose customer names');
select is((select count(*) from board_rows where section='closed' and id in
             (select pg_temp.fixture_id('busy-'||i)::text from generate_series(1,205) i)),
   205::bigint,'all 205 closures with a tied timestamp are delivered');
select is((select count(*)-count(distinct id) from board_rows),0::bigint,'no duplicate cursor rows or cross-list membership');
select ok(not exists(select 1 from (
   select sort_at,id,lag(sort_at) over w prev_at,lag(id) over w prev_id from board_rows
   window w as (partition by section order by n,idx)
) s where (sort_at,id)>=(prev_at,prev_id)), 'both streams have strictly descending stable cursors');
select is((select sort_at from board_rows where id=pg_temp.fixture_id('at-boundary')::text),
          now()-interval '120 hours','an old order closed exactly 120 hours ago is included');
select ok(not exists(select from board_rows where id in (pg_temp.fixture_id('expired')::text,
          pg_temp.fixture_id('expired-void')::text,pg_temp.fixture_id('expired-legacy-void')::text)),
          'later metadata updates do not extend an audited close or acknowledged void');
select is((select sort_at from board_rows where id=pg_temp.fixture_id('cancel')::text),
          now()-interval '3 days','cancelled order uses terminal transition time');
select is((select sort_at from board_rows where id=pg_temp.fixture_id('recent-void')::text),
          now()-interval '4 days','voided order uses server void time');
select is((select sort_at from board_rows where id=pg_temp.fixture_id('legacy-void')::text),
          now()-interval '4 days','legacy void uses successful operation time');
select is((select sort_at from board_rows where id=pg_temp.fixture_id('import')::text),
          now()-interval '2 days','legacy terminal import without provenance uses its stored timestamp');
select is(pg_temp.board('second','closed',now())->>'error','invalid_cursor','partial cursor rejected');
select is(pg_temp.board('second','open',null,null,101)->>'error','invalid_limit','board page limit enforced');
select is(pg_temp.board('second','unknown')->>'error','invalid_section','unknown section rejected');
select is(pg_temp.board('first','open')->>'error','invalid_session','board requires PIN bound to the calling device principal');
select pg_temp.use_till('south');
select is(jsonb_array_length(pg_temp.board('south','closed')->'orders'),0,'other branch cannot see first branch closures');
select is(pg_temp.board('south','open')#>>'{orders,0,order_id}',pg_temp.fixture_id('other-south')::text,
          'other branch sees own open card');
select pg_temp.use_till('other');
select is(jsonb_array_length(pg_temp.board('other','closed')->'orders'),0,'other organization cannot see closures');
select pg_temp.use_till('kds');
select is(pg_temp.board('kds','open')->>'error','invalid_session','kitchen device cannot read card names');
reset role;
update device_sessions set is_active=false,revoked_at=now() where id=(select session from tills where name='first');
set local role authenticated;
select pg_temp.use_till('first');
select is(pg_temp.board('first','open')->>'error','invalid_session','revoked device cannot read board');
select is(pg_temp.page('first')->>'error','invalid_session','revoked device loses read access');
select * from finish();
rollback;
