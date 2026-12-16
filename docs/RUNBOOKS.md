# RUNBOOKS.md — RF-094 operational runbooks

> **Operational companion to the frozen [OPERATIONS_AND_RECOVERY.md](OPERATIONS_AND_RECOVERY.md).**
> OPERATIONS_AND_RECOVERY.md OWNS the operational design (environments §2, secrets §3, migration
> procedure §4, backup/recovery §5, monitoring/incident §7, retention §6, capacity §8). This file does
> **not** redefine any frozen decision — it adds the **concrete, numbered runbooks** that those design
> sections call for, and is linked from them. The production-readiness verdict + go/no-go gate live in
> [PRODUCTION_READINESS.md](PRODUCTION_READINESS.md).

> **Scope + honesty.** These are RF-094 operational runbooks/checklists. Real production go-live is
> **BLOCKED** (see [PRODUCTION_READINESS.md](PRODUCTION_READINESS.md)). Items are labelled **READY**,
> **SIMULATED-LOCAL**, **NOT IMPLEMENTED — human/infra**, or **HUMAN DECISION**. Nothing here connects
> to a remote Supabase project, performs `supabase link`/`db push`, uses secrets, or wires live
> third-party monitoring. On-call is the **human owner (Saleh)**; no agent is on-call and no agent may
> take production action (**DECISION D-016**, OPS §7.4).

> **Referenced owners (never redefined here):** sync/outbox/inbox →
> [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md); security/RLS/threats/isolation tests →
> [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md); printing/hardware →
> [PRINTERS_AND_HARDWARE_SPEC.md](PRINTERS_AND_HARDWARE_SPEC.md); RPC contracts →
> [API_CONTRACT.md](API_CONTRACT.md); entities/states → [DOMAIN_MODEL.md](DOMAIN_MODEL.md) /
> [STATE_MACHINES.md](STATE_MACHINES.md); decisions/questions → [DECISIONS.md](DECISIONS.md) /
> [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md).

---

## Severity ladder (shared by all incident runbooks)

Mirrors OPERATIONS_AND_RECOVERY.md §7.4 (**ASSUMPTION**, to be confirmed at hardening). Do not redefine.

| Severity | Definition | Response |
|---|---|---|
| **SEV-1** | Cross-tenant data exposure, secret/service-role leak, prod data loss, prod down | Immediate: contain, rotate, restore if needed, audit, notify |
| **SEV-2** | Major function broken, no data loss | Same-day mitigation |
| **SEV-3** | Degraded / non-critical (Realtime lag — enhancement only **D-010**; single flaky printer) | Scheduled fix |

**Any incident touching cross-tenant access, secrets, or the platform-admin path is automatically
SEV-1** and is reviewed against the canonical isolation suite before closure (SECURITY §; OPS §7.4).

**Common incident skeleton (every runbook follows it):** Detect → Declare severity → Contain → Diagnose
→ Recover (forward-only / restore; **never reset prod**) → Verify → Postmortem (blameless; stored in
Git, **D-015** as amended by **D-038**).

---

## 1. Backup and restore drill

**Goal:** prove a restore is *possible and correct* — it never resurrects deleted tenant data into the
wrong tenant, never revives revoked access, and preserves money + receipt-sequence integrity.

### 1.1 Production setup (NOT IMPLEMENTED — human/infra; do NOT execute from this repo)

These steps are performed by the human owner on the real production project. They are documented here,
**not executed by RF-094**.

1. On the dedicated **prod** Supabase project, enable provider-managed **daily full backups** and
   **Point-In-Time Recovery (PITR)** where the plan supports it (OPS §5.1, **D-009**).
2. Set backup retention to satisfy the frozen **Q-005** retention/privacy obligation — **HUMAN
   DECISION** (backups inherit live-data retention; OPS §6). Until frozen, do not auto-expire backups.
3. Confirm **RPO/RTO** targets and **DR region** per **Q-013** — **HUMAN DECISION**. Working assumption
   (placeholder, not a commitment): RPO ≤ 24h → near-zero with PITR; RTO best-effort/≤ 24h pilot;
   single-region until Q-013 mandates otherwise (OPS §5.2/§5.4).
4. Verify/take a fresh backup **immediately before any prod migration** (OPS §4.2 step 5).
5. Schedule a **recurring real restore drill** (restore to an isolated instance, validate per §1.3,
   record the result + measured RPO/RTO). This is acceptance-criterion 1 for a *real* go-live and is
   **NOT IMPLEMENTED — human/infra** here.

### 1.2 Local simulation (SIMULATED-LOCAL — `tools/restore_drill.sh`)

What is rehearsable now, against the **Docker-local** stack only (synthetic data; no real data, no
remote, no secrets):

1. Run `bash tools/restore_drill.sh` from the repo root. It:
   - prints a **LOCAL-ONLY SIMULATION** banner and refuses to run if a linked/remote project ref is
     present (defence-in-depth: never operate against remote);
   - checks prerequisites (`supabase` CLI, Docker, local stack up);
   - if the local stack is up, runs `supabase db reset` (replays migrations rf014..latest — the local
     "up applies cleanly" gate) then `supabase test db` (the canonical isolation suite incl.
     `supabase/tests/rf019_tenant_isolation_harness_test.sql`);
   - prints the §1.3 restore-validation checklist and the validation queries.
2. `bash tools/restore_drill.sh --check` prints prerequisites + the full checklist + queries **without
   running anything** (works with no Docker).
3. **Honest framing:** this validates the restore *procedure* and the post-restore integrity checks. It
   is **not** a real-prod PITR drill and does **not** prove the Q-013 RPO/RTO numbers (unfrozen).

### 1.3 Restore validation checklist (run after ANY restore — local drill or real prod)

Restore **to a new/isolated instance first** — never overwrite live prod blindly (OPS §5.3). Then verify:

- [ ] **Row counts per `organization_id`** match the expected snapshot; no tenant's rows appear under
  another tenant's id (no cross-tenant resurrection — **RISK R-003**).
- [ ] **RLS enabled *and forced*** on every tenant-scoped table (`relrowsecurity` AND
  `relforcerowsecurity` true); a query with no tenant context returns **zero rows**.
