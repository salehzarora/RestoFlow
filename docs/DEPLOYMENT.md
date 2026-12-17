# DEPLOYMENT — Hosted Supabase / Vercel Safety Runbook

> Scope: **RF-LIVE-001** (hosted Supabase/Vercel safety + deployment stabilization).
> This documents how the **public web app deploys** and the **hard safety rules** for
> connecting the clients to a **hosted** Supabase project. It does not authorize a
> production launch (see [PRODUCTION_READINESS.md](PRODUCTION_READINESS.md)); it
> makes it **safe to develop against hosted Supabase/Vercel** without leaking
> secrets or damaging live data. Local dev is owned by
> [LOCAL_RUNBOOK.md](LOCAL_RUNBOOK.md).

---

## 1. What deploys where

**Two Git-linked Vercel projects** share this repository. `bizbot-site` serves
the marketing website at `bizbot.systems` from Root Directory `site` (§5.2).
`resto-flow` serves the four public Flutter apps at `app.bizbot.systems` from the
repository root, with the existing hosted backend. Deployment filtering (§15)
keeps their build inputs separate; restaurant devices open each role separately:

| Path | Surface | Mode | Notes |
|---|---|---|---|
| `/` | `apps/dashboard` (owner/manager) | **REAL** | Manager tablet. GoTrue email/password sign-in. |
| `/pos`, `/pos/*` | `apps/pos` (cashier) | **REAL** | Cashier tablet. Anonymous device session → pairing → PIN (§8). |
| `/kds`, `/kds/*` | `apps/kds` (kitchen) | **REAL** | Kitchen tablet. Money-free; anonymous device session → pairing → PIN (§8). |
| `/kiosk`, `/kiosk/*` | `apps/kiosk` (customer) | **REAL configuration** | Customer surface; ordering remains subject to its existing application gate. |
| — | `apps/admin` (platform admin) | **REAL, run locally** | **Deliberately NOT hosted yet.** A web target and its own deploy contract now exist (ADMIN-125A / 126B), but the dedicated Vercel project is **deferred** — see §14. Never `/admin` on this project. |

The Vercel build ([vercel.json](../vercel.json)) clones **Flutter pinned to `3.44.2`**
(matching CI) and runs [tools/vercel_build_web.sh](../tools/vercel_build_web.sh),
which builds **all four** apps `--release` — dashboard with `--base-href=/`, POS
with `--base-href=/pos/`, KDS with `--base-href=/kds/`, Kiosk with
`--base-href=/kiosk/` — then copies the POS, KDS and Kiosk builds **under** the
dashboard output (`apps/dashboard/build/web/{pos,kds,kiosk}`).
`outputDirectory` stays `apps/dashboard/build/web`. Ordered SPA rewrites give each
subtree its own fallback so hard-refresh / deep links resolve (real static assets
are served from the filesystem before rewrites apply):

```
/pos/(.*) → /pos/index.html      /kds/(.*) → /kds/index.html
/pos      → /pos/index.html      /kds      → /kds/index.html
/kiosk/(.*) → /kiosk/index.html  /kiosk    → /kiosk/index.html
/(.*)     → /index.html          (dashboard, catch-all LAST)
```

Each app uses `MaterialApp(home:)` (no top-level router) and `web/index.html`'s
`<base href="$FLUTTER_BASE_HREF">` placeholder, so subpath base-hrefs are native
and navigation stays base-href-relative.

---

## 2. Required environment variables (NAMES only — never commit values)

Set these as **Vercel Production/Preview environment variables** — the **same
values feed all four apps** (dashboard, POS, KDS, Kiosk). Values live in Vercel's env
store (or a secrets manager), **never in git**.

| Env var | Value class | Required | Notes |
|---|---|---|---|
| `RESTOFLOW_SUPABASE_URL` | public project URL | ✅ | A public endpoint, not a secret. |
| `RESTOFLOW_SUPABASE_ANON_KEY` | **anon / publishable key** | ✅ | **SAFE for clients** — RLS-gated, no elevated privilege. POS/KDS ride an **anonymous** device session over this key (§8), never a service-role key. |
| `RESTOFLOW_DEMO_MODE` | `false` | ✅ (pinned in the build script) | Pinned to `false` for all four apps by [tools/vercel_build_web.sh](../tools/vercel_build_web.sh) (invoked by vercel.json's `buildCommand`); enables the real auth gate — see §4. |
| `RESTOFLOW_AUTH_REDIRECT_URL` | public app URL | ⬜ optional | RF-LIVE-002 override for the sign-up email-confirmation redirect. Leave **unset** to derive it from the runtime web origin (correct for prod + preview); set only for a custom domain. Public URL, never a secret. See §5. |
| `RESTOFLOW_DASHBOARD_URL` | public Dashboard URL | ⬜ optional | RF-LIVE-002 — the hosted Dashboard URL the **Admin** app's "open the Dashboard" link points at. Unset falls back to the local dev URL. Public URL, never a secret. |
| `RESTOFLOW_STOREFRONT_EDITOR` | `true` / unset | ⬜ optional, **Production scope only** | STOREFRONT-PRODUCTION-ENABLE-001 — the Dashboard's Storefront editor gate. [tools/vercel_build_web.sh](../tools/vercel_build_web.sh) passes it to the **Dashboard build only**, and as `true` only in a Vercel Production build (`VERCEL_ENV=production`) where this variable is exactly `true`; anything else builds the editor closed (no Storefront card). Read only when a build runs: set it **before** the production build that should carry it (§17). Not a secret. |
| `RESTOFLOW_PRINT_BRIDGE_URL` | — | ❌ **never on Vercel** | A per-device **LOCAL loopback** define (`http://127.0.0.1:8787`) for on-site ESC/POS printing; loopback-enforced client-side. It is a local-run concern only — **do not set it as a hosted Vercel env var** (a non-loopback value fails soft/dormant). |

These are the exact `--dart-define` names the apps read
([supabase_bootstrap_config.dart](../packages/auth_identity/lib/src/supabase_bootstrap_config.dart),
[auth_context_fetcher.dart](../packages/feature_auth/lib/src/auth_context_fetcher.dart)).
The generic `SUPABASE_URL` / `SUPABASE_ANON_KEY` names in
[.env.example](../.env.example) are a human template — **map them to the
`RESTOFLOW_`-prefixed names above** when configuring the deploy, or the app will
render the honest "real mode unconfigured" screen.

---

## 3. **SECURITY — no service-role key in any client (DECISION D-011)**

> A leaked **service-role** key bypasses PostgreSQL RLS entirely and breaks tenant
> isolation — **RISK R-003 (CRITICAL)**.

- **NEVER** put a `service_role` key, database password, or any `sb_secret_*` /
  `*service_role*` credential in a Vercel **frontend** env var, in `vercel.json`,
  in `.env.example`, or in any client build. Those are **server-side only**.
- The client is **defence-in-depth fail-closed**: `SupabaseBootstrapConfig`
  **rejects** a service-role / `sb_secret_`-shaped key and refuses to start real
  mode (it never echoes the offending value). Do not rely on this alone — never
  supply such a key in the first place.
- Both web clients initialise Supabase with `publishableKey:` (the anon key)
  **only**. All sensitive mutations go through `SECURITY DEFINER` RPCs; no client
  writes tables directly.
- If a service-role/secret key is ever exposed, treat it as **compromised**:
  rotate it immediately and purge from history — see
  [OPERATIONS_AND_RECOVERY.md](OPERATIONS_AND_RECOVERY.md).

---

## 4. Demo vs real mode — do not ship demo as production

- `RESTOFLOW_DEMO_MODE` **defaults to `true`** (demo, in-memory, no auth). A
  production build that **omits** the flag would serve the demo UI as if it were
  the product.
- The hosted web build **must** pass `--dart-define=RESTOFLOW_DEMO_MODE=false` for
  **all four apps** — [tools/vercel_build_web.sh](../tools/vercel_build_web.sh)
  (invoked by [vercel.json](../vercel.json)'s `buildCommand`) already does. **Never
  remove it**, and verify any alternate deploy path also sets it.
- If real mode is selected but the URL/anon key is missing or invalid, the app
  **fails closed** to an honest "unconfigured" help page — it never silently falls
  back to demo and never crashes.
- **RF-LIVE-002 demo-safety guard**: a **release** build left in demo mode **while
  valid real credentials are also present** (e.g. a hosted build that set the
  Supabase URL/anon key but forgot `RESTOFLOW_DEMO_MODE=false`) is an *accidental
  production demo*. The Dashboard and Admin apps now **fail closed** to an honest
  "demo mode is on with real credentials" page instead of serving demo data as if
  it were live. Explicit local/dev demo (no real config present) and debug builds
  are unaffected — so local demo still works exactly as before. **POS/KDS do not
  yet carry this guard** (LIVE-APPS-001 follow-up, §8) — for them the build pinning
  `RESTOFLOW_DEMO_MODE=false` is the safety, so never ship a POS/KDS build without it.

---

## 5. Auth redirect / Supabase project settings

The dashboard uses **email + password** sign-in and **email confirmation on
sign-up** only (admin adds **TOTP MFA**). There is **no** magic-link / OAuth /
password-reset deep-link callback surface.

- **Sign-up email confirmation** redirect is now **origin-derived in code**
  (RF-LIVE-002): `signUp` passes `emailRedirectTo` from the current web origin
  (`kIsWeb`-guarded, [auth_redirect.dart](../packages/feature_auth/lib/src/auth_redirect.dart)),
  so a confirmation link returns to whatever host is serving the app —
  `localhost:<port>` in dev, the Vercel domain in prod/preview — with no config.
  Set the optional `RESTOFLOW_AUTH_REDIRECT_URL` override only for a custom domain.
  Off the web (non-web builds) it returns null and the SDK/project default applies.
- Still set the Supabase project's **Redirect URLs** allowlist (Authentication →
  URL configuration) to include the Vercel production + preview domains (and any
  custom domain), so GoTrue accepts the origin-derived redirect target.

### 5.1 BIZBOT public domain and production origins (BIZBOT-REBRAND, 2026-09-05)

The public brand domain is **`bizbot.systems`** (registered at Porkbun, auto-renew
on). The public tenant project (`resto-flow`, slug unchanged on purpose) now
serves the SAME production deployment on two origins:

| Origin | Role |
|---|---|
| `https://app.bizbot.systems` | **Canonical** production origin — Dashboard at `/`, `/pos`, `/kds`, `/kiosk` |
| `https://resto-flow-phi.vercel.app` | **Legacy origin, deliberately retained** — identical deployment, never removed abruptly |
| `https://bizbot.systems` | Marketing website on the separate `bizbot-site` project (§5.2) |
| `https://www.bizbot.systems` | **308** redirect to `https://bizbot.systems` |

Why both origins stay: POS/KDS/Kiosk device pairing and the human session live in
browser storage, which is scoped **per origin**. A device paired on the old
origin keeps working there indefinitely; nothing force-redirects it. To move a
device to the BIZBOT origin, open `https://app.bizbot.systems/pos` (or `/kds`,
`/kiosk`) on that device and pair it again with a fresh enrollment code from the
Dashboard → Devices — the old pairing can then be revoked. Retire the legacy
origin only after every device has been re-paired.

Supabase Auth for the production project is configured as: **Site URL**
`https://app.bizbot.systems`; **Redirect URLs** = both origins × `/`,
`/auth/confirmed`, `/auth/recovery` (the legacy entries stay until the last
device/session is migrated); **custom SMTP** = Resend (`eu-west-1`), sender
`BIZBOT <auth@bizbot.systems>`. `RESTOFLOW_AUTH_REDIRECT_URL` stays **unset**:
the origin-derived redirect already returns each user to whichever origin they
signed up from, and both origins are allow-listed.

DNS (Porkbun, `bizbot.systems`): `A @ → 216.198.79.1` (Vercel), `CNAME app` and
`CNAME www → <project>.vercel-dns-017.com` (Vercel-issued), Resend
`TXT resend._domainkey`, `MX send` + `TXT send` (SPF for the `send.` return-path),
`TXT _dmarc` (`p=none`, monitor mode), Porkbun email-forwarding `MX @` +
apex `TXT` SPF. Public mailboxes `hello@`, `sales@`, `support@`, `auth@`,
`dmarc@bizbot.systems` are Porkbun forwards into the internal recovery Gmail.

Legacy `veyro.systems`: kept registered (auto-renew on), its Resend sender is
retained only until the BIZBOT sender has proven itself, and its web traffic is
forwarded to `https://bizbot.systems`. It is no longer a public identity.

### 5.2 Public marketing website — `site/` (BIZBOT-SITE, 2026-09-06)

The customer-facing website lives in [`site/`](../site/README.md) and is
deployed as a **separate Vercel project, `bizbot-site`** (Root Directory `site`,
static HTML per locale + one Node function `api/lead.js`). It shares nothing at
runtime with the product apps: no Flutter, no Supabase, no service key, no
cookies. Arabic is the default document (`/`), English at `/en`, Hebrew at `/he`.

Current domain assignments (verified 2026-09-12; preserve the app origins above):

| Origin | Current assignment |
|---|---|
| `https://bizbot.systems` | Marketing site (`bizbot-site`) |
| `https://www.bizbot.systems` | 308 → `https://bizbot.systems/…` (`site/vercel.json`) |
| `https://app.bizbot.systems` | Product (`resto-flow`) |

The marketing cut-over is complete. `site/vercel.json` keeps every product path
alive on the brand root: `/pos`, `/kds`, `/kiosk`,
`/dashboard`, `/app`, `/login`, `/auth/*` → `https://app.bizbot.systems/...`.
Do not reconnect marketing domains to the product build to repair deployment
filtering. Filter rollback changes the build decision only (§15); it does not
move domains, aliases, environment variables or customer sessions.

The `bizbot-site` project exists at `https://vercel.com/salehzaroras-projects/bizbot-site`
(created 2026-09-06 through the Vercel integration, Git-linked to
`salehzarora/RestoFlow`, Root Directory `site`; its `bizbot-site.vercel.app`
alias serves the site). Both projects use **Production Branch `main`**; feature
branches produce Preview records. Keep both roots, existing build/install/output
commands, Node 24 and domain assignments unchanged when editing filters.

Lead form: `POST /api/lead` on the site project e-mails demo requests through
Resend (domain `bizbot.systems`, already verified) to `sales@bizbot.systems`.
Configuration is by env-var NAME on the `bizbot-site` project only:
`RESEND_API_KEY` (required to send; absent → the endpoint answers 503 and the
page shows the direct e-mail fallback), optional `LEAD_TO` / `LEAD_FROM` /
`LEAD_ALLOWED_ORIGINS`. Abuse controls are in-process (same-origin gate, JSON
only, 16 KiB cap, honeypot + minimum fill time, per-instance IP rate limit —
not a distributed quota; see `site/README.md`).

---

## 6. RF-LIVE-002 — hosted auth + mode-safety hardening (**done**)

The three RF-LIVE-001 follow-ups are now implemented (design/UI + config only; no
backend/RLS/RPC change):

- ✅ **Origin-derived email redirect** — `signUp` passes an origin-derived
  `emailRedirectTo` (shared, unit-tested `resolveAuthRedirectUrl` in feature_auth),
  with an optional `RESTOFLOW_AUTH_REDIRECT_URL` override for custom domains; null
  off-web. See §5.
- ✅ **Admin "open Dashboard" link** no longer hardcodes `localhost:57026` —
  `resolveDashboardUrl()` ([admin_platform_gate.dart](../apps/admin/lib/src/admin_platform_gate.dart))
  prefers `RESTOFLOW_DASHBOARD_URL` (hosted) and falls back to the local dev URL.
- ✅ **Production demo-mode safety** — a release build in demo mode with valid real
  credentials present fails closed to an honest help page (see §4), so demo can
  never ship as production; explicit local/dev demo is preserved.

---

## 7. Secret-file hygiene (local)

- Local secret env files (`*.env.local`, `supabasekey.env.local`, `.mcp.json`) are
  **git-ignored** ([.gitignore](../.gitignore)) and must **never** be committed —
  not even with `git add -f`.
- CI enforces this: `bash tools/check_secrets.sh` blocks un-ignored env/secret
  files and credential-shaped values (DECISION D-011).
- Only `*.example` templates (placeholder values) are tracked. **Exception:** inside a
  provider / vendor-private path (§7.1) no file is accepted, whatever it is called — a
  `*.example` name included.

### 7.1 Provider / vendor-private material (BIZBOT-PAYMENTS-ZCREDIT-HYGIENE-001)

Private payment-provider material — raw provider e-mails and their attachments, credential
packages, test-card data, private research — is kept **outside the repository**. Two tracked
safety nets exist for a copy that lands in the tree by mistake:

1. a labelled block in [.gitignore](../.gitignore), so that a plain `git add` does not stage it;
2. path rules in `tools/check_secrets.sh` (the CI guardrail above), which refuse such a path
   **by its path alone, before any content is read** — also when it is already tracked or was
   added with `git add -f`.

| Rule | Kind | Pattern | Covers |
|---|---|---|---|
| P1 | path | `docs/dejavoo`, `docs/cardcom`, `docs/payplus` | the entry at that path, from the repository root, and everything below it |
| P2 | path | `docs/PAYMENTS_CARD_PRESENT_RESEARCH.md` | the same, for that document |
| P3 | name | `vendor-private`, `provider-private`, `zcredit-raw` | an entry with exactly that name, at any depth, and everything below it |

An *entry* is whatever Git lists under that name: normally a folder with its files, but a file, a
symbolic link or a nested repository of that name is refused as well. P1 and P2 are the places
the material was removed from. Of P3, `vendor-private` and `zcredit-raw` are folder names of the
private store; `provider-private` is the twin spelling, added so that either word is safe.

- **Path/name rules only.** Every rule looks at the path Git reports and never opens the file.
  There is no provider content rule: the provider's secrets have no public, recognisable shape,
  and no pattern may be learnt from the private material itself. The guard's other checks keep
  their rules, patterns and redacted output and are applied to the paths outside these families.
  One inherited defect in them is fixed: file names now reach `basename` and `grep` after `--`,
  so a file whose name starts with `-` (for example an empty `-q`) can no longer switch the
  content checks off.
- **What the guard does with a refused path.** It reports the entry that matched and never the
  names below it — `BLOCK  provider/vendor-private path (tracked, 2 path(s)): docs/dejavoo/<redacted>`,
  or for P2 the document's own path — says whether the path is `tracked` or `untracked`, and
  leaves the path out of its later file-name and content checks, so that neither its name nor
  its content reaches the output. If Git cannot list the files, this check reports that as a
  finding instead of passing.
- **Ignore rules do not untrack.** A file that was tracked before the block existed stays
  tracked, and `git add -f` walks past an ignore rule; the guard refuses both. An untracked
  private file that Git ignores is not a finding: a plain `git add` cannot stage it.
- **Case.** Git matches the block with the platform's own case rule (`core.ignorecase`); the
  guard ignores ASCII case, and only ASCII case, on every platform.
- **Narrow on purpose.** `vendor/` and `provider/` folders and zcredit-named source, tests and
  documents are not matched, nor is a longer or shorter name (`vendor-private-notes/`,
  `docs/dejavoo.md`).
- **Limits.** A path rule recognises a location or a name, not content: private material saved
  under any other name or folder is not recognised, and the value patterns recognise only the
  shapes they list. A clean guard run is not proof that the tree holds no credential and no
  private file.
- **If the guard reports such a path:** keep the file outside the repository; do not rename it
  to get past the guard. If it was ever committed or pushed, treat its content as disclosed
  (this repository is public) and follow [RUNBOOKS.md](RUNBOOKS.md) §6.
- **Focused test:** `bash tools/test_check_secrets_provider.sh` — synthetic fixtures in throwaway
  repositories under the system temp directory; nothing is added to this repository. The
  signing-secret checks keep their own test, `bash tools/test_check_secrets_signing.sh`. Neither
  test is a CI step; run both whenever the guard or the ignore block changes.

---

## 8. Hosted POS / KDS — device apps at `/pos` and `/kds` (LIVE-APPS-001)

POS (`/pos`) and KDS (`/kds`) are served from the **same** Vercel project +
Supabase project as the Dashboard (§1). They need **no app-code change** for
hosting; the security model is the same as an on-premise device.

- **Supabase prerequisite — Anonymous sign-ins MUST be enabled.** POS/KDS bootstrap
  an **anonymous device session** (`createAnonymousDeviceSession` / `…Transport`;
  an authenticated but **membership-less** principal — DECISION D-011, never a
  service-role key) to reach the pairing + PIN RPCs. Enable it in the Supabase
  dashboard → Authentication → Providers → **Anonymous**. If it is off, POS/KDS
  honestly render `DeviceSignInUnavailableView` (never a fake pairing).
- **Protected by pairing + PIN, NOT by a hidden URL.** A fresh tablet at `/pos` or
  `/kds` is **inert** until it is paired with a short-lived **enrollment code**
  issued from the Dashboard → Devices (RF-160), then unlocked per shift by a
  **staff PIN session** (`start_pin_session`, DECISION D-006). The anonymous
  session carries **no membership**, so RLS returns **zero tenant data**; it can
  only attempt pairing, and pairing is **rate-limited** (RF-118 brute-force
  lockout). So a public URL is safe — the URL is not the secret.
- **Pairing PERSISTS across refresh / browser restart (LIVE-DEVICE-001).** A paired
  tablet must stay paired until explicitly unpaired or revoked — pressing F5 must
  NOT return to the pairing screen. The paired-device credential (`{deviceId,
  sessionToken}`) is persisted on the device and re-proven on every launch via the
  **token-proven** `restore_device_session` (no principal binding, so a fresh
  anonymous session each launch is fine). **Web:** persisted in `localStorage` via
  `shared_preferences` (the same durable store the RF-114 outbox uses) — chosen
  because `flutter_secure_storage`'s web backing did not reliably survive refresh
  in the hosted build, and on web it is anyway just AES-in-`localStorage` with a
  same-origin key (no OS keychain), so this is no less protected. **Native:** the
  OS Keychain/Keystore via `flutter_secure_storage` (unchanged). The token is never
  logged or shown. Because `/pos` and `/kds` share **one origin** (and
  `localStorage` is per-origin, not per-path), POS and KDS use **surface-specific
  storage keys** (`restoflow.pos.device_session.v1` vs
  `restoflow.kds.device_session.v1`), so one surface never reads or clears the
  other's credential.
- **Staff PIN session is SEPARATE from device pairing.** The device stays paired;
  the per-shift staff **PIN session** may expire (RF-118) — an expired PIN shows
  the **PIN sign-in**, NOT the pairing screen. On launch: paired device restored →
  PIN sign-in (enter PIN) → surface.
- **Recovery / reset:** the ⋮ device-settings sheet has an explicit **Unpair**
  action (`DeviceSessionManager.unpair` — best-effort server `revoke_device_session`
  + local clear), returning the tablet to the pairing screen. A credential the
  server has revoked (or a corrupt/wrong-type one) is cleared automatically on the
  next restore and falls back to pairing — self-recovering, never a fake session.
- **Easier pairing (LIVE-DEVICE-001):** the pairing screen **prefills** the code
  from a `…/pos?pair=CODE` / `…/kds?pair=CODE` URL (a Dashboard-generated link, or
  a QR that encodes it), so staff don't type it by hand. It is prefill-only — the
  operator still taps **Pair**; the code is never auto-redeemed. The code is
  short-lived, single-use, and rate-limited, so it is not a durable secret. *(A
  Dashboard QR that renders this link is a natural follow-up — the `qr` package is
  already a dependency.)*
- **Revocation:** a lost/stolen tablet is revoked from the Dashboard (RF-160/RF-161),
  removing future access including across the offline window (RISK R-007).
- **No service-role key** ever reaches POS/KDS (or any client) — anon/publishable
  only (§3). **KDS is money-free** (SECURITY T-003): it reads tickets via
  `sync_pull` and shows no prices.
- **`RESTOFLOW_PRINT_BRIDGE_URL` is NOT a hosted var** — it is a per-device local
  loopback define for on-site ESC/POS printing (§2); never set it on Vercel.
- **Follow-up (deferred):** extend the RF-LIVE-002 production **demo-mode
  misconfiguration guard** (§4) to POS/KDS so a release build with real credentials
  but a missing `RESTOFLOW_DEMO_MODE=false` fails closed there too. Until then the
  build pinning the flag is the safety.
- **Admin stays out** of this deployment — internal platform plane only (§1/§6).

## 9. Hosted Dashboard — context restore + reports fallback (LIVE-DASHBOARD-001)

Two hosted-only Dashboard behaviours were hardened; **both are client-side — no
live DB migration, no schema/RLS/RPC change.**

- **Refresh no longer flashes "Set up your restaurant."** On a hosted F5 the
  restored Supabase session's JWT can attach to the transport **after** the first
  `get_my_context` fires, so that first call runs effectively anonymous and the
  `SECURITY DEFINER` resolver returns **42501** (AuthDenied) even for a
  fully-provisioned owner — which previously routed straight to onboarding /
  create-restaurant. The auth flow now **retries the context load a bounded number
  of times** (`DashboardAuthFlow.contextRetryBackoff`, default 350 ms × up to 3
  attempts) before rendering any terminal state, so that race **self-heals to the
  dashboard**. While loading it shows the skeleton; a stable network/server error
  shows **retry/error**; onboarding is reached only on a **confirmed** no-context —
  either `NoMemberships` (a successful `get_my_context` that clearly enumerated
  zero memberships) or a **stable** 42501 that survived the retries (a genuinely new
  principal whose `app_user` is not bootstrapped until `create_organization`, which
  is **idempotent** — so even a mis-routed existing owner is never duplicated). A
  42501 is **never** silently turned into a new org/restaurant.
- **Overview no longer shows "Couldn't load reports."** The RF-REPORT-001
  `owner_daily_report` migration is merged but **intentionally not applied to live**
  until R-003 sign-off, so on production that function does not exist and PostgREST
  answers with a **"could not find the function"** error (`PGRST202` / `404`). The
  real owner-reports repository now treats **only that missing-RPC signature** as a
  cue to fall back to the already-deployed **`public.sales_summary`**, mapping the
  limited figures it provides (orders + completed-payment gross; everything else
  honest zero/empty). It stays the RF-140 **"live · limited"** report. The fallback
  is **fail-closed**: it **never** fires on a permission / tenant-isolation / auth
  denial (**42501**) or on any non-missing server error, and a rejected
  `sales_summary` (e.g. a below-manager caller) still throws — a denied caller
  **never** silently sees fallback data. **When `owner_daily_report` is applied to
  live (post R-003), the fallback simply stops triggering** — no client change is
  needed to retire it.

## 10. Hosted Dashboard — live reporting clarity + devices cleanup (LIVE-UX-001)

Follow-ups to §9, making the hosted Dashboard read as **intentional** rather than
broken/old. **All client-side — no live DB migration, no schema/RLS/RPC change, no
fabricated data.**

**Live reporting clarity (Overview).** On production the Overview renders the
`sales_summary` fallback (§9), which lacks the richer analytics — so it previously
looked bare next to the demo. Now:

- **A safe "vs yesterday" comparison is derived** from `sales_summary.last_7_days`
  (`[len-2]` = yesterday): `orderCount` from yesterday's `orders_count`, and
  gross/net/cash all from yesterday's completed-payment `gross_minor` (the SAME
  identity the today-block uses in this limited build — net/cash mirror gross). This
  lights up the KPI deltas **honestly**; a short/zero/malformed prior yields **no**
  delta (`deltaPercent` guards it). It is deliberately **not** used to synthesize a
  completed/unpaid comparison (`last_7_days` has no per-day `payments_count`).
- **Empty section cards are hidden** (sales-by-branch, top items, recent orders) and
  a calm **"more analytics coming"** note explains the gap, under a **titled** live
  banner — so the limited state looks deliberate. **Nothing is fabricated.**
- **The sales-by-hour chart stays hidden** in live mode — `sales_summary` has no
  hourly granularity, so no curve is synthesised. The **live chart + top items +
  per-branch + recent orders require the full `public.owner_daily_report`
  (RF-REPORT-002 slices) deployed to live after R-003 sign-off**; until then the
  "more analytics coming" note is the honest placeholder, and it retires itself once
  the richer report lands.

