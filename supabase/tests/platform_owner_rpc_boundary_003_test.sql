-- BIZBOT-PLATFORM-OWNER-001. Public RPCs keep their PostgREST parameter
-- names. Privileged code and all live authorization checks stay behind them.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path to extensions, public, pg_catalog;
select plan(10);

create temporary table owner_rpc_pairs on commit drop as
select p.oid as wrapper, a.oid as implementation,
       p.prosecdef as privileged_wrapper, a.prosecdef as privileged_impl,
       p.proargnames is not distinct from a.proargnames and
       p.provolatile = a.provolatile and p.prorettype = a.prorettype and
       p.prorettype = 'jsonb'::regtype as same_api,
       p.proconfig = array['search_path=""'] and a.proconfig = array['search_path=""'] as pinned
from pg_proc p
join pg_proc a on a.pronamespace = 'app'::regnamespace
              and a.proname = p.proname and a.proargtypes = p.proargtypes
where p.pronamespace = 'public'::regnamespace
  and p.proname in ('platform_owner_capability', 'platform_owner_open',
                    'platform_owner_check', 'platform_owner_set_edit',
                    'platform_owner_settings', 'platform_owner_manage');

select is(count(*)::int, 6, 'all six RPC pairs exist') from owner_rpc_pairs;
select is(count(*) filter (where not privileged_wrapper and privileged_impl)::int, 6,
          'only the internal implementation runs with elevated privileges') from owner_rpc_pairs;
select is(count(*) filter (where same_api and pinned)::int, 6,
          'argument names, results, volatility and fixed lookup paths agree') from owner_rpc_pairs;
select ok(bool_and(has_function_privilege('authenticated', wrapper, 'execute')
               and has_function_privilege('authenticated', implementation, 'execute')),
          'signed-in callers can reach the existing authorization checks') from owner_rpc_pairs;
select ok(bool_and(not has_function_privilege('anon', wrapper, 'execute')
               and not has_function_privilege('anon', implementation, 'execute')),
          'anonymous access denied on both layers') from owner_rpc_pairs;
select ok(bool_and(not has_function_privilege('service_role', wrapper, 'execute')
               and not has_function_privilege('service_role', implementation, 'execute')),
          'no service role shortcut on either layer') from owner_rpc_pairs;

select ok(to_regprocedure('owner_console.get_branch_order_edit_settings(uuid,uuid,uuid)') is null
          and not has_function_privilege('authenticated',
                'owner_console.read_order_edit_settings(uuid,uuid,uuid)', 'execute'),
          'the private order edit reader has a separate name and no caller grant');

set local role authenticated;
select is(public.platform_owner_capability()->>'platform_owner', 'false',
          'an authenticated role without a verified owner identity has no owner access');
select throws_ok($$select public.platform_owner_manage(
                     gen_random_uuid(), gen_random_uuid(), 'list_menu', '{}'::jsonb)$$,
                 '42501', null, 'the wrapper cannot skip visit verification');
select throws_ok($$select app.platform_owner_manage(
                     gen_random_uuid(), gen_random_uuid(), 'list_menu', '{}'::jsonb)$$,
                 '42501', null, 'the internal function also verifies its caller');
reset role;
select * from finish();
rollback;