- [ ] **Isolation suite green** — `supabase test db` passes (T-001 cross-org read, T-003 KDS/kitchen
  cannot read financials, T-004 revoked device, T-005 removed employee, T-007–T-010 platform-admin
  plane). A red result means a restore re-opened a leak — **do not declare the restore complete**.
- [ ] **Money intact as integer `_minor`** — no floats anywhere (**D-007**); spot-check key money
  columns are integer types and values are sane.
- [ ] **Receipt-sequence integrity** — per-branch monotonic server-assigned sequences (**D-021**) do
  **not** regress or duplicate; verify the latest assigned value per branch before reopening writes.
- [ ] **Sync reconciliation safe** — idempotency keys `(device_id, local_operation_id)` (**D-022**) and
  the server inbox/processed-operation ledger prevent duplicate application after restore
  ([OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md)).
- [ ] **No revived revoked access** — revoked devices/employees remain revoked after restore (**R-007**).

### 1.4 Hard rules

- **Never reset, drop, or truncate production** (OPS §4.4, **D-016**). Roll forward; restore to an
  isolated instance.
- **Never copy real tenant data into `local`/`dev`/`staging`** (OPS §2.1) — lower tiers use synthetic
  or anonymized data only.
- **Never use real prod data locally.** The local drill uses synthetic data only.
- **No secrets**; the local default connection (`127.0.0.1:54322`) is the public Supabase local-dev
  default, not a credential.

---

## 2. Monitoring and alerting

**Goal:** detect failure conditions early and route them to the human on-call with low noise.

### 2.1 Production monitoring plan (NOT IMPLEMENTED — human/infra)

Performed by the human owner on real infra; documented here, **not configured by RF-094** (no provider
integration, no keys):

- Central, structured, **redacted** logs scoped by `organization_id`/`restaurant_id`/`branch_id`/
  `device_id` (OPS §7.1). **Never log** secrets, service-role keys, PINs, full payment credentials, or
  more than minimal PII; money appears only as integer `_minor`.
- Metrics + alert rules per OPS §7.2/§7.3, routed to the **human on-call (Saleh)** via real
  notification channels (**HUMAN DECISION** which provider/channel; **RISK R-005**).
- Privileged/sensitive mutations are already recorded in append-only `audit_events` (**D-013**) and the
  platform plane in `platform_admin_audit_events` (**D-026**) — these are the source signals for
  several alerts below.

### 2.2 Local synthetic simulation (SIMULATED-LOCAL — `tools/alert_synthetic_check.sh`)

`bash tools/alert_synthetic_check.sh` simulates **detection logic only — not live pager/alert
delivery**. Against the Docker-local DB, inside a single rolled-back transaction using **TEMP tables
only** (no permanent tenant mutation), it injects a synthetic failure-signal spike and asserts that a
detection query (a) **flags the spike** and (b) **does not flag** a below-threshold control (guards
against false positives → alert fatigue). If psql/local DB is unavailable it prints the detection
queries + expected results instead. Prints **PASS/FAIL**.

### 2.3 Signals to monitor

| Signal | Source | Severity (typical) | Notes |
|---|---|---|---|
| **Database availability / prod down** | Provider health | **SEV-1** | Core outage; offline-first POS keeps working locally (**D-010**) but cloud sync stalls |
| **Failed migrations** | Migration runner / promotion (OPS §4) | **SEV-1/2** | Forward-only; never edit an applied migration; roll forward |
| **RLS / cross-tenant indicators** | RLS-denied rate spike; isolation-suite failure | **SEV-1** (auto) | A spike may indicate misconfiguration or attack (**R-003**) — see §4 |
| **Auth failure spikes** | Auth logs / lockout events | **SEV-2** (→1 if credential attack) | PIN lockout (RF-051); MFA assurance failures |
| **Sync dead-letter / outbox depth** | `sync_operations` `dead` count; outbox depth | **SEV-2** | Poison ops + backlog growth (**R-002**) — see §3 |
| **Print job abandoned / retry spikes** | `print_jobs` `abandoned`/`retrying` counts | **SEV-2/3** | Spool health (**R-001/R-006**) — see §5 |
| **Billing / platform-admin changes** | `platform_admin_audit_events` (e.g. `platform.org.plan_set`) | **SEV-2** (review) | Every platform-admin action is audited (**D-026**); unexpected ones are reviewed |
| **Backup failures** | Provider backup status | **SEV-1** | A missed backup widens RPO (**Q-013**) |
| **Secret-scan failures** | `tools/check_secrets.sh` (local/CI) | **SEV-1** | A committable secret is treated as compromised — see §6 |

### 2.4 Severity, ownership, warning vs critical, alert fatigue

- **Severity:** use the shared ladder above. **Cross-tenant / secret / platform-admin → auto-SEV-1.**
- **Who handles alerts:** the **human on-call (Saleh)**. No agent is on-call (**D-016**). Alerts must be
  simple, actionable, and documented (**RISK R-005** single-builder bus factor).
- **Warning vs critical:** *warning* = a trend to watch (rising outbox depth, occasional print retry,
  Realtime lag — enhancement only **D-010**); *critical* = act now (cross-tenant indicator, backup
  failure, prod down, secret-scan hit). Critical pages; warning is reviewed on a cadence.
- **Alert fatigue caution:** every alert needs a clear threshold and an owner action; prefer few,
  high-signal alerts over many noisy ones. Tune thresholds so a normal busy service does not page. A
  below-threshold control is part of the synthetic check (§2.2) precisely to avoid false positives.

---

## 3. Incident runbook 1 — Sync outage / dead-letter growth

- **Trigger:** rising `sync_operations` `dead` (poison) count, growing outbox depth, conflict spikes,
  or "operations not draining after reconnect" reports. (**RISK R-002**.)
- **Severity:** **SEV-2** by default; **SEV-1** if accompanied by data-integrity doubt (duplicates, lost
  mutations) or if it blocks all branches.
- **Containment:**
  - Do **not** force-retry payments or hand-edit data. Offline-first means clients keep working and
    reconcile on reconnect (**D-010**) — let the outbox drain via the idempotent inbox/ledger.
  - If a specific poison op is wedging a queue, isolate it (it is already terminal `dead` after max
    retries and will not auto-retry); do not delete business records.
