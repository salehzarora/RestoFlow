-- BIZBOT-ADMIN-HUB-VERSION-001. Optional device diagnostic, never authority.
-- Existing restore / heartbeat functions, their responses and expiry stay intact.
begin;

create table app.device_build_reports (
  organization_id uuid not null,
  restaurant_id uuid not null,
  branch_id uuid not null,
  device_id uuid primary key,
  device_session_id uuid not null,
  build_number integer not null check (build_number between 1 and 2100000000),
  reported_at timestamptz not null default clock_timestamp(),
  foreign key (organization_id, restaurant_id, branch_id, device_id)
    references public.devices (organization_id, restaurant_id, branch_id, id),
  foreign key (organization_id, restaurant_id, branch_id, device_session_id)
    references public.device_sessions (organization_id, restaurant_id, branch_id, id)
);
alter table app.device_build_reports enable row level security;
alter table app.device_build_reports force row level security;
revoke all on app.device_build_reports from public, anon, authenticated, service_role;
create policy device_build_reports_deny on app.device_build_reports
  for all using (false) with check (false);

create function app.report_device_build(
  p_device_id uuid, p_device_session_id uuid, p_session_token text, p_build_number integer
) returns boolean
language plpgsql volatile security definer set search_path = '' as $$
declare
  v_scope record;
begin
  if p_build_number is null or p_build_number not between 1 and 2100000000
     or p_session_token is null or btrim(p_session_token) = '' then
    return false;
  end if;

  -- The session must already be bound to this caller. Derive every tenant
  -- key from the proven session and serialize with revocation in scope order.
  select s.organization_id, s.restaurant_id, s.branch_id, s.device_id, s.id, s.expires_at
    into v_scope
    from public.device_sessions s
    join public.organizations o on o.id = s.organization_id
    join public.restaurants r on r.organization_id = o.id and r.id = s.restaurant_id
    join public.branches b on b.organization_id = o.id and b.restaurant_id = r.id
      and b.id = s.branch_id
    join public.devices d on d.organization_id = o.id and d.restaurant_id = r.id
      and d.branch_id = b.id and d.id = s.device_id
    join public.device_pairings dp on dp.organization_id = o.id and dp.restaurant_id = r.id
      and dp.branch_id = b.id and dp.device_id = d.id and dp.id = s.device_pairing_id
    where s.id = p_device_session_id and s.device_id = p_device_id
      and s.auth_user_id = auth.uid()
      and s.session_token_ref = app.hash_provisioning_secret(btrim(p_session_token))
      and s.is_active and s.revoked_at is null and s.expires_at > statement_timestamp()
      and dp.status = 'active' and dp.revoked_at is null and dp.deleted_at is null
      and d.device_type in ('pos','kds','kiosk') and d.is_active and d.deleted_at is null
      and o.status = 'active' and o.deleted_at is null
      and r.status = 'active' and r.deleted_at is null
      and b.status = 'active' and b.deleted_at is null
    for share of o, r, b, d, dp, s;
  if not found or v_scope.expires_at <= clock_timestamp() then return false; end if;

  insert into app.device_build_reports as prior
    (organization_id, restaurant_id, branch_id, device_id, device_session_id, build_number)
    values (v_scope.organization_id, v_scope.restaurant_id, v_scope.branch_id,
            v_scope.device_id, v_scope.id, p_build_number)
    on conflict (device_id) do update set
      organization_id = excluded.organization_id,
      restaurant_id = excluded.restaurant_id,
      branch_id = excluded.branch_id,
      device_session_id = excluded.device_session_id,
      build_number = excluded.build_number,
      reported_at = excluded.reported_at
    where (prior.device_session_id, prior.build_number)
      is distinct from (excluded.device_session_id, excluded.build_number);
  return true;
end;
$$;

create function public.report_device_build(
  p_device_id uuid, p_device_session_id uuid, p_session_token text, p_build_number integer
) returns boolean
language sql volatile security invoker set search_path = '' as $$
  select app.report_device_build(p_device_id, p_device_session_id, p_session_token, p_build_number);
$$;
revoke all on function app.report_device_build(uuid,uuid,text,integer),
  public.report_device_build(uuid,uuid,text,integer) from public, anon, authenticated, service_role;
grant execute on function app.report_device_build(uuid,uuid,text,integer),
  public.report_device_build(uuid,uuid,text,integer) to authenticated;

commit;
