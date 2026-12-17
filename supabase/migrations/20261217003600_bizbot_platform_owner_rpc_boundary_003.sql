-- BIZBOT-PLATFORM-OWNER-001. Preserve the deployed RPC signatures and ACLs.
-- D-037 keeps privileged implementations in app. Public entry points run
-- as the caller. Moving each implementation retains its own auth, MFA,
-- target and audit checks, including the existing singleton owner binding.
begin;

-- The order-edit contract reserves this RPC name for its app/public pair.
-- Rename only our private copy. Preserve the operation name in the dispatch
-- allowlist and its dependency fingerprint on the real app implementation.
alter function owner_console.get_branch_order_edit_settings(uuid, uuid, uuid)
  rename to read_order_edit_settings;

do $migration$
declare
  definition text := pg_catalog.pg_get_functiondef('owner_console.dispatch(text,jsonb)'::regprocedure);
  previous_call constant text := 'owner_console.get_branch_order_edit_settings(';
begin
  if pg_catalog.regexp_count(definition, 'owner_console[.]get_branch_order_edit_settings[(]') <> 1 then
    raise exception 'Unexpected owner settings dispatcher';
  end if;
  execute pg_catalog.replace(definition, previous_call, 'owner_console.read_order_edit_settings(');
end;
$migration$;

alter function public.platform_owner_capability() set schema app;
alter function public.platform_owner_open(uuid, uuid) set schema app;
alter function public.platform_owner_check(uuid, boolean) set schema app;
alter function public.platform_owner_set_edit(uuid, boolean) set schema app;
alter function public.platform_owner_settings(uuid, uuid, text, jsonb) set schema app;
alter function public.platform_owner_manage(uuid, uuid, text, jsonb) set schema app;

create function public.platform_owner_capability()
returns jsonb language sql stable security invoker set search_path = '' as $$
  select app.platform_owner_capability()
$$;

create function public.platform_owner_open(
  p_organization_id uuid, p_restaurant_id uuid
)
returns jsonb language sql volatile security invoker set search_path = '' as $$
  select app.platform_owner_open($1, $2)
$$;

create function public.platform_owner_check(
  p_support_session_id uuid, p_renew boolean
)
returns jsonb language sql volatile security invoker set search_path = '' as $$
  select app.platform_owner_check($1, $2)
$$;

create function public.platform_owner_set_edit(
  p_support_session_id uuid, p_enabled boolean
)
returns jsonb language sql volatile security invoker set search_path = '' as $$
  select app.platform_owner_set_edit($1, $2)
$$;

create function public.platform_owner_settings(
  p_support_session_id uuid, p_branch_id uuid, p_operation text, p_arguments jsonb
)
returns jsonb language sql volatile security invoker set search_path = '' as $$
  select app.platform_owner_settings($1, $2, $3, $4)
$$;

create function public.platform_owner_manage(
  p_support_session_id uuid, p_branch_id uuid, p_operation text, p_arguments jsonb
)
returns jsonb language sql volatile security invoker set search_path = '' as $$
  select app.platform_owner_manage($1, $2, $3, $4)
$$;

-- Explicitly pin privileges on both layers, independently of default ACLs.
revoke all on function
  public.platform_owner_capability(),
  app.platform_owner_capability(),
  public.platform_owner_open(uuid, uuid),
  app.platform_owner_open(uuid, uuid),
  public.platform_owner_check(uuid, boolean),
  app.platform_owner_check(uuid, boolean),
  public.platform_owner_set_edit(uuid, boolean),
  app.platform_owner_set_edit(uuid, boolean),
  public.platform_owner_settings(uuid, uuid, text, jsonb),
  app.platform_owner_settings(uuid, uuid, text, jsonb),
  public.platform_owner_manage(uuid, uuid, text, jsonb),
  app.platform_owner_manage(uuid, uuid, text, jsonb)
from public, anon, authenticated, service_role;

grant execute on function
  public.platform_owner_capability(),
  app.platform_owner_capability(),
  public.platform_owner_open(uuid, uuid),
  app.platform_owner_open(uuid, uuid),
  public.platform_owner_check(uuid, boolean),
  app.platform_owner_check(uuid, boolean),
  public.platform_owner_set_edit(uuid, boolean),
  app.platform_owner_set_edit(uuid, boolean),
  public.platform_owner_settings(uuid, uuid, text, jsonb),
  app.platform_owner_settings(uuid, uuid, text, jsonb),
  public.platform_owner_manage(uuid, uuid, text, jsonb),
  app.platform_owner_manage(uuid, uuid, text, jsonb)
to authenticated;

commit;