- **Diagnosis:**
  - Inspect the `sync_operations` ledger states: `created → pending → in_flight → applied`; terminal
    `rejected` (permanent auth/validation) vs `dead` (poison after max retries) vs `conflict → resolved`
    ([OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md) §4).
  - Distinguish **rejected** (expected: revoked actor / failed authorization — see §4 and revocation
    R-007) from **dead** (transient-looking error exceeded retries) from **conflict** (concurrent change
    needing resolution per Q-010).
  - Check idempotency keys `(device_id, local_operation_id)` (**D-022**) and the `processed_pull_log`
    for re-delivery/dedup issues.
- **Recovery:** fix forward (**never reset prod**, OPS §4.4). A correction is a **new** sync operation
  with a new `local_operation_id` — never re-run a terminal op (**D-022**). Let the corrected stream
  drain.
- **Verification:** outbox drains to `applied`; **zero duplicate** orders/payments; revisions converge;
  receipt sequences (**D-021**) neither regress nor duplicate; money integer `_minor` intact.
- **Postmortem:** blameless write-up — timeline, root cause, blast radius by `organization_id`,
  corrective actions, follow-up tickets (Git, **D-015** as amended by **D-038**).
- **Sync concepts:** owned by [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md) (outbox/inbox, idempotency,
  ordering/`depends_on`, conflict resolution, revocation-while-offline, tombstones).

---

## 4. Incident runbook 2 — RLS / cross-tenant incident

- **Trigger:** any sign that one tenant can read/write another's data — RLS-denied anomaly, isolation
  test failure in CI/restore, a report of Org B data visible to Org A, or a tenant-scoped table found
  without RLS. **RISK R-003 (CRITICAL).**
- **Severity:** **AUTO-SEV-1.** No triage delay.
- **Containment — halt the affected path first:**
  - Stop the bleed: disable/halt the affected code path or endpoint; if necessary halt writes to the
    affected scope. Prioritize isolation verification over root-causing (OPS §7.4 step 3).
  - **Never disable RLS** to "make something work" (OPS §4.4). If a secret/service-role key is
    implicated, treat it as §6 simultaneously.
- **Audit / log review:** review append-only `audit_events` (**D-013**) and, for any platform-plane
  involvement, `platform_admin_audit_events` (**D-026**) for actor/device/org/timestamp/old-new values.
  Platform-admin access to tenant data must already be reason-tagged and audited (T-007).
- **Isolation-suite verification:** run the canonical suite (`supabase test db`, incl.
  `supabase/tests/rf019_tenant_isolation_harness_test.sql`): T-001 (cross-org read), T-002 (cross-restaurant
  write), T-003 (KDS/kitchen cannot read financials), T-007–T-010 (platform-admin plane cannot bypass
  tenant RLS). Confirm deny-by-default holds.
- **Secret rotation if related:** if the leak involved a leaked/over-privileged key, rotate immediately
  and invalidate sessions (§6); a service-role key never belongs in a client (**D-011**).
- **Blast-radius assessment:** enumerate exactly which `organization_id`s could have been exposed and
  over what window; this drives notification and any regulatory obligations (gated by **Q-005**).
- **Recovery:** fix forward (correct the policy/predicate in a **new** migration; never edit an applied
  one, OPS §4.3). If data was cross-contaminated, restore to an isolated instance and validate per §1.3
  before any cutover — **never reset prod**.
- **Verification:** isolation suite green; deny-by-default confirmed; blast radius bounded; audit trail
  intact.
- **Postmortem:** mandatory blameless write-up; reviewed against the canonical isolation tests **before
  closure** (SECURITY §; OPS §7.4). File follow-up tickets.

---

## 5. Incident runbook 3 — Printer / hardware failure

- **Trigger:** receipt/kitchen ticket not printing, cash drawer not opening, `print_jobs` `abandoned`
  spike, or a printer offline/timeout. (**RISK R-001** hardware variation, **R-006** Arabic/Hebrew
  raster.)
- **Severity:** **SEV-3** for a single flaky printer (convenience, not correctness); **SEV-2** if all
  printing at a branch is down during service.
- **Key principle:** **printing is an enhancement, never the source of truth** (PRINTERS §; **D-010**).
  An order/payment/ticket/shift is valid in the database whether or not paper ever printed. Print
  failures degrade convenience, not correctness.
- **Spool / retry / reprint guard:**
  - Jobs follow `created → queued → printing → printed`; on failure `failed → retrying` with
    exponential backoff + jitter; after max retries → `abandoned` (terminal), surfaced to staff
    ([PRINTERS_AND_HARDWARE_SPEC.md](PRINTERS_AND_HARDWARE_SPEC.md) §8; states owned by
    [STATE_MACHINES.md](STATE_MACHINES.md)).
  - **Reprint is audited** (actor/device/reason, **D-013**; RF-071). Use the reprint path — do not
    fabricate duplicate fiscal artifacts outside it. Duplicate-print prevention guards against
    accidental re-issue.
- **Cash drawer handling:** the drawer kick is **at-most-once** per payment (`drawer:<paymentId>`,
  `maxRetries: 0`; RF-074). If the drawer fails to open, **open it manually and record it — do NOT
  re-issue kicks** (avoids double-open / reconciliation drift).
- **Manual fallback (soft rollback):** continue taking orders on RestoFlow; use a hand-written chit for
  the affected station; reprint (audited) once the printer is restored (PILOT_RUNBOOK §10/§11).
- **Verification:** the underlying order/ticket/payment record is intact and unaffected; once hardware
  is restored, the spool drains (`retrying → printed`) or the job is intentionally `cancelled`; any
  reprint is audited; drawer opened at most once per payment.
- **Real-hardware caveat (SIMULATED-LOCAL today):** **real hardware transport is NOT production-proven.**
  `packages/printing` ships `InMemoryPrintTransport` only; `network`/`usb`/`bluetooth` throw
  `UnsupportedTransportException`. Physical printing/drawer-kick requires the transport companion
  ticket (PILOT_READINESS B1) and the **Q-006** (hardware) / **Q-015** (connectivity + AR/HE encoding)
  **HUMAN DECISIONS**. Until then this runbook is rehearsal-only.
- **Postmortem:** record retries/abandons per service; recurring hardware faults feed device-health
  metrics (§2.3) and **Q-006/Q-015**.