**Devices cleanup (Devices tab).** A revoked device is terminal
(`devices.is_active=false`): it cannot pair and cannot re-issue an enrollment code
(`issue_device_enrollment_code` requires `is_active`, so it fails closed with
**42501** — which the client can only render as a misleading *"you don't have
permission"* toast). So:

- **Revoked devices are removed from the active list** and collapsed under a
  read-only **"Revoked devices (N)"** section (expanding it is the "show revoked"
  toggle). A small **count line** shows live vs revoked totals.
- **Revoked devices offer neither Revoke nor Issue code** — the misleading toast can
  no longer fire from a visible-but-impossible action. (`none`/`code_expired`/
  `rejected` devices are still active, so re-issuing a fresh code stays available.)
- **A below-manager role never sees the manage actions** (create/revoke/issue) — they
  are hidden *before* the click (`canManage` = rank ≥ manager, matching every device
  RPC's gate), so a lack-of-authority denial is never surfaced as a late toast.
- **Setup-checklist device counts exclude revoked** devices, so a branch whose only
  POS/KDS was revoked is correctly prompted to create a new one (a revoked device no
  longer silently satisfies the step or inflates the device total).

> Diagnosis note: the *"you don't have permission"* toast was **not** a real
> permission problem and **not** a role-rank mismatch (list/create/issue/revoke all
> gate at rank ≥ manager). It was a UI action-visibility bug — offering "Issue code"
> on an inactive (revoked) device — plus a lossy client error map (42501 → permission
> denied). The SQL authority model is internally consistent and unchanged.

## 11. QR pairing + real sales-by-hour reporting (LIVE-OPS-001 / RF-REPORT-002)

**QR pairing (Dashboard Devices).** Issuing a POS/KDS enrollment code now shows a
pairing panel with a **locally-rendered QR** + a copyable hosted link + the manual
code, so staff can point a tablet straight at the pairing screen (which already
prefills `?pair=CODE`, LIVE-DEVICE-001). **All client-side.**

- The link is **origin-derived** (`{scheme}://{host}[:port]/pos?pair=CODE` or
  `/kds`), built from the current web origin — it works on localhost, Vercel
  preview/production, and any future custom domain. **Nothing is hardcoded** (no
  `resto-flow-phi.vercel.app`). The Dashboard's own path/query never leaks in.
- The **QR is OFFLINE** — `qr_flutter` (pure-Dart `qr` encoder + `CustomPaint`).
  **No external QR API, no network.** The dependency is scoped to the **Dashboard**
  app; `feature_admin` stays QR-free via an injected panel seam.
- **Display only** — the Dashboard never auto-pairs; the operator still taps **Pair**
  on the tablet. The code is short-lived, single-use, rate-limited server-side, and
  **never logged**. A device type with no app route (not pos/kds) shows the **manual
  code only** (no link/QR). Revoked devices still offer no Issue-code (LIVE-UX-001),
  and the below-manager visibility rules are unchanged.

**Real sales-by-hour (RF-REPORT-002).** The Overview's DESIGN-002 sales-by-hour
chart can now render **real** data — a top-level `hourly` array of 24 branch-local
buckets (today's **billed** net per hour) added to `owner_daily_report`
(API_CONTRACT §4.19a). **Backend migration is NOT applied to the hosted DB.**

- **The live chart stays unavailable in production until the RF-REPORT-002 migration
  (`20260706090000`, a forward-only `CREATE OR REPLACE`) is applied to the hosted
  Supabase after R-003 human RLS/security sign-off** (shared gate with
  `sales_summary`/RF-REPORT-001). Locally it is validated by pgTAP only.
- Until then the Dashboard uses the `sales_summary` fallback (LIVE-DASHBOARD-001),
  which has **no hourly source** — the client leaves `hourlyNetSales` empty and the
  chart **stays hidden**. The fallback **never fabricates** hourly data.
- When applied, the chart renders only when there is **real** hourly data (a day
  with no billed net sales maps to empty → the chart hides, never a flat-zero
  placeholder). Money stays integer minor (D-007); KDS is untouched (money-free).

## 12. Real shift / cash reconciliation (RF-REPORT-003)

The Overview shows a **"Shift & cash"** card with today's closed-shift cash
reconciliation — the owner asked why a closed shift's cash (e.g. "370₪") never
appeared. It surfaces the values `close_shift` (RF-055) already persisted on
`shifts` (`expected_total_minor` / `counted_total_minor` / signed
`variance_minor`) via a top-level `shift_cash` block on `owner_daily_report`
(API_CONTRACT §4.19a). **Backend migration is NOT applied to the hosted DB.**

- **Real shift/cash stays unavailable in production until the RF-REPORT-003
  migration (`20260706100000`, a forward-only `CREATE OR REPLACE`) is applied to
  the hosted Supabase after R-003 human RLS/security sign-off** (shared gate with
  `sales_summary` / RF-REPORT-001/002). Locally it is validated by pgTAP only.
- Until then the Dashboard uses the `sales_summary` fallback (LIVE-DASHBOARD-001),
  which has **no shift source** — the client leaves `shiftCash` null and the
  **Shift & cash card stays hidden**. The fallback **never fabricates** shift data.
- The report **reads stored close values** — it never recomputes cash. Expected
  cash is **opening float + completed cash payments** (card/online tenders are NOT
  included — an RF-055 invariant); counted cash comes **only** from the shift-close
  record; variance = counted − expected (signed). All integer minor (D-007).
- **Business-day / midnight:** a closed shift is attributed to its **branch-local
  `closed_at` day** (tz-less branches excluded, same as sales); a shift spanning
  midnight counts on the day it was **closed** (cash-count day). Open shifts are a
  live "open now" count. A day with no closed shift shows a calm empty state. KDS
  is untouched (money-free).

## 13. Range reporting v2 + rollout (RF-REPORT-004 — `owner_report_range`)

**Current reporting state — ALL LIVE (supersedes §9–§12's then-pending "not applied" wording).**
RF-REPORT-001/002/003/004 have **all been applied to hosted production (2026-07-06)**
after the R-003 RLS/security sign-off. **RF-REPORT-004 (`owner_report_range`,
API_CONTRACT §4.19b) is now LIVE** — the Dashboard's **range reporting v2** (Today /
Yesterday / Last 7 days / Last 30 days + prior-period comparisons + deeper Shift &
cash) is **available in production**, and `owner_report_range` is the **current real
range-reporting path**. RF-REPORT-001/002/003 (`owner_daily_report`) remain applied as
the compatibility fallback for Today; the `sales_summary` fallback of §9 remains a
permanent safety net. The **Free-plan / no-backup risk was accepted** for this pilot
apply (no automated Supabase backups; the migration is additive / non-destructive —
`CREATE OR REPLACE` + `GRANT` only). Browser smoke passed (Dashboard ranges + reports
work).

**What RF-REPORT-004 adds** (API_CONTRACT §4.19b): the Overview's date-range
controls (**Today / Yesterday / Last 7 days / Last 30 days**) with a prior-period
comparison, an accurate **branch-local "today"**, single-day **hourly**, and a
**deeper shift/cash** card — via the NEW additive `public.owner_report_range` RPC.
`owner_daily_report` is untouched and stays the compatibility fallback for Today.

**Dashboard behavior in production (now that RF-REPORT-004 is LIVE):**
- **Every range** — Today / Yesterday / Last 7 days / Last 30 days — loads **real
  data** via `owner_report_range` (real current + prior-period comparison; a genuinely
  empty window shows an honest empty state, never fabricated).
- **Hourly** renders only for single-day ranges (Today / Yesterday) with real data;
  multi-day ranges show **no** hourly chart (never an averaged/fake curve).
- **Auth/permission/tenant errors fail closed** — a denied caller (e.g. `kitchen_staff`)
  never sees financial data or a fabricated/fallback result.
- The `owner_daily_report` / `sales_summary` fallback (§9, API_CONTRACT §4.19b) is now
  only a **compatibility safety net** (a pre-deploy environment or a brief schema-cache
  window), NOT the expected normal path.

**RF-REPORT-004 was applied (2026-07-06) via this exact preflight — and FUTURE
reporting migrations STILL require the SAME strict R-003-style gate** (never run
hosted commands without explicit human approval):
- Exactly **ONE** pending migration expected:
  `20260706110000_rf_report_004_owner_report_range.sql` (a forward-only
  `CREATE OR REPLACE`). If `supabase migration list --linked` shows anything else
  pending, **STOP**.
- **No `db reset`. No seed** (`--include-seed`). **No `--include-all`** unless
  explicitly justified and re-confirmed. **No destructive flags.**
- **Confirm the target project ref** matches the expected production project
  before any command; **STOP** if the linked ref differs.
- **Backup posture decision first** (Free plan = no automated backups; the human
  accepts/records the risk or takes a manual snapshot) — as with the 001/002/003
  apply.
- Apply via the normal linked migration path (`supabase db push --linked --yes`),
  capture high-level output only, **STOP on any error** (do not retry blindly).
- **Post-apply schema-cache reload ONLY if needed** — Supabase auto-reloads on
  DDL; if the Dashboard/RPC still returns `PGRST202`, run
  `NOTIFY pgrst, 'reload schema';` in the SQL editor. No unrelated SQL.
- **No client redeploy needed** — the deployed Dashboard auto-switches from the
  range-unavailable / `owner_daily_report` path to `owner_report_range` once the
  function resolves.

**Branch timezone operational note (no data migration required).** The production
**pilot branch was onboarded with `UTC`/NULL** (the old client default), which
shifted both the sales-by-hour chart AND the **Activity-log timestamps** (~3h
behind Israel) by the Israel offset. To fix it, set the branch to
**`Asia/Jerusalem`** in **Settings → Branch timezone** (the always-IANA-validated
`update_branch_settings(p_timezone)`) — **no data migration and no automatic
conversion**; the owner explicitly selects the zone (existing `Asia/Gaza` /
`Asia/Hebron` values are never reinterpreted). Changing a branch's timezone
affects display/query boundaries only, never the stored historical UTC instants.

**TIMEZONE-GLOBAL-001 rollout (DB-first).** Migration
`20260711110000_timezone_global_001_audit_tz_and_catalog.sql` is **additive /
forward-only** (`CREATE OR REPLACE app.owner_audit_events` for PER-EVENT
branch-local time + `NEW app.list_timezones` catalog RPC + grants; **no table /
CHECK / RLS / index / audit-data change**, and it does **not** edit the applied
`20260711090000` / `100000`). Order: (1) apply the migration to hosted; (2) verify
`public.list_timezones` is live in PostgREST and `owner_audit_events` returns the
`timezone` field; (3) **only then** deploy the Dashboard (the picker calls
`list_timezones`); (4) the owner corrects the pilot branch's zone in Settings.
The global picker needs **no** new validation — `update_branch_settings` already
validates against `pg_timezone_names`, so the former 3-zone limit was purely the
client dropdown. **NOT applied to hosted by the ticket branch.**

**AUDIT-COVERAGE-002 rollout (DB-first).** Migration
`20260711120000_audit_coverage_002_settings_classification.sql` is **additive /
forward-only** (`NEW app.audit_category` classifier + `CREATE OR REPLACE`
`audit_action_has_detail` / `audit_safe_detail` / `owner_audit_events`; **no
table / CHECK / RLS / index / writer / audit-data change**, and it does **not**
edit any applied migration). Order: (1) apply to hosted; (2) verify
`owner_audit_events` returns `category:'settings'` for a settings change and the
`settings` filter works; (3) **only then** deploy the Dashboard (adds the
"Settings & configuration" filter + labels). No writer/data change is needed —
the settings writers already record the timezone before/after; this migration
only classifies + safely projects it. **NOT applied to hosted by the ticket
branch.**

**ACTIVE-ORDERS-001 rollout (DB-first — MANDATORY).** Migration
`20260712090000_active_orders_001_owner_active_orders.sql` is **additive /
forward-only**: ONE new read-only function `app.owner_active_orders` (`stable`
`SECURITY DEFINER`, `search_path=''`) + its `public` `SECURITY INVOKER` wrapper
(`authenticated` only; **`anon` and `PUBLIC` explicitly revoked** on both) + ONE
**partial** index `orders_active_ops_idx`. **No table / column / CHECK / RLS /
trigger / writer change; no existing order row is touched; no new audit action.**
It does **not** edit any applied migration.

The Dashboard's Orders tab **lands on the Active-orders view**, which calls this
RPC — so a Dashboard deploy without the migration would show the Orders tab's
error state in real mode. Order: (1) apply to hosted; (2) verify
`owner_active_orders` returns the active board for a branch (and that
`kitchen_staff` gets `permission_denied`, and `anon` cannot execute it); (3)
**only then** deploy the Dashboard. **No POS/KDS APK rebuild is required** — POS
and KDS are untouched. **NOT applied to hosted by the ticket branch.**

**ORDER-COMPLETION-001 rollout (DB-first — MANDATORY).** Migration
`20260713090000_order_completion_001_complete_order.sql` is **additive /
forward-only**: a NEW internal core `app.apply_order_status_transition` (granted to
NO client role), a **behaviour-preserving** `CREATE OR REPLACE` of
`app.update_order_status` (same signature/gates/errors/audit; it now delegates to
the core), a NEW `app.owner_complete_order` + `public` `SECURITY INVOKER` wrapper
(`authenticated` only; **`anon` and `PUBLIC` explicitly revoked**), and a
`CREATE OR REPLACE` of `app.audit_safe_detail` adding two safe keys
(`order_code`, `payment_status`). **No table / column / CHECK / RLS / trigger /
index change; no historical order or audit row is rewritten; no new audit action
key.**

**It carries ONE deliberate behaviour change: the D-025 payment gate.** Completing
an order with no `completed` payment is now refused (`order_not_paid`). This
affects only the `→ completed` transition, which **no live client performs today**
(the KDS stops at `served`), so nothing in production regresses — but it IS a
money-rule change and must be understood before applying.

The Dashboard's Complete-order action calls the new RPC, so a Dashboard deploy
without the migration would surface its error state in real mode. Order:
(1) apply to hosted; (2) verify `owner_complete_order` completes a PAID served
order, REFUSES an unpaid one with `order_not_paid`, denies `kitchen_staff`, and
that `anon` cannot execute it; (3) **only then** deploy the Dashboard. **No
POS/KDS APK rebuild is required** — the POS/KDS code is untouched and the PIN
front's signature and behaviour are unchanged. **NOT applied to hosted by the
ticket branch.**

**ACTIVE-ORDERS-002 rollout (DB-first — MANDATORY, and the RPC signature CHANGES).**
Migration `20260713140000_active_orders_002_queues_and_sort.sql` widens
`owner_active_orders` with three appended, backward-compatible parameters
(`p_queue`, `p_sort`, `p_cursor`). Postgres cannot add parameters in place, so the
**8-argument signature is DROPPED and the 11-argument one created** — the ACL is
re-applied (`authenticated` only; **`anon` and `PUBLIC` explicitly revoked** on
both `app.*` and the `public` wrapper). **No table / column / CHECK / RLS /
trigger / index change; no order row, payment row, lifecycle transition, audit
writer or audit action is touched** (this is a read-only query/presentation
change).

**Because the old signature is dropped, the Dashboard MUST NOT be deployed before
the migration is applied** — a Dashboard build sending `p_queue`/`p_sort` to the
old 8-arg function (or an old build calling a signature that no longer exists)
would fail. Order: (1) apply to hosted; (2) verify `owner_active_orders` serves
`p_queue => 'in_progress'` and `p_queue => 'awaiting_close'`, that
`p_sort => 'newest'` is the default, that an unknown queue/sort returns `22023`,
and that `anon` still cannot execute it; (3) **only then** deploy the Dashboard.
**No POS/KDS APK rebuild is required** — POS and KDS never call this RPC. **NOT
applied to hosted by the ticket branch.**

**ORDER-AUTO-COMPLETION-001 rollout (DB-first — MANDATORY; this one CHANGES LIVE
POS/KDS BEHAVIOUR, so read this before applying).** Migration
`20260714090000_order_auto_completion_001_served_paid.sql` is **additive /
forward-only**: it adds two INTERNAL helpers (`app.order_is_fully_settled`,
`app.try_auto_complete_order` — granted to **no** client role, no public wrapper)
and **re-creates** three existing functions in place with surgical changes —
`app.apply_order_status_transition` (the D-025 gate becomes the amount-aware
settlement test + trigger direction A), `app.record_payment` (trigger direction B;
**signature, gates, errors, money maths and the payment row are UNCHANGED** — only
two additive result keys), and `app.audit_safe_detail` (allowlist gains
`completion_mode` + `completion_trigger`). **No table, column, CHECK, RLS policy,
trigger or index change; no historical order, payment or audit row is rewritten;
no lifecycle transition is added; no signature changes**, so no client can break on
an argument mismatch.

**The behaviour change is real and it lands the moment the migration is applied:**
a `served` order that is fully paid will complete **itself** — on the KDS bump of an
already-paid order, and on the POS payment of an already-served order. Existing POS
and KDS builds keep working unchanged (they ignore the additive `auto_completed` /
`order_status` keys), so **this migration on its own forces no APK rebuild** — but the
field will start seeing served+paid orders close on their own, and the *Awaiting close*
queue will drain to genuine exceptions (mostly unpaid orders). **Brief the pilot staff
before applying.** (**Release note:** the companion MONEY-SETTLEMENT-CONSISTENCY-001,
which ships in the SAME release, *does* require a **POS** APK rebuild for its POS surface
fix. **KDS still does not** — see the verified build matrix below.) Order: (1) apply to hosted; (2) verify a paid `served` bump returns
`status: completed` + `auto_completed: true`, that an **unpaid** served order stays
`served`, that a payment on a **submitted** order still succeeds and does **not**
complete it, that a payment on a `served` order returns `auto_completed: true`, that
the audit shows ONE `order.status_updated` with `completion_mode='automatic'`, and
that `anon`/`authenticated` cannot execute either new helper; (3) deploy the
Dashboard (it only needs the migration for the new audit fields and the recovery
copy — it degrades honestly without it). **NOT applied to hosted by the ticket
branch** — a future apply still requires the **RISK R-003** sign-off and the §13
preflight.

**ZERO-TOTAL (COMPED) ORDERS — a SECOND behaviour change in the same migration.**
`app.order_is_fully_settled` treats `grand_total_minor = 0` as **NON-CHARGEABLE and
settled** (it owes nothing, so it settles with no payment row; a positive total still
needs a covering completed payment — D-025 is not weakened). Consequences the moment
the migration is applied:
- A **comped / 100%-discounted** order will **auto-complete** as soon as the kitchen
  bumps it to `served`. Before this migration such an order was **stuck** — neither the
  rule nor the manual *Complete order* action would close it (both returned
  `order_not_paid`). Any zero-total orders already sitting in *Awaiting close* will
  therefore close on the next KDS bump, or can be closed by the manual action.
- **A comped order becomes NON-VOIDABLE once it auto-completes** (`completed` is
  terminal; `app.void_order` refuses it), and the POS *recent orders* sheet still shows
  an enabled **Cancel** button for it, which will now fail with a generic error. A
  mis-comped order can become unrecoverable. **Brief the pilot staff on this before
  applying** — the POS surface for this is fixed by MONEY-SETTLEMENT-CONSISTENCY-001
  (below), which ships in the SAME release; `completed` stays terminal by decision.
- Post-apply verification, in addition to the list above: a zero-total `served` order
  with **no payment row** reports settled and completes (automatic **and** manual), its
  completion audit carries `payment_status = 'not_chargeable'` (never `paid`), and
  **no payment row is created** for it.

**MONEY-SETTLEMENT-CONSISTENCY-001 rollout — APPLY IT IN THE SAME RELEASE, IMMEDIATELY
AFTER `20260714090000`.** Migration
`20260715090000_money_settlement_consistency_001.sql` re-creates SIX existing functions
(`app.apply_discount`, `app.record_payment`, `app.owner_active_orders`,
`app.owner_order_history`, `app.owner_daily_report`, `app.owner_report_range`) plus
`app.audit_safe_detail`, **all with IDENTICAL signatures**, so `CREATE OR REPLACE`
preserves every ACL and no client can break on an argument mismatch. **No table, column,
CHECK, RLS policy, trigger or index change; no historical row is rewritten.**

**ORDERING IS NOT OPTIONAL.** `20260714090000` introduces the settlement rule (a comped
order auto-completes and becomes NON-VOIDABLE); `20260715090000` is what makes the POS
stop offering a Cancel button on such an order, stops `record_payment` minting a
0-amount payment + burning a receipt number, and stops the reports counting a comped
order as unpaid. **Applying the first without the second ships the sharp edge without
the guard rail.** Apply both, then deploy the clients.

Behaviour changes the moment it is applied:
- A discount on an order that already carries a **completed payment** is now REFUSED
  (`permission_denied` / `order_has_completed_payment`), **including a discount that
  would lower the total** — post-payment price changes are refunds, and there is no
  refund flow. Brief managers: the total must be right **before** the money is taken.
- **A payment on a zero-total order is REFUSED** (`order_not_chargeable`) before the
  receipt counter is touched.
- The owner's `unpaid_count`, the paid/unpaid filters and the payment badges switch from
  a payment-row **marker** to real **settlement**. Expect `unpaid_count` to **drop** by
  the number of comped orders and to **rise** by the number of under-covered ones.
  **No money figure moves** — billed still comes from the order snapshot, collected still
  from `payments.status='completed'`.

**VERIFIED BUILD MATRIX for the ORDER-AUTO-COMPLETION-001 + MONEY-SETTLEMENT-CONSISTENCY-001
release.** DB-first remains the correct order; the server guards work regardless of which
clients are rebuilt.

| Artifact | Rebuild | Why |
|---|---|---|
| **Dashboard (web)** | **REQUIRED** | It is the ONLY client that reads the new three-valued `payment_status` (`paid` \| `unpaid` \| `not_chargeable`) from `owner_active_orders` / `owner_order_history`, and it ships the new settlement badge, filters and counters. |
| **POS APK** | **REQUIRED** | 6 POS runtime files changed. It does **not** read `payment_status` — it derives settlement locally (`PosRecentOrder.isFullySettled`) — but it now reads **`order_status`** from `record_payment`'s envelope to learn an order became terminal, and it carries the surface fix (Cancel / Take-payment gating, the "No charge" chip, the zero-tender explanation). |
| **KDS APK** | **NOT REQUIRED** | See the verification below. An existing KDS APK keeps working unchanged against the new server. |

---

### BUILD MATRIX — POS-OPERATIONS-SYNC-001 (all three commits)

| Artifact | Rebuild? | Why |
|---|---|---|
| **Dashboard (web)** | **NOT REQUIRED** | No `apps/dashboard/**` file changed. The phase is server-read + POS-client only. (It *will* redeploy anyway on the next merge to `main`; that is harmless.) |
| **POS APK** | **REQUIRED** | The entire phase lands here: the authoritative order read, the reconciliation engine, `expected_revision` on every mutation, and the operational orders centre. |
| **KDS APK** | **NOT REQUIRED** | **No KDS runtime file changed.** The only shared package this phase touches is **`l10n`**, and it only ADDS keys — no existing string, key or generated getter is removed or renamed, so an installed KDS APK keeps working unchanged. `app.sync_pull` (the KDS's feed) is **completely untouched**: the POS deliberately got a NEW, POS-only RPC precisely so the KDS's shared contract would not move. |

**DB-first, as always:** migration `20260718090000` (the POS snapshot contract) must be applied **before** the POS APK that reads it. Commit 3 changed **no SQL at all** — `sync_push` already forwarded `expected_revision` for `order.discount`, `payment.create` and `order.void`, so wiring the revision needed no server change.

---

**Why KDS needs no rebuild (verified against the code, not assumed):**
- **No KDS file changed.** Nothing under `apps/kds/**` or `packages/feature_kitchen/**` is
  in the diff. Of KDS's ten path dependencies (`feature_kitchen`, `l10n`, `domain`, `sync`,
  `design_system`, `printing`, `native_printing`, `auth_identity`, `feature_auth`,
  `data_remote`) the **only** one this release touches is **`l10n`**.
- **KDS references none of the changed strings.** All 18 new/changed l10n keys were
  grepped against `apps/kds/lib` + `packages/feature_kitchen/lib`: **zero hits**. The only
  two keys whose *values* changed (`ordersAwaitingCloseExplainer`,
  `ordersAwaitingCloseBacklog`) are Dashboard-only.
- **The changed server envelope cannot reach KDS.** `KdsStatusPusher.push` does
  `await _transport.invoke('sync_push', …)` and **discards the return value entirely** — it
  only cares whether the call threw. The new `auto_completed` / `completion_trigger` keys,
  and the fact that `status` may now come back as `completed` instead of `served`, are
  therefore unobservable to it.
- **An auto-completed order leaves the board exactly as a served one did.**
  `KdsTicketMapper` uses an **allowlist** — `{submitted, accepted, preparing, ready}` — so
  both `served` and `completed` are excluded. The board behaviour is identical.
- **KDS calls none of the changed RPCs.** It never invokes `record_payment`,
  `apply_discount`, `owner_active_orders`, `owner_order_history`, `owner_daily_report` or
  `owner_report_range`, and it reads no `payment_status` / `not_chargeable` / money field
  (T-003 — the KDS stays money-free).

**Client/server compatibility:** the Dashboard **fails closed to `unpaid`** on an unknown
`payment_status` token, so an **old Dashboard against the new server** degrades honestly
(it simply never shows *No charge* and keeps the old, less accurate label — no crash). A
**new client against an old server** never sees `not_chargeable`. **An old POS or KDS APK
against the new server keeps working**: the server-side guards (discount freeze, zero-tender
refusal) are enforced regardless of client version.

Post-apply verification: a discount on a paid order is refused and audited with
`denied_reason`; `owner_active_orders` reports `payment_status='not_chargeable'` for a
comped order and `'unpaid'` for an under-covered one; and `anon` still cannot execute any
of the re-created functions. **The zero-total payment smoke test is defined below — run it
through the REAL client path (`public.sync_push`), not by calling the RPC directly.**

**MONEY-SETTLEMENT-CONSISTENCY-001 (corrective) — THE THIRD MIGRATION, APPLY IT WITH THE
OTHER TWO.** `20260716090000_settlement_and_void_error_contracts.sql` re-creates
`app.record_payment` and `app.void_order` (identical signatures; ACLs preserved) so their
domain refusals **RETURN** instead of RAISE. **`app.sync_push` is NOT modified.**

Why it is not optional: `sync_push` rebuilds the envelope from scratch for a RAISE,
collapsing every domain code into a generic `rejected`. Without this migration the POS
cannot see `order_not_chargeable` (so the "nothing to pay" explanation is unreachable) and
cannot tell an **already-closed order** apart from a **dropped network** — which is exactly
how a cashier could be told an order was closed when the connection had merely failed.

Behaviour at apply time: an order that is TERMINAL now returns
`invalid_transition` / `order_not_voidable` (and is audited `order.void_denied`), and a
zero-total payment returns `order_not_chargeable`. **Void eligibility is UNCHANGED —
`completed` stays terminal and there is no `completed → void` path.** Normal payments,
successful envelopes and idempotent replay are byte-for-byte unchanged.

#### Post-apply SMOKE TESTS — run them through the REAL client path
**Drive `public.sync_push`, NOT the RPC directly.** The whole defect this migration fixes
lives at the sync boundary: calling `app.record_payment` / `app.void_order` directly would
pass even when the client can see nothing. Neither smoke test may depend on a SQLSTATE, and
neither envelope may carry a raw SQL message.

**A. Zero-total payment** — push a `payment.create` op for an order with
`grand_total_minor = 0`. Expected **per-operation result**:
- `status = "rejected"`
- **`error = "order_not_chargeable"`** (**not** the generic `"rejected"`)
- **no `sqlstate` field**, and **no raw SQL message text** anywhere in the envelope

…and, in the database, the refusal must have touched **nothing**:
- **no** `payments` row for the order
- **`branch_receipt_counters.last_issued_value` UNCHANGED** (no receipt number burned —
  the sequence is gapless, so a burned number can never be reclaimed)
- **no** `shifts` / `cash_drawer_sessions` mutation
- **no** `orders.revision` change and **no** `orders.receipt_number` set
- **no** success `order_operations` (idempotency-ledger) row

**B. Terminal void** — push an `order.void` op for a `completed` order. Expected
**per-operation result**:
- `status = "rejected"`, **`error = "invalid_transition"`**, **`detail = "order_not_voidable"`**,
  `order_status = "completed"`

…and:
- the order **remains `completed`** and otherwise **unchanged** (D-024 — `completed` is
  terminal; there is **no** `completed → void` path)
- **no `order.voided` success audit event** is written
- the **denial audit is intact**: exactly one `order.void_denied` with
  `denied_reason = 'order_not_voidable'`, carrying the actor, the scope and the safe
  `order_code`
- a **paid**-order void still returns `permission_denied` + `order_has_completed_payment`,
  and a **role** denial still returns a bare `permission_denied` — the three refusals stay
  distinguishable

**FINAL MIGRATION ORDER — apply all three back-to-back in ONE controlled DB-first rollout:**
1. `20260714090000_order_auto_completion_001_served_paid.sql`
2. `20260715090000_money_settlement_consistency_001.sql`
3. `20260716090000_settlement_and_void_error_contracts.sql`

**Do NOT leave (1) live without (2) and (3).** (1) introduces the sharp edge (a comped
order auto-completes and becomes non-voidable); (2) is the guard rail; (3) is what lets the
client explain what happened instead of guessing.

**ROLLBACK — NOT FULLY REVERSIBLE. Prefer a FORWARD FIX.** Re-applying the previous
definitions restores the old *code*, but it does **not** restore the *world*:
- **Orders that already auto-completed stay `completed`.** They are terminal, and there is
  no un-complete path. Nothing rewinds them.
- A rollback of (3) re-collapses both domain codes into a generic `rejected`, and a
  rollback of (2) re-opens the discount and zero-tender holes.
- No data is migrated by any of the three files, and no historical row is rewritten — but
  "no data migration" is **not** the same as "no effect". **A forward fix is the preferred
  production recovery strategy.**

**Post-migration smoke tests** (owner/manager) — the RF-REPORT-004 apply **passed these on 2026-07-06**; re-run them for any future reporting apply:
- **Dashboard Today** loads real range data (not the range-unavailable state).
- **Yesterday / Last 7 days / Last 30 days** load with real current + comparison
  figures.
- **Hourly chart** renders for a single-day range with real data; **hidden** for
  multi-day ranges and genuinely empty days (never a fabricated/flat-zero curve).
- **Shift & cash v2** shows expected/counted/signed variance + per-shift opening
  float, opened-by, duration, and order/collected/cash for the range's closed
  shifts.
- **Permission denied** — a `kitchen_staff` / below-financial-read caller sees an
  honest denied state (fail closed), never fallback data.
- **POS `/pos` + KDS `/kds` unchanged**; KDS remains **money-free**.

**Rollback / roll-forward:** any fix ships as a NEW forward-only
`CREATE OR REPLACE` migration (never edit an applied one); the client already
degrades safely if `owner_report_range` is absent (Today via `owner_daily_report`,
other ranges range-unavailable). No data is touched (read-only function); no
destructive rollback.


---

## 14. Platform Admin console — FUNCTIONALLY COMPLETE, permanent hosting DEFERRED

**Status: `PLATFORM-ADMIN-FUNCTIONAL-COMPLETE / PERMANENT-HOSTING-DEFERRED`.**
The internal BIZBOT Admin console (`apps/admin`) is feature-complete and its
backend is fully applied to hosted Supabase. What is deferred is only *where it
runs* — it has no permanent origin yet, and that is a deliberate scheduling
decision, **not** a blocker for normal product development.

### Shipped and live on the backend

| Capability | Ticket |
|---|---|
| Web target (`apps/admin/web/`) so the console can be built at all | ADMIN-125A |
| Platform-admin grant + TOTP/`aal2` MFA + typed-reason enforcement (D-026) | RF-119 / 125B |
| Guarded cross-tenant read contracts (5 RPCs) | ADMIN-125C.1 |
| Console UI — Overview, Subscribers, Subscriber Detail, Restaurants, Audit Log | ADMIN-125C.2 |
| Per-restaurant daily revenue, read through the tenant's OWN `app.owner_report_range` so console and owner cannot disagree; totals grouped BY currency, never summed | ADMIN-126 |
| Active organization-owner contact emails (owners only — not the roster) | ADMIN-126 |
| Short-lived, one-time-token, hash-only, audited **read-only Platform Support Mode** | ADMIN-126B |
| Support scope containment + staff-PII redaction | ADMIN-126C |
| Support handoff `aal` model repair | ADMIN-126B2 |
| Backend **write-denial matrix** (18 cases) + the structural proof that no function writing a `public` table consults the support read rank | ADMIN-126B |

Hosted Supabase carries **all** of the above: migration ledger **137/137**,
`supabase db push --dry-run` reports *"Remote database is up to date."*

### How to run it until hosting is scheduled

The console runs locally in REAL mode against hosted Supabase, which is
sufficient for authorized platform administration today:

```
.\_run_admin_real.bat          # fixed port 57126 — GoTrue storage is per-ORIGIN
```

Set `RESTOFLOW_SUPABASE_URL` / `RESTOFLOW_SUPABASE_ANON_KEY` to the hosted pair
first to point it at production (publishable/anon key only — **never**
service-role, DECISION D-011). Access is still gated server-side: an active
`platform_admin_grants` row **plus** a verified `aal2` session **plus** a typed
reason. Running locally weakens nothing — the client is not the boundary.

### Deferred — future deployment/ops work

1. **Dedicated Vercel project for the Admin console.** The contract is already
   committed and verified: [apps/admin/vercel.json](../apps/admin/vercel.json) +
   [tools/vercel_build_admin.sh](../tools/vercel_build_admin.sh).
   **Root Directory MUST be `apps/admin`** — a Vercel project reads `vercel.json`
   only from its Root Directory, so a blank root would read the repo-root config
   (this public project's) and silently build the Dashboard instead. Required
   variables: `RESTOFLOW_SUPABASE_URL`, `RESTOFLOW_SUPABASE_ANON_KEY`,
   `RESTOFLOW_DASHBOARD_URL`.
2. **Custom Admin domain.**
3. **Vercel Deployment Protection** on that project. The internal plane must not
   be openly reachable; application-level grant + `aal2` + reason enforcement is
   mandatory but is **not** a substitute for a hosting-layer protection.
4. **Internal namespace rename `RESTOFLOW_*` → `BIZBOT_*`.** Both public rebrands
   (RestoFlow → VEYRO, then VEYRO → BIZBOT) were deliberately public-surface only;
   env-var names, the repository, package ids, applicationIds, storage keys,
   MethodChannels and Supabase identifiers stay as they are until a separate
   audited phase. The existing public Vercel project likewise keeps its
   `resto-flow` slug — the public identity is carried by the custom domain.
5. **Admin write controls** — assign/change subscription plan, suspend/activate an
   organization. `app.set_organization_plan` already exists, guarded, validated
   and audited, but has **no `public.` wrapper**, so no client can reach it. The
   console is read-only by design (D-026) and a write phase needs its own ticket,
   its own wrapper migration and its own review.

### Invariant that must survive all of the above

Admin is **absent** from [tools/vercel_build_web.sh](../tools/vercel_build_web.sh)
and from the repo-root `vercel.json`. `/admin` on the public tenant project
returns the Dashboard SPA catch-all — byte-identical to `/` and to any nonsense
route — which is the intended behaviour, not an Admin deployment.
`apps/admin/test/admin_web_target_125a_test.dart` fails if the console ever
drifts into the public build; keep that guard green.

---

## 15. Monorepo deployment filtering (VERCEL-FILTER-PHASE2A R2)

### Canonical commands and unchanged project boundaries

Both projects remain connected to `salehzarora/RestoFlow`, with Production
Branch `main`. `resto-flow` uses repository root and
`bash tools/vercel_build_web.sh`; `bizbot-site` uses Root Directory `site` and
`node scripts/build.mjs`. Output directories remain
`apps/dashboard/build/web` and `dist`, respectively. Keep Node 24 and the site's
**Include files outside Root Directory** enabled: its ignore command reads the
shared helper from `../tools/vercel/` before installation.

The reviewed `ignoreCommand` in each committed `vercel.json` is canonical and
[overrides the dashboard command](https://vercel.com/docs/project-configuration/vercel-json#ignorecommand):

```sh
# Repository root: resto-flow
if node tools/vercel/ignore-build.mjs product; then exit 0; else exit 1; fi

# Working directory site/: bizbot-site
if node ../tools/vercel/ignore-build.mjs marketing; then exit 0; else exit 1; fi

# Working directory storefront/: bizbot-storefront (STOREFRONT-INFRA-001A;
# the selector exists in the engine now, the project is created in a later
# ticket — until then this line is the contract it will be created against)
if node ../tools/vercel/ignore-build.mjs storefront; then exit 0; else exit 1; fi
```

Vercel's exit convention is **0 = IGNORE, nonzero = BUILD**; the helper uses
exit 1 for BUILD. The shell wrappers also map a missing Node interpreter,
missing helper or syntax error to BUILD. The helper installs no packages and
calls no hosted API. Its only permitted network operation is bounded Git
baseline acquisition from the fixed public canonical repository, described below. Do not
change dashboard Ignored Build Step settings merely to mirror these commands.
If hosted logs show a different effective command, stop and investigate before
changing any setting.

### Source inputs

| Change | bizbot-site | resto-flow | bizbot-storefront |
|---|---|---|---|
| `site/src/`, all copied `site/public/`, `site/api/`, `site/lib/`, production site scripts/config/manifest | BUILD | IGNORE | IGNORE |
| Dashboard/POS/KDS/Kiosk production code, web files and declared assets | IGNORE | BUILD | IGNORE |
| Reachable runtime packages and their declared assets/fonts/l10n | IGNORE | BUILD | IGNORE |
| Root `pubspec.yaml`, `pubspec.lock`, any workspace-member manifest | IGNORE | BUILD | IGNORE |
| Root `vercel.json`, `tools/vercel_build_web.sh` | IGNORE | BUILD | IGNORE |
| CI-only, deployment-irrelevant docs/audit/tests **outside `storefront/`**, native Android/release tooling | IGNORE | IGNORE | IGNORE |
| Internal Admin or unreferenced package source with unchanged, validated graph | IGNORE | IGNORE | IGNORE |
| Exact shared `tools/vercel/ignore-build.mjs` control, or real inputs of both projects | BUILD | BUILD | BUILD (the engine is shared by all three) |
| Only `tools/vercel/ignore-build.test.mjs` or this deployment document | IGNORE | IGNORE | IGNORE |
| `storefront/app/`, `storefront/src/`, `storefront/components/`, `storefront/lib/`, `storefront/styles/`, `storefront/messages/`, `storefront/public/` | IGNORE | IGNORE | BUILD |
| `storefront/package.json`, its lockfile, `next.config.mjs`, `tsconfig.json`, `storefront/vercel.json`, `.nvmrc`, `.npmrc`, `postcss.config.*` | IGNORE | IGNORE | BUILD |
| `storefront/tests/`, `storefront/docs/`, `storefront/review/`, `storefront/scripts/`, `storefront/README*`, `.gitignore`, lint/format/test configs | IGNORE | IGNORE | BUILD |
| Unknown file anywhere under `storefront/` | IGNORE | IGNORE | BUILD (fail-safe) |
| `supabase/**` migrations, tests, recovery SQL | IGNORE | IGNORE | IGNORE |
| Unknown project-local input/configuration | BUILD if in marketing scope | BUILD if in product scope | BUILD if in storefront scope |
| Required baseline cannot be acquired/verified, unsupported graph, helper/parse/Git failure | BUILD | BUILD | BUILD |

### Third selector: `storefront` (STOREFRONT-INFRA-001A)

The engine understands three selectors. `storefront` runs from Root Directory
`storefront/` and, like `marketing`, its Root Directory is asserted — a
storefront invocation from the repository root is `invalid_cwd` and therefore
BUILD, never a silent IGNORE.

`inspectStorefront` is a guarded input contract evaluated at **both** the
baseline and the head revision, mirroring `inspectMarketing`. It requires the
Next.js **server-build** shape (`framework: nextjs`, `installCommand: npm ci`,
`buildCommand: npm run build`, no `functions` key — the preset creates the
function — no rewrites/redirects; STOREFRONT-READ-001 replaced the earlier
static-export shape), a private manifest whose runtime dependencies are only
`next`/`react`/`react-dom` at exact versions, a present lockfile, a
`next.config.mjs` pinned by the exported `STOREFRONT_CONFIG_HASH` (a server
build with `revalidate`/`expireTime`, no `output: 'export'`), **no**
`outputDirectory` key (HOST-FIX-001: the Next.js preset locates `.next` itself;
an explicit value — `out` included — overrides that lookup and failed hosted
with `NEXT_NO_ROUTES_MANIFEST`, so any explicit value fails the contract) and an
`ignoreCommand` that invokes this engine with the `storefront` selector, the
TypeScript build-graph boundary described below, module specifiers that resolve
inside the storefront runtime roots or are one of exactly four allowlisted
front-end bare imports (`react`, `react-dom`, `next`, `next/*`), and `public/`
assets limited to a small static type list at ≤ 256 KB each.
`public/` sizes are read with `cat-file --batch-check` and its contents are
never decoded, because a binary asset would otherwise fail the engine's fatal
UTF-8 decode and BUILD on every run. Any guard failure is a BUILD: an input this
engine does not understand must never be silently ignored.

#### Storefront-local paths BUILD the storefront (STAGE 7 R2)

Everything under `storefront/` — including `tests/`, `docs/`, `review/`,
`scripts/`, the README and the lint/format/test configuration — is relevant to
the `storefront` selector and to no other project. There are **no exceptions
inside `storefront/`**, and `category()` holds exactly one relevance expression
for the whole subtree, so no later edit to a naming pattern can reintroduce a
false IGNORE. The category name is diagnostic only and decides nothing.

The earlier rationale — that guard step 7 proves those roots sit outside the
tsconfig `next build` type-checks — was too weak. Proving a path is outside
TypeScript's *type-check* graph does not prove it is outside the *build's*
dependency graph, and this engine does not model build-time file reads at all.

R3 has since closed the specific `node:fs` route (below), but the rule stands on
its own and is kept as an independent layer. **Correction (STOREFRONT-INFRA-001B):**
an earlier revision of this section argued that `eslint.config.*` matters because
"`next build` runs ESLint when it is a devDependency". That is **false for the
pinned Next.js 16.3.5** — the official v16 upgrade guide states "`next build` no
longer runs linting" and removes the `eslint` configuration option. The superseded
sentence is recorded here rather than erased, because it appears in the merged R2
reasoning. `devDependencies` are indeed only shape-checked by the manifest guard,
never name-restricted. The engine is an
integrity guard for trusted source, not a sandbox, so it never *proves* a
storefront-local file is unconsumed — it declines to guess. And if a later phase
admits a Node builtin for a BFF, this layer still holds the line inside
`storefront/` without needing to be rediscovered. A false BUILD costs one
storefront deployment; a false IGNORE serves stale customer-facing output.

This is a Storefront-local cost only. The point of the three-way filter is to
stop cross-project rebuild fan-out, not to eliminate every storefront build:
`resto-flow` and `bizbot-site` still IGNORE every one of these paths.

The TypeScript build-graph boundary is retained in full, with a different job.
It no longer licenses an IGNORE; it holds the storefront's build graph inside
the reviewed runtime roots — which is what makes changes **outside**
`storefront/` safe to ignore for the storefront — and it keeps the contract
small enough to review. A TypeScript program is
`files ∪ (include − exclude) ∪ transitive imports ∪ ambient type roots`,
inheritable through `extends`, so guard step 7 refuses `extends`, `files` and
`references` through a top-level key allowlist; **requires** `include`, because
TypeScript's default is `**/*`; refuses any `include` entry overlapping a
storefront-local root in either direction (`.` contains `storefront/tests`,
`tests/unit` is contained by it); refuses `types`, `typeRoots` and `rootDirs`,
which pull in declarations with no import; and pins `compilerOptions.paths` to
the single `@/*` → `./src/*` mapping that step 8 resolves. `exclude` is
validated but never relied upon — it can only subtract from `include`. Widening
the tsconfig fails inspection, which BUILDs.

Step 8 scans a file set *derived* from the runtime roots rather than a second
literal list, so a runtime root that app code may import cannot become an
unscanned bridge out of the reviewed graph. `public/` is the single exclusion,
and only because its type allowlist admits no module and its blobs are never
decoded.

#### Static-shell module contract: no Node built-ins (STAGE 7 R3)

R2 made every path *inside* `storefront/` build the storefront. That leaves the
mirror image: storefront code executed during `next build` reading a repository
path *outside* `storefront/` — `../site/`, `../docs/`, `../apps/` — where a later
change is correctly irrelevant to the storefront classifier and would therefore
be a false IGNORE. It is reachable, not theoretical: **Include files outside Root
Directory** is enabled precisely so the ignore command can read
`../tools/vercel/`, so the whole repository is on disk while the build runs.

R3 closes it at the **source contract** rather than by analysing filesystem
reads. The storefront's server build (STOREFRONT-READ-001) reads its one
upstream over the platform's global `fetch` and its configuration from
`process.env`, neither of which is a bare import, so Node built-in capability
remains unnecessary; importing one is an input this engine does not understand,
and unsupported inputs BUILD.

Note what the rule does and does not mean. Server Components run both at build
time (`generateStaticParams`, prerendered roots) and at request time (the
revalidated tenant routes). The no-Node-builtins rule is this project's
*chosen source contract*, re-reviewed by STOREFRONT-READ-001 for the server
build, not a general property of Next projects. The only bare specifiers
storefront source may import are:

| Allowed | Rejected |
|---|---|
| `react`, `react-dom`, `next`, `next/*` | every `node:*` builtin (`node:fs`, `node:fs/promises`, `node:child_process`, `node:module`, `node:worker_threads`, `node:vm`, `node:process`, …) |
| contained relative imports inside the runtime roots | bare equivalents `fs`, `child_process`, … |
| the pinned `@/*` → `./src/*` alias | every other bare dependency |

Dynamic `import()` and `require()` were already refused, and relative and aliased
specifiers were already contained, so removing the Node built-ins closes the last
route out **that this engine inspects: the static import graph**. Non-specifier
routes stay uninspected — a `new URL(…, import.meta.url)` or `next/font/local`
path, a stylesheet `@import` or `url()`, and any future build mechanism. See
*Residual, bounded and stated* below; those classes are INFRA-001B acceptance
checks against the actual shell, not deferrals. The obvious no-import handles are refused in the same scan:
`process.getBuiltinModule`, `process.mainModule`, `process.binding` and
`process._linkedBinding`, in their dot, optional-chaining and quoted-index forms.
`process.env` is untouched — it is how a Next front end reads build-time
configuration.

**The scan reads storefront/ by default.** A contract only binds the files it is
applied to, so the module scan starts from the Root Directory and subtracts, it
never enumerates code directories. Enumerating had left `storefront/pages` — a
first-class Next router that `next build` compiles with no configuration change —
and every root-level config module unread, so the contract simply did not apply
there. Every extension the build can execute is spelled out (`.jsx` is a *default*
Next `pageExtension`; `.mts`/`.cts` are valid TypeScript).

Three subtractions, each with a reason:

| Not scanned | Why |
|---|---|
| `storefront/public/**` | assets, not modules; its blobs must never be decoded |
| storefront-local support files — `tests/`, `docs/`, `review/`, `scripts/`, README, and the lint/format/test configs | `next build` does not execute them, and they legitimately use Node and devDependencies. Holding them to the front-end contract would BUILD the storefront on **every** run. They still BUILD it when they change |
| `next.config.*` | pinned by hash at step 6, and its JSDoc `import('next')` annotation would otherwise trip the dynamic-import test forever |

One definition of "storefront-local" (`storefrontLocal()`) serves both the
classifier and this subtraction, so the two can never drift apart.

The npm lifecycle is closed at step 4 rather than in the scan: `npm ci` and
`npm run build` run `pre*`/`post*`/`prepare` hooks by themselves, so a `prebuild`
entry is arbitrary code executing inside the build and outside this contract —
ordinary monorepo practice, not a bypass. `package.json#scripts` may therefore
contain only `build`, `dev`, `start`, `lint`, `typecheck` and `test`, none of
which npm runs on its own.

tsconfig `include`/`exclude` entries must now be proven *inside* `storefront/`.
`safeRelative` only rejects a normalised `../` result, and `../docs` normalises to
`docs` — inside the repository, so not an escape by that test. This is the same
blind spot R1 found in `compilerOptions.paths` and closed by pinning the alias;
containment has to be asserted positively, never inferred from the absence of a
`../` prefix.

**Threat model, stated explicitly.** This filter is a *dependency-integrity guard
for trusted repository source*, **not a hostile-code sandbox**. It inspects static
ESM specifiers and a short list of direct built-in handles; it does not and will
not chase obfuscation, `eval`, generated code or arbitrary dataflow. INFRA-001
storefront code is therefore *prohibited* from deliberately circumventing the
inspected import contract to read repository files. Source that does so is a
review failure, not something the engine is expected to detect.

**Residual, bounded and stated.** Two classes remain open by design. A string
literal that is not an import specifier — `new URL('../../docs/x.json',
import.meta.url)`, or a `next/font/local` `src` pointing outside the Root
Directory — is not inspected, because chasing arbitrary string literals is the
dataflow analysis this phase excludes and would false-BUILD on ordinary copy. And
a stylesheet `@import` crossing the project root is not inspected either. Both
need deliberate intent rather than ordinary practice, and both are SEC-002 /
READ-001 material.

**This contract must be re-reviewed before any server-side storefront code
lands.** A BFF or route handler may legitimately need Node built-ins; READ-001 /
SEC-002 owns that decision, and admitting any builtin also reopens the
external-read question this section closes.

#### Storefront shell CSP (STOREFRONT-INFRA-001B)

`storefront/vercel.json` serves a restrictive header set with `default-src
'self'`, `object-src 'none'`, `frame-ancestors 'none'`, `media-src 'none'` and
`X-Robots-Tag: noindex, nofollow`. It carries **one accepted exception**:
`script-src 'self' 'unsafe-inline'`, because Next emits inline hydration scripts
(`self.__next_f.push(...)`); the INFRA static export could not mint a
per-request nonce, and the STOREFRONT-READ-001 server build deliberately does
not add one yet (see below).

State it accurately. This is **not a strict CSP**, and it does not block all
inline script injection. Nor is `'unsafe-inline'` *unavoidable* — a server
build can mint a per-request nonce and hash-based policies exist; the INFRA
phase deliberately added no hash-generation pipeline because that would
conflict with the hash-pinned `next.config.mjs` and the pinned build script.
**Re-review under STOREFRONT-READ-001 (2026-09-24):** the storefront now serves
live tenant menu content (browse-only; still no customer data and no ordering),
so the trigger named below has been met for tenant content. The exception is
**kept as a recorded, bounded trade-off for the browse-only slice** — every
tenant string is rendered as text, no tenant value ever becomes markup, script
or a URL, and the documents carry nothing that belongs to a visitor — and a
nonce-based `script-src` is a **named follow-up that must land before real
ordering or any customer data is introduced** (it is not part of READ-001).
`'unsafe-eval'` never
appears in the served policy. `noindex` is a crawler directive, not access
control.

The Vercel project's **Node.js Version** setting is authoritative for the
storefront runtime. `storefront/package.json#engines` and `storefront/.nvmrc`
are shape-bounded only and are never read to decide relevance; both classify as
`storefront_runtime`, so editing either one BUILDs the storefront whatever it
says.

A future shared JavaScript package is deliberately **not** understood yet. Under
`apps/`/`packages/` it BUILDs `resto-flow` (`unknown_product_input`); imported
from the storefront it BUILDs the storefront (`unsupported_graph`). Teaching the
engine about it is its own reviewed change.

001A previews (shared-engine change, both projects correctly BUILD):
`resto-flow 8XwPxvB1hAzHn7Easq9qTw4dBSMM`, `bizbot-site 26R9vtmATuUFFQEK8nR5i5UgHWHT`.
The Stage 7 R1 correction `790a97e7` is also a shared-engine change and also
correctly BUILDs both: `resto-flow 2kMojerbN5JMpdTLGWSKrfbhPeEV`,
`bizbot-site Br9jw51W2yNqHQB72gXhndjng9Sv`. So is the R2 correction `47bc9c79`:
`resto-flow 84sAq6DD1ExUDAG1vjBUYxjqo4r7`,
`bizbot-site HCpHacJhuY3LQdjbrjtk1rj1BRCZ`. And the R3 correction `68699d96`:
`resto-flow D58LgCaCqPnSESERpETt1DzXYDPf`,
`bizbot-site EKSeS4AAZjC8TnrDoSbxBumNqrrV`.
This commit is the docs-only counter-proof on the same branch: both projects must
IGNORE it with Resources = No Resources.

These decisions require verified baseline and HEAD trees. A shallow checkout
is supported and does not itself select BUILD. Failure to obtain the exact
required comparison still selects BUILD.

The current product graph has four deployed apps and 16 reachable shared
packages: `auth_identity`, `core`, `currency`, `data_local`, `data_remote`,
`design_system`, `domain`, `feature_admin`, `feature_auth`, `feature_kitchen`,
`feature_menu`, `l10n`, `money`, `native_printing`, `printing`, `sync`.
`feature_admin` is part of Dashboard even though `apps/admin` is not deployed.
This list describes the current graph; the helper and CI validate dependencies
against source instead of trusting an unguarded list. All 25 workspace-member
manifests affect dependency resolution, including otherwise unused members.

The graph supports the repository's current manifest syntax and build pipeline.
Build-script hashes and supported build-configuration shapes are deliberate
guards: when either builder gains new inputs, review those inputs and update
the corresponding guard and tests in the same change. Do not merely refresh a
hash to silence CI. Unsupported persistent overrides, loaders or configuration
continue to BUILD on later commits until their dependency model is reviewed.

Production asset declarations take precedence over docs/test exclusions in
both compared trees. For example, `site/public/README.md` is copied output and
must build marketing. A Flutter asset declared under a test-looking directory
must build product. Generated Dart/l10n production source is also an input;
backend migrations have their own separately authorized release process.

### Authoritative baseline and complete tree comparison

Vercel [normally clones ten commits](https://vercel.com/docs/builds/configure-a-build).
R2 supports that normal checkout by obtaining the required commit/tree objects,
without requiring complete ancestry history.

When [`VERCEL_GIT_PREVIOUS_SHA`](https://vercel.com/docs/environment-variables/system-environment-variables#vercel_git_previous_sha)
is present, validate exactly 40 hexadecimal characters and treat the verified
commit as Vercel's authoritative last **successful deployment for this project
and branch**. Use the exact commit/tree if available locally. If it is missing,
acquire that exact SHA using the bounded fetch contract below, regardless of
checkout depth, then re-resolve and verify it without peeling a different object
into a substitute commit. An invalid value, failed fetch or unverifiable
commit/tree means BUILD; it must not
silently fall back to another baseline.

Compare the complete **baseline tree directly with the HEAD tree**. The
previous-success SHA need not be an ancestor: a valid non-ancestor baseline
still describes the deployed content that this candidate would replace.
NUL-delimited paths and disabled rename detection include both deletion and
addition for a move. Multi-commit changes are included even when the last
commit only edits documentation. Never substitute `HEAD^`, a merge base, a
commit message, the latest attempted deployment or a GitHub success status.

For a **first Preview with no previous-success SHA**, always refresh the exact
`refs/heads/main` from the fixed canonical repository into `FETCH_HEAD`, even if a local
`origin/main` ref already exists. This prevents a stale remote-tracking ref from
hiding newer production inputs. Verify the returned commit/tree and compare
that current main tree directly with Preview HEAD; do not move `origin/main`
or another branch ref. A Preview behind main may conservatively BUILD because
the direct comparison also includes main's changes absent from the Preview.
Do not substitute an older merge base to make the branch appear unaffected.

The fallback requires `VERCEL_ENV=preview`, a valid HEAD commit, and equality
with `VERCEL_GIT_COMMIT_SHA` when that optional value is exposed. R3 treats
`VERCEL_GIT_COMMIT_REF` as **optional consistency metadata**: absent or empty
is allowed; exposed values must pass conservative branch syntax validation.
`main` and `HEAD` are rejected as contradictory feature-ref metadata. Neither
a detached HEAD nor a different local symbolic branch name invalidates the
tree comparison. No supplied ref, commit message or PR number selects a fetch
target. The helper checks the exact supported
`.github/workflows/ci.yml` event topology at **both** Preview HEAD and the
fetched main revision: `pull_request` and pushes only to `main`. Unsupported
or changed topology selects BUILD. Both Vercel projects were separately
reviewed as using Production Branch `main`; this live setting is an explicit
operational assumption, not something a CI trigger can prove. The helper uses
no hosting API and cannot detect a later dashboard-only production-branch
change. Review the helper's production-branch constant, source guard, tests and
this contract as part of any separately authorized production-branch change.

**R4 source contract:** `TRUSTED_REPOSITORY_URL` is the source-controlled constant
`https://github.com/salehzarora/RestoFlow.git`. This repository is public, and
the filter is intentionally specific to it. The checkout's `origin` is neither
read nor trusted for baseline acquisition: missing, internal/proxied and
wrong-repository checkout remotes are irrelevant. R3's origin prerequisite
returned `BUILD / untrusted_origin` on a real Vercel clone before acquisition
and is retired. Do not guess or whitelist Vercel's internal transport URLs.

Both baseline paths use the same fixed source. No environment value, feature
ref, PR metadata, commit message or checkout remote selects it. Changing the
constant changes the shared helper and BUILDs both projects. The optional ref,
HEAD equality and production-main source-policy guards remain in force.

**Production with no previous-success SHA BUILDs.** No local marker advances
the baseline after an ignored attempt: the helper relies on Vercel's documented
previous-success variable. A sequence of ignored candidates must continue to
compare against the last successful deployment for that same project/branch.

### Bounded Git acquisition and diagnostics

The only permitted remote source is `https://github.com/salehzarora/RestoFlow.git`.
Fetch only the validated exact previous-success SHA or the exact production
branch `refs/heads/main`; never fetch a user-supplied URL, arbitrary branch or
full history. Each acquisition performs at most one fetch, with these fixed
options and one of those two validated targets:

```sh
git -c core.hooksPath=/dev/null -c credential.helper= -c http.extraHeader= \
  -c http.followRedirects=false fetch --no-tags --depth=1 \
  --no-recurse-submodules --no-auto-maintenance --no-write-commit-graph \
  --no-prune --no-prune-tags --refmap= \
  https://github.com/salehzarora/RestoFlow.git <EXACT_SHA_OR_refs/heads/main>
```

Before fetching, `git ls-remote --get-url` resolves only the literal source URL
without network access. If Git configuration would rewrite that URL, the helper
selects `BUILD / baseline_source_rewritten`; it never uses the substituted URL.
This check does not query `origin` or derive an authority from `insteadOf`.
Credential helpers and generic extra HTTP headers are cleared for the public
fetch, and HTTP redirects are disabled. No local Git configuration is edited.

Each fetch has a **10-second timeout**. The empty refmap suppresses configured
remote-tracking updates; explicit no-prune options prevent inherited pruning.
Hooks, submodule recursion, automatic maintenance and commit-graph writes are
disabled. The helper also disables interactive credential prompts and implicit
lazy fetching by other Git reads. It does not check out/reset anything or move
HEAD, local refs, remote-tracking refs, the index or working-tree files.
Acquired Git objects, shallow metadata and `FETCH_HEAD` are permitted acquisition
effects. The helper verifies a single expected fetch receipt and then the exact
commit/tree before comparison. It installs nothing, uses no GitHub/Vercel API,
and prints neither remote URLs nor credentials. Network denial, authentication
failure, timeout, missing objects, malformed Git output or failed
re-verification selects BUILD.

Diagnostics contain only `decision`, `reason`, public validated `baseline` and
`head` SHAs, `baselineSource`, `fetched`, and fixed `categories` counts.
`baselineSource` is `previous_success`, `production_main` or `null` when no
source was selected. **`fetched: true` means a fetch was attempted**, including
a failed or timed-out attempt; it does not by itself mean acquisition succeeded.
`fetched: false` means no fetch was attempted, including validation failures
before fetching. Read it together with the decision/reason and verified
baseline. Never echo raw supplied values, a command containing credentials,
environment variables or Git error output.

### Local verification and required hosted proof

Run `node --test tools/vercel/ignore-build.test.mjs` from the repository root.
The suite invokes the actual root/site CLI in synthetic Git repositories and
imports the same decision function with a code-only source dependency for
**local bare remote** fetch tests: no external network, hosted
database or real credentials are required. It covers shallow available/missing
baselines, successful and failed bounded acquisition, valid non-ancestor tree
comparison, first-Preview main fallback, Production without previous success,
preservation of HEAD/branch/worktree, redacted diagnostics and the existing
dependency/path matrix. Independent false-IGNORE probes, both JSON configs,
`dart analyze .` and `git diff --check` must also pass. The suite remains in the
**existing required `validate` job** alongside preserved ONB-CI-001 coverage;
the separate pgTAP job is unchanged.

R4 preserves the replay of failed verification PR #277: shallow detached
HEAD, Preview context, no previous-success SHA, absent commit-ref variable,
and a docs-only delta must IGNORE both selectors against fetched main. Its
local fetches use owned file URLs injected through the imported code API, never
environment variables or production CLI arguments. The CLI always selects the
canonical public URL. Tests explicitly block external protocols and verify
that environment source overrides cannot replace it. The matrix includes no
origin, internal/wrong origin, canonical-URL rewrite rejection, optional
metadata, redaction, missing main, branch-behind-main and relevant R1/R2/R3 cases.

**R4 hosted gate (same PR #278):** the implementation changes the shared helper,
so both projects must reach `BUILD / relevant_changes` with a verified baseline,
not a trust/acquisition failure. After both implementation Previews are READY
and CI is GREEN, a meaningful docs-only commit on the same branch must be Ignored with
**No Resources** on both projects, using the implementation's previous-success
SHA. This proves the existing path has not regressed; it does **not** prove
the first-Preview fix on Vercel. This branch already has successful R3 Previews,
so the R4 implementation may also use `previous_success`; record the actual
baseline source and do not claim a hosted `production_main` proof from it.
After an owner-authorized merge, a brand-new
docs-only branch must separately prove `production_main` + `unaffected_changes`
and No Resources on both projects before Phase 2B cleanup can proceed. PR #277
remains the failed historical verification, unmerged until separately directed.

**2026-09-12 R3 verification checkpoint:** a same-branch docs-only cancellation
checks the `previous_success` path only. A first Preview that reports
`untrusted_origin` with a null baseline remains blocked even when its resulting
build and GitHub CI succeed. Record these outcomes separately, resolve the
origin prerequisite, and complete the new-branch first-Preview gate before
authorizing Phase 2B cleanup.

R2 uses the existing `fix/vercel-monorepo-deployment-filter` branch and PR #276.
The focused R2 implementation commit may BUILD both projects because the
shared engine changes. Check the exact commit's CI and review state, then
verify **both** Vercel Previews are READY and record their deployment IDs,
effective ignore command and safe baseline diagnostic. A READY product Preview
proves build completion, not backend configuration. Do not copy Production
values or send a lead/payment as part of this check.

Only after both R2 Previews succeed, create **one meaningful documentation-only
follow-up commit touching only `docs/DEPLOYMENT.md` on the same PR branch**.
Both projects must be canceled specifically by the Ignored Build Step, with
**no output resources**. Record the exact proof commit, each deployment ID,
decision/reason, baseline source and SHA, HEAD SHA, fetch-attempt yes/no, ignored status
and Resources evidence. If either project fully BUILDs for this follow-up,
stop before merge and diagnose/fix within the filter scope. Green GitHub
checks alone do not satisfy this hosted proof.

**“2 Projects” means two linked project records/checks, not necessarily two full
builds.** An ignored build can produce a completed GitHub success status while
its Vercel record is CANCELED with no output resources. Record creation, ignore
decision, full build and output resources separately. A site's Production SHA
may differ from product when intervening commits do not change its inputs.

The same-branch hosted proof verifies previous-success behavior in Vercel's
shallow checkout. R2 proves the **first-Preview `origin/main` fallback locally**;
do not create an additional hosted first-Preview branch before merge. After
eventual separately approved merge, require one tiny docs-only **first-Preview
branch** as a hosted gate: both projects must be ignored with no resources
before storage cleanup can proceed. Until then, first-Preview behavior on
Vercel remains the explicitly unproven hosted item.

### Rollback and separate cleanup

An authorized R2 rollback reverts the focused baseline-acquisition change and
its matching tests/documentation to reviewed R1 behavior, which conservatively
BUILDs shallow checkouts. That restores the safe decision while giving up R2's
hosted filtering benefit. A broader authorized filter rollback restores the
previous source-controlled ignore behavior. Keep project roots, build commands,
app/marketing domains, aliases, environment scopes and values unchanged.
Older branches retain the helper/configuration committed on those branches;
pin the exact commit whose configuration was used when verifying a deployment.

Phase 2A R2 stops **before merge** after local tests/review and PR checks are
green, both R2 Previews are READY, and the same-branch docs-only follow-up is
ignored by both projects with no resources. Deployment deletion and retention
changes are not included. Storage cleanup is Phase 2B, after merge
authorization, the first-Preview hosted gate above, and a refreshed explicitly
approved deployment-ID manifest preserving Production, rollback, aliases and
release evidence. Fixing future build decisions does not remove retained
output or reverse historical storage usage.

### Interpreting the per-project baseline evidence

For each docs-only proof, preserve a separate evidence row for `bizbot-site`
and `resto-flow`: project and branch, proof commit/HEAD, baseline source and
SHA, `fetched`, decision/reason, deployment ID, the Ignored Build Step
cancellation and empty Resources. When `baselineSource` is `previous_success`,
match the baseline SHA to that project/branch's last READY deployment. Do not
assume the two projects always share a baseline or use the immediately
preceding Git commit.

For example, if commit A built successfully and commits B and C were ignored,
candidate D must still compare A's tree with D's tree. Comparing C with D would
silently discard any relevant differences that remain since A. A canceled
record or completed GitHub success check for C is not a successful deployed
baseline. With no previous-success value on a first Preview, record the
verified current main SHA returned by the bounded fetch instead and identify
`production_main` explicitly; a pre-existing local `origin/main` ref may be stale.

An IGNORE decision requires both an Ignored Build Step cancellation and no
output resources; a generic cancellation, “2 Projects” label or successful
GitHub status is insufficient. A missing object that was fetched successfully
and a locally available previous-success object are both valid outcomes.
`fetched: true` records an attempt, not success: verify its reason and baseline.

**2026-09-13 R4 same-branch checkpoint:** for a docs-only candidate, inspect
the earliest deployment logs as well as Resources. Cloning and running the
Ignored Build Step are expected; `vercel build`, dependency installation or
application build commands mean this storage gate failed, even if later
cancellation leaves no resources. Preserve the decision and baseline SHA
separately for each project.

A fetch/acquisition failure must appear as BUILD and cannot count as proof that
filtering worked. Record the actual observed outcome; this checklist alone is
not evidence that either hosted gate has passed.

---

## 16. Public-surface ACL posture — hosted PRE/POST verification (STOREFRONT-SEC-001)

**Decision:** D-037. **Migration:** `supabase/migrations/20260913164029_public_surface_acl_remediation_001.sql` — revokes every unintended `anon` grant in schema `public` (118 function signatures, 49 tables, 6 views, schema-wide catch-alls) and removes `anon` from the `postgres` default privileges in `public`; it changes nothing for `authenticated` / `service_role`, no function body, no policy, no data. **Local proof:** `supabase/tests/public_surface_acl_remediation_001_test.sql` (T-016). **Recovery:** `supabase/recovery/sec001_restore_prior_anon_privileges.sql` (evidence-derived, never `GRANT ALL`). **Pre-apply report:** `docs/handoffs/BIZBOT_STOREFRONT_SEC_001_PREAPPLY_REPORT.md`.

Preflight is the §13 procedure (confirm `supabase/.temp/project-ref` = `oqmevrndtivqxgyvcmwy` — RestoFlow, eu-west-1; `supabase migration list --linked` shows exactly this one file pending; no `db reset`, no seed, no `--include-all`). Run the read-only queries below with `supabase db query --linked` **before** the apply (record every value) and **after** it; the right column is the expected AFTER state.

| # | Query (read-only) | Expected AFTER |
|---|---|---|
| 1 | `select count(*) filter (where has_function_privilege('anon', p.oid, 'EXECUTE')) as anon_exec, count(*) as total from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind in ('f', 'p');` | `anon_exec = 0`; `total` unchanged (118 on 2026-09-13) |
| 2 | `select count(*) filter (where not has_function_privilege('authenticated', p.oid, 'EXECUTE')) as auth_missing from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind in ('f', 'p');` | `0` |
| 3 | `select string_agg(c.relname, ', ') from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r','p','v','m') and (has_table_privilege('anon', c.oid, 'SELECT') or has_table_privilege('anon', c.oid, 'INSERT') or has_table_privilege('anon', c.oid, 'UPDATE') or has_table_privilege('anon', c.oid, 'DELETE') or has_table_privilege('anon', c.oid, 'TRUNCATE') or has_table_privilege('anon', c.oid, 'REFERENCES') or has_table_privilege('anon', c.oid, 'TRIGGER'));` | `NULL` (no table or view) |
| 4 | `select string_agg(c.relname, ', ') from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'S' and (has_sequence_privilege('anon', c.oid, 'USAGE') or has_sequence_privilege('anon', c.oid, 'SELECT') or has_sequence_privilege('anon', c.oid, 'UPDATE'));` | `NULL` (no sequences exist today) |
| 5 | `select has_schema_privilege('anon','app','USAGE') as anon_app, has_schema_privilege('anon','public','USAGE') as anon_public, has_schema_privilege('authenticated','app','USAGE') as auth_app;` | `false, true, true` |
| 6 | `select pg_get_userbyid(d.defaclrole) as owner, coalesce(n.nspname, '<global>') as scope, d.defaclobjtype, d.defaclacl::text from pg_default_acl d left join pg_namespace n on n.oid = d.defaclnamespace where (n.nspname = 'public' or d.defaclnamespace = 0) and pg_get_userbyid(d.defaclrole) = 'postgres' order by 2, 3;` | no `anon=` token in any row; no `<global>` row at all (none existed PRE); `authenticated` / `service_role` tokens unchanged |
| 7 | `select count(*) from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and not c.relforcerowsecurity;` | `1` (`plans`, pre-existing, unchanged) |
| 8 | `supabase migration list --linked` | `20260913164029` applied; nothing pending |

Any AFTER value other than the expected one = **STOP**: do not improvise; run the recovery script only with explicit owner approval, re-run the queries, and record the outcome.

**Drift watch.** The `supabase_admin` default-privilege entries in `public` also contain `anon` but cannot be altered by `postgres` and do not apply to migration-created objects; a Supabase platform upgrade may re-apply the legacy `postgres` default. Re-run queries 1, 3 and 6 after every platform upgrade and before every Storefront ticket that adds an anon-callable RPC (D-037 allowlist).

**After STOREFRONT-READ-001 (the allowlist is no longer empty — DECISION D-039, D-037 as amended).** Once `supabase/migrations/20260923120000_storefront_read_001.sql` is applied — a **separately approved** step; the READ-001 local implementation applies nothing to hosted — the expected values above change for exactly one function, and the additional queries below are part of every later PRE/POST run:

| # | Query (read-only) | Expected AFTER the READ-001 apply |
|---|---|---|
| 1 | (as above) | `anon_exec = 1`; `total` = the PRE value + 3 (`storefront_menu`, and the `set_restaurant_storefront_profile` / `get_restaurant_storefront_profile` wrappers) |
| 2 | (as above) | `auth_missing = 1` — the one anon-only function, from which `authenticated` is **explicitly revoked** |
| 9 | `select string_agg(regexp_replace(p.oid::regprocedure::text, '^public\.', ''), ', ' order by 1) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind in ('f', 'p') and has_function_privilege('anon', p.oid, 'EXECUTE');` | exactly `storefront_menu(text)` |
| 10 | `select string_agg(regexp_replace(p.oid::regprocedure::text, '^public\.', ''), ', ' order by 1) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind in ('f', 'p') and p.prosecdef;` | exactly `storefront_menu(text)` — the only `SECURITY DEFINER` function in `public` |
| 11 | `select rolconfig from pg_roles where rolname = 'anon';` | **record** PRE and POST (the role-level `statement_timeout` is the execution bound of the public read — **OPEN QUESTION Q-028**); the migration does not change it |
| 12 | `select pg_get_userbyid(d.defaclrole) as owner, coalesce(n.nspname, '<global>') as scope, d.defaclobjtype, d.defaclacl::text from pg_default_acl d left join pg_namespace n on n.oid = d.defaclnamespace where n.nspname = 'public' and pg_get_userbyid(d.defaclrole) = 'supabase_admin' order by 3;` | **record** (these rows carry `anon`, cannot be altered by `postgres` and do not apply to migration-created objects; unchanged by the migration) |
| 13 | `select public, file_size_limit, allowed_mime_types from storage.buckets where id = 'storefront-media';` | `true, 524288, {image/webp}` |
| 14 | `select c.relname, c.relforcerowsecurity, (select count(*) from pg_policies where schemaname = 'public' and tablename = c.relname) from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname in ('restaurant_storefront_profiles', 'storefront_media') order by 1;` | both rows `true`, `4` |
| 8 | `supabase migration list --linked` | `20260923120000` applied; nothing pending |

Queries 3, 4, 5, 6 and 7 keep their expected values (`anon` still holds no table/view/sequence privilege and no `app` USAGE; the two new tables are RLS-forced with no grants; `plans` stays the one unforced table). **PRE** (immediately before the apply) the same queries must still show the SEC-001 posture — `anon_exec = 0`, query 9 = `NULL`, query 10 = `NULL` — and that PRE run **is** the drift watch this section requires before every allowlist ticket; any other PRE value is **STOP** (no improvised remedy).

**SEC-001 is never re-applied as a drift remedy once the allowlist exists.** `20260913164029_public_surface_acl_remediation_001.sql` performs a schema-wide `revoke execute on all functions in schema public from anon` and then asserts `anon_exec = 0`; on a database carrying the READ-001 grant it would strip `storefront_menu(text)` from `anon` and abort on its own assertion (proven locally by T-016 case E6b). If drift is found after READ-001, the remedy is a **new** migration that re-establishes the D-037 posture **and** re-grants the enumerated allowlist by exact signature, reviewed and approved like any allowlist change.

## 17. STOREFRONT-PUBLISH-001 — hosted prerequisites (NOT executed)

**Decision:** D-040 (PROPOSED). **Branch:** `feat/STOREFRONT-PUBLISH-001-v2-focused-codecs` — the only publication candidate; the evidence branch `feat/STOREFRONT-PUBLISH-001-profile-editor-media` is never pushed (step 0). **Migration:** `supabase/migrations/20260925100000_storefront_publish_001.sql` — the five media RPCs ([API_CONTRACT](API_CONTRACT.md) §4.43) and the LIVE-only `storefront_media_live_source_idx` ([DOMAIN_MODEL](DOMAIN_MODEL.md) §4.8); it changes no READ-001 routine, storage policy, bucket or row. **Function:** `supabase/functions/storefront-media-publish` on recipe `storefront-media-c4` ([API_CONTRACT](API_CONTRACT.md) §4.44). **Local proofs:** T-018, the `zz_` concurrency file, T-016, T-017, the function's Node suite, the edge-runtime parity run, the local end-to-end run and the Dashboard's storefront tests ([TESTING_STRATEGY](TESTING_STRATEGY.md) §6). **Nothing in this section has been executed:** nothing is pushed, the migration is not applied to hosted, the function is not deployed, no secret or provider setting has changed, and no production profile is published. *(STOREFRONT-CANARY-GATE-001, 2026-09-26: superseded in part — one time-boxed canary run of §17.4 was executed on 2026-09-26 under its own owner authorization; its function deployment was deleted afterwards, and its sealed verdict is **NOT PASSED — STOP** (§17.4). Where that run's sealed evidence pack records hosted state differently from the sentence above, the pack is authoritative; refreshing this status belongs to the owner's closure of the publication branch, not to this Work ID.)* Every step below is **separately approved** by the owner, and any unexpected value is **STOP** (no improvised remedy). *(STOREFRONT-INTEGRATE-001, 2026-10-12 — this note supersedes the "nothing executed / not applied / not pushed / no provider setting changed" statements of this section. Owner decision: the publication branch is integrated into `main` **dark**, before steps 2–4 of §17.1. Migration `20260925100000` (step 1) was already applied to hosted on 2026-09-25 and is merged unchanged (the same git blob). The merge triggers the `resto-flow` production build (§15, §17.5), but the Dashboard's Storefront editor is compiled **off** by default: `apps/dashboard/lib/src/storefront/storefront_dark_gate.dart` reads `RESTOFLOW_STOREFRONT_EDITOR` (default false), which `tools/vercel_build_web.sh` never passes, so a production Dashboard builds no Storefront seams — no profile read or write, no media RPC, no function invocation — and the Settings card shows its "not connected" note (pinned by `apps/dashboard/test/storefront_dark_gate_test.dart`). The function `storefront-media-publish` is not deployed and no real restaurant publication is authorized. The §17.4 canary revision loop is stopped — no further canary revision, seal or temporary Admin key is authorized, and its evidence is archived unchanged; the next hosted step is one bounded, time-boxed hosted pilot against the merged `main` commit under its own Work ID, whose gate is recorded through the architecture-change procedure before it runs (**DECISION D-041** point 7). The canary-003 runs of §17.4 created and revoked temporary Auth Admin keys; their evidence is archived unchanged outside git (index `worktrees/output/canary-003-archive-20261012/ARCHIVE.md` on the owner's workstation). Their last hosted run, on 2026-10-12, deployed the temporary function at 07:16:12Z and deleted it at 07:16:18.8Z: it stopped at the deployed-bundle identity check, sent no workload request, removed all synthetic data, and its temporary key was revoked. Turning the editor on for users is a later, owner-approved change that adds the define to the production build after that pilot.)* *(STOREFRONT-PRODUCTION-ENABLE-001, 2026-10-12 — the production enablement; this note supersedes the "nothing deployed", "dark" and "not connected" statements of this section. It follows the bounded hosted pilot STOREFRONT-HOSTED-PILOT-001 (passed, owner-accepted; its evidence is archived outside git in `worktrees/output/storefront-hosted-pilot-001-20261012/` on the owner's workstation) and HOSTED-MIGRATION-RECONCILE-001, which applied the nine pending `main` migrations to hosted (ledger 153, head `20261009140000`). (1) **Function:** `storefront-media-publish` is deployed permanently from `d14a78f9` with the §17.3 deploy command (CLI 2.107.0, local Docker bundling, `verify_jwt = true`, none of the forbidden flags): function id `85a13196-279c-4b52-b91f-dd575705b8ec`, version 1, `ezbr_sha256` `f305de03a2b6a1e3df4b77e5c7b48f7a13053ce8b8bfc1476481accfb195eec3` — the bundle the pilot proved, from byte-identical shipped files. In place of the §17.3 synthetic-user key check, the owner-authorized smoke of this Work ID sent no user token and wrote nothing: an empty body with only the publishable key got the function's own `400 {"ok":false,"status":"invalid_request","field":"body","reason":"json"}`, which proves the deployed function runs with its `SUPABASE_URL` and `SUPABASE_ANON_KEY` settings (without them it answers `500 function_misconfigured` first) but, with no user session, not GoTrue's acceptance of that anon key — the pilot's key check proved that on the same bundle; forged ES256 (current kid) and HS256 tokens got the platform's `401` (`UNAUTHORIZED_ASYMMETRIC_JWT` / `UNAUTHORIZED_LEGACY_JWT`) with no function execution. (2) **Dashboard gate:** `tools/vercel_build_web.sh` passes `RESTOFLOW_STOREFRONT_EDITOR` to the Dashboard build only — `true` ONLY in a Vercel Production build (`VERCEL_ENV=production`) whose env var `RESTOFLOW_STOREFRONT_EDITOR` is exactly `true`, `false` in every other build — and the deployment filter's `BUILD_SCRIPT_HASH` pin follows the script. With the gate closed Settings shows no Storefront card at all; with it open normal owners and managers get the editor and the server still decides who may edit; platform support mode gets no Storefront seams even with it open (`apps/dashboard/test/storefront_dark_gate_test.dart`). (3) **Operating rule:** the variable is read only when a build runs — changing it starts no build, and the deployment filter ignores a redeploy of an unchanged commit (`no_changes`) — so it is set BEFORE the production build that should carry it; for this Work ID it is set right before the merge of PR #317, whose own production build of the merge commit is the enabling deployment. Roll back by promoting the last known-good dark production deployment (no build) and setting the variable to `false`. Publishing a real restaurant remains the owner's own decision; this Work ID publishes none.)*

### 17.1 Order (hard)

0. **Publication approval (before any push, and therefore before the canary; review LIC-3).** The owner approves publication of the v2 branch, with its third-party notices shipping in the deploy bundle and matching the pins: `supabase/config.toml` `static_files` is exactly the five codec `.wasm` files plus `vendor/THIRD_PARTY_NOTICES.txt`, and `test/license.test.mjs` is green on the head to be pushed (every vendored file and the notices byte-exact to their pinned sha-256, the exact vendor file set, the exact `static_files` list). The evidence branch `feat/STOREFRONT-PUBLISH-001-profile-editor-media` (head `3e0c3ccb`), whose unpushed history carries the LGPL-linked ImageMagick wasm, is **never** pushed (**OPEN QUESTION Q-031**). The canary of step 2 is itself a deployment of this same bundle, so it can only follow this step. **The first push creates a real-mode Preview (review FAN-1):** pushing the branch triggers a `resto-flow` Preview build of the Dashboard in real mode against the hosted backend (§17.5). Until steps 1 and 3 its media slots cannot work — the media RPCs and the function do not exist on hosted — and they report the image list and the publishing service as unavailable; that Preview must **not** be used to publish a profile.
1. **Migration** — PRE, apply, POST (§17.2). The `list` / `stage` / `finalize` RPCs the function calls exist only after it.
2. **Hosted canary / performance gate** (§17.4) — one or more time-boxed deployments of the function, each separately authorized, sealed and judged on its own evidence (evidence is never combined across runs, §17.4). REQUIRED before any publication or deploy (owner packet, 2026-09-25).
3. **Function deploy** (§17.3).
4. **Dashboard publication** — the Dashboard's Storefront card reaches users through the `resto-flow` production build, which the merge to `main` triggers (Production Branch `main`, §15), so that merge comes **after** steps 1–3. Publishing a real restaurant's profile afterwards remains the owner's own decision; exposure stays bounded by the protected production storefront (D-040 point 10) — the storefront site, not the Storage URLs of published images (**OPEN QUESTION Q-033**). *(STOREFRONT-INTEGRATE-001, 2026-10-12: for this integration the merge to `main` is **not** the Dashboard publication — it ships the editor compiled off; see the §17 note above.)*

### 17.2 Migration PRE / POST

Preflight is the §16 procedure (the §13 preflight; the project ref confirmed; `supabase migration list --linked` shows exactly `20260925100000` pending; no `db reset`, no seed, no `--include-all`). Run the read-only queries below with `supabase db query --linked` **before** the apply (record every value) and **after** it. The migration's own final block re-asserts the anon set, the `SECURITY DEFINER` set, the five grants and the index predicate, and aborts the transaction otherwise.

| # | Query (read-only) | Expected PRE | Expected AFTER |
|---|---|---|---|
| 1 | §16 query 1 | `anon_exec = 1` (the READ-001 posture) | `anon_exec = 1`; `total` = the PRE value + 5 (the five `public` wrappers) |
| 2 | §16 query 2 | `1` | `1` — the five wrappers are granted to `authenticated` |
| 9 | §16 query 9 | exactly `storefront_menu(text)` | exactly `storefront_menu(text)` — no new anon RPC |
| 10 | §16 query 10 | exactly `storefront_menu(text)` | exactly `storefront_menu(text)` — the wrappers are `SECURITY INVOKER` |
| 15 | `select has_table_privilege('postgres', 'storage.objects', 'SELECT') as pg_objects_select, (select rolbypassrls from pg_roles where rolname = 'postgres') as pg_bypassrls;` | `true, true` | `true, true` — `stage` and `finalize` (DEFINER bodies owned by `postgres`) read `storage.objects` to prove the private original and to check the uploaded object's row; both facts were true locally and on hosted as the sealed plan records them (2026-09-24, `DB_SECURITY_DELTA.md` §2; the read-only STOREFRONT-READ-001 hosted PRE of 2026-09-23 recorded the same hosted values) |
| 16 | `select n.nspname \|\| '.' \|\| p.proname as fn, p.prosecdef, has_function_privilege('authenticated', p.oid, 'EXECUTE') as auth, has_function_privilege('anon', p.oid, 'EXECUTE') as anon, (p.proacl is not null and not exists (select 1 from aclexplode(p.proacl) a where a.grantee = 0)) as public_revoked from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname in ('public', 'app') and p.proname in ('stage_storefront_media', 'finalize_storefront_media', 'cancel_storefront_media', 'retract_storefront_media', 'list_storefront_media') order by 1;` | no rows | ten rows: the five `app.*` rows `prosecdef = true`, the five `public.*` rows `false`; `auth = true`, `anon = false` and `public_revoked = true` on all ten |
| 17 | `select indexdef from pg_indexes where schemaname = 'public' and indexname = 'storefront_media_live_source_idx';` | ends with `WHERE (unpublished_at IS NULL)` (the READ-001 predicate) | ends with `WHERE ((published_at IS NOT NULL) AND (unpublished_at IS NULL))` |
| 18 | `select count(*) filter (where published_at is null) as staged, count(*) filter (where published_at is not null and unpublished_at is null) as live, count(*) filter (where unpublished_at is not null) as retracted from public.storefront_media;` | **record** | identical to PRE — the migration changes no row, and the new predicate covers a subset of the old one, so building the index cannot fail on existing rows |
| 8 | `supabase migration list --linked` | `20260925100000` pending; nothing else | `20260925100000` applied; nothing pending |

§16 queries 3–7, 13 and 14 keep their post-READ-001 expected values; 11 and 12 are recorded as §16 describes. This ticket adds no anon-callable RPC, but the PRE run of queries 1, 3, 6, 9 and 10 still serves as the §16 drift watch.

**Hosted PRE outside the database (read-only; record the values, never a key):**
- **JWT signing mode and the gateway decision (review SEC-2):** record how the project signs user access tokens (the legacy shared secret or asymmetric signing keys) and confirm the decision that the function deploys with `verify_jwt = true` (`supabase/config.toml`; §17.3). Record also, by state only (read on the Dashboard's API-key, JWT-key and Auth settings pages; never a key value): whether the legacy `anon` / `service_role` API keys are enabled (expected **enabled** — the function's upstream `apikey` is the legacy anon key, §17.3; disabled is **STOP**), the legacy JWT secret's state (in use, previously used or revoked), whether anonymous sign-ins are enabled and whether they require a CAPTCHA, and the access-token lifetime (`exp − iat` of a synthetic session token; it sets when the §17.4 item 4 (b6) token must be minted). These settings are **never changed to enable a canary**: when anonymous sign-ins require a CAPTCHA, the §17.4 item 4 (b5) session is minted with a CAPTCHA token the owner solves, or through the device-pairing path. The legacy anon key of §17.4 item 4 (b3) is supplied by the operator by reference, loaded only at send time and checked offline (its payload `role` is `anon` and its `ref` is the project's); its value is never printed or recorded in any evidence. The expired-token, anonymous-session and legacy-anon probes are required on every run: when anonymous sign-ins are off, when neither route is possible, or when the legacy anon key reference is missing or fails its check, the run is **not started**. Confirm that the released `main` has no caller of the storefront media RPCs or of this function. Whether the gateway's `verify_jwt` check accepts genuine session tokens under that signing mode, and which requests it refuses, is proven by §17.4 item 4 on every run (Supabase's pages on the check disagree with each other, and it was observed to let a signed-out session's token through); changing the signing mode, the API keys, the anonymous sign-in or CAPTCHA settings, or turning `verify_jwt` off, is its own reviewed decision.
- **Egress quota (review CRIT-4):** record the plan's egress quota and the current period's usage. Every function call downloads the private original again and the Dashboard sends at most 10 calls per publish press, so one press can read up to 10 × the original's bucket cap — **50 MiB** for a `menu-images` hero (5 MiB cap), **20 MiB** for a receipt logo (2 MiB cap) — plus content-address reads of at most 512 KiB and one upload of at most 512 KiB; each **Try again** can repeat that, and the function has no per-caller rate limit. The owner judges the headroom for the canary and the pilot before step 2, and records the quota and the current period's usage again before the deploy of **each** canary run; a run is not started when either value is missing, or when the remaining quota is less than ten times that run's computed-egress cap.
- **Canary-run PRE (STOREFRONT-CANARY-GATE-001; read-only, recorded before the deploy of each canary run):** the project's plan tier, verified from a recorded read-only source (the organization's billing or plan settings, or a read-only Management API organization or project read, performed by the owner or the log observer) and never hard-coded or inferred — when the tier cannot be verified, the run is **STOPPED before the deploy**; the Edge Function wall-clock limit `T` that Supabase documents for that verified tier (Supabase documents it as the time a worker stays active, during which it can serve several requests); and the log retention of that tier; the run's named independent read-only log observer (named in the run's authorization; it runs every run-wide log query, while the operator records identifiers and bounded windows only and holds no log credential), its availability for the whole live window, and its read path — the Management API logs endpoint `GET /v1/projects/{ref}/analytics/endpoints/logs` (ClickHouse dialect) or Studio's Logs Explorer, read-only enforced where the path allows it — with windows set by SQL timestamp predicates (the API's own range rounds to the minute) of at most 24 h, all reads inside the retention; that every §17.4 item 6 query, and the API gateway log query of §17.4 item 5, has been run read-only on real rows and returned its expected columns (or, only when no real rows are available, the closed candidate map of key names it uses); the documented Edge Function memory and CPU limits, re-read with their retrieval date (256 MB, and 2 s of CPU per request, expected; any other value is **STOP** until the owner re-decides the §17.4 item 2 and 3 bounds); by one read-only query of `pg_roles.rolconfig`, the catalog `statement_timeout` and `lock_timeout` of the `authenticated` and `authenticator` roles (§17.4 item 9 (b) needs an explicit `authenticated` `statement_timeout` of 3–10 s, otherwise **STOP**; the value PostgREST applies can differ until its configuration is reloaded, and the local rehearsal cannot prove the hosted effective value); that the SQL path the run will use for §17.4 item 9 (b) holds one read-only `select pg_sleep(<the longest hold the authorization allows>)` to completion (otherwise the run is not started); the hosted Storage version, if a read-only source shows it (otherwise the owner's written acceptance of the named residual of §17.4 item 9); and, by one unauthenticated `GET` of each production Dashboard origin (`https://app.bizbot.systems/` and `https://resto-flow-phi.vercel.app/`), that each answers `200` with the Dashboard document, with no access-protection redirect and no `Content-Security-Policy` (header or `meta`) whose `connect-src` excludes the project's API host — otherwise §17.4 item 4 (f) cannot run and the run is not started.

### 17.3 Function deploy recipe

- **Gate:** nothing here runs before §17.1 step 0 (the owner's publication approval, with the notices and pins checked). The canary of §17.4 uses this recipe for its time-boxed deployment. The function deploy of §17.1 step 3 follows only once the canary evidence is sealed, and it deploys the bundle that evidence binds: the same shipped bytes (`index.ts`, `lib/` and `vendor/` of the function and the `[functions.storefront-media-publish]` block of `supabase/config.toml`), deployed from the same absolute checkout path, with the same working-tree line endings and the same CLI version. Its `ezbr_sha256` — the hash the CLI computes over the bundle it uploads and sends as deploy metadata (the operator's attestation; whether the platform verifies it is not known) — must equal the value recorded by the canary run whose verdict is used, and the working-tree blob hashes of the shipped files must equal those that run recorded; its first request is the key check of the **Environment** bullet below. Any other value or answer is **STOP**: the function is deleted again and nothing is published.
- From the checkout linked to the confirmed project, with Docker running: `supabase functions deploy storefront-media-publish --project-ref <the ref confirmed in the preflight>` — CLI local (Docker) bundling, the default of CLI 2.107.0 (whose `--use-api` flag is the server-side alternative "without using Docker"). **Never** `--use-api`: server-side bundling of this function's static files was never exercised, and the c4 bundle size was not measured; **never** `--no-verify-jwt` (`verify_jwt = true` in `supabase/config.toml` stays in force, and the function's static guard pins it); **never** `--prune` (it deletes hosted functions that are absent locally).
- The five pinned codec `.wasm` files and `vendor/THIRD_PARTY_NOTICES.txt` ship as static files (`static_files` in `supabase/config.toml`; the notices travel inside every deploy bundle). The engine refuses to start on any `.wasm` whose sha-256 differs from its pin and runs the EDGE-4 self-test before its first use, so a wrong bundle or a runtime that changes the codecs' output surfaces as `503 engine_unavailable`, never as different bytes.
- **Environment:** the function reads only `SUPABASE_URL` and `SUPABASE_ANON_KEY`; set **no** secret for it. The CLI and Management API secrets listing shows custom secrets only, not the variables the platform injects (the 2026-09-26 canary preflight), while Supabase documents `SUPABASE_ANON_KEY` among the default variables of every Edge Function; its presence, and the platform's acceptance of its value, are therefore proven by the deployed function itself before anything else uses it (STOREFRONT-CANARY-GATE-001): right after each deploy — the canary's and that of §17.1 step 3 — one genuine session token of a synthetic user created and deleted under the same authorization (never a real tenant's session), with exactly the body `{"request_id":"not-a-uuid"}`, must get the function's own `400` with exactly the body `{"ok":false,"status":"invalid_request","field":"organization_id","reason":"missing"}` (§17.4 item 4 (c)). The function can give that answer only after GoTrue accepted its own `SUPABASE_ANON_KEY` as the `apikey`: without that setting it answers `500 function_misconfigured`, and with a key the platform refuses it answers `401`. That the value is the legacy anon key rather than a publishable key is inferred from the §17.2 PRE state 'legacy API keys enabled' (GoTrue accepts both). Any other answer is **STOP**: the function is deleted again and nothing else is sent to it — changing the key source is a code change under its own review. The platform's privileged defaults (`SUPABASE_SECRET_KEYS` and the legacy `SUPABASE_SERVICE_ROLE_KEY`, present in every hosted function environment) are never read or used by this function (static guards S1 / S2), and no change may add a read of them.

### 17.4 Hosted canary / performance gate (REQUIRED before any publication or deploy)

A **time-boxed** deployment of the function on the hosted project (recipe §17.3; it is itself a deployment of the v2 bundle, so step 0 of §17.1 comes first), exercised with a synthetic tenant, must show every item below; its evidence is sealed before step 3 of §17.1. Each run is **pre-registered**: its run plan — every row it will send with its expected outcome, any client abort or induced failure, the phase order, the pacing, windows, timeouts, send counts and read schedule, the caps, the upstream health thresholds below, the log queries of item 6 and the evaluator script that computes the verdict (their sha-256 in the preflight) — is sealed before its deploy and named in the owner's authorization, and nothing is added after the deploy. Every function request the harness sends from Node carries `Origin: https://app.bizbot.systems`, as a Dashboard request would; a request sent from a browser carries the `Origin` the browser itself generates. The run plan also fixes the harness's secret-handling invariants, proven by a fixture self-test before the run: the project's secret key is read only inside the harness's admin call and sent only to the pre-registered `/auth/v1/admin/users` paths of synthetic users, never to the function, PostgREST or Storage and never into a child process; every CLI, Flutter and browser child process gets an explicit scrubbed environment; no trace, HAR, video or screenshot of an authenticated page is kept unless its redaction of `authorization`, `apikey`, cookies and password fields is proven before sealing; no browser context registers a request route or any other interception (`route`, `routeFromHAR`, `routeWebSocket`, a HAR replay) or sets extra HTTP headers, so every preflight is the browser's own and reaches the platform; a browser context sends a synthetic credential only to the canary function or, for the Dashboard's own client, to the project's API host; the legacy anon key is loaded only at send time and never written anywhere; a signal handler only sets an abort flag. **Upstream health GO (before the workload only):** within the 10 minutes before the deploy, the harness — as a synthetic user, without the function — calls the upstreams the function uses: three GoTrue `/auth/v1/user` reads, three `list_storefront_media` calls and five authenticated downloads of the largest pre-registered private original; it also reads Supabase's public status page. Every call must answer `2xx` within 3,000 ms (each download byte-equal to its recorded sha-256), and the status page must show no open incident for Auth, Database, Storage, Edge Functions or the API gateway. Any miss means the run is not started then (no deploy, no verdict); the GO check may be repeated after at least 15 minutes, at most three times under one authorization. There is **no** health check, pause or resume after the run's first workload request: from that request on, any unexpected platform or upstream failure, any unplanned `5xx` and any unexpected transport failure is a miss, and the run is **NOT PASSED — STOP** (closing rule below). **Each run is judged on its own evidence only: evidence is never combined across runs, and a rerun repeats every item.** Every failure, anomaly and procedural deviation recorded by an earlier sealed run is mapped in the later run's pack to the row that re-observes it (an unmapped one is a miss). Each run keeps its own sealed verdict, a criterion changed after a run never re-grades that run, and the canary run of 2026-09-26 (pack `storefront-publish-001-edge-canary-run-20260926T015005Z`) keeps its verdict **NOT PASSED — STOP**:

1. **Goldens** — every golden and refusal of `test/goldens.mjs` (identical on Node 22, Node 24 and edge-runtime `v1.74.3` locally) is reproduced byte-for-byte through the deployed function, and the engine starts (the EDGE-4 self-test passes). The workload includes the EDGE-1 PNG with a 256 MiB compressible image-data tail (refused `corrupt`, fast); a 16-bit RGBA PNG at exactly 8 MiP, refused `too_many_pixels` from its IHDR before any inflate (the image-data budget, D-040 point 3); and the accepted worst layouts at the c4 budgets, each derived — a 16-bit RGBA PNG at about 4 MiP (2048 × 2048) and an 8-bit RGBA PNG at 8 MiP (3456 × 2427), each plain and Adam7-interlaced, a progressive 4:2:0 JPEG at 8 MiP and a progressive 4:4:4 JPEG at about 5.3 MiP (2728 × 2048) (review FN-V5).
2. **CPU headroom** (per request; restated by STOREFRONT-CANARY-GATE-001, **DECISION D-041** point 1) — Supabase documents the Edge Function CPU limit as **2 s per request** (async I/O excluded), while one worker can serve several requests; this gate keeps that per-request contract and never reinterprets it as a per-worker limit. The hosted runtime reports CPU only as the `cpu_time_used` of each worker's single terminal event (`Shutdown` or `UncaughtException`, item 6); per the edge-runtime source it is the worker's total over its whole life, its boot, engine initialisation and EDGE-4 self-test included (the hosted accounting is **OPEN QUESTION Q-039**, which does not block this gate). Whichever way the platform accounts it, the total of a worker that served exactly one function request contains that request's CPU, so it is a conservative upper bound of that one request, held to the old ceiling of **≤ 75 % of 2 s, i.e. ≤ 1,500 ms**. The total of a worker that served several requests is never used as a per-request figure; wall time (`execution_time_ms`, round trips), in-function timing and the Dashboard's Metrics charts are never used. **Vectors:** the 14 named worst vectors — the seven accepted worst layouts of item 1 (8-bit RGB PNG at 8 MiP; 8-bit RGBA PNG at 8 MiP (3456 × 2427), plain and Adam7; 16-bit RGBA PNG at about 4 MiP (2048 × 2048), plain and Adam7; progressive 4:2:0 JPEG at 8 MiP; progressive 4:4:4 JPEG at about 5.3 MiP (2728 × 2048)), each at `w480` and at `w960`, at the rung the local reference derives (rung 0), each source and expected derivative sha-256 pre-registered. **Micro-gate:** each vector is invoked **exactly once** per run, in the pre-registered order; no vector is ever re-sent to obtain a clean single-request worker. Before a vector is sent, every earlier function worker of the run has a terminal event, confirmed by the run's named independent read-only log observer (the confirmation and its query are recorded in the pack); the vector's request is then the only function request in flight, and the next vector — or, after the fourteenth, the overlap burst — is sent only after the observer has confirmed this vector's worker's terminal event. **PASS requires, for every vector:** its answer is the pre-registered `200 published` with the derivative's sha-256 equal to the local reference; its `execution_id` served exactly one function request (exactly one `function_edge_logs` row) and has exactly one `Boot` and one terminal event, and that terminal event precedes the next function request of the run; and its `cpu_time_used` is **≤ 1,500 ms**. A vector whose worker served any other function request, a terminal event not found within `T` + 60 s of the vector's answer (`T` = the documented wall-clock limit of the plan tier verified in the §17.2 canary-run PRE), or a missing row, `Boot`, terminal event or `cpu_time_used` is a miss, and the run is **NOT PASSED — STOP** (closing rule). **Overlap (resource pressure only):** after the fourteenth vector's terminal event, one burst of the seven `w960` vectors, every call sent before the first answer, each answering its pre-registered `200 published`; it shows only that overlapping load ends without a CPU kill — its workers' totals are recorded and are never used as, or in place of, a per-request measurement. **No CPU kill:** zero `CPUTime` terminal events and no `546` / `WORKER_RESOURCE_LIMIT` answer in the whole run. If item 2 fails, the remedy is a narrower c4 envelope — a new owner decision (D-040 point 3) — never an in-function guard; changing the ceiling is an architecture change (closing rule below), derived from documented platform limits, never from calibration or run data, and never applied to the run that motivated it. The first run (2026-09-26) keeps its verdict; its figures are calibration only. Local reference (edge runtime `v1.74.3`, wall time per derive): the slowest vector of the final parity run 283 ms; the accepted worst layouts above, worst derive 373 ms (120 derives spread over at least 54 short-lived worker instances, not one reused worker — see item 3) and 341 ms in a fresh worker per source (worst round trip 956 ms).
3. **Long-lived worker memory** (review V-2; restated by STOREFRONT-CANARY-GATE-001, **DECISION D-041** point 3) — the platform cannot be made to reuse one worker: under its `per_worker` policy an idle worker at or above half its memory limit is early-dropped, a busy one keeps receiving requests, and the only hosted memory figure is one sample per worker at shutdown, taken after the worker's last request — after a full garbage collection on some retirement paths and without one on others — so no hosted figure is a peak. Accumulation is therefore proven **locally**, where reuse can be forced, and the canary checks that no hosted worker was killed for memory; **DECISION D-041** point 3 requires every codec, the PNG decoder and the resize module included, to be a fresh WebAssembly instance per call (a compiled module may stay cached per worker), so that no codec heap outlives its request; that change is implemented and reviewed under Work ID STOREFRONT-MEDIA-MEMORY-001 (it is not in the bundle at `f0b1002f`), and the canary runs only on a bundle that contains it. **Local proof** (before the canary, on the exact bundle tree to be deployed, bound by its shipped-file blob hashes so that a later test-only commit does not void it; `per_worker`; one user worker whose CPU and wall-clock limits are raised out of the way and which is held busy for the whole run by one pending request; a scratch wrapper serving the bundle's unchanged `createDeriver` one derive per request, holding each request's original bytes and encoded output alive until its response is written, as the handler does, and reporting an isolate id and `Deno.memoryUsage()`; the seven accepted worst layouts of item 1), run on edge runtime `v1.74.3` **and** on the latest edge-runtime release at the time of the run, each by recorded digest: (a) **negative control** — the same protocol against `f0b1002f` (one PNG decoder and resize module per worker) must hit the memory limit within its first 100 derives, otherwise the harness is invalid; (b) at the **256 MiB** limit, at least 30 rounds and 500 derives that cycle the §17.4 order (8-bit RGB PNG at 8 MiP, 8-bit RGBA Adam7 PNG at 8 MiP (3456 × 2427), 16-bit RGBA PNG at about 4 MiP, progressive 4:4:4 JPEG at about 5.3 MiP, progressive 4:2:0 JPEG at 8 MiP), its reverse with the 8-bit RGBA PNG at 8 MiP and the 16-bit RGBA Adam7 PNG at about 4 MiP added, and an ascending-then-descending order, each for `w480` then `w960` and every rung until derived; (c) the same protocol at a **192 MiB** limit (75 % of 256 MiB, and below the 244.1 MiB of a decimal 256 MB), 10 rounds; (d) at 256 MiB, 5 rounds of six pairs of simultaneous `w960` worst-layout derives in the same worker. (b)–(d) each pass only if **one** worker answered every request (otherwise the run is invalid, which is a failure), with **zero** memory-limit kills and zero untyped `5xx` or transport failures, every derived sha-256 equal to its golden, and, for (b), the lowest heap + external total of rounds 21–30 at most 8 MiB above the lowest of rounds 1–10 (about 2.8 times the floor spread of the planning measurement; over the roughly 330 derives between the two windows it detects a leak of about 25 KiB per derive). The local proof stands for the hosted runtime only under the **ASSUMPTIONS** of **DECISION D-041** point 3 (**OPEN QUESTION Q-041**): hosted accounting counts heap + external memory (a malloced-memory term is covered by the 192 MiB run's margin), the hosted limit is at least 244.1 MiB (covered by (c)), and the hosted runtime behaves as one of the two tested releases (its version is not observable from outside). Two simultaneous worst-case derives keep less than 25 % margin (they failed at 208 MiB in the planning measurement), and three or more are not proven: a named residual (**OPEN QUESTION Q-040**). **On the canary** (item 6's capture window and sealed per-worker table): **zero** `Memory` terminal events, zero `WORKER_RESOURCE_LIMIT` (`546`) answers, and `mem_check_captured.exceeded` never true where the field is present. Every `Shutdown`'s `memory_used` total / heap / external is recorded; a sample of more than 201,326,592 bytes (192 MiB), a zero or a missing sample is recorded as an adverse fact that carries forward into every later run — it is a post-request point sample, not a pass/fail threshold. The hosted workload is every worker of the run, items 1 and 2 included (no separate repeated sequence). A missing terminal event, or logs past their retention, is a failure, never a pass. The documented memory limit recorded in the §17.2 canary-run PRE must be 256 MB; any other value is **STOP**. Adverse evidence carries forward: the first run (bundle `f0b1002f`) recorded — per the independent log observer's calibration read, unsealed until the next run's pre-registration seals it — a shutdown sample of 218,687,708 bytes (81.5 % of 256 MiB), and a local reproduction of that bundle in a busy worker hit the memory limit after 6–11 derives (10 kills in 100 derives).
4. **Gateway, JWT signing and CORS** (review SEC-2; restated by STOREFRONT-CANARY-GATE-001 to the observed and documented `verify_jwt` semantics, **DECISION D-041** point 2) — the authentication boundary is the function's own check ([API_CONTRACT](API_CONTRACT.md) §4.44: a JWT-shaped bearer, then GoTrue, then a non-anonymous `authenticated` principal, all before any RPC, download or engine work). The platform gateway's `verify_jwt` check is defence in depth (D-040 point 2): it refuses a request with neither an `Authorization` nor an `apikey` header and a JWT it cannot verify, and — by the platform design documented at the time of writing, although Supabase's pages disagree with each other — lets through the project's publishable and secret API keys on either header; it was observed to let a signed-out session's token through (2026-09-26). Because the documentation is inconsistent, the gateway's behaviour is re-observed on every run. Record the signing mode (the `alg` / `kid` of a synthetic session token against the JWKS) with the §17.2 PRE facts. Each probe below is sent once, in the pre-registered order, with a well-formed JSON body (so no transport guard answers first); its status, body, `x-deno-execution-id`, `sb-error-code`, `sb-request-id` and every `access-control-*` header are recorded, and its server time is read from the `sb-request-id` (never the operator clock). The probes of (a)–(c) are sent from Node with the `Origin` of a Dashboard request (introduction above): they prove refusals, zero work and exact headers, and are never described as browser checks — only (f) proves what a browser does. A **gateway refusal** is a `401` with an `sb-error-code` beginning `UNAUTHORIZED_` and no `x-deno-execution-id`; a **function refusal** is a `401` with exactly the body `{"ok":false,"status":"unauthenticated"}` and a non-empty `x-deno-execution-id`. A probe not sent, not answered within the run plan's timeout, or answered otherwise than its row requires is **FAIL**.
   - **(a) Refused at the gateway** — anything else, a function refusal included, is **FAIL** (the defence-in-depth layer is then not in effect): (a1) a `POST` with neither an `Authorization` nor an `apikey` header; (a2) an HS256 JWT signed with a random secret; (a3) an ES256 JWT naming the project's current signing `kid` but signed with a random P-256 key; (a4) an ES256 JWT with a random `kid` and a random key (another project's token, from this project's view). (a2)–(a4) also carry the publishable key in `apikey`, as a real attacker's request would. Body: a dummy request of random identifiers.
   - **(b) Refused `401` with zero privileged work, at either layer** (the refusing layer is recorded; any other answer is **FAIL**): (b1) the publishable key in `apikey` and no `Authorization`; (b2) the publishable key as the bearer; (b3) the legacy anon key as the bearer (the key the operator supplies by reference, which passed its offline check, §17.2; its value is never recorded); (b4) the token of a tenant-A owner session signed out with `scope=local`; (b5) the JWT of one anonymous session created for the canary (its auth user is deleted by its recorded id under item 11); (b6) a tenant-A session token minted before the deploy and sent at least 30 s after its `exp`. All six are sent on every run. (b1)–(b2) carry the dummy body; (b3)–(b6) carry a **discriminating** body — a valid publish of an existing tenant-A original — which any bypass of the check would answer `200`, `202` or `403`, not `401`. **Zero privileged work** means: tenant A's `storefront_media`, `management_request_results` and `audit_events` rows and `storefront-media` objects are unchanged across the (b) block; and, at the deployed bytes (§17.3), the function refuses (b1)–(b2) before any upstream call and (b3)–(b6) after its GoTrue call only — proven by the required unit tests F2, F29, F34 and F38 (F38 is added, before any canary run, by the test-only follow-up of STOREFRONT-CANARY-GATE-001) and by the local real-GoTrue refusal lane ([TESTING_STRATEGY](TESTING_STRATEGY.md) §6) at the deployed head.
   - **(c) Genuine session** — a synthetic tenant-A session token with exactly the body `{"request_id":"not-a-uuid"}` passes the gateway and gets the function's `400` with exactly the body `{"ok":false,"status":"invalid_request","field":"organization_id","reason":"missing"}` (the function checks for missing keys before it checks identifiers), with no write; it is the first function request after the deploy and doubles as the key check of §17.3.
   - **(d) CORS of the function** — every answer the function itself authors in the whole run — `OPTIONS` `204` and every response whose body parses as the contract `{ ok, status, … }` — has `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods: POST, OPTIONS`, `Access-Control-Allow-Headers: authorization, x-client-info, apikey, content-type` and `Access-Control-Max-Age: 600` with exactly those values, and no `Access-Control-Allow-Credentials`; any other `access-control-*` header is recorded ([API_CONTRACT](API_CONTRACT.md) §4.44). An answer the platform authors — an `sb-error-code` of `WORKER_…`, `BOOT_ERROR` or `IDLE_TIMEOUT`, or no contract body — is classified separately and is a miss under the closing rule unless item 9 names it. The calls are bearer-token only and use no cookies, so the wildcard origin is expected, not a failure (an origin allowlist would be its own Work ID with a contract change). The browser's own preflight at each production Dashboard origin ((f)) gets `204` from the function with exactly that set.
   - **(e) Readability of a gateway refusal** — the platform owns these headers; every gateway refusal of a request that carries an `apikey` — (a2)–(a4) and any (b) probe the gateway refuses — must be **readable** by the Dashboard: `Access-Control-Allow-Origin` present and equal to `*` or to the request's `Origin`, and, when its `content-type` is `application/json`, a body that parses (so the Dart client reads a `401`, not a transport failure). Its `Allow-Methods` / `Allow-Headers` are recorded, not required (a browser checks them only on a preflight, which the function answers). (a1)'s headers are recorded, not required: no Dashboard request is sent without an `apikey`.
   - **(f) A real browser at both production origins, without interception** — for each production Dashboard origin (`https://app.bizbot.systems` and `https://resto-flow-phi.vercel.app`, §5.1), Chromium opens one fresh browser context — no request route or other interception, no extra headers, service workers blocked, the `User-Agent` `rf-canary/<run id>/browser/<origin 1 or 2>` — and loads that origin's real Dashboard document normally. From inside that page, with the browser's native `fetch` (checked before use), so that the browser itself generates the `Origin` and the `OPTIONS` preflight, it sends the function, with the Dart client's header names (`authorization`, `apikey`, `content-type`, `x-client-info`): (c)'s token and body; then (a3)'s token with the dummy body; then (b6)'s token with the dummy body. **PASS** at each origin only if: the three `fetch`es resolve — a readable `400` with (c)'s exact body, then two readable `401`s whose bodies parse (a rejected `fetch`, a CORS failure, is **FAIL**); the browser's own network events, observed read-only through the DevTools protocol, show a preflight before the first `POST` — `OPTIONS`, initiator `preflight`, `Origin` equal to that origin, `Access-Control-Request-Method: POST`, `Access-Control-Request-Headers` naming exactly those four headers — answered `204` with (d)'s exact set (any further preflight must be answered the same way); and item 6 finds, under that context's tag, each such `OPTIONS` in `function_edge_logs` with a non-empty `execution_id` and status `204` — the proof that the browser's own preflight reached the function (a preflight answered anywhere else leaves no such row). The production Dashboard pages serve `main`, which does not call this function; only these `fetch`es do.
   - **No credentialed CORS** — no response of the whole run, the function's or the gateway's, carries `Access-Control-Allow-Credentials`.
   The gateway layer is exercised only here (the evidence-branch end-to-end harness substituted it).
5. **Authentication and authority (reviews SEC-1 / SEC-2 / R-003)** — against the hosted function and database, with synthetic tenants A and B:
   - a successful publish by a **restaurant_owner** or **org_owner** of tenant A, and by a **manager** of tenant A (the role contract is manager+, rank ≥ 2);
   - a **cashier** of tenant A is refused `403 permission_denied` before any download or stage;
   - a **manager of tenant B** naming tenant A's restaurant is refused `403`, with no download, no row and no object;
   - an otherwise-valid request of a manager of tenant A whose `source_key` is an existing original **owned by tenant B** is refused by field validation, before any lookup: **HTTP 400** with body `status: "invalid_request"`, `field: "source_key"`, `reason: "mismatch"` (the key's organization / restaurant prefix does not match the request; API_CONTRACT §4.44) — never `403` / `404` — with nothing downloaded, no row and no object;
   - the legacy anon key as the bearer, the token of a signed-out session, an anonymous device / kiosk session's JWT and an expired session token are each refused `401` with zero privileged work — by the gateway or by the function (`unauthenticated`), the refusing layer recorded — while carrying a request that would otherwise publish or be refused `403` (item 4 (b3)–(b6); SEC-1); their inputs are confirmed before the run (§17.2), all four are sent on every run, and a probe that cannot be sent is a miss;
   - every Storage object written is owned by the **caller's** auth user and every RPC runs as the caller (caller-context Storage / RPC), and no request uses a `service_role` key — proven by observation, not by the harness's own count: every `audit_events` row the run's publishes wrote names the synthetic caller as its actor; an owner census of every `storefront-media` object of the synthetic tenants, taken after the run's last write, finds each owned by the user whose request wrote it; and a pre-registered read-only query of the API gateway logs over the capture window, filtered to the function's upstream paths (`/rest/v1/rpc/…_storefront_media`, and `/storage/v1/object/` under the run's synthetic prefixes) and returning counts only, finds zero requests whose `apikey` or bearer role is `service_role` or a secret key, while the same query finds the harness's own Admin API calls on their pre-registered admin paths (the positive control that the field is visible; if key discovery finds no such field, the run is not started).
6. **Function logs and worker lifecycles** (restated by STOREFRONT-CANARY-GATE-001, **DECISION D-041** point 4) — judged only on this run's deployment, from the hosted log sources `function_edge_logs` and `function_logs`, by read-only queries whose text is sealed with the run plan and run through the read path recorded in the §17.2 canary-run PRE. Evidence of an earlier run never counts for this item. A clause that cannot be evaluated, or an expected row still missing at the last read, is **FAIL**; a key name the queries need that is outside the pre-registered candidate map is a **STOP** before any verdict (the run is not passed, its adverse facts carry forward, and it is never re-graded):
   - **Keys, scope and timing:** only rows whose `function_id` is the canary function's and whose `deployment_id` was recorded at its deploy. Every request the harness sends to the function from Node carries the `User-Agent` `rf-canary/<run id>/<seq>/<attempt>` (generic, no personal data); each browser context carries `rf-canary/<run id>/browser/<context>`, has one request in flight at a time and sealed step boundaries, and its responses' headers are read from the browser's own network events; the `sb-request-id` and `x-deno-execution-id` of every response are recorded. Rows are attributed to requests by the per-request key that key discovery shows in `function_edge_logs` (`sb-request-id` or the tag) and by `execution_id`, never by timestamp alone; where no per-request key exists (a browser step), by the step's sealed boundaries, status and `execution_id`. The queries select only timestamps, ids, statuses, the tag, event types, levels, lifecycle figures and match results — never an IP address, a token claim or a message. Server time is the operator clock minus the median offset measured from the UUIDv7 `sb-request-id`s of the run's responses (+2.24–2.34 s on the first run). Requests are paced below the platform's log event threshold (100 events per 10 s). The capture window runs from the deploy to 15 minutes after the deletion, which follows the last answer without an idle wait; every read falls after every worker's terminal event can have been logged and inside the log retention (the run plan fixes the schedule); item 2's per-vector confirmations are read by the run's named independent observer on the same path — the operator records identifiers and bounded windows and holds no log credential.
   - **Positive controls (all required):** the run's first function request (the §17.3 key check) is found with a non-empty `execution_id` that has a `Boot` event; at least one gateway refusal of item 4 (a) is found with an empty `execution_id` and status `401`; a key discovery of both sources (key names and counts only) shows the request key, execution id, event type, level, shutdown reason, CPU time and memory keys, and the discovered names are the ones the queries use; every allowlist pattern, detector and identifier list below, evaluated by the log store on sealed literal strings (one that must match and one that must not, never log text), gives the expected result; and the induced engine failure below is found.
   - **Accounting:** each function request the harness sent has at most one `function_edge_logs` row, and each one that received a response has exactly one; no row in scope belongs to a request the harness did not send. Every row with an empty `execution_id` is a probe the run plan allows to be refused at the gateway, answered `401` with an `sb-error-code` starting `UNAUTHORIZED_`. The non-empty `execution_id`s of the rows, the ids of the `Boot` events and the ids of the terminal events are one and the same set; each id has exactly one `Boot` and exactly one terminal event — a `Shutdown` or an `UncaughtException`, never both — no later than `T` + 60 s after its `Boot` (`T` = the documented wall-clock limit of the plan tier verified in the §17.2 canary-run PRE); and there is no `BootFailure`.
   - **Terminal reasons:** `EarlyDrop` (the runtime retiring a worker once every request on it has been answered) is allowed on any worker. `TerminationRequested` (a platform deploy or update, or the function's deletion) is allowed on any worker none of whose requests was lost, and is recorded; one on a worker with a lost request is **FAIL** — a request is **lost** when it got no answer, a transport failure or an answer the run plan did not name in advance (the outcomes that item 9 (b), (c) and (d) name in advance are not lost). `UncaughtException` is allowed only on the worker of the induced engine failure. `Memory`, `CPUTime`, `WallClockTime`, `EventLoopCompleted` or any other reason is **FAIL** (the run plan names no intentional kill).
   - **Induced engine failure (required, exactly one; item 9 (d)):** the synthetic manager of tenant A uploads the fixture `bad_png_filter_type` (`test/fixtures.mjs`: a valid PNG container whose decoder throws) as a private logo and publishes it **once — never retried** — with no other harness request in flight around it (the run plan fixes the quiet interval). Its worker ends with exactly one `UncaughtException`; when key discovery shows that the event carries a message field, the message must contain `storefront-media-publish: retiring a worker whose engine is not trusted`, and when that field is present but empty for this event the verdict records the retirement proof as inferred; no other worker of the run has an `UncaughtException`. The event's keys are those of the closed candidate map (the exception and `cpu_time_used`); its `cpu_time_used` is recorded where present and is not an input of item 2.
   - **Log content:** the log store classifies every `function_logs` row in scope, and the query returns only its timestamp, `execution_id`, event type, level, message length and the match results — never the message. Every row other than a `Boot` or `Shutdown` event matches one allowlist entry: **A1** `^storefront-media-publish internal_error: [A-Za-z][A-Za-z0-9]{0,63}\s*$` (the function's catch-all line, [API_CONTRACT](API_CONTRACT.md) §4.44), only on a worker that answered a request `500`; **A2** the `UncaughtException` of the induced engine failure's worker, as above; **A3** the runtime's own error line for an answer it could not deliver (its fixed text class pre-registered from the local client-abort test; allowed, not required), only on the worker of item 9 (c)'s aborted request or of the induced failure. On every row, lifecycle events included, the detectors find nothing: a JWT (`eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}`), `sb_publishable_`, `sb_secret_`, `(?i)bearer\s`, or an e-mail address (`[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}`); on the A2 and A3 rows, also no synthetic organisation, restaurant, user, `request_id` or uploaded-source id of the run (A1's character set cannot carry one). An unmatched row or any detector hit is **FAIL**; the pack records only that row's metadata. A new allowlist entry is an owner decision taken before a run, never for the run that found the row.
   - **Sealed per-worker table (the input of items 2 and 3):** one row per worker — `execution_id`, the requests it served and whether any of them overlapped, its `Boot` timestamp and boot time, the terminal event type and reason, the terminal event's `cpu_time_used` (the isolate's cumulative CPU, never a per-request figure), and for a `Shutdown` its `memory_used` total / heap / external and `mem_check_captured.exceeded` where present. Items 2 (on its micro-gate workers) and 3 are judged on exactly these rows; this item sets no CPU or memory threshold, and no CPU figure is ever estimated from wall time, in-function timing or the Dashboard's Metrics charts.
7. **Secrets and configuration (names only)** — list, by **name only**, the **custom** Edge Function secrets and the project configuration relevant to this function, and prove that **no custom** S3 access key and no custom admin / `service_role` secret was added for it. The Supabase platform injects default environment variables into every hosted Edge Function — `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEYS` and `SUPABASE_SECRET_KEYS`, and the legacy `SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY` — so the **presence** of those platform-default names is expected and is **not** a failure; the requirement is that this function never **reads or uses** them: the deployed source has zero references to `SUPABASE_SECRET_KEYS`, `SUPABASE_SERVICE_ROLE_KEY` or any other RLS-bypassing Supabase credential (static guard S1 refuses the names, S2 allows exactly two environment reads), it reads only `SUPABASE_URL` and the low-privilege `SUPABASE_ANON_KEY` (the reviewed compatible key path; moving to `SUPABASE_PUBLISHABLE_KEYS` is a code change under its own review) and sends the caller's `Authorization` bearer JWT, and item 5 proves that every write still runs under the caller's RLS / rank context. **Never record a secret value.**
8. **A real client publish (review CRIT-3)** — one publish through the canary from the Dashboard's own Dart client (`SupabaseStorefrontFunctionInvoker`), from a Dashboard build of the canaried commit in Chromium, covering the request shape, the browser's own CORS preflight, the ladder and the slot assignment end to end (the Dashboard-to-function wire path was otherwise proven only against test doubles). The build is served by a local static server at a loopback origin: the production origins serve `main`, which has no storefront publisher until the publication branch merges, and serving the unmerged build at a production origin would need request interception, which the harness never uses. Its browser context has no request route or other interception, blocks service workers and carries the `User-Agent` `rf-canary/<run id>/browser/item8`; the browser's own preflight, with its loopback `Origin`, must reach the function (item 6 finds its `OPTIONS` row under that tag, status `204`). The client's identity is recorded (the `apps/dashboard/lib/src/storefront` tree, the root `pubspec.lock`, the scratch harness entrypoint and the Flutter SDK version). The production origins are proven by item 4 (f). Item 8 also creates the profile row that item 9 (b) needs.
9. **Kill convergence and reconciliation** (no test hook; restated by STOREFRONT-CANARY-GATE-001, **DECISION D-041** point 5) — the deployed bundle carries **no** fault or kill hook, and none is added for the canary (static guard S2, and S8 once STOREFRONT-MEDIA-MEMORY-001 adds it — lexical guards, with code review as the backstop). A death at any point leaves only the upstream calls that had already committed: `stage` and `finalize` are single transactions that commit or roll back whole, and PostgREST does not cancel them when the caller is gone; that Storage records an object only after a complete upload is **inferred** for the hosted Storage (proven for the `supabase/storage` source at `7a0dd891` only; the hosted version is recorded in the §17.2 canary-run PRE when a read-only source shows it, otherwise a death during an upload is a named residual of **DECISION D-041**, linked to **OPEN QUESTION Q-032**, that the owner accepts in writing before the run). The gate therefore proves convergence from every state a death can leave — nothing, STAGED, STAGED + object, LIVE with the answer lost — instead of timing a platform kill, which the hosted runtime offers no deterministic way to cause. (a)–(e) must all pass:
   - (a) **Local true kills** (sealed evidence, on a function source — `test/` excluded — and a migration identical to the deployed ones): the end-to-end run's CPU-limit kill mid-derive before `stage`, its three edge-runtime SIGKILLs with the request parked on a row lock in `stage` (then let through) and in `finalize` (then cancelled; then let through), and a SIGKILL during the upload (the Storage version recorded) each converged on a same-`request_id` retry to exactly one LIVE row and one object; and the local engine-retirement run passed, including a co-resident victim's convergence ([TESTING_STRATEGY](TESTING_STRATEGY.md) §6).
   - (b) **Hosted interruption between upload and `finalize`, through the Dashboard.** Preconditions, checked before any function request of an attempt: the §17.2 canary-run PRE shows an explicit `authenticated` `statement_timeout` `t` of 3–10 s (otherwise **STOP**) and a SQL path that held the longest allowed hold; item 8 has created the profile row; one operator session, marked by a pre-registered `application_name`, holds `FOR NO KEY UPDATE` on the synthetic tenant's profile row only — exactly one row, never more than 40 s, whatever `t` is — and a `NOWAIT` probe of that row fails with `55P03`. The run's authorization allows `NOWAIT` only as this synthetic canary-lock preflight and verification — probes of the synthetic profile row and of the synthetic restaurant row, never of any other row — and allows cancelling or releasing only the canary's own marked lock session: its own `COMMIT` or `ROLLBACK`, else `pg_cancel_backend` of that session's pid and, when the session is idle in a transaction, `pg_terminate_backend` of that same pid — never another session (an overrun is a miss). A publish from item 8's Dashboard build in the browser (a scratch harness entrypoint mounts the unchanged Storefront media card with its real publisher and repositories, and reports the card's state and actions only as the run plan's pre-registered console markers; no production code changes), of a small source whose derivative is not yet registered for the restaurant, must show: exactly two invocations with the same body, each answered `503 upstream_unavailable` or `500 internal_error` with `uncertain: true` no sooner than `t` and at most 8 s later (if the first answer falls outside that interval, the lock is released at once and (b) is **FAIL**); then a `list_storefront_media` and a profile read issued after the second answer, and the card's unknown-outcome message with **Try again** enabled. At that moment the profile-row probe still fails, a `NOWAIT` probe of the restaurant row succeeds (no RPC is parked), and the operator's read equals what the Dashboard read: the media row STAGED, its object present with the staged size and `image/webp`, the profile unchanged. After the lock ends (the probe succeeds), **Try again** — the card's own control, invoked through its own `onPressed` callback only after the entrypoint has reported it enabled (`CANARY_9B_CARD` with `retryEnabled: true`) — sends the same `request_id` and rung and gets `200 published`; the slot is then assigned once (profile version + 1), and the media has exactly one `settings.storefront.media.published` audit row.
   - (c) **Hosted answer lost mid-flight:** a request whose client aborts within 400 ms leaves one of the four states above, and two retries with the same `request_id` answer `200` (`idempotent_replay: true` when the state was LIVE).
   - (d) **Hosted engine retirement (item 6's induced engine failure):** one publish of the malformed PNG `bad_png_filter_type` by the synthetic manager, sent **once and never retried**, answers `422 refused` `decode_failed` or an answer without the contract body — both named in advance, so neither is a miss under the closing rule and the request is outside (e); item 6 finds its worker's single `UncaughtException`; and a `list_storefront_media` and a database and Storage read find no row, object or ledger claim for its `request_id`.
   - (e) **Final state of the whole run:** every other request of the run whose outcome was unknown — any answer the Dashboard retries: a `5xx`, an uncontracted status, a transport failure or a malformed `200`, including any platform kill that items 2, 3 and 6 record — was resent with the same `request_id` before item 11, only to reconcile and confirm its authoritative state (such a resend never erases the miss; closing rule). Each of them that ends `200`, and those of (b) and (c), leaves exactly one LIVE row and one object byte-equal to its golden, no STAGED row of that source and variant, and exactly one `stage` and one `finalize` ledger claim under its derived ids; no profile slot of the synthetic tenant points at a row that is not LIVE.
   Attempts: at most one RPC parked at any time and at most 120 s of lock time in total; a precondition of (b) that fails before its first function request is a miss (**NOT PASSED — STOP**; there is no second attempt); a deviation observed after an attempt's first function request is a miss and an adverse fact, never repeated to obtain a pass; anything not observed is **FAIL**; an outcome that (b), (c) or (d) names in advance is not a lost request (item 6). A platform CPU or memory kill is not induced; one that happens anyway is covered by (e) and stays a miss under items 2, 3 and 6.
10. **Egress per invocation (review CRIT-4)** — the Storage egress of one full ladder (five rungs) and of one retry is measured and recorded against the quota recorded in the §17.2 PRE.
11. **Removal** — the canary deployment is deleted afterwards. Its synthetic tenant, originals and derivatives are removed under the same approval, which names the removal method, because no application path deletes a `storefront-media` object (**OPEN QUESTION Q-032**); its append-only `audit_events` rows remain (**DECISION D-013**).

Items 1–11 are all required before any production release or publication. Any miss is **STOP**: no deploy and no Dashboard publication. A pre-registered row, or an item, that is not observed within its run's caps is a miss, and so is any answer or event the run plan did not name in advance — any `5xx`, `546`, unexpected transport failure or other unexpected platform or upstream failure anywhere in the run, whatever item it belongs to; an outcome the run plan pre-registers (the refusals of items 4 and 5, the fault-injection outcomes of item 9 (b)–(d)) is not a miss when it matches its exact expected result. **STOP** means: from the first unexpected miss, no new test case, phase or workload request is started, and the rest of the batch is not run merely to collect more results; only these continue — bounded read-only log and evidence capture; authoritative state re-reads; a same-`request_id` resend of an already-started request whose outcome is unknown or partial, only to reconcile and confirm its authoritative state (item 9 (e)), which never erases the original miss and never lets the run continue as a pass; the authorized synthetic cleanup of Storage objects and rows; the synthetic Auth-user cleanup; removal of the temporary function; the final cleanup verification; and the sealing of the evidence pack. The upstream calls of each unexpected answer are attributed from the API gateway logs (path, status and duration only, filtered to the synthetic caller) and recorded. A canary run is never repeated merely until one passes: after a run that did not pass, a new run requires a root-cause review of its misses and a fresh owner authorization. Widening the c4 envelope or changing the recipe to fit is a new owner decision (D-040 points 1 and 3). Changing a criterion of this section is an architecture change (**DECISION D-041**; [AGENT_WORKFLOW](AGENT_WORKFLOW.md) §9), approved before the run it governs.

### 17.5 Publication fan-out

**Recomputed from the actual changed paths of the v2 branch before the first push**; the figures of the evidence branch and the sealed plan's projection (`PUBLICATION_FANOUT.md`, computed for the B1 path set) do not carry over. The method is `decide()` of `tools/vercel/ignore-build.mjs` for each project's selector (`product` for `resto-flow`, `marketing` for `bizbot-site`, `storefront` for `bizbot-storefront`; §15), not `category()` alone (review FAN-3). The branch changes `supabase/functions/storefront-media-publish/**` (including the vendored codecs, the notices and a nested `.gitattributes` — not the repository-root `.gitattributes` the build filter classifies as `checkout_config`), `supabase/config.toml`, the migration and tests, one `.github/workflows/ci.yml` step, `apps/dashboard/**`, `packages/l10n/**` (the ARB files and the generated localizations) and `docs/**`.

**Recomputed at the v2 head that carries this text** (base `6cf6c20f`, which is also the `main` the owner's remote showed on 2026-09-25): 88 changed paths. Method: the per-path `category()` table, and `decide()` itself per selector in a scratch clone, as Vercel would run it for the branch's first push (`VERCEL_ENV=preview`, no previous success, baseline = production `main` fetched from the trusted source, injected through the engine's own test seam as a local copy whose `main` is `6cf6c20f`), and again with `VERCEL_GIT_PREVIOUS_SHA` = the base; both replays give the same decisions.

| Project (selector) | Decision | Why |
| --- | --- | --- |
| `resto-flow` (`product`) | **BUILD** (`relevant_changes`) | 22 `product_runtime` paths: 15 under `apps/dashboard/lib` and 7 under `packages/l10n/lib` (the three ARB files and the four generated localization files); the 12 `apps/dashboard/test` paths are `tests_native_docs`, and the 54 `supabase/**`, `.github/**` and `docs/**` paths are `tests_docs` |
| `bizbot-site` (`marketing`) | IGNORE (`unaffected_changes`) | 34 `product_only`, 54 `tests_docs` |
| `bizbot-storefront` (`storefront`) | IGNORE (`unaffected_changes`) | 34 `product_only`, 54 `tests_docs` |

If `main` has moved when the branch is first pushed, the hosted baseline is the newer `main`, and the figures are recomputed then.

Whatever the figures, `resto-flow` builds **one Preview per push that changes product inputs** (the Dashboard and `packages/l10n` runtime paths) and one Production build on merge, and the first such Preview runs the Storefront editor in real mode against the hosted backend (§17.1 step 0). Nothing is pushed or deployed under this Work ID until the owner approves (§17.1 step 0).

## 18. BIZBOT-PAYMENTS-ZCREDIT-PILOT-001 — hosted prerequisites (NOT executed)

> Docs-only plan under **DECISION D-051 / D-052 / D-053 / D-054 / D-055 / D-056 / D-057 / D-058** ([API_CONTRACT](API_CONTRACT.md) §4.55; [execution packet](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001.md)). Nothing here is executed by an agent; every step is owner-approved separately after code review. Secret VALUES, terminal numbers, PIN-pad identifiers, serials and the designated device's UUID never appear in this repository (the UUID is recorded in the 001H operations evidence). The function name `pos-card-charge` is the proposed name of §4.55.1 (fixed by 001E). 001G and 001H are owner-approved Work IDs (2026-10-21, **D-053** point 10).

### 18.1 Order (hard — the packet §1 sequencing governs)
*Dated status (2026-11-14, `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001H-PILOT-OPS`): the section heading's "(NOT executed)" and its preamble describe the plan as first written. Steps 1–3 are done (the dated notes of steps 2 and 3); steps 4–9 are not executed. The order of steps 4–7 is the accepted sequence of the 001H readiness records: dark deployment → signed pilot APK → TEST configuration and binding with every flag OFF → provider-profile wiring → PRE / POST and hold / closure preparation and rehearsal → the physical TEST. The wiring never moves before the dark deployment or before the TEST configuration.*
1. 001A and 001B merged (decisions and contract).
2. 001D, 001E, 001C, 001F and 001G merged (code with fakes only; nothing deployed). *(Done — dated note of 2026-11-14, from the accepted merge records: P1, 001D, #381 → `cac03522` (2026-11-05); P2, the 001E family with G1, #390 → `99292fa5` (2026-11-10); P3, 001C, #394 → `4508afbd` (2026-11-12); P4, 001F, #396 → `36b8d5c5` and P5, 001G, #398 → `2f5b8087` (2026-11-13); P6, the 001H readiness packet, #399 → `f00bae32` (2026-11-13). `BIZBOT-PAYMENTS-ZCREDIT-HYGIENE-001` (GR-18) landed by #400 → `009597d4` (2026-11-14; `main` CI run 43589538752, push, attempt 1, success).)*
3. The 001D migration applied with PRE / POST (§18.2). *(Done for 001D on 2026-11-09, by the one authorized invocation of the §18.2b exact-gap mode; G1 (`20261109143313`) is also recorded in the hosted ledger. See the dated status note of §18.2. Neither migration is applied again.)*
4. The 001E function deployed dark: `POS_CARD_PAYMENTS_ENABLED` unset (OFF) and no provider configuration secret (§18.3). *(2026-11-14: from an exact reviewed merged commit whose `index.ts` passes `providerProfile: null`, without provider activation — no provider secret, flag, binding or revision. Not executed: the dated read of §18.2 did not list the function.)*
5. The dedicated signed pilot build from the exact reviewed and merged source follows the release ledger under its own Work ID (**D-053** point 6). *(2026-11-14: the build contains the accepted POS integration — 001C and 001F — and D9, `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-D9-SAFETY-COPY-001`: the owner-approved ar / he / en sentence under the localization key `posCardTestOrderHoldSafety`, shown in the TEST-only notice area of `ProviderCardPaymentView`, beside the existing TEST notice, for TEST attempts only. D9 is in no pilot APK as of 2026-11-14. GR-01 of the 001H readiness register closes only when the sentence is present in the installed signed pilot APK; D9's local implementation or its merge does not close it.)*
6. Owner-approved TEST secret setup (§18.4) — only after the owner has sealed, outside Git, the evidence that identifies the exact non-settling TEST facility (the test base URL / environment; the test credential record with its mode and scope; the test terminal / PIN-pad binding; the test-card status; written or provider-portal evidence that they cannot settle or move real money; the exact key / purpose / environment mapping — **Q-047**) and the sealed key-format evidence (**Q-049**). This is a hard owner gate: before it, no provider secret, provider call, test-card use or terminal payment action; a missing or failed package is never replaced by a first charge (**D-051** point 7, **D-058** points 1–2). *(2026-11-14: **D-065** (2026-11-04) closed **Q-047**, and closed **Q-049** for the phase-1 TEST only with the existing formatter `alpha16-l32-v1`; the gate still holds until the deployment gates LG-08 and LG-09 are met (**D-065** point 7), with the **Q-050** confirmation sealed by reference. The setup is owner-present: the accepted TEST configuration installed by the encrypted-member route of §18.4, then the designated device bound `configured` through `app.set_payment_terminal`. The master flag stays unset, no operator revision is ON, the POS Lab toggle stays OFF, and zero provider requests are verified. Nothing is armed at this step; arming belongs to the physical-TEST window of step 7 (c), before the run's PIN session and before PRE.)*
7. Owner-approved physical TEST run of §18.4 in TEST mode *(reworded 2026-11-14: its earlier name for this run was a label defined nowhere)*. After step 6, in this order: (a) the reviewed provider-profile wiring, under its own approved Work ID (`providerProfile` non-null at the deployed commit), deployed after the TEST configuration with the master flag OFF — never before the step-4 dark deployment or the step-6 configuration; (b) the current PRE / POST form and the hold / closure calls prepared and rehearsed (§18.4); (c) the physical TEST itself, separately authorized and owner-present.
8. Evidence review. *(A TEST-only acceptance, E2-B included (**D-065** point 5); it is never a LIVE approval.)*
9. Production enablement is a separate approval: the restaurant's LIVE credential record (`mode='live'`, `scope='merchant'`, its own `restaurant_id`) and the designated device's new `live` mapping row, written only through `app.set_payment_terminal` after the `test` row is `retired` and only when no `payment.create` of the device is pending or in flight and no legacy card attempt is pending on the till — from `configured` on the till refuses the hand-recorded Card tender (**D-053** points 5–6, **D-057** point 4), the LIVE operator revision with its required `max_live_amount_minor` set by an attested owner approver (**D-056** points 5 and 9, **D-057** point 6; *under **D-075**, once its migration is applied, the first LIVE payment's revision is the explicitly bounded one of `app.set_card_payments_pilot_bounded` — `max_live_attempts = 1`, confirmed by a direct read before any attempt — which admits one newly created LIVE attempt whatever its outcome*), the accountant's confirmation of the tax / receipt document flow (**D-053** point 8, **Q-052**), the orphan runbook rehearsed ([RUNBOOKS](RUNBOOKS.md) §8), **Q-048** resolved or its interim explicitly accepted by the command room and recorded in the 001H evidence, and `DASHBOARD-COLLECTED-LABEL-001` deployed — the label and the `sales_summary` fallback — or the owner's recorded acceptance of the all-tender "Cash collected" mislabel and of that fallback (**D-057** point 8, **D-058** point 4). The `live` row enters `enabled` only through the **LIVE activation gate** (**D-057** point 4): no pending or unconfirmed legacy card attempt on the till; no relevant `payment.create` backlog or ambiguity; no unresolved TEST or LIVE attempt; the exact reviewed pilot build installed; the shift state known; the evidence sealed — the server refuses the step while an attempt of the device is unresolved or a `payment.create` of the device is pending or in flight, and the sealed evidence covers the rest; a failed gate means no LIVE transition. The configuration environment is never switched while an attempt of either mode still needs it for a status lookup (a `sent`, `unknown` or `released` attempt without a `resolution`, one freed by `free_order` included — [API_CONTRACT](API_CONTRACT.md) §4.55.9) (**D-057** point 8). *(2026-11-14: an accepted TEST run changes none of these gates. Open at that date, per the accepted records: `DASHBOARD-COLLECTED-LABEL-001` (the all-tender "Cash collected" label and the `sales_summary` fallback; not waived); **Q-048**; E2-B, and **Q-049** for LIVE with the provider's long-term lookup retention (OPEN_FOR_LIVE, **D-065**); **Q-052**; the reconciliation join key (GR-31); the **D-063** LIVE resolution path; and the LIVE flows, under their own Work ID.)*

### 18.2 Migration PRE / POST (001D)
- **Dated status (2026-11-14, `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001H-PILOT-OPS`; a record of history, not a fresh observation).** 001D (`20261104141959`) was applied to hosted on 2026-11-09 by the one authorized invocation of the §18.2b exact-gap mode (`BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D-EXACT-GAP-APPLY-POST-388-001`: wrapper `APPLIED_EXACT_GAP`, independent final read `ALL_POST_COMPARISONS_PASS`, hosted then at 189 versions). G1 (`20261109143313`, merged by #390) is recorded in the hosted ledger: the command room's read-only read of 2026-11-11 found its row, and both `card_attempt_finish` definitions equal to the pinned values. The PRE / POST below stay as the record of the 001D plan; they are not an instruction to apply 001D or G1 again. The latest accepted hosted snapshot is `BIZBOT-PAYMENTS-ZCREDIT-POST-P6-STATE-READ-001`, read-only, on 2026-11-13 between 22:43Z and 22:52Z, after P6: 193 ledger rows, equal to the migration files of the merge commit `f00bae32`; 001D and G1 each recorded once; both `card_attempt_finish` layers in their accepted G1 form; for the pilot organization, no pilot revision, no `app.payment_terminals` row and no card attempt; `pos-card-charge` and its two secret names not listed in the selected project. That is a dated observation in that scope, not a guarantee that the state is unchanged; a later hosted step reads again the facts it relies on.
- PRE: `supabase migration list --linked` equals the repository *(2026-11-04, GR-37: for 001D the ledger and pending-list read is the bounded wrapper's own dry run of §18.2b; `--linked` and the CLI's login-role and pooler paths are not used)*; `information_schema.tables` has none of `app.card_provider_attempts`, `app.payment_terminals`, `app.card_provider_private_events`, `app.card_attempt_identity_tombstones` and `app.card_payments_pilot_revisions`; record the pilot branch's `payments` count by method and status; save the `pg_get_functiondef` text, its hash and the ACL of every function 001D re-creates — `app.sync_push`, `app.pin_session_capabilities` and `app.pos_order_snapshots` (with their unchanged `public.*` INVOKER wrappers), `app.audit_category`, `app.audit_safe_detail`, `app.audit_action_has_detail`, `app.owner_audit_events`, and `app.close_shift` if 001D re-creates it — and the hash of `app.record_payment` (**D-057** point 8); T-023 green on the ephemeral local stack.
- POST: the five tables (`app.card_provider_attempts`, `app.payment_terminals`, `app.card_provider_private_events`, `app.card_attempt_identity_tombstones`, `app.card_payments_pilot_revisions`) exist with RLS enabled + forced, the `deny_client` policy and no grant to any app role; the grant posture of §4.55.10 holds, enumerated for `anon`, `authenticated` and `service_role` on both layers — the `authenticated` EXECUTE grants of the family are exactly `public.card_attempt_context` and `public.owner_card_attempts` with their `app.*` bodies (PUBLIC, `anon`, `service_role` revoked on both layers); `card_attempt_claim`, `card_attempt_adapter_read`, `card_attempt_finish`, `card_attempt_mark_release_requested`, `card_attempt_mark_recording_result` and `card_attempt_free_order` granted to `service_role` only on both layers (**D-058** point 9), the five other than `card_attempt_finish` with the required final `p_caller_auth_user_id uuid` and no old or defaulted overload (**D-060** point 2); `app.card_claim_guard`, `app.card_recording_resume_guard`, the lock helpers `app.card_identity_lock` and `app.card_terminal_lock`, the caller-binding helper `app.card_caller_binding_denial`, `app.set_card_payments_pilot`, `app.set_payment_terminal`, `app.card_attempt_resolve_orphan`, `app.card_attempt_set_incident_hold`, `app.purge_expired_test_card_attempts` and the helper `app.card_safe_text_ok` with no app-role grant and no wrapper; the REPORT-123 family guard passes (no `public.*` INVOKER wrapper granted to `authenticated` whose `app.*` counterpart is not); `app.sync_push` re-created with exactly its seven changes (**D-056** point 8, **D-058**, **D-060**) — the support-context admission guard as the body's first statement (**D-060** point 1), the six guarded arms (the five money arms plus the **D-055** `shift.close` exclusion), the **D-054** recording-reopen step in the valid-device ledger-claim step (carrying, per **D-057** point 3 and **D-058** point 11, the field-by-field stored-versus-resent comparison, the protected `recording_resume` parse at the per-operation boundary of both paths before the fingerprint step (which also refuses a non-empty `depends_on` beside the key; the revoked-device path refuses malformed control data and never reopens) and the `resume_authority_required` check in the ledger-claim step's adopt branch for a `pending` row), the card-sensitive single-operation check, the card-sensitive transient classification, the admission serialization (the terminal / device lock of a call that holds a `payment.create` and the full-identity lock before each `payment.create`'s ledger-claim step, in both paths) and the pre-ledger TEST refusal — and an otherwise identical body (the diff against the PRE-saved definition text is those seven changes only); every other function of the PRE list compared against its saved text, hash and ACL — the diff is its documented change only (`app.pin_session_capabilities` the `card_terminal_enabled` / `card_terminal_mode` keys of §4.30b, `app.pos_order_snapshots` the `card_attempt_in_progress` key of §4.30c and its claim-signal watermark (both over the order's LIVE attempts of the same organization, branch and order; the newest `claim_signal_at` joined into `sync_at`, **D-059** point 1 — a named 001D extension, not part of the original two-key list), the Activity-log functions the `card_attempt.*` additions below) and every ACL is identical (**D-057** point 8); `app.card_provider_attempts` carries the frozen `shift_id` / `cash_drawer_session_id` / initiating-actor columns, the `local_operation_id` UUID v4 CHECK, the two `bytea` key digests and the two outbound keys, each with its ledger-wide UNIQUE constraint, and the formatter version (**D-058** point 2), `provider_anomaly_code` / `charge_may_exist`, the TEST NULL CHECKs and the field-specific CHECKs of **D-058** point 10 and no provider free-text column; `app.card_provider_private_events` carries the immutability trigger (the hold metadata of a `mode='test'` event only), the two deduplication indexes (**D-058** points 7, 10 and 12) and the CHECK that a `mode='test'` event names its device (**D-059** point 3); `app.card_provider_attempts` also carries the trigger-maintained `claim_signal_at` (**D-059** point 1), and the purge's signature is `(text, text, uuid, integer)`; `app.card_attempt_identity_tombstones` carries the identity primary key, the UUID v4 CHECK and the UNIQUE digests and outbound keys (**D-058** point 7); `app.card_payments_pilot_revisions` carries the pilot-scope CHECK, the field-rule CHECKs and the append-only trigger; `app.payment_terminals` carries the lifecycle CHECK and transition trigger, the one-current-row-per-device unique constraint and the partial unique `(organization_id) WHERE lifecycle IN ('enabled','draining')` (**D-057** point 4); no `public.*` wrapper and no other caller exists for `app.close_shift` or `app.reconcile_shift`; `app.audit_category`, `app.audit_safe_detail`, `app.audit_action_has_detail` and `app.owner_audit_events` are re-created for the `card_attempt.*` family only (the payments rule, its safe keys and the four sensitive actions of §4.33) and are otherwise identical (their diff against the PRE-saved text is those additions only); the T-023 lock-order stress (an ordinary and a printer-only branch), concurrency, paid-order, anomaly, single-operation and transient cases and the **D-057** identity-first, Resume-authority, terminal-binding, claim-freshness and TEST-minimisation cases and the **D-058** identity-lock, terminal-lock, pre-ledger TEST refusal, service-only `free_order`, key-digest, field-rule, Resume-exactness, private-event and purge-barrier cases are green on the ephemeral local stack and `app.record_payment`'s definition hash unchanged; no row exists in the five tables; the pilot branch's `payments` count is unchanged; on the ephemeral local stack a smoke cash `payment.create` from a device without a mapping row behaves exactly as before; the hosted POST runs no money-moving smoke — a refusal-path probe (`payment.create` with no open shift → the existing `precondition_failed` detail) proves the guarded arm is reached and passes through unchanged; the mode-aware claim checks are proven on the local stack only (a `test` row with a `live` record, a `live` row with a `test` record and a `live` record of another restaurant are each refused `card_payments_disabled` with a private security event, and `card_attempt_adapter_read` given a mismatched record for a `sent` / `unknown` / `released` attempt answers `provider_unavailable` with a private security event).

### 18.2a Future operational safeguards (recorded 2026-10-25; not executed)
- Recorded by the 001D local integration continuation (command-room decision of 2026-10-25, S14 C): 001D stays unmerged until the pilot rollout prerequisites and the separately approved deployment sequence are ready; no hosted-migration freeze is imposed on other work and no early dark cutover is authorized. When the 001D migration is later on `main` and applied under its own approval:
- Merging is not applying: the 001D migration reaches hosted only through its own owner-approved §18.2 cutover.
- The pending list is approved in advance: `supabase migration list --linked` and the `supabase db push --dry-run` listing equal exactly the approved list — no migration rides along as a passenger and no remote-only version exists; no `--include-all` and no `migration repair` without the owner's explicit re-confirmation. *(2026-11-04, GR-37: for 001D the pending list is read by the bounded wrapper's own dry run over the passwordless direct `--db-url` of §18.2b; `--linked` and the passwordless CLI login path are not used. The wrapper itself never passes `--include-all` and never calls `migration repair`; such a step would be a separate, owner-approved operation outside that route.)*
- The definitions, hashes, owners and ACLs of every re-created function are pinned in PRE and compared in POST; any later migration that re-creates `app.sync_push`, `app.pin_session_capabilities`, `app.pos_order_snapshots` or the four Activity-log functions is written on a `main` that contains 001D and is never applied out of order.
- PRE also records a read-only hosted PostgreSQL and Unicode version check (001D packet §11 item 28), the owner's backup-posture decision, a quiet window (the migration creates foreign keys to seven live tables and sets no `lock_timeout`) and the hosted ledger state. *(2026-11-04, GR-37: the migration body still sets none; the apply itself carries `lock_timeout=5s` and `statement_timeout=60s` through the bounded wrapper of §18.2b.)*
- POST reconciles exactly: the approved list applied and nothing pending; the always-on changes (the support refusal of `app.sync_push` and its reach to web-order acceptance, the `shift.close` single-operation and transient rules, the advisory and claim-guard locks, the two new `authenticated` RPCs, the snapshot join) checked at definition level; still no money-moving smoke. The cutover runs only from a commit whose `db-tests` job is green.
- These safeguards authorize no hosted command, credential read, migration repair or rollout. Repository migration order is not hosted ledger state, and the always-on changes are not erased by payment flags being OFF.
- *(2026-11-14: the condition "when the 001D migration is later on `main` and applied" is met for 001D, and G1 is recorded in the hosted ledger as well — the dated status note of §18.2. The bullets above are their history, not a pending apply.)*

### 18.2b Bounded migration apply (GR-37; recorded 2026-11-04; the hosted apply stays held)
- Recorded by BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D-MIGRATION-REORDER-001 under the command room's approved route (APPROVE_MODIFIED_GR37_DB_URL_OPTIONS_ROUTE, 2026-11-04). It authorizes no hosted command: the hosted apply needs its own owner approval and the PRE gate below.
- **The only apply route.** `node tools/supabase/bounded-db-push.mjs --mode hosted --project-ref <ref> --workdir <an LF checkout> --apply`, with `BIZBOT_GR37_DB_URL`, `BIZBOT_GR37_PASSFILE` and `BIZBOT_GR37_SUPABASE_CLI` set in its environment, never on its command line. The frozen migration body is unchanged; there is no `--include-all`, no `migration repair`, no manual ledger write and no retry.
- **Why the URL carries the settings.** The installed Supabase CLI 2.107.0 does not read `PGOPTIONS`. The wrapper therefore adds the libpq `options` parameter to a passwordless `--db-url`: `lock_timeout=5s`, `statement_timeout=60s` and `application_name=bizbot_gr37_001d_v1`, fixed (no other option is accepted). Startup options are the session's reset values, so they survive the `RESET ALL` the CLI runs before each migration file. The URL shape is `postgresql://postgres@<direct-host>:5432/postgres?options=-c%20lock_timeout%3D5s%20-c%20statement_timeout%3D60s%20-c%20application_name%3Dbizbot_gr37_001d_v1`.
- **Credentials and transport.** The password comes only from an owner-private passfile — outside the repository, every worktree and the evidence store, compared in canonical long form so that an 8.3 short name or a device-path spelling cannot hide the location; owner-only ACL on Windows, mode 0600 elsewhere; exactly one exact entry for the endpoint, no wildcard; read as the CLI's own reader (pgpassfile v1.0.0) reads it, and refused when a line could be read differently (surrounding whitespace, a character outside printable ASCII, an escape other than `\\` or `\:`, or other than five fields) — passed to the CLI as `PGPASSFILE` in the child environment only. The child environment is an allowlist, so `PGPASSWORD`, `SUPABASE_DB_PASSWORD`, `PGOPTIONS`, `PGSERVICE*`, `PGAPPNAME`, every other `SUPABASE_*` and every `*DEBUG*` variable never reach the CLI, and telemetry is off. `PGSSLMODE=require` keeps TLS mandatory whatever the CLI's default (2.107.0 also refuses a server without TLS by default); it encrypts the session but does not verify the server certificate, and `verify-full` with a pinned CA is outside the approved route. Pooler hosts and port 6543 are refused; hosted mode accepts only `postgres@db.<ref>.supabase.co:5432/postgres`. `--debug`, any debug environment variable, a non-empty `NODE_OPTIONS` and an inspector or preload flag on the wrapper's own Node process refuse the run. The wrapper never prints the password, the URL, the passfile's path or content, or a token; it redacts the CLI's output and never relays the CLI's advice to repair, pull, reset or pass `--include-all`.
- **Gates.** It refuses unless `supabase.exe` and the `supabase-go.exe` beside it match their pinned SHA-256 (the members of the official 2.107.0 Windows x64 archive) and the CLI reports 2.107.0; `20261104141959_bizbot_zcredit_001d_server_ledger.sql` exists with the raw SHA-256 `468768f89029a0fb131869f754d5374127930b8bf05b48cd8de19d645546352e` (a CRLF working copy fails, so the apply runs from an LF checkout), is the newest local migration and alone owns its version; and the CLI's dry run lists exactly that one migration. Without `--apply` it stops after the dry run. The push gets one attempt, and a dry run checks the result.
- **Failure rule.** Any failure is STOP: preserve the evidence and forward-fix under a new approval; never retry and never repair. The verdicts: `REFUSED <code>` (exit 2) pushes nothing, whether it comes before the CLI runs or after a dry run whose list is not exactly the 001D file; `RESULT: DRY_RUN_FAILED` (exit 3), `RESULT: PUSH_FAILED` (exit 3) and `RESULT: POSTCHECK_MISMATCH` (exit 4) are STOP lines; only `RESULT: CHECKED` (exit 0, without `--apply`) and `RESULT: APPLIED` (exit 0) are not. A lock or statement timeout rolls the whole file back and leaves no history row (proven locally). A hosted version that sorts after the 001D file and is absent from the local folder makes the dry run fail before any push (proven locally): STOP and re-version on a `main` that contains that version, under a new approval — never `migration repair`, `db pull` or `--include-all`. The wrapper sets no wall-clock bound of its own (the server-side timeouts bound each statement); if a run is interrupted, the ledger is read, read-only, before anything else.
- **Local proof.** On disposable local targets only — a password-required PostgreSQL 17 target (scram-sha-256 and TLS) and the current-`main` schema with only 001D pending — recorded in the MIGRATION-REORDER-001 execution packet §12.
- **Hosted PRE gate (held; read-only; before any hosted apply):** the direct host is reachable (otherwise STOP — never fall back to a pooler); TLS is active on the session; the project, database and user are the expected ones; the passfile entry matches exactly that direct endpoint; no pooler fallback exists; the startup timeout settings are observed on the session or source-pinned by this mechanism (the wrapper's fixed options and the CLI pin); and the hosted ledger lists exactly the current-`main` versions, so the dry run shows only 001D.
- **Later migrations.** #379's `20261104131256` reached `main` and, per its own release record, hosted before 001D; `20261104141959` sorts after it. G1 (`20261027211023` on its unpublished branch) is re-versioned to `20261109143313`, after `20261104141959`, by the P2 candidate `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-P2-INTEGRATION-001` with its SQL bytes unchanged (its header comment names 001D by the pre-publication file name `20261023225657_bizbot_zcredit_001d_server_ledger.sql`, the same migration as `20261104141959`; the frozen bytes are not edited); it can only be applied after 001D, and any migration applied after 001D is written on a `main` that contains 001D.
- **Platform.** The binary pins are Windows x64 only; another platform needs its own pin under a new approval.
- **D-066 amendment (2026-11-05, BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D-EXACT-GAP-APPLY-001, as corrected by its CORRECTIONS-001 and re-pinned to `main` `0fe8ef80` by its REPIN-001; the hosted apply stays held).** Hosted applied #380's `20261105025413` and `20261105025604` and #382's `20261105141815` before 001D, through the official Supabase migration operation. The "Later migrations" rule above and the failure rule's "re-version … never `--include-all`" therefore cannot be met for 001D as merged.
  - **Superseded for this one mode.** Three statements above describe the default route and do not hold for the exact-gap mode below:
    - §18.2a's "The wrapper itself never passes `--include-all` …": this mode adds `--include-all` itself, to one read-only dry run (after the local, credential, CLI and PRE gates) and to the one push (after every gate);
    - §18.2b's "**The only apply route.** … there is no `--include-all`": this mode is a second approved route, for this one gap only;
    - "`verify-full` with a pinned CA is outside the approved route": this mode requires `verify-full` with the owner-private CA, and hosted mode accepts only the pinned CA.

    Four more §18.2b specifics describe the default route only. This mode has its own counterparts, below:
    - the gate that the 001D file is the newest local migration: here the pinned five-file tail;
    - the URL with exactly the three settings: the read-only sessions add `default_transaction_read_only=on`;
    - `PGSSLMODE=require`, which does not verify the certificate: here `verify-full`;
    - the verdict list: here its own verdicts.

    The rest holds for both routes: the passfile rules (this mode is stricter: exactly one active entry in total, the exact target), the child environment's allowlist, the direct host and no pooler, the debug refusals, the redaction, one attempt and no retry, and STOP on any failure.
  - **The route.** **DECISION D-066** keeps version `20261104141959` and adds one reviewed exact-gap mode: `node tools/supabase/bounded-db-push.mjs --mode hosted --project-ref <ref> --workdir <a pristine LF checkout of main> --exact-gap BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D-EXACT-GAP-APPLY-001 [--apply]`. Its environment carries `BIZBOT_GR37_DB_URL`, `BIZBOT_GR37_PASSFILE`, `BIZBOT_GR37_SUPABASE_CLI` and `BIZBOT_GR37_SSLROOTCERT` (the owner-private CA), never its command line.
  - **What it requires.** It is the only approved use of `--include-all`, for this one gap only:
    - the owner-private passfile must hold exactly one active entry in total (comments and empty lines aside): the exact target, with a non-empty password; a second active entry of any host, port, database or user is refused;
    - the local folder must be the pinned 188-file `main` set, and the workdir's other inputs to the CLI are pinned too: `supabase/config.toml` with `main`'s bytes, no dotenv file other than `.env.example` in the workdir or its `supabase/` folder (a dotenv file can set `PGSERVICE*`, which outranks `PGSSLMODE`), and no linked project;
    - a read-only, `verify-full` session (hosted mode accepts only the pinned CA) must find PostgreSQL `server_version_num` 170006 with `TimeZone` UTC (checked again immediately before the push; the access pins are PostgreSQL 17.6 values) and the pinned 187-version hosted shape: the one gap, the four single stored statements, no 001D object, the seven functions 001D re-creates in their pinned pre-001D form (body, owner, the EXECUTE bits the file sets and their exact access: every grantee, privilege, grant option and grantor), the #379 / #380 / #382 surfaces, and #382's own relation, functions and Storage policies exactly as pinned from the current-`main` sequential reference (each function's whole definition, the relation's catalog line, the policies' expressions, owners and exact access);
    - a read-only `--include-all` dry run must list exactly 001D;
    - one push follows an unchanged re-read of the database and a last re-check of the local folder;
    - the read-only POST requires 188 versions equal to the local set, the 001D row as pinned (its 125 recorded statements and their digest), a normal dry run that is up to date, `migration list` without divergence, the 001D manifest with the exact access of every 001D function, table, column and the sequence (every grantee, privilege, grant option and grantor, as pinned from the local sequential reference; the four known-role bits stay as diagnostics), #382's surface and every policy on `storage.objects` identical to PRE, and unchanged catalog digests of every other `app` / `public` function (identity, body, security definer, config, volatility, language, owner, ACL), of every other relation there (kind, RLS, owner, ACL, columns, constraints, policies, triggers, indexes) and of every default privilege. Nothing else is compared: not view definitions or options, other function attributes, other object classes, other schemas or table rows. The access of the objects 001D creates comes from the push itself (the server's default privileges for `postgres`; the pins are PostgreSQL 17.6 values, a version PRE requires), so only POST can check it: a difference there ends in `POSTCHECK_MISMATCH` after the push.
  - **The pg-delta post-step.** `main`'s `config.toml` enables the pinned CLI's experimental pg-delta step. After a real push it writes the CLI's own CA bundle into the workdir, starts an edge-runtime container for a catalog export, and opens a further session. The mode turns it off for its child processes (`SUPABASE_EXPERIMENTAL_PGDELTA_ENABLED=false`); locally the push then opens exactly one read-write session and writes no pg-delta file. This amendment does not change the default route's child environment.
  - **Verdicts.** `REFUSED <code>` (exit 2); `RESULT: CHECKED_EXACT_GAP` and `RESULT: APPLIED_EXACT_GAP` (exit 0); `RESULT: PRE_READ_FAILED`, `RESULT: DRY_RUN_FAILED` and `RESULT: PUSH_FAILED` (exit 3); `RESULT: POSTCHECK_MISMATCH` (exit 4). Every STOP keeps the failure rule above: no retry, no repair.
  - **What stays as it was.** Generic `--include-all`, `migration repair` and manual history writes stay forbidden, and the default route above is unchanged.
  - **The workdir.** It must be a pristine LF checkout of `main`: the mode pins its migrations, its `config.toml`, its dotenv files and its link state. The pinned CLI also treats a URL that matches the workdir's own local stack as "the local database" and skips TLS; the mode refuses that.
  - **Proof and gates.** The local proof (a sequential and a gap database, compared as equivalent) is in the [execution packet](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001D_EXACT_GAP_APPLY_001_EXECUTION.md) and, for the current-`main` repin, the [REPIN-001 execution packet](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001D_EXACT_GAP_APPLY_001_REPIN_001_EXECUTION.md). The hosted run needs its own owner authorization, and runs under the external 10-minute process-tree watchdog. It starts with a check-mode run (no `--apply`), which reads the hosted shape before any push. The command room already observed the #379 / #380 stored names and statement hashes through an authorized read-only query on 2026-11-05 and, for REPIN-001 the same day, the hosted version count (187), its newest version (`20261105141815`), the absent 001D history row, private card tables and `card_attempt` function family, and the runtime; the check-mode run revalidates them immediately before the apply (and reads #382's stored row, pinned from the reviewed file), and the apply run's own PRE checks them again. Those earlier observations are evidence; they never substitute for the final PRE.
- **D-067 amendment (2026-11-06, BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D-EXACT-GAP-HOSTED-PRE-COMPAT-001; the hosted check and apply stay held).** The read-only hosted check of 2026-11-06 stopped at its first PRE: six of the seven re-created functions hold their reviewed pre-001D body in an exact legacy CRLF form, and hosted's default privileges are not the local reference's. **DECISION D-067** amends the exact-gap mode above:
  - **Line endings.** The read-only state also gives each selected function's LF-normalized body SHA-256 (each CRLF pair replaced by one LF, nothing else), its CR, LF and CRLF-pair counts and whether a lone CR exists, all inside the state fingerprint; the raw body SHA-256 stays. PRE accepts a re-created function only in its canonical LF form or — `app.sync_push`, `app.pin_session_capabilities`, `app.pos_order_snapshots`, `app.audit_action_has_detail`, `app.audit_safe_detail` and `app.owner_audit_events` only — in its exact reviewed legacy CRLF form (the raw and the normalized SHA-256 and the three counts pinned). `app.audit_category` and every other selected function are accepted in canonical LF only, and POST accepts only the canonical LF form. A refusal names the function and the rule only (`recreated_eol` or `recreated_drift` and `selected_function_eol` at PRE; `post_function_eol` at POST).
  - **Default privileges.** The digest the first PRE reads is the run's baseline; it is never compared with a local reference. The second PRE refuses another value (`default_acl_changed`), and POST reports one as a mismatch (`post_unchanged`). The exact POST access of every 001D function, table, column and the sequence stays required, so an extra grant that a default privilege gives a new object still fails POST.
  - **The second PRE.** The check route now reads the state again after its dry run, as the apply route does before its push: the session (read-only, encrypted, the fixed startup settings), the runtime, then the Default ACL against the baseline, then the whole fingerprint (one more read-only session). A run prints the form each re-created function was accepted in, the Default ACL baseline and the state fingerprint, as digests only.
  - **Proof and gates.** The local hosted-shape proof is in the [D-067 execution packet](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001D_EXACT_GAP_HOSTED_PRE_COMPAT_001_EXECUTION.md). The hosted run still needs its own owner authorization and starts again with a check-mode run of this code.
- **D-068 amendment (2026-11-08, BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D-EXACT-GAP-POST-386-REPIN-001; the hosted check and apply stay held).** #386 merged as `main` `28c41911` with `20261108085442_bizbot_pos_long_shift_alerts_001.sql`, and hosted received that migration through the official operation before 001D (its stored statement is the whole file, SHA-256 `7bd3b894…`). **DECISION D-068** re-pins the exact-gap mode to that shape: the local folder must be the pinned 189-file `main` set with the tail `20261104131256`, `20261104141959`, `20261105025413`, `20261105025604`, `20261105141815`, `20261108085442`; the read-only PRE must find 188 hosted versions ending `20261104131256`, `20261105025413`, `20261105025604`, `20261105141815`, `20261108085442`, the one gap `20261104141959`, the five single stored statements with their pinned SHA-256 values, and, besides everything D-066 and D-067 require, #386's named surface exactly as pinned from the current-`main` sequential reference (28 functions, four relations and twelve triggers, with their identity, definitions, owners and exact access; `surface386_*` refusals); POST requires 189 versions equal to the local set and #386's surface identical to PRE (`post_surface386`), and every #386 function canonical LF. The mode's flag value is unchanged. Generic `--include-all`, `migration repair` and manual history writes stay forbidden; the default route is unchanged.
  - **The APPLY-002 attempt and its runner.** The attempt of 2026-11-08 stopped before any push (`main` had moved and #386 had merged, and the outside-Git runner handed the watchdog a script path as the program); that authorization is expired, and a future apply needs a new Work ID, a fresh owner quiet-window confirmation, a read-only check-mode run of this code and a runner that starts every Node child through `process.execPath`.
  - **Proof and gates.** The local proof on the current shape (a sequential 189-version database and a 188-version hosted-shape database with the one gap, compared as equivalent after the apply) is in the [D-068 execution packet](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001D_EXACT_GAP_POST_386_REPIN_001_EXECUTION.md). The hosted run still needs its own owner authorization and starts again with a check-mode run of this code.
- **Dated status (2026-11-14).** The one authorized invocation of the exact-gap mode applied 001D on 2026-11-09 (the §18.2 status note). That mode was approved for that one gap only; it is spent and is not run again. The words "the hosted apply stays held" in the heading and the amendments above are historical for 001D. Any later hosted apply needs its own route, pins and approval.

### 18.3 Function deploy (001E) — dark
- `supabase functions deploy pos-card-charge --project-ref <confirmed ref>` (proposed name, §4.55.1) from the linked checkout with the CLI's local Docker bundling; never `--use-api`, never `--prune`; `verify_jwt=false` per `config.toml` (the handler's JWT check and the SQL proof are the boundary); the static guard proves that the service-role credential is read in the ledger module only and that no service-only call precedes a successful context proof; record the `ezbr_sha256`.
- Probe: a POST without a JWT → 401; a well-formed `start` with the flag OFF → `card_payments_disabled` with no ledger row and no outbound provider request (verified by the ledger count and the function's refusal order of §4.55.4).
- *(Dated 2026-11-14, §18.1 step 4.)* The deploy commit is an exact reviewed merged commit whose `index.ts` passes `providerProfile: null`, so `start` answers `provider_unavailable` before any database read even with the flag on; the wiring is the later deploy of §18.1 step 7 (a). No provider activation: no `POS_CARD_PROVIDER_CONFIG`, the master flag unset, no binding, no revision. Record the source commit with the `ezbr_sha256`, and run the Edge suite under Node and Deno on that exact commit (GR-30). The probes are the two above; a `status` / `release` probe is avoided, because its context proof may renew a device session. Not executed as of the dated read of §18.2.
- *(Dated 2026-12-05, **D-073** point 5; a plan, not executed.)* A function carrying the lookup reservation needs migration `20261205120000` (the column `lookup_reserved_at` and the service-only pair `card_attempt_lookup_reserve`, `service_role` on both layers) applied on the hosted database **before** the deployment, under its own exact owner approval; deployed without it, every `status` lookup answers `unavailable` (503) with no provider request (fail closed). The function deployed before it never calls the reservation and is unaffected by the migration, so a rollback of the function to its previous artifact needs no database change and the additive migration stays in place. The POST of that migration shows the column, the pair with its grants exactly as the pgTAP schema-ACL pins state, and no other change to the family.
- *(Dated 2026-12-05, **D-074**; a plan, not executed.)* Migration `20261205130000` (the column `charge_evidence_at` and the re-emitted `app.card_attempt_free_order`, `app.card_attempts_guard` and `app.card_attempts_insert_guard`) follows `20261205120000` and is applied on the hosted database under its own exact owner approval, before the POS changes that depend on it merge; the checks before and after are in the [execution record](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001F_LIVE_FLOWS_001_EXECUTION.md) §7.6. It deploys no function and moves no profile projection. It is forward-only: the deployed function and the merged POS keep working against it (a reused reference is now refused, `confirmation_required`).
- *(Dated 2026-12-05, **D-075**; a plan, not executed.)* Migration `20261205140000` (the attempt cap: the columns `max_live_attempts`, `pilot_revision` and `pilot_live_attempt_bounded`, the CHECK, the partial unique index and the trigger, the re-emitted `app.card_attempt_claim` and `app.card_event_detail_ok`, and the operator RPC `app.set_card_payments_pilot_bounded`) follows `20261205130000` and is applied on the hosted database under its own exact owner approval; the checks before and after are in the [execution record](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001F_LIVE_ATTEMPT_CAP_001_EXECUTION.md) §7. It deploys no function, changes no client and moves no profile projection; it writes no row, so the current revision stays as it was. It is forward-only: the deployed function and the POS keep working against it (the cap's refusal is the existing `card_payments_disabled`).

### 18.4 TEST secret setup and the test-card run (owner-approved, owner-present)
- Secret NAMES (Supabase Edge secret store only — never Vercel, never a client build, never a file in the repository; installed through the Management API secrets endpoint from an in-memory process; metadata verified, values never read back): `POS_CARD_PAYMENTS_ENABLED` (exact `true` to enable), `POS_CARD_PROVIDER_CONFIG` (one shape-validated JSON blob: `environment` ∈ `test` | `production`, `base_url`, `key_format` (the formatter version that the sealed **Q-049** evidence fixes — a version token, no secret, **D-058** point 2; one of the closed set `alpha16-l20-v1`, `alpha16-l24-v1`, `alpha16-l32-v1`, and for the phase-1 TEST `alpha16-l32-v1`, unchanged — **D-065**), `credentials` keyed by opaque `credential_ref` → one credential record each with `mode` ∈ `test` | `live`, `scope` ∈ `development` | `merchant`, `secret` (an object of named opaque values) and, for a merchant record, its `restaurant_id` — the TEST record is `mode='test'`, `scope='development'`, belongs to the BIZBOT development environment and to no restaurant, and is never reused as LIVE — and `terminals` keyed by opaque `terminal_ref` → `pinpad_id` (the PIN-pad identifier) and its `credential_ref`). *(Member names dated 2026-11-14, from the shape rules of `supabase/functions/pos-card-charge/lib/config.mjs`: the top level holds exactly those five members; names only here, never a value.)*
- **TEST configuration install (§18.1 step 6; owner-present; GR-36 — dated 2026-11-14).** The source is the encrypted configuration member of the owner's accepted sealed archive. The installer verifies the archive SHA-256 and the encrypted-member SHA-256 against the acceptance record, decrypts that exact member in memory, validates it against `lib/config.mjs` and the TEST-only content (`environment='test'`; `key_format='alpha16-l32-v1'`; exactly the accepted TEST credential record — `mode='test'`, `scope='development'`, no `restaurant_id` — and its one TEST `terminal_ref`; no LIVE record), and installs exactly those bytes; the master flag stays unset. Recorded: the archive and encrypted-member hashes, the member manifests, and the validation as pass / fail only — optionally a keyed HMAC-SHA-256 whose owner-held key never enters Git, evidence, chat, logs or the archive; never an unkeyed digest of credential plaintext and never a platform-reported secret digest. The installer and the acceptance record are the deployment gates LG-08 / LG-09 (**D-065** point 7). Writing this route down verifies no credential.
- Gate (**D-058** point 1): nothing below starts before the §18.1 step-6 evidence is sealed — and, since **D-065**, before LG-08 / LG-09 are met.
- Arm (before any session and before PRE; each step an operator action naming an attested owner approver with a sealed operator reference, never a direct table edit): configuration secret with `environment=test` → the `payment_terminals` row for the one designated device written through `app.set_payment_terminal` (exact `device_id`, `mode='test'`, `terminal_ref`, `credential_ref`; created `configured`, then `enabled` — **D-057** point 4; the UUID recorded only in the 001H evidence, never in this repository — **D-053** point 6) → master flag `true` → operator revision ON for the pilot organization / branch with `mode='test'`, a bounded window and a positive `max_test_amount_minor` (required — a TEST revision without it is refused, **D-057** point 8). The POS reads its branch features when the PIN session starts, so the facility is armed before the session that uses it (**D-058** point 8). *(Dated 2026-11-14: the configuration secret and the `configured` row are written at §18.1 step 6, with every flag OFF. The rest of the arming — the row `configured → enabled`, the master flag exact `true`, and the TEST revision ON with a window no longer than the session and `max_test_amount_minor` equal to the planned amount — happens only inside the separately authorized physical-TEST window, before the run's PIN session and before PRE, after the wiring deploy of §18.1 step 7 (a).)*
- Quiet window and session (**D-058** point 8): an owner-arranged quiet window for the pilot organization — every other paired device of the organization (kiosks, tills, KDS and any hosted POS / KDS browser tab) powered off or its app fully closed, each attested by label *(decision F of 2026-11-01, written here on 2026-11-14: signed out, idle, the PIN screen or a screen turned off is insufficient, because a paired app in the foreground renews its device session about hourly; it supersedes, for the run, the earlier wording "every other device signed out or idle and every kiosk signed out (a kiosk takes orders unattended and has no intake switch)")*, web and online-order intake paused before PRE *(decision I: first capture the branch's `ordering_enabled`, `printing_enabled` and `alerts_enabled` and the channel's `submission_enabled`; if `ordering_enabled` and `submission_enabled` differ, STOP before pausing — the pair is never normalized or overwritten for the test; the resume uses the captured values and its read-back is verified)* — through `app.set_online_order_settings` (ordering off) or the operator switch `app.set_mapsburger_web_orders` — and resumed only after POST through `app.set_online_order_settings` (ordering on; the operator switch never re-opens intake), so the switches' writes and their `settings.online_orders.updated` audit rows fall outside the compared window, no Dashboard or operator tenant write — then one paired-device / PIN session on the designated till, its durable outbox drained (no pending or held operation) and its sign-in's best-effort `shift.open` push finished: applied, or rejected because the till's shift is already open (the till keeps that shift; TEST mode needs none, and the rejected row and its audit fall before PRE). Keep that session for the whole run: no sign-out or sign-in, PIN change or replacement, shift open or close and no drawer transition. A non-mutating TEST authentication path would be a separate Work ID.
- PRE (sealed now, inside the quiet window and the session): for the pilot organization — the counts, maxima and row digests (over each row's identity, status, revision and `updated_at`, so an in-place update is seen as well) of `orders`, `payments`, receipts (`branch_receipt_counters` and the receipt numbers on orders and payments), `shifts`, `cash_drawer_sessions`, `shift_operations`, `order_operations` and `sync_operations`; the `audit_events` count of every action family; the Dashboard financial aggregates of the pilot branch and business day (the outputs of `sales_summary`, `owner_daily_report` — its shift / cash section included — and `owner_report_range`, read in the owner's own session); and the counts, maxima and row digests of the private card tables `app.card_provider_attempts`, `app.card_provider_private_events`, `app.card_attempt_identity_tombstones` and `app.card_payments_pilot_revisions` — on a first run the attempts and tombstones are empty and the events and revisions hold only the arming rows above; a repeat run inside the 90-day TEST retention finds its predecessors' rows, which these digests pin. *(Dated 2026-11-14, from the corrected 001H readiness records: the private set also includes `app.payment_terminals`. The PRE / POST template runs as one read-only transaction in the owner's SQL editor or a separately approved connector execution (decision G) — never a `supabase db query --linked` SELECT, and `cli_login_postgres` is never dropped or altered — in a venue-compatible form (scope ids as literals; every result returned), re-validated on the current merged schema, the #373 / #374 tables included, before use. Its executing role bypasses RLS: confirmed before the session is scheduled, and checked again by the template's own guard. The Dashboard aggregates are read in the owner's own session, PRE and POST on the same server date and business day. Writing these requirements here neither re-validates nor rehearses the template: the form, its re-validation and a full PRE / POST rehearsal with the hold and closure calls are §18.1 step 7 (b).)* *(Dated 2026-11-21 — a limited amendment, for the PRE / POST comparison of the phase-1 TEST session only (command-room reviews `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001H-TEST-SESSION-TOOLS-001-CORRECTION-REVIEW-20261120`, section 6.3, `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001H-TEST-SESSION-TOOLS-001-CORRECTION-2-REVIEW-20261121`, finding R4, and `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001H-TEST-SESSION-TOOLS-001-CORRECTION-3-REVIEW-20261121`, section 3). For that comparison the three Dashboard aggregates may be captured by the approved administrative SQL route for the designated eligible pilot owner, instead of being read in the owner's own session: the database role of the venue computes `sales_summary`, `owner_daily_report` and `owner_report_range` (range `today`) for that owner's app-user identity, only after `app.card_attested_approver_ok` has confirmed that identity as the attested owner approver, inside one read-only `REPEATABLE READ` transaction that the capture script opens and rolls back. The venue of each capture is one disposable, direct, non-pooled database connection that the capture runner opens, owns and closes, beside one observation connection of its own whose every read is bounded, both ended or discarded by the runner's predeclared cleanup; the capture checks from inside that its transaction began with that request and that the request began with the capture script; and a capture counts only when the runner's receipt shows the whole request completed with its rollback, the result saved, the end of that connection awaited, that connection's backend observed gone, and the end of the observation connection awaited too. Every capture set carries its attribution file `CAPTURE_ATTRIBUTION.json`, which names the runner's receipt, beside its six capture files, and whoever cites the captures cites that file. Such a capture is not a read in the owner's own signed-in session, uses no login token and is never presented as one; PRE and POST still fall on the same server date and business day. For every other purpose the aggregates are read in the owner's own session, as written above. Writing this here authorizes no hosted read or connection and executes nothing.)*
- Run: the per-device toggle on that one till (UX only) → the protocol of the execution packet §5. *(Dated 2026-11-14 — decision A and the D8 rule: no TEST attempt on a customer order. The provider TEST attempt stays order-less (`order_id` NULL); a dedicated non-customer POS order is only its UI context: one unit of a non-kitchen item whose total is the planned amount, equal to the TEST cap, created on the designated till inside the run's PIN session after the `shift.open` outcome and synced before PRE; unchanged through POST; never paid; voided only after the evidence is sealed, under a separate approval.)*
- Close: master flag OFF → operator revision OFF → the TEST mapping `enabled → draining` (and `retired` once every TEST attempt is resolved by a status lookup or closed through the operator resolution `test_closed`, unless a later phase is separately approved) → POST. *(Dated 2026-11-14 — the one kill order of the corrected 001H readiness records, for the normal end and for an abort: the POS Lab toggle OFF first → the master flag OFF (`POS_CARD_PAYMENTS_ENABLED` removed) → the operator revision OFF, once (the setter is not idempotent) → `enabled → draining`, only if the binding was enabled → an operator-side check that no new start is possible → status checks only while the run's PIN and device sessions are intact → an incident hold on every attempt that is not final → `test_closed` once eligible (`unknown` / `released`, or `sent` past its start deadline) → POST → web intake restored with the captured values, read-back verified → the evidence sealed. The D8 rule: unresolved TEST rows are held and never purged; every TEST attempt is final or operator-closed before the quiet window ends; POST ends with zero unresolved unheld TEST attempts. OFF stops new starts only: it cancels no attempt the provider has received, and the Edge commit continuation does not re-check the flag.)*
- Abort (**D-058** point 8): if the session expires, ends or changes, or a stop condition appears, stop at once — no further provider action — run the close steps (master flag OFF, operator revision OFF, the mapping `enabled → draining`) and take POST; an unresolved TEST attempt is closed only through `test_closed` or a later, separately approved run with its own PRE / POST. *(Dated 2026-11-14: after a lost session the till cannot check status and is not signed in again inside the window; only the operator's hold and `test_closed` remain.)*
- POST (after the close steps, also on an abort): every compared value equal to PRE — counts, maxima, row digests and the Dashboard aggregates (the TEST card run writes zero tenant `audit_events`, denials included, and a `payment.create` of a TEST identity would leave no sync row, **D-056** point 6, **D-058** point 7); device-session liveness metadata that the existing proof renews (`device_sessions.expires_at`, `devices.last_seen_at`) is outside the compared set; the only allowed deltas are rows created after PRE — `app.card_provider_attempts` rows (each `mode='test'`, `order_id` NULL, `retention_until` set), the closing `app.card_payments_pilot_revisions` row and the run's `app.card_provider_private_events` rows — the closing `operator.card_payments_pilot_updated` and `operator.payment_terminal_updated` events, any `operator.card_attempt_test_closed` closure and `operator.card_test_attempt_hold_updated` hold, and any `test.card_attempt_denied` or `test.card_recording_refused` event, each `test.*` event a stop condition recorded in the evidence; any `security.*` event is a stop condition too (a TEST attempt discards its card and provider-reference fields unread, so a `security.card_provider_field_dropped` of the run can only come from an essential field or a provider timestamp). Every private row present at PRE is unchanged — the tombstones included, since no purge runs inside the window — except the changes this run's own actions make to a prior run's TEST attempt or TEST event — a lookup's or an automatic poll's stamps and counter, `sent → unknown` after the deadline, a resolution through a status lookup or `test_closed`, an incident hold — each recorded in the evidence. A delta that the quiet window should have excluded — another device's or a person's activity — leaves the run without isolation evidence: it is recorded, never explained away, and a repeat needs its own owner approval. Evidence is sealed outside git with attempt identities, states, return codes and timings only. *(Dated 2026-11-14 — the corrected allowlist (decision H) replaces the liveness sentence above: on the designated device only, `device_sessions.expires_at` / `updated_at` and `devices.last_seen_at` / `updated_at`, written when the renewal is due (at most about hourly) and compared apart; the designated `app.payment_terminals` row only `enabled → draining`; the public web-channel rate counters (with `updated_at`) only, `submission_enabled` staying false; the designated till's own telemetry only once the template explicitly covers all #373 / #374 tables — the corrected local form (`BIZBOT-PAYMENTS-ZCREDIT-PILOT-001H-PREPOST-EXECUTION-FORM-CORRECTIONS-001`) admits only the `reported_at` / `expires_at` / `updated_at` heartbeat of its two kitchen-report rows, in the writers' shape, and no `app.pos_order_alert_registrations` change; the dedicated test order unchanged. Any other device's session, device row or telemetry change is an isolation breach, recorded and never allowlisted. POST ends with zero unresolved unheld TEST attempts.)*

### 18.5 Kill switch, rotation, retention and rollback
- Kill order: `POS_CARD_PAYMENTS_ENABLED` unset / not `true` → operator revision OFF → per-device toggles OFF (or, for one till, its mapping `enabled → draining` through `app.set_payment_terminal`, **D-057** point 4). The flag gates `start` only (§4.55.5): `status`, `release` and `free_order` keep working, so every `sent` / `unknown` / `released` attempt is listed **before** the configuration secret is replaced (credential rotation, [RUNBOOKS](RUNBOOKS.md) §8), and the secret is never removed — nor any old record dropped from it — while a `sent` / `unknown` / `released` attempt uses it (a missing record answers `provider_unavailable` with no `last_lookup_at` stamp, which would leave that attempt without its evidence-based exit); a rotation adds records under new references and keeps every old record while any `sent` / `unknown` / `released` attempt uses it, because `status` and `release` use only an attempt's frozen references and re-validate them on every provider call — the kill switch never switches credentials under in-flight recovery (**D-056** point 7). The kill switch never re-opens the hand-recorded `card` tender on the designated till while its `live` mapping row is `configured`, `enabled` or `draining` (**D-053** point 7, **D-057** point 4; the POS keeps hiding it because `card_terminal_mode` is reported independently of the flag and the revision, §4.55.9); to retire the integrated path on that till, move its mapping `draining → retired` through `app.set_payment_terminal` once no provider attempt of the device is unresolved, no `payment.create` of the device is pending or in flight, no pending legacy card attempt remains on the till and the owner approval is sealed — never a direct table edit; a credential rotation moves the till's mapping `enabled → draining` and then to new references by one atomic replacement call (the `draining` row retired and the new `configured` row created in the same transaction, the hand-recorded Card tender staying refused), then the activation gate before `enabled`. The configuration environment is never switched while an attempt of either mode still needs it for a status lookup (a `sent`, `unknown` or `released` attempt without a `resolution`, one freed by `free_order` included — [API_CONTRACT](API_CONTRACT.md) §4.55.9); the kill switch stops new starts without switching it (**D-057** point 8).
- Keep every LIVE ledger row, private event and audit event — no phase-1 application role, operator RPC or the TEST purge deletes one (final legal retention per **D-013** / **Q-005**); never replay or reverse; TEST rows and TEST private events leave only through the operator-only purge after `retention_until`, never under an incident hold of the attempt or of the event itself (**D-053** point 4, **D-057** point 8); migrations are forward-only; a failed §18.3 probe deletes the function (`supabase functions delete`), never the tables or secrets by an agent.
- Credential exposure: [OPERATIONS_AND_RECOVERY](OPERATIONS_AND_RECOVERY.md) §3.3 (SEV-1) and [RUNBOOKS](RUNBOOKS.md) §8.
- **Configuration and identity-format recovery (GR-32; dated 2026-11-14).** While any `sent` / `unknown` / `released` attempt exists, the configuration keeps its `key_format` unchanged — for the phase-1 TEST `alpha16-l32-v1` (**D-065**) — together with every record and reference that attempt uses, and the wired provider profile stays deployed and compatible. A token outside the closed set makes the whole configuration invalid (`lib/config.mjs`), and a missing or incompatible configuration or profile makes `status` / `release` answer `provider_unavailable`: that blinds recovery and stops no charge. An unresolved or historical attempt is never reformatted (**D-065** point 4). A configuration change needs no adapter redeploy, because the adapter reads the configuration per request; the new configuration is validated before it is installed (the route of §18.4), and a flag-OFF probe of §18.3, a future step under its own approval, confirms only that starts stay refused — it does not read the configuration.
- *(Dated 2026-12-16, **D-080**; APPROVED BY OWNER FOR THE ARCHITECTURE CONTRACT ONLY — a plan, not executed.)* The kill order above is unchanged and is the **emergency containment**: the master flag, then the operator revision OFF, then the binding. The OFF may be the OFF of either scope and stops both. It is complete only when its own call returned the revision of the row it wrote and that revision is read back as the latest row; an OFF is never identified by its reference alone ([API_CONTRACT](API_CONTRACT.md) §4.55.11 point 2, L4). A pilot OFF used to contain a demo session writes a pilot revision row and its event: it is recorded as a separate intervention, and that run reports no unchanged pilot baseline (§18.6, POST of a session). The demo route's own start order — the master flag last, §18.6 — changes nothing here: in an emergency the flag still comes first. A normal session OFF and the permanent demo closure of §18.6 are different steps: the closure is never a substitute for the kill order, and none of the three stops blocks `status`, `release`, the finish, the recording leg, the Resume, `free_order` or the orphan resolution.

### 18.6 Demo scope (D-080) — hosted prerequisites (NOT executed; a plan)

*(Dated 2026-12-16; part of **DECISION D-080**, APPROVED BY OWNER FOR THE ARCHITECTURE CONTRACT ONLY — a plan, not executed. Nothing in this subsection has been executed, and neither writing it nor that approval authorizes a hosted read, connection, migration, configuration change, device action or payment. Every step needs its own approval at its own time. No identifier or value appears here: `<GO_REF>`, `<DEMO_TILL>`, `<DEMO_BINDING>` and `<DEMO_ORDER>` stand for private session inputs. The rules are owned by [API_CONTRACT](API_CONTRACT.md) §4.55.11; this subsection orders the operator's steps around them.)*

- **Order.** (1) The contract — **D-080** and its documents — reviewed, approved and merged. (2) The migration merged with its tests, and the local integration proof of the [execution packet](BIZBOT_PAYMENTS_ZCREDIT_DEMO_001.md): two proving layers, each under its own ticket and approval, both complete before the operations ticket. (3) The migration applied under its own exact owner approval, by a reviewed apply route, after a fresh authorized baseline; it writes no row. No apply route is ready today: the reviewed apply tool on main is pinned to another migration, and reconciling the migration sources is a separate owner decision (U11 in the execution packet). (4) The demo tenant exists through the normal product flows, with its own separately paired Android POS; the pilot shop's pairing is never reused. (5) **Phase A — preparation, non-charging**, under its own approval, with the latest revision OFF, the master flag unset and no start possible from its first step to its last: (a) the pin, once, under its own separate written approval, with the private comparison of the three identifiers before and after it — the comparison's record carries a boolean only; (b) the configuration, additive, by steps 1 to 8 of the handover sequence, when it must change; (c) the demo binding, created `configured` by the phase's operator through `app.set_payment_terminal` under an attested owner of the demo scope, then read back privately — its row id, `live`, `configured`, the designated till and its two references — the record carrying booleans only; (d) the dedicated order, created on the designated till by the normal product flow and left unpaid, its id, total and currency read back privately. Phase A needs no payment authorization and implies none; each hosted step in it needs that step's own approval, and none is inferred from this plan. (6) The external confirmations of **D-080** point 12, **Q-058** included. (7) **Phase B — the session**, under a separate written owner authorization issued after Phase A. It names the actual binding row and order by their ids, the till, the approved transaction, the amount in ILS and the expiry: no placeholder, and never an approval given before those identities exist or applied to them afterwards. A different binding row, another order or a material change to the approved transaction voids the match: a new authorization comes first, and step 10 rechecks the match before the arming. (8) The closure, when the owner ends the demonstration.
- **Migration PRE / POST.** PRE: the catalog digests of the card family, the latest revision (an OFF row), the master flag unset, zero attempts with an open outcome, no operator session in progress. POST: the new table, columns, constraints, index and triggers exactly as the pgTAP pins state; the five re-created functions — `card_attempt_claim` with its signature, wrapper and privileges unchanged, the two pilot setters under their new signature with the family's revokes re-issued, the terminal setter and the orphan resolution with their privileges unchanged; the earlier setter signatures absent; no row written; the latest revision unchanged; no other change to the family. From that POST on, every earlier form that writes a pilot ON is obsolete by design, because it carries no expected revision; its OFF forms still work.
- **Drain bound — a gate of the operations ticket.** The quiet interval of step 4 must exceed the longest path from the Edge function's flag check to the end of its last possible claim, queued requests included. Before any hosted handover the operations ticket measures and records the effective database-side timeout of a claim and that maximum time. A client timeout or a quiet sample alone is insufficient. Without a defensible drain bound, or an equivalent protection, the procedure stops before a hosted handover.
- **Route proofs — gates of the operations ticket.** Before any hosted handover the operations ticket shows, for the operator route it will use: (i) each setter call runs as one statement in its own transaction, and the route reports that transaction's final outcome — a function result seen inside a transaction that has not ended is no outcome; (ii) the master flag is effectively unset on every running instance of the function from step 2 until it is set at step 13, and every flag change is positively confirmed, not merely sent; (iii) the arming history can be read by normalized reference independently of the session that sent the arming. That each setter call is one auto-committed statement is an assumption of this plan until (i) is shown. Without all three the procedure stops at the operations review.
- **The flag as the last start control — an operator ordering, not an atomic rule.** On the demo route the master flag stays unset from step 2 until it is set at step 13: through the configuration change, the binding's enabling, the arming and its committed read-back. While it is unset, `start` is refused before any database read ([API_CONTRACT](API_CONTRACT.md) §4.55.5), so no start reaches the claim before the operator has verified the arming. This is a sequence across two systems — the database and the function's deployment — run by one operator. Nothing makes it one atomic step, and the server does not enforce it: the database admits an arming whatever the flag says. If the route cannot keep the flag effectively unset until the read-back of step 12 is verified, the procedure stops at the operations review. The pilot's own procedures (§18.1 and §18.4) keep their order, and so does the kill order of §18.5 — the flag first. This ordering belongs to the demo route alone.
- **Handover sequence.** The last column separates the server's gates from the operator's control of the deployment.

| Step | Action | Enforced by |
|---|---|---|
| | **Phase 1 — stop and drain** | |
| 1 | One operator in control. No second operator session. Tills idle | Operator |
| 2 | Master flag unset, and confirmed unset on the deployed function by the route the operations ticket proves. A command that was only sent confirms nothing | Edge: `start` is refused before any database read. Operator: the confirmation |
| 3 | Write a fresh, authorized OFF — even when the latest row is already an OFF. Confirm it: its call ended in a final transaction outcome and returned its own revision; that revision is read back as the latest row, an OFF, above every revision read before the step. Its revision is **N**. An OFF is never identified by its operator reference alone | Server: W-0 and the lock order. Operator: the read-back |
| 4 | Drain: the quiet interval of the drain bound, then zero sessions inside a card call and zero waiting on a card lock. Counts only | Operator |
| 5 | Read: zero open outcomes in every organization and mode; zero attempts that need the provider in the outgoing mode; zero pending `payment.create` on the till; the latest row still N. A read that fails or returns nothing is not proof of zero | Operator. The server checks open outcomes again at the arming, step 11 |
| | **Phase 2 — change the configuration, only if it must change** | |
| 6 | Validate the incoming configuration before it is installed (the route of §18.4) | Operator |
| 7 | Install it. Additive only (E-3) | Operator. Edge fails closed on a wrong record (E-4) |
| 8 | Through the change: no ON form exists, the flag stays unset, the latest row stays N | Operator. Server: every ON prepared before step 3 is stale |
| | **Phase 3 — recheck and arm. The master flag stays unset** | |
| 9 | Repeat the reads of step 5 against **that same N**. Any drift — a second OFF by anyone included — stops the activation: the flag stays unset, restart from step 1. N is never silently refreshed | Operator |
| 10 | Read the binding and the order again: they are the binding row and the order that the written authorization names, by their ids; the order is unpaid, with the approved total in ILS. Then the binding `configured → enabled`. Another binding row, another order or a changed total stops the procedure: the authorization no longer matches | Server: the terminal setter's gates. Operator: the reads |
| 11 | Confirm again that the flag is unset and that the latest row is still N. Then the arming, naming N as its expected revision, with the binding, the till, the order, the amount, the window and `<GO_REF>` | Server: W-A to W-J |
| 12 | The committed read-back, the flag still unset. First the arming's final transaction outcome (the route proofs above). Then the enabled demo row, read by normalized reference: exactly one; the exact designation — till, binding and order; the scope, by the private comparison; the amount; `ILS`; a window that has not ended; and its revision is still the latest row. Two facts are read apart: the reference is now spent, and the one-attempt allowance is unused — no attempt carries that revision. Any mismatch stops the procedure | Operator |
| | **Phase 4 — release, one attempt, stop** | |
| 13 | Master flag set: the last start control, by the separately approved operator of the session. Confirm the change positively. Then read for drift: the latest row is still the row verified at step 12, its window has not ended, and the allowance is unused. Only then is the designated till released to proceed | Operator. Edge: `start` passes the flag check only from here on |
| 14 | One attempt. The demo OFF, by the demo route, at first sight of the attempt, whatever its state. Confirm it as in step 3 | Server: the fence, the G rules, the **D-075** bound. Operator: the OFF |
| 15 | Follow the attempt to its outcome. Flag unset, and confirmed. Binding `draining`, and `retired` only once no attempt of that till has an open outcome | Server: the recovery paths. Operator |

- **Why step 3 always writes an OFF.** Its revision N did not exist before the session, so no ON prepared earlier, by anyone, can match it. Before the pin no demo row can exist: an OFF written then is a pilot OFF, under an approver of the pilot scope — a step of the pre-pin setup, outside the demo comparison interval (POST of a session). After the pin every planned OFF of a demo session — step 3, step 14 and each OFF the interruption table foresees — is the demo OFF, by the demo route: it writes a demo row and its event in the demo organization and nothing in the pilot organization. Either scope's authorized OFF stops both and stays available for emergency containment; a pilot OFF used that way is recorded as a separate intervention. The dedicated order is created in Phase A, before the written authorization, because the authorization and the arming name it.
- **Back to the pilot scope.** Phases 1 to 3 with the roles swapped: a confirmed OFF with its revision N, the drain, the reads, the recheck against that same N, and a pilot ON that names N. The server refuses the pilot ON while the latest row is an enabled demo row and while a demo attempt has an open outcome (W-A, W-B); the operator's gate of step 5 is stricter — a confirmed OFF and zero open outcomes anywhere. The pilot's own activation procedure (§18.1 and §18.4) keeps its order and its gates, its flag step included: Phase 4, the flag as the last start control, is the demo route's and is not imposed on it here. A hand-back writes pilot rows by design, so it lies outside the demo comparison interval and is compared on its own.
- **If the sequence is interrupted.** A rollback is never inferred, and N is never refreshed in place.

| Interrupted at | State | Recovery |
|---|---|---|
| Before step 3 is confirmed | **Unknown.** An OFF may or may not have committed | Keep the flag unset. Recover the ledger facts. Send a new authorized OFF and confirm it by the revision its own call returns, read back as the latest. Its revision is N. An earlier OFF never substitutes, an OFF is never identified by its reference alone, and "the latest row is an OFF" alone is no confirmation |
| Steps 4–5 | The latest row is N, an OFF. Nothing installed | Start again at step 1. Reads only until then |
| Steps 6–8 | OFF. Flag unset. The configuration may be partial | No start is possible. A lookup answers `provider_unavailable` and loses nothing. Complete the installation or restore the earlier configuration. Then step 9 |
| Steps 9–10 | OFF. Flag unset. The binding may be enabled | No start is possible. Continue at step 9 — against the same N — or drain the binding and stop |
| Between steps 9 and 11, the latest row is no longer N | A second OFF, or any other row, was written | Stop. The flag is unset and stays so. Restart from step 1 with a new fresh OFF. An ON that names the old N is refused `conflict`: no stale activation succeeds |
| Step 11, the arming's outcome uncertain: its answer lost, or its result seen only inside a transaction that has not ended | Unknown whether the ON committed. It may still be in flight | The flag is unset: keep it so. Never resend. A missing row is inconclusive. Send a fresh authorized OFF and confirm it as the latest, with a revision above N (as in step 3): after it an ON prepared against N can no longer commit. Then read the arming history independently, by normalized reference — the store is append-only, so a committed arming stays readable under a later OFF, and OFF rows may repeat a reference. A committed matching row: the reference is spent. No row: unspent — usable only by a restart from step 1, never by sending the old form again. A row that conflicts with the form sent, a read that fails or cannot be parsed, or a transaction still in doubt: stay stopped and reconcile. No tap follows in any of these cases |
| Step 12, the read-back fails: the arming committed, but its row cannot be verified — a wrong designation, scope, amount, currency or window, more than one row, a revision that is no longer the latest, or an allowance that is not unused | Armed and unverified. The flag is unset, so no start has passed the flag check | Do not set the flag. Send the demo OFF and confirm it. The reference is spent. Reconcile before any new authorization. An allowance that is already used while the flag was unset is an incident of its own: read the ledger and follow that attempt by `status` |
| After step 12, a later OFF by anyone, or any other row: the armed row is no longer the latest | Stopped by another writer. The reference is spent | No tap. Flag unset, and confirmed. A fresh authorized OFF, confirmed as the latest. Drain. Read the ledger: an attempt admitted before that OFF is followed by `status` |
| Step 13, the flag change uncertain: its answer lost, or its confirmation failed | The start path may be open | Treat it as open. Unset the flag first, and confirm it. Then a fresh authorized OFF, confirmed as the latest. Drain. Read the ledger and reconcile by the original identity. The reference is spent. Never send the flag change or the arming again to finish the step |
| After step 12, the window ends or the session is abandoned, with zero taps | Armed and unused | The reference is spent: a committed arming spends it, taps or none. Flag unset, and confirmed. The demo OFF, confirmed. Drain. Read the ledger, so that zero attempts under that revision is a read fact and not an assumption. Another attempt needs a new written authorization with a new reference |
| Step 14, the OFF's answer lost | Unknown whether the OFF committed | Send a fresh OFF and confirm it by its returned revision. A committed attempt may still reach the provider after the OFF: keep `status` and recording available and follow it |
| A late admitted claim: after the flag was unset or an OFF was sent, the ledger shows an attempt of the session | Admitted before the stop took effect | It is the session's one attempt (the bound of **D-075**). Follow it by `status` and record it under its original identity. Never a second start and never a resend. No new arming while its outcome is open |
| After step 14 | The attempt may be in any state | Follow it by `status`. No new arming while its outcome is open |

- **Containment, in every row above.** The flag unset and confirmed; a fresh authorized OFF confirmed as the latest; the drain; then the ledger read and the reconciliation by the attempt's original identity. Recovery — `status`, the finish, the recording leg, the Resume, `free_order` and the orphan resolution — stays available throughout. A committed arming spends its reference even with zero taps. No ON, no flag change and no start is ever sent again automatically.

- **Three different stops.**

| | Session OFF | Emergency containment | Permanent closure |
|---|---|---|---|
| When | The planned end of a session | Anything unexpected | The owner's decision to end the demonstration |
| Order | The session's own scope OFF (in a demo session the demo OFF, by the demo route) → confirmation → follow the attempt → flag unset → binding drain | §18.5, unchanged: flag → revision OFF of either scope → binding. A pilot OFF used here is recorded as a separate intervention | A confirmed OFF first. Then the closure, which then appends no OFF of its own |
| Needs the database | Yes | The flag does not | Yes |
| Can be undone | By a new authorization and a new ON | The same | No. A new migration and a new decision |
| Blocks recovery | No | No | No |

- **Configuration.** Additive: the demo LIVE credential record (`mode='live'`, `scope='merchant'`, the demo `restaurant_id`) and its terminal record under new opaque references. No record that an attempt with an open outcome references is removed or re-pointed; no record is shared between merchants; `key_format` and the wired profile stay unchanged while any outcome is open. Earlier TEST records stay under their original references. Values never in Git, documents, logs or chat.
- **POST of a session — the demo comparison interval.** The interval runs from after the pin to the last step before a hand-back to the pilot scope. Each phase that falls inside it — the rest of Phase A after the pin, and Phase B — takes its own PRE read before its first step and its own POST read after its last. The pre-pin setup — a pilot OFF written then included — and the pilot hand-back lie outside it and are compared on their own. Inside it every planned OFF is the demo OFF, by the demo route. For the pilot organization, over the interval: its card-family rows equal to PRE (attempts, private events, bindings, tombstones, its own revision rows); the historical TEST attempts and their holds equal to the sealed baseline; no row carrying the session's device, staff or operator references. If an authorized pilot OFF was used for emergency containment inside the interval, it wrote one pilot revision row and one private event in the pilot organization: the run records that intervention separately and reports no unchanged pilot baseline, and every other pilot value is still compared. The pilot tenant keeps trading, so its trading tables are not expected to be equal and are never frozen for a session. One technical effect is listed apart: the context proof of a card call may renew the calling till's own device session and its last-seen stamp. For the demo organization: only the session's own rows. A reserved receipt number, a printed receipt, a provider approval, a recorded payment, the processor's report of the transaction and the actual bank credit are six different facts, and each needs its own evidence; the processor's report is not the bank credit, and no local run proves settlement.
- **Rollback.** A confirmed OFF, the flag, the drain, then — only by the owner's decision — the closure. The closure appends exactly one OFF row and its event only when it finds an enabled demo row as the latest; after a confirmed OFF it appends none, and its record is verified in both cases. No row is deleted; migrations are forward-only.
- **Not established by this plan.** No hosted baseline was read for it, and the hosted state is unknown to its author. The installed POS build, the designated device, the PIN pad, the provider's production provisioning and the settlement are outside it: they are the external gates of the execution packet. A local proof grants no permission to charge.