- **Printing concepts:** owned by [PRINTERS_AND_HARDWARE_SPEC.md](PRINTERS_AND_HARDWARE_SPEC.md).

---

## 6. Incident runbook 4 — service_role key or secret compromise

- **Trigger:** a secret-scan hit (`tools/check_secrets.sh` local/CI), a leaked/exposed service-role key
  or DB connection string, a suspicious commit, or any sign a secret reached a client or public
  surface. (OPS §3.3.)
- **Severity:** **AUTO-SEV-1.**
- **Rotate the secret immediately:** rotate the affected secret in the managed secret store (per env;
  rotating one tier never reuses another tier's value — OPS §3.3). For a **service-role key**, this is a
  SEV-1 by definition.
- **Invalidate the old key / sessions:** revoke/disable the exposed key so it can no longer authenticate;
  invalidate active sessions as needed. Device/employee credential revocation removes **future** access
  including across the offline window (**D-006**, **R-007**; window = **Q-009**).
- **Check repo / CI / logs:**
  - Re-run `tools/check_secrets.sh`; confirm the secret is removed from the working tree and **purged
    from git history** if it was ever committed (treat any committed secret as compromised — OPS §3,
    `check_secrets.sh` guidance).
  - Confirm no secret is present in CI YAML/logs (CI is secret-free by design — `.github/workflows/ci.yml`)
    and that logs are redacted (no keys/PINs/credentials — OPS §7.1).
- **Audit platform-admin + service actions:** review `audit_events` (**D-013**) and
  `platform_admin_audit_events` (**D-026**) for any actions taken with the exposed credential; assess
  cross-tenant exposure (**RISK R-003**) — if any, also run §4.
- **Verify no client exposure:** confirm the **service-role key is not, and never was, reachable by any
  Flutter client** (POS/KDS/dashboard) — clients use only the publishable/anon key + the user's session;
  all sensitive mutations go through audited RPC (**D-011/D-012**). No service-role key on any device
  (PILOT_RUNBOOK §5).
- **Recovery:** once rotated/invalidated and history is clean, restore normal operation. If tenant data
  may have been accessed, follow §4 for blast-radius + notification (gated by **Q-005**).
- **Postmortem:** blameless write-up — what leaked, how, blast radius, rotation timeline, and a
  prevention follow-up (e.g. tighten the guard or pre-commit hook). File in Git (**D-015** as amended by **D-038**).

---

## 7. Verification & honesty notes

- **Local verification (no remote, no secrets):** `bash tools/restore_drill.sh` (§1.2),
  `bash tools/alert_synthetic_check.sh` (§2.2), `bash tools/check_secrets.sh`,
  `bash tools/check_no_float_money.sh`, `bash tools/check_no_hardcoded_strings.sh`, and optionally
  `supabase db reset` + `supabase test db`.
- **What is real vs simulated:** see [PRODUCTION_READINESS.md](PRODUCTION_READINESS.md) §2–§4. In short:
  the *logic and procedures* are READY/SIMULATED-LOCAL; the *production infra* (backups, PITR,
  monitoring, alert routing, secret store, DR) is **NOT IMPLEMENTED — human/infra**; RPO/RTO,
  retention, MFA policy, and the human RLS sign-off are **HUMAN DECISION**.
- **Go-live remains BLOCKED** until the [PRODUCTION_READINESS.md](PRODUCTION_READINESS.md) §6 checklist
  is fully green and Saleh records a GO.

---

## 8. Incident runbook 5 — card provider outage, unknown outcome, provider anomaly, approved-unrecorded, orphaned approval (BIZBOT-PAYMENTS-ZCREDIT-PILOT-001)

- **Scope:** the card-present provider leg of **DECISION D-051 / D-052 / D-053 / D-054 / D-055 / D-056 / D-057 / D-058**
  ([API_CONTRACT](API_CONTRACT.md) §4.55). Agents never operate the terminal or call the provider; every
  step below is an operator / manager action. TEST attempts are never financial incidents: they are
  projected `test_<state>`, never `approved_unrecorded` / `orphan_approved`, and appear only under the
  explicit TEST filter of `owner_card_attempts` (**D-056** point 6).
- **Trigger:** LIVE attempts stuck `unknown` or `released`; a `provider_anomaly` (a lookup reporting a
  possible charge without an exact result); the provider rejecting the configured credentials or
  environment; a customer charged while the order still reads unpaid (`approved_unrecorded` /
  `orphan_approved`); an order refusing every tender with `payment_in_progress`; a shift refusing to
  close (`card_payment_in_progress`); a recording leg answered `provider_recording_refused`,
  `test_attempt_not_recordable`, `resume_authority_required` or a `resume_denied` token; a
  `security.card_provider_field_dropped` event (**D-058** point 10); the pad never
  prompting; a credential suspected exposed; a planned terminal binding change (**D-057** point 4).
- **Severity:** **SEV-2** on the shared ladder above ("payments failing for a branch",
  [OPERATIONS_AND_RECOVERY](OPERATIONS_AND_RECOVERY.md) §7.4); **SEV-1** the moment a provider
  credential is suspected exposed.
- **Containment:** if the provider misbehaves broadly, master flag OFF; otherwise operator revision
  OFF for the branch, or the till's mapping moved `enabled → draining` through `app.set_payment_terminal`
  (**D-057** point 4). The flag gates `start` only, so status reads and recording keep working, always
  with each attempt's own frozen credential and terminal records — a kill switch never switches
  credentials or the configuration environment (**D-057** point 8), and none of these containments
  re-opens the hand-recorded Card tender on a LIVE till (only `retired` does, after its gates). The `app.sync_push` guard keeps every claimed order blocked for competing tenders, edits
  and voids until its attempt is resolved — never work around it with another tender or a
  hand-recorded card. Never delete, edit or replay LIVE ledger rows (TEST rows leave only through the
  operator purge below).
- **Diagnosis:** list the branch's open LIVE attempts with `public.owner_card_attempts` (§4.55.10, the
  default LIVE filter; its consumer is the read-only Card Attempts incident view that
  `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001H-PILOT-OPS` ships — a documented read-only query an in-scope owner,
  manager or accountant runs in their own authenticated session (never another person's), no new app
  surface, **D-057** point 8): state, `classification`, reason, `provider_anomaly_code` /
  `charge_may_exist`, `refusal_code`, `amount_minor` / `currency_code`, device, `last_lookup_at`,
  resolution metadata. Run `status` with `source='operator'` for each
  `unknown` / `released` attempt — from the originating till, or from any POS of the branch as a
  `manager`+ (an operator call is never refused with `poll_limit`; before its start deadline a `sent`,
  `released` or `unknown` attempt answers its stored envelope with no lookup, **D-070** / **D-071** /
  **D-073**, so check again from the deadline on). A `provider_unavailable` answer for
  one attempt means its frozen credential or terminal record is missing or no longer matches: restore
  that exact record; never re-point the reference (**D-056** point 7).
- **Recovery — approved:** record under the same identity on the original order, inside the shift and
  drawer frozen at the claim (**D-055**: the attempt's `shift_id` must still be OPEN and its
  `cash_drawer_session_id` still ACTIVE on that till — the shift-close guard keeps them so while the
  attempt is unresolved; a new shift or drawer never absorbs the approval). If the first recording leg
  never reached the server (no sync ledger row) or was answered `transient_failure`, the POS resends the
  same operation, alone in its call, through its existing durable `payment.create` dispatch — any active
  cashier+ on the same till may resend a never-delivered leg, which carries no `expected_revision`
  (**D-057** point 2); a reopened row answered `resume_authority_required` is resent only under an
  active manager session (**D-057** point 3). If it was
  memoized with a recoverable refusal — `revoked_employee` (the pushing employee was removed),
  `permission_denied` (it was pushed under a kitchen or accountant PIN session) or the defensive
  `precondition_failed` — nobody is reinstated: an active `manager`+ (a valid PIN session, an active
  membership covering the branch and an active employee profile, **D-057** point 3) signs in on that same
  till, confirms the
  frozen shift and drawer are still open and active (the POS sends the pending refusal report first
  when it is still pending) and performs the explicit **Resume recording** of **D-054** (§4.55.7): the
  same `payment.create` row is re-dispatched once, never a new operation and never a new charge, at most
  3 times per attempt; the manager becomes the payment's actor and the ledger keeps the initiator. A
  recording memoized `revoked_device`, any other memoized refusal, a lost frozen context
  (`context_lost`), an exhausted Resume limit, or a dead or permanently revoked pilot device is not
  resumable — no cross-device recording exists in phase 1, and a dead device is first revoked through
  device management (`revoke_device_management`) so that its approvals classify `device_revoked` —
  sticky: re-pairing cannot clear it (**D-057** point 7) —: the attempt is `orphan_approved` and goes to
  the orphan procedure below. A till whose pairing alone is missing, suspended or replaced shows the
  non-orphan reason `device_session_unavailable`: re-pair the same device record, then record. A
  `resume_denied` of `actor_not_active` or `not_manager` means the signed-in actor fails the
  active-manager proof — sign in as an active manager; it never consumes a Resume; `operation_mismatch`
  means the resend differs from the stored operation's target or client timestamp (a payload difference is answered `conflict`) — the POS
  resends the stored operation unchanged (**D-058** point 11). A leg refused
  `provider_recording_refused` or `test_attempt_not_recordable` is never resumed: the identity is not
  admissible (freed, resolved, anomalous, TEST, another order or tender, already paid) — follow the
  classification shown and never record it by another path (**D-057** point 1); another order or tender
  under the identity makes the attempt `orphan_approved` (reason `nonrecoverable_refusal`) for the orphan
  procedure below. Never charge again, never
  move the approval to another order or shift,
  never free the order for another tender (**D-053** point 1, **D-056** point 2).
- **Recovery — provider anomaly (D-056 point 3):** a lookup reported an amount or currency mismatch, a
  pre-authorization, a partial refund, a refund or void, another out-of-contract charge-bearing status
  or an unreadable amount: the attempt keeps its state with `charge_may_exist`, the order stays claimed
  and the frozen shift cannot close while open. `free_order` is refused (`charge_may_exist`). Repeat the
  operator lookup — on an order that was not freed, a later exact approved result records normally
  and a later exact declined result ends the claim; otherwise open an incident, reconcile against the
  provider's report and, only with documented provider confirmation of a void or refund, record
  `provider_voided` / `provider_refunded` through `app.card_attempt_resolve_orphan` exactly as for an
  orphan below. An anomaly found after an evidence-based free never re-blocks the freed order: a later
  exact declined result ends it, a later exact approved result makes it an `order_freed` orphan (never
  recorded in-app; the orphan procedure below), and after its frozen shift closed it is a
  reconciliation incident only.
  *Under **D-074** (direction accepted by decision 037 §3; in force only once its migration is applied
  under its own approval):* an `out_of_contract` anomaly alone (the provider's reply could not be read)
  may be freed by the manager's POS action when the provider's report or back office documents, for this
  exact card request, that no charge exists and that no commit remains pending; enter that record's
  reference. Check status first: the server refuses the free before the attempt's start deadline,
  without a provider lookup recorded at or after both that deadline and the attempt's leaving `sent`,
  beside any provider evidence of a charge stored now or earlier (an authorization, voucher, deposit,
  success return code or approving / open class), and with a reference another attempt already carries.
  The deadline alone never shows that the provider cannot still complete the request. Every other
  anomaly code stays as above; a later approval of a freed attempt goes to the orphan procedure below
  and is never paid again automatically.
- **Shift close refused (`card_payment_in_progress`, D-055 / D-056):** the shift cannot close while the
  canonical close predicate of §4.55.3 holds for a LIVE attempt frozen to it — a `sent`, `unknown` or
  `released` attempt not freed on provider evidence, any unresolved provider anomaly, or an `approved`
  attempt without its payment, each without a provider void / refund resolution. Resolve each such
  attempt first — operator status lookup, the provider-evidence `free_order`, Resume recording, or the
  orphan procedure — then close; declined, recorded and provider-voided / refunded attempts never block;
  an evidence-freed `unknown` / `released` attempt without an anomaly does not block, while an approval
  or anomaly found later blocks the close of its frozen shift while that shift is still open. The pilot
  POS closes online only: a refused close changes nothing on the till or the server, and a later close,
  once every attempt is resolved, uses a fresh `local_operation_id` (a `transient_failure` is resent
  under the same identity). Never force a close and never open a second shift to work around it; a kept
  standing charge (an orphan the owner will not void or refund) holds that shift and station open until
  the future audited financial-adjustment workflow exists. TEST attempts carry no shift and never block.
- **Recovery — declined:** the cashier takes another tender (the claim ends with the decline).
- **Start refused `order_already_settled` / `order_not_chargeable` (D-056 point 1):** the order is
  already paid by some tender, or its total is zero; no attempt row and no provider request exist.
  Confirm the existing payment (or the zero total) and never charge the card again on any till or
  record a hand-recorded card; no incident unless the provider reports a charge.
- **Start refused `card_payments_disabled` after the pilot's one LIVE attempt (D-075; once its migration
  is applied):** the first LIVE payment runs under the explicitly bounded revision
  (`max_live_attempts = 1`, written by `app.set_card_payments_pilot_bounded` under its own owner
  approval). Its one attempt spends the allowance whatever its outcome — approved, declined, unknown,
  an anomaly, freed or resolved — so every further new LIVE start is refused `card_payments_disabled`
  with one `card_attempt.denied` (the Activity log reads "The one allowed card attempt was already
  used"). This is the cap, not an outage: no provider request was made and no attempt row exists. A
  further attempt needs a new bounded revision under its own owner approval — never an unbounded
  revision written to get around the cap. The spent attempt's recovery is unaffected: status, the
  recording leg, the manager's free, the orphan resolution, the drain and the shift close stay
  available. The revision's window ends on the database clock and then refuses every start, but
  expiry never shows that the attempt is closed — confirm that by its status, the close predicate and
  the reconciliation.
- **Recovery — unknown / released (no anomaly):** repeat the operator lookup; if it stays
  inconclusive, obtain documented provider evidence that no approved charge exists — the provider's
  transaction report (`provider_report`) or its back office (`provider_back_office`) — then `free_order`
  (§4.55.6) — the manager's POS action, which reaches the service-only RPC only through the Edge
  proof (**D-058** point 9) — with that source, its sanitized evidence reference and a reason (a
  reference or reason the field rule refuses — 12 or more digits of any script across any punctuation,
  symbol or space, a masked card pattern, or a character outside its set — goes only into the sealed
  evidence, and the field gets a short non-numeric pointer to it, **D-058** point 10); the attempt stays
  `unknown` / `released`. *Under **D-074**, once its migration is applied:* one reference frees one
  attempt — a reference or pointer that another attempt of the organization already carries, in any
  letter case, is refused `confirmation_required`; record each attempt's own provider record. Poll-cap
  exhaustion, a provider outage, "still inconclusive" or any
  self-attestation never frees the order, and no command-room override exists in phase 1 (**D-053**
  point 1). A later approval of a freed attempt is an `orphan_approved` incident (reason `order_freed`),
  never recorded in-app and handled by the orphan procedure below; a later anomaly is a
  `provider_anomaly` incident handled as in the anomaly bullet above.
- **Recovery — orphan_approved (the original payment can no longer be legally recorded):** the order
  stays blocked for every tender, void, edit, discount and new attempt while the standing charge is
  unresolved (an `order_freed` orphan's order was already freed by the manager; it blocks only its
  frozen shift's close while that shift is open). Open an incident under a Work ID; the owner decides.
  A same-day provider void, when needed, is performed manually in the provider's back office only after
  explicit owner approval — never by the application. Only documented provider confirmation that the
  charge was actually voided or refunded lets the operator — the database executor, naming the
  attested owner approver (an active `org_owner` / `restaurant_owner` of the pilot scope) by
  `actor_app_user_id` with a non-empty `operator_reference` to the sealed owner approval; the private
  event keeps both the approver and the `executor_principal` (**D-057** point 6) — record the resolution through `app.card_attempt_resolve_orphan` (§4.55.10) as
  `provider_voided` / `provider_refunded` (a `resolution_reference` the safe-text rule refuses stays in
  the sealed evidence behind a non-numeric pointer), which frees the order for another tender or a void and is
  kept as a private operator event, not an Activity-log row (**D-056** point 5). A standing charge the
  owner wants to keep but RestoFlow cannot legally record stays an open incident until a future,
  separately designed, audited financial-adjustment workflow exists. A resolution is final: any provider
  fact that still reaches it changes nothing and writes `security.card_resolution_contradicted` —
  review it, and open an incident when it contradicts the resolution (**D-057** point 8). No automatic void, refund or release; no in-app reversal in
  phase 1.
- **Verification:** the provider's transaction report against the ledger's LIVE `approved` / `recorded`
  rows and anomalies for the pilot branch every day; every difference becomes an incident row; every
  `orphan_approved` row and every `provider_anomaly` has an open incident; the pilot branch's `payments`
  count equals the recorded attempts plus the other tenders. TEST rows are excluded from this
  reconciliation.
- **TEST run gate, session and abort (D-058 points 1 and 8):** no TEST secret, provider call, test-card
  use or terminal payment action before the owner's sealed evidence of the exact non-settling TEST
  facility and of the key format ([DEPLOYMENT](DEPLOYMENT.md) §18.1 step 6) — a missing or failed
  package is a hard stop, never a first charge to find out. The facility is armed before the session;
  inside an owner-arranged quiet window the run keeps one paired-device / PIN session from before the
  sealed PRE to POST; if it expires, ends or changes, stop at once, run the kill steps (master flag OFF,
  revision OFF, mapping `enabled → draining`), take POST and close any unresolved TEST attempt only
  through `test_closed` or a later, separately approved run with its own PRE / POST
  ([DEPLOYMENT](DEPLOYMENT.md) §18.4).
  A `test.card_recording_refused` or any other `test.*` / `security.*` event is a stop condition.
  *(Dated 2026-11-14, `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001H-PILOT-OPS`: **D-065** closed **Q-047**, and closed **Q-049**
  for the phase-1 TEST only; the gate holds until LG-08 / LG-09 are met. Before the run, in this order: the dark
  deployment; the signed pilot APK with D9 installed on the designated till — GR-01 closes only then, never by D9's
  implementation or merge; the TEST configuration and the `configured` binding with every flag OFF; the reviewed
  provider-profile wiring deployed after it with the flag OFF; the PRE / POST and hold / closure calls prepared and
  rehearsed ([DEPLOYMENT](DEPLOYMENT.md) §18.1 steps 4–7). The D8 rule: no TEST attempt on a customer order — the
  provider TEST attempt stays order-less (`order_id` NULL) and a dedicated non-customer order, synced before PRE and
  unchanged through POST, is only its UI context, voided only after sealing under a separate approval; unresolved TEST
  rows are held, never purged; every TEST attempt is final or operator-closed before the quiet window ends; POST ends
  with zero unresolved unheld TEST rows. Quiet window: every other paired device powered off or its app fully closed —
  signed out, idle, the PIN screen or a screen turned off is insufficient; if the captured `ordering_enabled` and
  `submission_enabled` differ, STOP before pausing intake. Kill order: Lab OFF → master flag OFF → revision OFF →
  mapping `enabled → draining` ([DEPLOYMENT](DEPLOYMENT.md) §18.4 Close). A TEST-only evidence acceptance is never a
  LIVE approval.)*
- **TEST evidence retention (D-053 point 4, D-056 point 6):** TEST attempt rows and TEST private events
  expire 90 days after creation; set an incident hold on the TEST attempt or on a single TEST private
  event (`app.card_attempt_set_incident_hold`, operator only, a private operator event, **D-057** point 8)
  before expiry when a TEST run belongs to an open incident; the operator purge
  (`app.purge_expired_test_card_attempts(p_reason, p_operator_reference, p_actor_app_user_id, p_max_devices)`,
  one bounded batch, **D-059** point 3: its cut-off fixed first, at most `p_max_devices` devices when given
  (1–1000) selected in device order, their terminal locks and then the exclusive purge barrier, never inside a
  TEST run's PRE / POST window, keeping each purged identity and its keys in the tombstone set, **D-058** point 7)
  deletes only that device set's expired, unheld TEST rows and its expired `mode='test'` private events past
  their own `retention_until` that are themselves unheld and whose attempt, if it still exists, is unheld
  (never an `operator.*` event), reports what stays eligible outside the set as deferred — run further
  batches until nothing is deferred — and records only the counts and its cut-off, as a private operator event; no phase-1
  application role, RPC or the TEST purge deletes LIVE evidence (final legal retention per **D-013** /
  **Q-005**).
- **Terminal binding lifecycle (D-057 point 4; D-058 point 6):** the till's `app.payment_terminals` row
  changes only through `app.set_payment_terminal` — which serializes with every start and payment
  admission of the device on the terminal admission lock and re-checks its gates under it — run by the operator naming the attested owner approver, a sealed
  `operator_reference` and a reason — never by a direct table edit. To stop new integrated starts (an
  incident, a hardware swap, the end of the pilot) move `enabled → draining`: unresolved attempts
  finish and the hand-recorded Card tender stays refused. Move `draining → retired` only when no
  provider attempt of the device is unresolved, no `payment.create` of the device is pending or in
  flight, no pending legacy card attempt remains on the till and the owner approval is sealed;
  `retired` is final and is the only state that re-opens the hand-recorded Card tender, except that a
  credential rotation's single replacement call on the `draining` row retires it and creates the new
  `configured` row in the same transaction without these gates or the creation gate (the new row still
  passes the activation gate). A TEST attempt
  that no status lookup resolves is closed first through `app.card_attempt_resolve_orphan` with the
  resolution `test_closed` (attested owner approver, sealed reference — behind a non-numeric pointer when the
  safe-text rule refuses it — to the provider's test-environment
  evidence, a reason; one private event). Create the LIVE row only after the TEST row is `retired`,
  and only when no `payment.create` of the device is pending or in flight and no legacy card attempt
  is pending on the till: from `configured` on, the till refuses the hand-recorded Card tender. Every entry
  into LIVE `enabled` — `configured → enabled` or `draining → enabled` — passes the LIVE activation
  gate of [DEPLOYMENT](DEPLOYMENT.md) §18.1 step 9: no pending or unconfirmed legacy card attempt on
  the till, no relevant `payment.create` backlog or ambiguity, no unresolved TEST or LIVE attempt, the
  exact reviewed pilot build installed, the shift state known and the evidence sealed; a failed gate
  means no LIVE transition. At most one till of the organization is `enabled` or `draining`. Verify
  that each row change wrote exactly one `operator.payment_terminal_updated` (a replacement call writes
  two).
- **Credential exposure (SEV-1):** master flag OFF (never switch the configuration environment while an
  attempt of either mode still needs it for a status lookup, **D-057** point 8) → resolve or list every open
  attempt → rotate the
  terminal credentials with the provider → add the new configuration records under new references
  (never re-point or remove an existing reference: the revoked credential's record stays in the
  configuration while any `sent` / `unknown` / `released` attempt references it, so their lookups
  fail as ordinary lookup failures with `last_lookup_at` stamped and each is closed through the
  provider-evidence `free_order` or the operator resolution below, **D-056** point 7) → move the till's
  mapping `enabled → draining`, then to the new references by one replacement call of
  `app.set_payment_terminal` (its `draining` row retired and the new row created `configured` in the
  same transaction, so the hand-recorded Card tender never re-opens; **D-057** point 4) and pass the
  LIVE activation gate before `enabled` → no adapter redeploy, because the adapter reads the configuration
  per request — the replacement is validated before it is installed (as in [DEPLOYMENT](DEPLOYMENT.md) §18.4); a
  flag-OFF probe of §18.3, a future step under its own approval, confirms only that starts stay refused (it does
  not read the configuration) *(corrected 2026-11-14: this step read "redeploy the adapter only if 001E caches
  configuration at worker start")* → review the ledger, the
  private events and the `card_attempt.*` audit rows for the exposure window
  ([OPERATIONS_AND_RECOVERY](OPERATIONS_AND_RECOVERY.md) §3.3). A test-terminal credential that reaches
  any commit, stash, bundle, report or chat is treated as exposed and reset.
- **Demo scope (D-080; APPROVED BY OWNER FOR THE ARCHITECTURE CONTRACT ONLY — not implemented, in force only once its migration is applied):**
  this runbook then also serves the demo scope of [API_CONTRACT](API_CONTRACT.md) §4.55.11. Until
  then every bullet above stands as written. Once it applies, each step names the scope it acts on,
  and the attested approver is an owner of that exact scope. In **Containment**, "operator revision
  OFF for the branch" then reads "operator revision OFF — an OFF of either scope stops both". In the
  orphan recovery, "of the pilot scope" reads "of the attempt's own scope". The **Terminal binding
  lifecycle** then also serves a till of the demo scope, under an owner of that scope: its binding is
  `live` only, changes by nothing but a drain while a demo authorization is active, is neither
  retired nor replaced while an attempt of that till has an open outcome, and after the demo closure
  can only be drained and retired.
- **Scope handover and stop (D-080; APPROVED BY OWNER FOR THE ARCHITECTURE CONTRACT ONLY — not implemented):** three different stops. *Session
  OFF:* the session's own scope OFF — in a demo session the demo OFF, by the demo route — then
  follow the attempt, unset the flag, drain the binding. *Emergency containment:* the kill order of
  [DEPLOYMENT](DEPLOYMENT.md) §18.5 — the flag first, then an OFF of either scope, then the binding.
  A pilot OFF used to contain a demo session writes a pilot revision row and its event: record it as
  a separate intervention, and report no unchanged pilot baseline for that run. *Closure:* the
  owner's permanent end of the demo scope; it is never a substitute for an OFF and never the first
  step. The full sequence, its interruption table and its gates are [DEPLOYMENT](DEPLOYMENT.md)
  §18.6; the rules are [API_CONTRACT](API_CONTRACT.md) §4.55.11.
  - **Confirming an OFF.** An OFF is done only when its own call ended in a final transaction
    outcome and returned the revision of the row it wrote, and that revision is read back as the
    latest row: an OFF, above every revision read before it was sent. "The latest row is an OFF"
    alone confirms nothing, and an earlier OFF never substitutes. Never identify an OFF by its
    operator reference alone: OFF rows may repeat a reference. With the answer lost, do not search
    for that OFF: send a fresh one and confirm it. A late commit of the lost one then shows as
    drift.
  - **Switching a scope on.** Never over the other scope's enabled row: write the OFF first. The
    session's fresh OFF has revision N. Every later recheck compares against that same N; any drift
    stops the activation, and N is never refreshed in place. Every ON names N. Between the confirmed
    OFF and the ON: one operator in control, tills idle, the flag unset, no card call in flight, and
    a fresh read that no attempt of any organization has an open outcome. A read that fails or
    returns nothing is not zero. Before a configuration change also: no attempt needs the provider
    in the outgoing mode.
  - **The flag last, on the demo route.** The flag stays unset through the arming and its committed
    read-back. Read back first: the arming's final transaction outcome; then the enabled demo row
    by normalized reference — exactly one, the exact till, binding and order, the scope by the
    private comparison, the amount, ILS, a window that has not ended, and still the latest row.
    Read two facts apart: the reference is spent, and the one-attempt allowance is unused. Any
    mismatch stops the procedure. Only then does the session's separately approved operator set
    the flag, as the last start control: confirm the change positively, and read for drift before
    the till proceeds. This is an operator ordering across two systems, not an atomic rule and not
    a server guarantee. If the route cannot keep the flag effectively unset until the read-back is
    verified, stop at the operations review. The pilot's own activation order and the kill order —
    the flag first — are unchanged.
  - **A refused or unanswered ON.** Never resent. A refusal wrote nothing: read the state again.
    With the answer lost, or a result seen only inside a transaction that has not ended, stay
    stopped with the flag unset; a missing row proves nothing while the ON may still commit.
    Declare the reference spent or unspent only on a final transaction outcome: the completed
    call's own result, on a route proven to run it as one statement in its own transaction; or a
    fresh OFF confirmed with a revision above N, then an independent read of the append-only
    arming history by normalized reference. A committed matching row: spent. No row: unspent, and
    usable only by a restart from step 1. A conflicting row, an unreadable result or a transaction
    still in doubt: stay stopped and reconcile.
  - **An arming without a tap, and other interruptions.** A committed arming spends its reference
    even with zero taps. After a failed read-back, a later OFF by anyone, an uncertain flag change,
    an ended window or an abandoned session: the flag unset and confirmed, a fresh authorized OFF
    confirmed as the latest, the drain, then the ledger read — zero attempts is a read fact, never
    an assumption. Treat an uncertain flag change as an open start path. An attempt that the
    ledger shows after the stop was admitted before the stop took effect: it is the session's one
    attempt, followed by `status` and reconciled under its original identity. Recovery stays
    available throughout. Never send an ON, a flag change or a start again to finish a step.
  - **After every OFF.** An OFF cancels nothing already admitted: read the ledger and follow any
    attempt by `status`. A committed attempt may still reach the provider after the OFF.
  - **One authorization, one attempt.** One written authorization is one arming and one attempt.
    It is issued after the separately approved, non-charging preparation and names the actual
    binding row and order, the till, the approved transaction, the amount in ILS and the expiry —
    never a placeholder, and never an approval that predates those identities. Another binding
    row, another order or a material change to the approved transaction voids the match: a new
    authorization comes first. After a decline, an expiry, a timeout, an OFF without a tap or an
    unknown outcome, another attempt needs a new written authorization and a new reference — and
    none is possible while an outcome is open.
  - **An uncertain outcome.** Status checks only: never a second charge and no new arming. Freeing
    the order, elapsed time, an OFF and the closure do not lift that. An approved attempt that is
    not recorded is first completed under its original identity (the resend, then the manager's
    Resume, at most three). Only an `orphan_approved` attempt, or an eligible charge-flagged
    anomaly, goes to the owner's real provider void or refund and the operator resolution. The
    absence of a provider match never proves a decline. A LIVE attempt that stays `unknown` or
    `released` with no supported resolution keeps every later demo arming refused — and, when it is
    a demo attempt, every pilot activation too — until **OPEN QUESTION Q-058** is answered. Never
    close an open outcome by a manual payment, an invented refund or a forced resolution.
- **Postmortem:** in git under the incident's Work ID (**D-038**); no credential, terminal number,
  identifier, device UUID or card data in it.
