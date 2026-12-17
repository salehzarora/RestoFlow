# RestoFlow — Implementation Checklist (Master Task Backlog)

> **Status — FROZEN: M0A architecture baseline, approved at RF-004.** Authored under RF-001, independently reviewed by Codex (RF-002), corrected under RF-003, and verified in a final Codex pass; the architecture freeze was **approved by the human owner, Saleh, at RF-004**. The explicit RF-001 invariants remain binding; decisions **D-001..D-028** are the frozen M0A baseline. Open questions **Q-001..Q-024** remain **Accepted Open** (per **DECISION D-027** — tracked, gating only their dependent tickets; none resolved or guessed). Changes to this frozen baseline now require the architecture-change procedure (a new ticket, independent review, and human approval). Any remaining inline pre-freeze status notes are superseded by this RF-004 approval. See [DECISIONS.md](DECISIONS.md) and [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md).

**Status:** M0A FROZEN baseline (authored RF-001; approved at RF-004). **Owner of this document:** this file (`IMPLEMENTATION_CHECKLIST.md`) together with [JIRA_IMPORT.csv](JIRA_IMPORT.csv) is the frozen, human-readable MASTER task backlog per **DECISION D-015**. **GOV-001 amendment (2026-09-20 — DECISION D-038):** from GOV-001 onward this file **alone** is the human-readable planned/backlog work list; `JIRA_IMPORT.csv` is retained byte-for-byte as a **historical export** of the original 48 tasks and is no longer maintained or required. Work added after GOV-001 is identified by an approved **Work ID** — see [Work planned after GOV-001](#work-planned-after-gov-001-work-ids).

> **DECISION D-015, as amended by DECISION D-038 (GOV-001)** — Sources of truth: Git = code/history; GitHub PR / branch state = execution, review and merge *status* of active changes (Jira is no longer used and no external tracker is required); `docs/` = technical decisions/contracts; [TASK_TRACKER.md](TASK_TRACKER.md) = concise session-resume file only. This checklist is the only maintained full backlog; `JIRA_IMPORT.csv` is a historical export. **[TASK_TRACKER.md](TASK_TRACKER.md) must NOT duplicate this list.** [PROJECT_PLAN.md](PROJECT_PLAN.md) describes milestones, not individual tickets.

This document is **M0A documentation only**. It plans work; it does not create code, migrations, package manifests, or CI. Forward-looking design text describing *future* tasks is intentional.

---

## How to read this checklist (legend)

Each task is rendered as a self-contained block with the following fields:

| Field | Meaning |
|---|---|
| **ID** | Stable ticket id. The original backlog below uses `RF-<number>`; **never reused or renumbered**. Work added after GOV-001 uses an approved **Work ID** (e.g. `STOREFRONT-UI-001`; **DECISION D-038**), equally never reused. |
| **Title** | Canonical task title (semantically matches `JIRA_IMPORT.csv`; the CSV omits internal commas in some titles). |
| **Milestone** | One of M0A, M0B, M1, M2, M3, M4 (**DECISION D-019**). |
| **Workstream** | Lane for parallelization/ownership grouping. |
| **Owner** | Primary doer (Claude Code / Codex / ChatGPT/Human / Human). |
| **Reviewer** | Independent reviewer (Codex or Human). Per **DECISION D-016**, owner and reviewer are never the same; Codex reviews read-only. |
| **Priority** | Highest / High / Medium / Low. |
| **Dependencies** | Earlier ticket ids that must reach "Ready for Merge"/"Done" first. Empty for RF-001. Acyclic — see [Dependency integrity](#dependency-integrity). |
| **Scope** | Concise statement of what is in this ticket, derived from the canon + master-list note. |
| **Acceptance criteria** | 2–4 **measurable, testable** checks. "Done" = all pass + reviewer sign-off. |
| **Required tests** | The test artifacts that must exist/pass for this ticket. |
| **Allowed files/areas** | *Guidance only* on where code is expected to land (e.g. `supabase/migrations`, `packages/sync`). Not a hard gate; final layout is owned by [ARCHITECTURE.md](ARCHITECTURE.md). |
| **Architecture impact** | none/low/medium/high + note. Touching shared packages or API contracts needs a dedicated ticket (**DECISION D-016**). |
| **Security impact** | none/low/medium/high + note. Anything touching RLS, RPC, auth, audit, or tenant isolation is at least medium. |

**MARKERS** used in this document follow the shared canon: **DECISION D-xxx**, **ASSUMPTION**, **OPEN QUESTION Q-xxx**, **DEFERRED**, **RISK R-xxx**, **SECURITY REQUIREMENT**. IDs are cited from [DECISIONS.md](DECISIONS.md) and [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md); this document never invents new D/Q/R ids.

**Cross-cutting non-negotiables (apply to every task; not repeated per block):**
- No assumption that only one organization/restaurant/branch exists (**DECISION D-001, D-002, D-003**).
- No shared accounts; roles are membership-scoped (**DECISION D-004, D-005**).
- Money is integer **minor** units only; **no floating point anywhere** (**DECISION D-007**). Money columns suffixed `_minor`.
- No service-role credentials in Flutter clients; no shared restaurant password (**SECURITY REQUIREMENT**, **DECISION D-011**).
- PROPOSED state enumerations (approved into the frozen M0A baseline (RF-004); RF-001 §8 directs us to evaluate, not assume final) (**DECISION D-018**, owned by [STATE_MACHINES.md](STATE_MACHINES.md)).
- Naming per **DECISION D-017** ([ARCHITECTURE.md](ARCHITECTURE.md), [DOMAIN_MODEL.md](DOMAIN_MODEL.md)).
- No agent may push without human approval; no force push / reset --hard / db reset / data deletion (**DECISION D-016**).

---

## Milestone summary

| Milestone | Theme | Tickets |
|---|---|---|
| **M0A** | Documentation & architecture freeze candidate | RF-001 .. RF-004 |
| **M0B** | Technical foundation (no business features) | RF-010 .. RF-021 |
| **M1** | Local POS + KDS prototype (local data) | RF-030 .. RF-037 |
| **M2** | Real backend + synchronization | RF-050 .. RF-061 |
| **M3** | Hardware pilot | RF-070 .. RF-076 |
| **M4** | Sellable SaaS | RF-090 .. RF-094 |

Indicative timeline is **PROPOSED** and owned by [PROJECT_PLAN.md](PROJECT_PLAN.md) (M0 ~Jul 2026 → M4 Oct–Dec 2026). Scope in/out is owned by [MVP_SCOPE.md](MVP_SCOPE.md).

**Backlog totals: 6 epics + 48 tasks** (one epic per milestone M0A..M4 — note M0 spans two epics, `RF-EPIC-M0A` and `RF-EPIC-M0B`; 48 individual tickets RF-001..RF-004, RF-010..RF-021, RF-030..RF-037, RF-050..RF-061, RF-070..RF-076, RF-090..RF-094). [JIRA_IMPORT.csv](JIRA_IMPORT.csv) contains exactly the same 6 epics + 48 tasks and is frozen as a **historical export** (**DECISION D-038**, GOV-001): the former "the two files MUST stay in sync" rule no longer applies — new work is added to this file only, and the CSV is not edited.

> **Legacy — Jira is no longer used (DECISION D-038); kept for provenance only. Jira field-mapping note (guidance, NOT a blocker; do not run a Jira import in M0A):** For Jira Free / team-managed projects, the CSV columns may not map automatically. Expect to set **Issue Type** (Epic/Story/Task), **Epic Link** (the `RF-EPIC-*` parent), **Labels**, and **Components** manually or via the import field-mapping step. The `Blocked By` column maps to the "is blocked by" link type. This is import-tooling guidance only and does not gate any ticket.

> **DEFERRED scope check:** Tips (**Q-011**), refunds (Payment `refunded` state), multi-currency-per-order, and subscription billing logic beyond a basic plan are **DEFERRED**. None of these appear as an M1–M3 deliverable below. Billing appears only at M4 (RF-093) and is explicitly "basic" (**Q-016**). The Payment state machine's `refunded` state is **DEFERRED** per **DECISION D-018** and is not implemented by any task here.

---

# Milestone M0A — Documentation & Architecture Freeze Candidate

> The M0A document set is a **DRAFT freeze candidate**. The freeze **event** (tagging the set as frozen v1) is owned by **RF-004** and requires human architecture approval; this milestone produces the candidate, not the freeze itself.

### RF-001 — M0A Project Foundation and Architecture Documentation
- **Milestone:** M0A · **Workstream:** Docs/Architecture · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Highest · **Status:** Done
- **Dependencies:** — (none; this is the root ticket)
- **Scope:** Author all M0A governance + architecture documents from the shared canon: [DECISIONS.md](DECISIONS.md), [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md), [PRODUCT_SPEC.md](PRODUCT_SPEC.md), [MVP_SCOPE.md](MVP_SCOPE.md), [ARCHITECTURE.md](ARCHITECTURE.md), [DOMAIN_MODEL.md](DOMAIN_MODEL.md), [STATE_MACHINES.md](STATE_MACHINES.md), [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md), [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md), [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md), [API_CONTRACT.md](API_CONTRACT.md), [PRINTERS_AND_HARDWARE_SPEC.md](PRINTERS_AND_HARDWARE_SPEC.md), [TESTING_STRATEGY.md](TESTING_STRATEGY.md), [PROJECT_PLAN.md](PROJECT_PLAN.md), this checklist, [JIRA_IMPORT.csv](JIRA_IMPORT.csv), [OPERATIONS_AND_RECOVERY.md](OPERATIONS_AND_RECOVERY.md), [PILOT_PLAN.md](PILOT_PLAN.md), [TASK_TRACKER.md](TASK_TRACKER.md). **Docs only — no code.**
- **Acceptance criteria:**
  1. Every document listed in the canon's "AUTHORITATIVE DOCUMENT OWNERSHIP" section exists under `docs/` (or repo root where specified) and is non-empty.
  2. Every proposed enumeration (**DECISION D-018**), every decision id D-001..D-028, and every open question Q-001..Q-024 is referenced by at least one document; no document invents a conflicting D/Q id.
  3. No document contradicts the tenant hierarchy (**D-002**) or asserts single-tenant assumptions; grep for "Restaurant = Tenant" returns zero authoritative uses.
  4. No application code, migration, package manifest, or CI file is created in this milestone.
- **Required tests:** Manual editorial cross-check (markers present where relevant); link-integrity pass (no broken relative links between docs). No automated test harness in M0A.
- **Allowed files/areas:** `docs/**` (including `docs/TASK_TRACKER.md`), repo-root governance files. *Guidance.*
- **Architecture impact:** high — defines all contracts the codebase is built against.
- **Security impact:** high — defines the security model, RLS strategy, and isolation test canon (**DECISION D-011, D-012, D-013**, **RISK R-003**).

### RF-002 — Codex independent review of M0A documentation
- **Milestone:** M0A · **Workstream:** QA/Review · **Owner:** Codex · **Reviewer:** Human · **Priority:** Highest · **Status:** Done (complete; verdict APPROVE WITH CHANGES)
- **Dependencies:** RF-001
- **Scope:** Read-only adversarial review of every M0A doc for contradictions, gaps, and security/sync rigor. No edits to the working tree (**DECISION D-016**).
- **Acceptance criteria:**
  1. A written review enumerates each document and records pass/fail with specific line/section references.
  2. Every found contradiction, silent assumption, or unresolved gap is filed as either an **OPEN QUESTION Q-xxx** candidate or a follow-up ticket id — none left implicit.
  3. Security & sync sections are checked against the canonical isolation tests and the proposed sync states (approved into the frozen M0A baseline (RF-004)); review explicitly confirms or rejects coverage of each canonical isolation test.
  4. Reviewer makes no commits and opens no branches (read-only confirmed by clean working tree).
- **Required tests:** N/A (review artifact). Output is a review report consumed by RF-003/RF-004.
- **Allowed files/areas:** none (read-only). *Guidance.*
- **Architecture impact:** none (review only).
- **Security impact:** high — gates the security model before any code (**RISK R-003**, **R-005**).

### RF-003 — Resolve M0A blocking OPEN QUESTIONS
- **Milestone:** M0A · **Workstream:** Decision · **Owner:** ChatGPT/Human · **Reviewer:** Human · **Priority:** High · **Status:** Done (Q-001..Q-024 recorded **Accepted Open** per D-027; none resolved/guessed)
- **Dependencies:** RF-002
- **Scope:** Decide the M0A-blocking open questions: **Q-001** jurisdiction, **Q-007** currency, **Q-006**/**Q-015** pilot hardware shortlist, **Q-008** MFA method/roles, **Q-009** offline authorization validity window. Record outcomes in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md) and promote to **DECISION D-xxx** in [DECISIONS.md](DECISIONS.md) where a choice is frozen. Per **DECISION D-027** (M0B blocker rule), each open question may end in one of two acceptable states: **Resolved**, or explicitly **"Accepted Open"**. An "Accepted Open" question is permissible only when it has a named owner, the blocking ticket/milestone it gates is identified, a safe interim behavior exists, and no irreversible assumption is baked in; in that case it blocks only the dependent ticket(s), not the milestone start.
- **Acceptance criteria:**
  1. Each of Q-001, Q-006, Q-007, Q-008, Q-009, Q-015 has a recorded status in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md) of either **Resolved** OR **"Accepted Open"** (with named owner, identified blocking ticket/milestone, documented safe interim, and no irreversible assumption) per **DECISION D-027**.
  2. Every resolved item is reflected as a frozen decision (new or amended D-xxx) and any dependent spec ([MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md), [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md), [PILOT_PLAN.md](PILOT_PLAN.md)) cites it.
  3. Items not resolved remain explicitly marked **OPEN QUESTION** in the **"Accepted Open"** state with a named owner and blocking ticket/milestone — none silently closed, and none marked Resolved without a recorded decision.
- **Required tests:** N/A (decision artifact); editorial consistency check that no doc still leaves a now-resolved question open and that every still-open question carries an "Accepted Open" record.
- **Allowed files/areas:** `docs/OPEN_QUESTIONS.md`, `docs/DECISIONS.md`, dependent specs. *Guidance.*
- **Architecture impact:** medium — resolutions may constrain money/tax, auth, and pilot hardware design.
- **Security impact:** medium — Q-008 (MFA) and Q-009 (offline window) directly shape auth and **RISK R-007**.

### RF-004 — Freeze architecture & contracts v1
- **Milestone:** M0A · **Workstream:** Decision · **Owner:** Human · **Reviewer:** — · **Priority:** High · **Status:** Done — **APPROVED by Saleh; M0A architecture baseline FROZEN as v1**
- **Dependencies:** RF-002, RF-003
- **Scope:** Human sign-off; tag the M0A document set as **frozen v1**; this is the freeze **event** that opens the gate to begin M0B. No code. Per **DECISION D-027**, the gate does **not** require that every open question be Resolved; it requires human architecture approval plus each still-open question being either Resolved or in the **"Accepted Open"** state.
- **Acceptance criteria:**
  1. A signed-off freeze record exists (commit tag / Jira transition) naming the exact doc versions frozen, with explicit human architecture approval recorded.
  2. This gate does **NOT** require all of Q-001..Q-024 to be resolved. It requires (a) human architecture approval, AND (b) every still-open question being either **Resolved** or recorded as **"Accepted Open"** per **DECISION D-027** (named owner, identified blocking ticket/milestone, safe interim, no irreversible assumption). An "Accepted Open" question blocks only its dependent ticket(s), not the milestone start.
  3. M0B tickets (RF-010, RF-013) are moved from Backlog to Ready in Jira only after this gate.
- **Required tests:** N/A (governance gate).
- **Allowed files/areas:** docs + Git tag. *Guidance.*
- **Architecture impact:** high — establishes the frozen baseline implemented against.
- **Security impact:** high — freezes the security/RLS/audit contracts before implementation.

---

# Milestone M0B — Technical Foundation (no business features)

### RF-010 — Initialize Melos monorepo skeleton
- **Milestone:** M0B · **Workstream:** Foundation/Infra · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-004
- **Scope:** Create the Melos workspace and the app/package layout per [ARCHITECTURE.md](ARCHITECTURE.md) (**DECISION D-009**). No business code.
- **Acceptance criteria:**
  1. `melos bootstrap` completes with zero errors on a clean checkout.
  2. The app/package directory layout matches [ARCHITECTURE.md](ARCHITECTURE.md) exactly (apps + shared packages stubs present).
  3. `melos run analyze` runs across all packages and reports no missing-package errors.
- **Required tests:** Smoke check that the workspace resolves; no domain tests yet.
- **Allowed files/areas:** repo root (`melos.yaml`, `pubspec.yaml` workspace), `apps/`, `packages/`. *Guidance.*
- **Architecture impact:** high — establishes the monorepo structure.
- **Security impact:** none.

### RF-011 — Shared packages scaffold (core, models, design, l10n)
> **Clarification (RF-011, Option A — human-approved 2026-06-19; wording only, frozen architecture unchanged):** The names `models`/`design` in this entry are **aliases** for the packages already frozen in [ARCHITECTURE.md](ARCHITECTURE.md) §3 and created in RF-010 — **`models` = `packages/domain`**, **`design` = `packages/design_system`**; no `packages/models` or `packages/design` is created. Per **DECISION D-007** and ARCHITECTURE §3, the integer minor-unit **money TYPE is owned by `packages/money` (ticket RF-036)**, not `domain`; acceptance criterion 2's money type is therefore **deferred to RF-036**, and RF-011 instead enforces the no-floating-point-money invariant repo-wide via `tools/check_no_float_money.sh` plus an integer-only convention. The integer-based money **unit test** moves with the money type to RF-036.
- **Milestone:** M0B · **Workstream:** Foundation/Infra · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-010
- **Scope:** Create empty shared packages (`core`, `models`, `design`, `l10n`) exposing public interfaces only — no business logic. Shared-package changes are dedicated tickets (**DECISION D-016**).
- **Acceptance criteria:**
  1. Each of the four packages exists, builds, and exports a documented public surface.
  2. `models` defines money as integer `_minor` types only — a static check/grep proves no `double`/`float` money type exists (**DECISION D-007**).
  3. No package depends on Supabase service-role keys or secrets (**SECURITY REQUIREMENT**).
- **Required tests:** Per-package `flutter analyze` passes; a unit test asserting the money value type is integer-based.
- **Allowed files/areas:** `packages/core`, `packages/models`, `packages/design`, `packages/l10n`. *Guidance.*
- **Architecture impact:** high — shared API surface used by all apps.
- **Security impact:** low — establishes no-secret-in-client convention.

### RF-012 — CI pipeline (analyze, test, build)
- **Milestone:** M0B · **Workstream:** Foundation/Infra · **Owner:** Claude Code · **Reviewer:** Human · **Priority:** High
- **Dependencies:** RF-010
- **Scope:** GitHub Actions running format/analyze/test gates on PRs (**DECISION D-009**).
- **Acceptance criteria:**
  1. A PR with a formatting violation fails CI; a clean PR passes — both demonstrated.
  2. CI runs `format`, `analyze`, and `test` stages and blocks merge on any failure.
  3. CI contains no secrets in plaintext and no service-role key (**SECURITY REQUIREMENT**).
- **Required tests:** CI self-test (a deliberately failing branch shows red; main shows green).
- **Allowed files/areas:** `.github/workflows/`. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** low — secret handling in CI.

### RF-013 — Supabase project bootstrap + environments + secrets
- **Milestone:** M0B · **Workstream:** Backend/DB · **Owner:** Claude Code · **Reviewer:** Human · **Priority:** High
- **Dependencies:** RF-004
- **Scope:** Create Supabase projects/environments and secrets handling. **SECURITY REQUIREMENT:** no service-role key in any client (**DECISION D-011**).
- **Acceptance criteria:**
  1. Separate dev and staging/prod environments exist with distinct credentials.
  2. A scan/checklist confirms only `anon`/publishable keys reach clients; the service-role key exists only in server-side/CI secret storage.
  3. Secrets are referenced via environment/secret store, never committed to Git (grep of history shows no service-role key).
- **Required tests:** Connectivity smoke test against dev env; secret-leak scan in CI.
- **Allowed files/areas:** `supabase/` config, environment/secret config. *Guidance.*
- **Architecture impact:** medium — backend environments.
- **Security impact:** high — credential isolation (**DECISION D-011**, **SECURITY REQUIREMENT**).

### RF-014 — First multi-tenant migration (orgs/restaurants/branches) + RLS skeleton
- **Milestone:** M0B · **Workstream:** Backend/DB · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Highest
- **Dependencies:** RF-013
- **Scope:** First multi-tenant migration for `organizations`, `restaurants`, `branches` (+ `stations` as needed) with `organization_id` on every tenant-scoped table, baseline RLS, and DB constraints (**DECISION D-001, D-002, D-012, D-017**). Schema fields owned by [DOMAIN_MODEL.md](DOMAIN_MODEL.md); policies owned by [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md).
- **Acceptance criteria:**
  1. Every tenant-scoped table carries a non-null `organization_id` and a `uuid` primary key named `id`; verified by schema introspection.
  2. RLS is **enabled** on every new table; a query without a valid tenant context returns zero rows.
  3. An RLS test proves Org A cannot read Org B `restaurants`/`branches` rows.
  4. Naming matches **DECISION D-017** (snake_case, plural tables, `created_at`/`updated_at`, `deleted_at` tombstones where sync-relevant per **DECISION D-020**).
- **Required tests:** RLS isolation test (cross-org read denied); migration up/down applies cleanly; constraint tests (FK + not-null).
- **Allowed files/areas:** `supabase/migrations/`. *Guidance.*
- **Architecture impact:** high — foundational schema.
- **Security impact:** high — primary tenant-isolation boundary (**DECISION D-001**, **RISK R-003 CRITICAL**).

### RF-015 — Identity & membership schema + RLS
- **Milestone:** M0B · **Workstream:** Backend/DB · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Highest
- **Dependencies:** RF-014
- **Scope:** `app_users`, `memberships`, `employee_profiles`, role keys, with membership-scoped RLS. Keep the six identity concepts distinct (**DECISION D-005**). Tenant membership role keys (**DECISION D-026**): `org_owner, restaurant_owner, manager, cashier, kitchen_staff, accountant` (accountant gated by **Q-017**). **`platform_admin` is NOT a membership role** (**DECISION D-026**); the identity schema includes a **separate `platform_admin_grants` table** (no `organization_id`; see [DOMAIN_MODEL.md](DOMAIN_MODEL.md) §3.7) that conveys platform-admin authority through a distinct, explicitly audited path — never through `memberships`.
- **Acceptance criteria:**
  1. `memberships` carry role(s) scoped to organization (and optionally restaurant/branch); a user can hold memberships in 2+ organizations in a fixture without leaking data across them.
  2. No table stores a single permanent global role on the user (**DECISION D-004**); verified by schema review.
  3. RLS test proves a cashier membership in Restaurant A cannot read/modify Restaurant B rows.
  4. `employee_profiles` are distinct from `app_users` and `memberships` (separate tables, FK relations) per **DECISION D-005**.
  5. `platform_admin` is not an accepted `memberships` role value (constraint/check rejects it); platform-admin authority is carried only by the separate `platform_admin_grants` table (no `organization_id`) per **DECISION D-026** (verified by schema review). Full platform-admin enforcement/audit tests are owned by RF-019/RF-060.
- **Required tests:** Multi-org membership isolation test; role-scoping RLS test; schema-distinctness assertion; assertion that `platform_admin` is not a valid membership role and that `platform_admin_grants` exists as a separate table with no `organization_id` (**DECISION D-026**).
- **Allowed files/areas:** `supabase/migrations/`. *Guidance.*
- **Architecture impact:** high — identity model.
- **Security impact:** high — access-control foundation (**DECISION D-004, D-005**).

### RF-016 — Device identity, pairing, device/pin sessions + RLS
- **Milestone:** M0B · **Workstream:** Backend/DB · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-015
- **Scope:** `devices`, `device_pairings` (expiring enrollment codes), `device_sessions`, `pin_sessions` (**DECISION D-005, D-006**). Device pairing follows the proposed state machine `code_issued -> pending -> paired -> active -> suspended -> revoked` plus `code_expired`, `rejected` (**DECISION D-018**; PROPOSED, approved into the frozen M0A baseline (RF-004)).
- **Acceptance criteria:**
  1. Enrollment codes are short-lived; a test proves an expired code transitions to `code_expired` and cannot complete pairing.
  2. A device identity is separate from any human identity and has limited permissions (**SECURITY REQUIREMENT**); verified by schema + RLS test.
  3. A `pin_session` can only exist layered on an `active` device session of a paired+authorized device; a PIN session on a non-paired device is rejected by constraint/policy.
  4. Device pairing rows obey the proposed enumeration (no status outside **DECISION D-018** is insertable).
- **Required tests:** Pairing-expiry test; device-isolation RLS test; PIN-session-requires-active-device-session test.
- **Allowed files/areas:** `supabase/migrations/`. *Guidance.*
- **Architecture impact:** medium — device/session model.
- **Security impact:** high — device auth, no shared accounts (**DECISION D-006**).

### RF-017 — Append-only audit events + enforcement
- **Milestone:** M0B · **Workstream:** Security · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-014
- **Scope:** `audit_events` table + triggers/RPC capturing actor, device, organization, restaurant, branch, timestamp, action, reason, old/new values; immutable to app roles (**DECISION D-013**).
- **Acceptance criteria:**
  1. An UPDATE or DELETE on `audit_events` by any app role is rejected (append-only proven by test).
  2. A recorded event contains all required context fields (actor, device, org, restaurant, branch, timestamp, action, reason, old_values, new_values).
  3. Audit rows carry `organization_id` and are RLS-isolated like other tenant data; cross-org audit read is denied.
- **Required tests:** Immutability test (update/delete denied); field-completeness test; cross-tenant audit isolation test.
- **Allowed files/areas:** `supabase/migrations/`. *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** high — tamper-evident audit (**DECISION D-013**).

### RF-018 — Drift local schema + outbox/inbox tables
- **Milestone:** M0B · **Workstream:** Sync/Offline · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-011
- **Scope:** Local SQLite/Drift schema, outbox, processed-operation ledger, idempotency keys (`device_id + local_operation_id`), client/server timestamps, revision/version, tombstones (**DECISION D-010, D-020, D-022**). Sync contract owned by [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md).
- **Acceptance criteria:**
  1. Outbox rows carry an idempotency key `(device_id, local_operation_id)` with a uniqueness constraint; duplicate insert is rejected (**DECISION D-022**).
  2. Money fields in the local schema are integer `_minor` only — no floating-point column exists (**DECISION D-007**).
  3. Sync-relevant deletes are tombstones (`deleted_at`), not hard deletes (**DECISION D-020**); verified by schema.
  4. Sync-operation rows obey the proposed enumeration `created -> pending -> in_flight -> applied` (+ `rejected`, `dead`, `conflict -> resolved`) (**DECISION D-018**).
- **Required tests:** Idempotency-uniqueness test; tombstone-vs-hard-delete test; money-type integer assertion.
- **Allowed files/areas:** `packages/sync`, `packages/core` (local db). *Guidance.*
- **Architecture impact:** high — offline-first foundation.
- **Security impact:** medium — local store handling; no secrets persisted in clear.

### RF-019 — Tenant-isolation test harness (RLS suite skeleton)
- **Milestone:** M0B · **Workstream:** QA/Testing · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-014
- **Scope:** Harness asserting cross-tenant denial with seeded multi-org fixtures. Strategy owned by [TESTING_STRATEGY.md](TESTING_STRATEGY.md); isolation canon owned by [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md). The harness must be extensible to the platform-admin separation tests (**SECURITY T-008..T-011**, **DECISION D-026**): a membership cannot grant platform-admin; a platform-admin grant is not a membership; platform-admin access is audited; the privileged platform-admin path is enforced. (Skeleton here; full implementation at RF-060.)
- **Acceptance criteria:**
  1. Fixtures seed at least two organizations, each with ≥1 restaurant and ≥1 branch, plus members per org.
  2. The harness runs in CI and fails the build if any cross-tenant read/write succeeds.
  3. Harness covers at minimum the "Org A cannot read Org B" case and is extensible to the full canonical isolation set including the platform-admin separation cases **SECURITY T-008..T-011** (**DECISION D-026**), completed at RF-060.
- **Required tests:** The harness *is* the test; a deliberately broken policy makes the suite red (negative control). Includes fixture/scaffolding for the platform-admin separation cases (**SECURITY T-008..T-011**).
- **Allowed files/areas:** `test/`, `packages/*/test`, CI integration. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** high — guards **RISK R-003** continuously.

### RF-020 — Localization framework (ar/he/en) + RTL/LTR scaffolding
- **Milestone:** M0B · **Workstream:** Foundation/Infra · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Medium
- **Dependencies:** RF-011
- **Scope:** `arb`/intl setup and directionality plumbing for Arabic, Hebrew, English with full RTL/LTR (**DECISION D-014**).
- **Acceptance criteria:**
  1. App resolves locales `ar`, `he`, `en`; switching to `ar`/`he` flips layout direction to RTL (widget test).
  2. A missing translation key fails the build or is reported (no silent English fallback in release config).
  3. No hardcoded user-facing strings remain in the scaffolded surfaces (lint/check passes).
- **Required tests:** Widget test asserting `Directionality` per locale; arb-completeness check across the three locales.
- **Allowed files/areas:** `packages/l10n`, app shells. *Guidance.*
- **Architecture impact:** medium — l10n plumbing used app-wide.
- **Security impact:** none.

### RF-021 — Local data-at-rest protection & device secret handling
- **Milestone:** M0B · **Workstream:** Security · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-013, RF-018
- **Scope:** Establish secure storage for device/session secrets and protection of local operational data at rest. Evaluate and implement encrypted Drift/SQLite at rest, documenting platform support and limitations; define key lifecycle (creation/storage/rotation/revocation); define **fail-closed** behavior when platform secure storage is unavailable. No secrets in logs; no plaintext sensitive-data fallback without explicit human approval. Align with [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md) and [OPERATIONS_AND_RECOVERY.md](OPERATIONS_AND_RECOVERY.md). Builds on RF-013 (Supabase bootstrap + secrets) and RF-018 (Drift local schema + outbox).
- **Acceptance criteria:**
  1. Data-at-rest encryption is enabled where the platform supports it, with documented limitations where it does not.
  2. Device/session secrets are stored only in platform secure storage — never in plaintext and never in logs.
  3. A documented key lifecycle exists covering create / store / rotate / revoke.
  4. Behavior is **fail-closed** when secure storage is unavailable (the device does not silently fall back to insecure operation).
  5. No plaintext sensitive-data fallback exists without explicit human approval.
- **Required tests:** Data-at-rest encryption test where technically possible; secret-handling + log-redaction test proving no secrets appear in logs; fail-closed behavior test when secure storage is unavailable.
- **Allowed files/areas:** `packages/core` (secure storage, local db), `packages/sync`. *Guidance.*
- **Architecture impact:** medium — secure-storage and at-rest-encryption layer for the local store.
- **Security impact:** high — protects device/session secrets and local data at rest; fail-closed posture (**SECURITY REQUIREMENT**, **RISK R-007**).

---

# Milestone M1 — Local POS + KDS Prototype (local data, no real backend)

### RF-030 — Menu domain (categories/items/sizes/variants/modifiers) — local
- **Milestone:** M1 · **Workstream:** Frontend/POS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-018
- **Scope:** Local Drift-backed menu model + repository: `menu_categories`, `menu_items`, `item_sizes`, `item_variants`, `modifiers`, `modifier_options` (**DECISION D-017**). Entities owned by [DOMAIN_MODEL.md](DOMAIN_MODEL.md).
- **Acceptance criteria:**
  1. Menu entities persist locally and carry `organization_id` (+ `restaurant_id`/`branch_id` where relevant) even in single-pilot fixtures (**DECISION D-001**).
  2. Prices stored as integer `_minor` with currency reference (**DECISION D-007**, currency per **Q-007**).
  3. Repository CRUD round-trips through Drift with a passing unit test; tombstone delete supported (**DECISION D-020**).
- **Required tests:** Repository round-trip tests; money-integer assertion; tenant-field-present assertion.
- **Allowed files/areas:** `packages/models`, `packages/core`, POS app menu module. *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** low — local data, tenant fields enforced.

### RF-031 — POS cart + order build — local
- **Milestone:** M1 · **Workstream:** Frontend/POS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-030
- **Scope:** Fast cashier cart capturing **price snapshots and modifier price snapshots at add-to-cart time** (**DECISION D-008**). Order/order-item totals via the money engine (RF-036).
- **Acceptance criteria:**
  1. Adding an item snapshots its price and modifier prices; later menu price changes do not alter the existing cart line (test).
  2. Cart line and order totals are computed in integer minor units with no floating point (**DECISION D-007**).
  3. Cart supports order-level and item-level entries consistent with [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md).
- **Required tests:** Snapshot-immutability test; integer-total test.
- **Allowed files/areas:** POS app cart module, `packages/models`. *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** low.

### RF-032 — Order submission + order/order-item state machines — local
- **Milestone:** M1 · **Workstream:** Frontend/POS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-031
- **Scope:** Enforce the proposed enumerations locally (**DECISION D-018**; PROPOSED, approved into the frozen M0A baseline (RF-004)). Order: `draft -> submitted -> accepted -> preparing -> ready -> served -> completed` (+ `cancelled`, `voided`) — ONE shared chain for both order types (the draft "takeaway skips `served`" clause is **superseded** by RESTAURANT-OPERATIONS-V1-001, review B3). Order item: `pending -> queued -> preparing -> ready -> served` (+ `voided`, `cancelled`). Transitions owned by [STATE_MACHINES.md](STATE_MACHINES.md).
- **Acceptance criteria:**
  1. Illegal transitions are rejected (e.g. `draft -> completed` throws) — table-driven test covers all legal/illegal transitions.
  2. `voided` requires authorization + reason even in the local prototype (placeholder authorization), and is post-submission only.
  3. `cancelled` is only reachable pre-production; terminal states (`completed`, `cancelled`, `voided`) accept no further transitions.
  4. *(Superseded by review B3 — was "Takeaway orders never enter `served`".)* Takeaway orders pass through `served` (customer pickup, displayed "Picked up") exactly like dine-in; direct `ready -> completed` is rejected for every order type.
- **Required tests:** Exhaustive state-transition test for order and order-item enumerations.
- **Allowed files/areas:** `packages/models` (state machine), POS app. *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** low — void authorization is fully enforced server-side at RF-053.

### RF-033 — Kitchen routing (items -> stations) — local
- **Milestone:** M1 · **Workstream:** Frontend/KDS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Medium
- **Dependencies:** RF-032
- **Scope:** Routing rules mapping order items to kitchen stations, producing `kitchen_tickets` and `kitchen_station_items` locally.
- **Acceptance criteria:**
  1. A submitted order routes each item to exactly one station per the configured rule; unroutable items are flagged, not dropped (test).
  2. Generated `kitchen_station_items` carry `organization_id`, `restaurant_id`, `branch_id`, `station_id`.
  3. Routing is deterministic for a given menu+rule fixture (idempotent re-route produces identical result).
- **Required tests:** Routing-correctness test; tenant/station field-presence test.
- **Allowed files/areas:** KDS module, `packages/models`. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** low.

### RF-034 — KDS screens + kitchen ticket/station state machines — local
- **Milestone:** M1 · **Workstream:** Frontend/KDS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-033
- **Scope:** KDS screens with bump/recall flows. Kitchen ticket: `new -> acknowledged -> in_preparation -> ready -> bumped` (+ `recalled` = `bumped -> in_preparation`, audited; `cancelled`). Kitchen station item: `queued -> in_preparation -> ready -> bumped` (+ `voided`) (**DECISION D-018**).
- **Acceptance criteria:**
  1. Bump moves a ticket to `bumped`; recall returns `bumped -> in_preparation` and writes an audit event placeholder (**DECISION D-013** target).
  2. Illegal ticket/station transitions are rejected (table-driven test).
  3. KDS layout renders correctly in RTL (`ar`/`he`) and LTR (`en`) (**DECISION D-014**, widget test).
- **Required tests:** Ticket + station state-transition tests; recall-audit test; RTL/LTR widget test.
- **Allowed files/areas:** KDS app, `packages/models`, `packages/design`. *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** low.

### RF-035 — Table management (dine-in/takeaway) basic
- **Milestone:** M1 · **Workstream:** Frontend/POS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Medium
- **Dependencies:** RF-031
- **Scope:** `tables` plus order type (dine-in/takeaway) selection.
- **Acceptance criteria:**
  1. An order is assignable to a `table` (dine-in) or marked takeaway. *(Superseded by review B3 — the clause "takeaway orders are flagged to skip `served`" no longer applies: both types share `ready -> served -> completed`, takeaway `served` = pickup, displayed "Picked up".)*
  2. `tables` carry `organization_id`, `restaurant_id`, `branch_id`.
  3. A table cannot host two concurrent open dine-in orders unless explicitly allowed by config (test).
- **Required tests:** Table-assignment test; order-type-flag test.
- **Allowed files/areas:** POS app tables module, `packages/models`. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** low.

### RF-036 — Money calculation engine (minor units, discounts, totals)
- **Milestone:** M1 · **Workstream:** Backend/DB · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-030
- **Scope:** Pure integer math engine for line totals, order-level & item-level discounts (percentage & fixed), rounding rules, and totals. Matches [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md). Distinguishes void vs cancellation vs refund (refund **DEFERRED**, **Q-011 tips DEFERRED**). Tax remains open pending **Q-001..Q-004** (**RISK R-008**).
- **Acceptance criteria:**
  1. All arithmetic is integer minor units; a static check proves zero `double`/`float` usage in the engine (**DECISION D-007**).
  2. Percentage and fixed discounts (order-level and item-level) match the rounding rules in [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md) for a golden-value table (test).
  3. Sum of line totals minus discounts equals the order total for every fixture (no rounding drift > 0 minor units beyond the documented rule).
  4. Tax is not hardcoded; engine exposes a configurable hook left disabled until **Q-002** is resolved.
- **Required tests:** Golden-value discount/rounding tests; no-float static assertion; total-reconciliation property test.
- **Allowed files/areas:** `packages/core` money engine. *Guidance.*
- **Architecture impact:** medium — used by cart, payment, reports.
- **Security impact:** low — correctness-critical (**RISK R-008**).

### RF-037 — Shift + cash drawer session — local
- **Milestone:** M1 · **Workstream:** Frontend/POS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Medium
- **Dependencies:** RF-031
- **Scope:** Local open/close shift, opening float, and cash reconciliation. Shift: `opening -> open -> closing -> closed -> reconciled`. Cash drawer session: `opened -> active -> counting -> closed -> reconciled`, bound to a shift (**DECISION D-018**).
- **Acceptance criteria:**
  1. A cash drawer session is always bound to exactly one shift; an unbound session is rejected (test).
  2. Opening float and counted amounts are integer `_minor`; variance = counted − expected computed in integer minor units (**DECISION D-007**).
  3. Illegal shift/drawer transitions are rejected (table-driven test); terminal `reconciled` accepts no further transitions.
- **Required tests:** Shift + drawer state-transition tests; variance integer-math test; binding-constraint test.
- **Allowed files/areas:** POS app shift module, `packages/models`. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** low — server reconciliation enforced at RF-055.

---

# Milestone M2 — Real Backend + Synchronization

### RF-050 — Supabase Auth (owners/managers personal + MFA)
- **Milestone:** M2 · **Workstream:** Security · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Highest
- **Dependencies:** RF-015
- **Scope:** Email/password personal accounts for owners/managers with MFA for privileged/sensitive roles (**DECISION D-006**; MFA method/roles per **Q-008**). No shared accounts (**DECISION D-004**).
- **Acceptance criteria:**
  1. A privileged-role login (e.g. `org_owner`, `manager`) without completed MFA is denied access to privileged operations (test, once **Q-008** method frozen).
  2. Each human has an individual account; no shared login exists in any fixture (**DECISION D-004**).
  3. Auth principal maps to `app_users` and resolves memberships at session time (**DECISION D-005**).
- **Required tests:** MFA-required-for-privileged test; per-person-identity test; membership-resolution test.
- **Allowed files/areas:** auth config, `packages/core` auth. *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** high — human auth + MFA (**DECISION D-006**, **Q-008**).

### RF-051 — PIN session flow on paired device
- **Milestone:** M2 · **Workstream:** Security · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-016, RF-050
- **Scope:** PIN-based fast staff session **only** on a paired+authorized device, with attempt limits and an offline validity window (**Q-009**). Layered on the device session (**DECISION D-006**).
- **Acceptance criteria:**
  1. A PIN session cannot be established on an unpaired/revoked device (test) (**RISK R-007**).
  2. PIN attempts are rate-limited; after the configured max failures the PIN is locked (test).
  3. Offline PIN/permission validity respects the **Q-009** window; an expired offline window forces re-auth (test once window frozen).
- **Required tests:** Unpaired-device-rejection test; attempt-limit test; offline-window-expiry test.
- **Allowed files/areas:** auth module, `packages/core`. *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** high — staff fast-auth, offline staleness (**RISK R-007**, **Q-009**).

### RF-052 — RPC submit_order (idempotent)
- **Milestone:** M2 · **Workstream:** Backend/DB · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Highest
- **Dependencies:** RF-014, RF-032
- **Scope:** SECURITY DEFINER RPC to submit an order, idempotent via `device_id + local_operation_id` (**DECISION D-011, D-022**). Contract owned by [API_CONTRACT.md](API_CONTRACT.md).
- **Acceptance criteria:**
  1. Submitting the same `(device_id, local_operation_id)` twice creates exactly one order and returns the same result (idempotency test) (**DECISION D-022**).
  2. The RPC authorizes the caller's membership/scope before writing; a caller without rights in the target org/branch is rejected (test).
  3. Submitted order persists price snapshots from the client and never recomputes from live menu prices (**DECISION D-008**).
  4. All money fields written are integer `_minor` (**DECISION D-007**).
- **Required tests:** Idempotency test; authorization test; snapshot-preservation test.
- **Allowed files/areas:** `supabase/migrations/` (RPC), `packages/sync` (caller). *Guidance.*
- **Architecture impact:** high — core write path.
- **Security impact:** high — sensitive mutation via RPC (**DECISION D-011, D-012**).

### RF-053 — RPC apply_discount / void_order (authorize + audit)
- **Milestone:** M2 · **Workstream:** Security · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Highest
- **Dependencies:** RF-017, RF-052
- **Scope:** Permission-gated, reason-required, audited RPCs for applying discounts and voiding orders (**DECISION D-011, D-012, D-013, D-018**).
- **Acceptance criteria:**
  1. A cashier without void permission cannot void a paid order; the attempt is rejected and audited (canonical isolation test) (**RISK R-003** family).
  2. `void_order` requires a non-empty reason and writes an append-only `audit_events` row with old/new values (**DECISION D-013**).
  3. Discount amounts are integer `_minor` and obey [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md) rounding; void moves the order to `voided` only from legal source states (**DECISION D-018**).
- **Required tests:** Unauthorized-void-denied test; reason-required test; audit-row-written test; state-transition legality test.
- **Allowed files/areas:** `supabase/migrations/` (RPC). *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** high — privileged mutation + audit (**DECISION D-013**).

### RF-054 — RPC payment (cash) + receipt numbering
- **Milestone:** M2 · **Workstream:** Backend/DB · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-052, RF-036
- **Scope:** Cash payment RPC with **per-branch monotonic server-assigned receipt sequence** (offline provisional id reconciled to authoritative on sync) and change-due calculation (**DECISION D-021, D-022**). Payment: `pending -> tendered -> completed` (+ `voided`, `failed`; `refunded` **DEFERRED**) (**DECISION D-018**).
- **Acceptance criteria:**
  1. Receipt numbers are strictly monotonic and unique **per branch**; a concurrency test issuing N parallel payments yields N gapless/ordered numbers per the documented rule (**DECISION D-021**).
  2. A provisional offline receipt id reconciles to the authoritative server number on sync without duplication (test).
  3. Change due = tendered − total, integer `_minor`, never negative for an accepted payment (test) (**DECISION D-007**).
  4. Payment honors the proposed state machine; `refunded` is not implemented (**DEFERRED**).
- **Required tests:** Per-branch monotonic-sequence concurrency test; offline-reconciliation test; change-due integer test.
- **Allowed files/areas:** `supabase/migrations/` (RPC). *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** medium — financial mutation, idempotent (**DECISION D-022**).

### RF-055 — RPC open/close shift + cash reconciliation
- **Milestone:** M2 · **Workstream:** Backend/DB · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-037
- **Scope:** Server RPCs for shift open/close and cash-drawer reconciliation enforcing the shift and cash-drawer-session state machines (**DECISION D-018**). Per **DECISION D-028**, this single ticket delivers **two separate RPCs** with distinct authorization: **`close_shift`** (callable by the owning `cashier` or an authorized `manager`) closes/counts the shift's bound cash-drawer session; **`reconcile_shift`** (callable by `manager`/`restaurant_owner`/`org_owner`) performs the reconciliation/variance approval. The `accountant` role is **read-only** and may invoke neither mutation. (One ticket, two RPCs — **do not split**.)
- **Acceptance criteria:**
  1. `close_shift` requires its bound cash-drawer session to be counted and is restricted to the owning cashier or an authorized manager; variance is computed server-side in integer `_minor` (test). `reconcile_shift` is restricted to manager/restaurant_owner/org_owner; an `accountant` (read-only) is rejected from both RPCs (**DECISION D-028**, test).
  2. Shift and drawer transitions follow the proposed enumerations; illegal transitions are rejected server-side (test).
  3. Reconciliation (`reconcile_shift`) writes an audit trail of opening float, expected, counted, and variance (**DECISION D-013** target).
- **Required tests:** `close_shift` vs `reconcile_shift` role-authorization tests (incl. accountant read-only denied for both); shift/drawer transition legality test; variance integer-math test; reconciliation-audit test.
- **Allowed files/areas:** `supabase/migrations/` (RPC). *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** medium.

### RF-056 — Outbox push + server inbox/ledger (idempotent)
- **Milestone:** M2 · **Workstream:** Sync/Offline · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Highest
- **Dependencies:** RF-018, RF-052
- **Scope:** Push local outbox to a server inbox/processed-operation ledger; dedupe via ledger; retry with backoff; poison-operation handling (**DECISION D-010, D-022**). Owned by [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md).
- **Acceptance criteria:**
  1. Replaying the same operation key `(device_id, local_operation_id)` is applied exactly once (ledger dedupe test) (**RISK R-002**).
  2. A transient failure retries with backoff; a poison operation transitions to `dead` after max retries and stops retrying (**DECISION D-018**).
  3. Dependent operations are applied in order; out-of-order arrival does not corrupt state (test).
- **Required tests:** Exactly-once ledger test; retry/backoff + poison-to-`dead` test; dependency-ordering test.
- **Allowed files/areas:** `packages/sync`, `supabase/migrations/` (inbox/ledger). *Guidance.*
- **Architecture impact:** high — sync backbone.
- **Security impact:** medium — server validates actor/scope on apply.

### RF-057 — Pull sync + conflict resolution + revisions
- **Milestone:** M2 · **Workstream:** Sync/Offline · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-056
- **Scope:** Pull sync with per-entity conflict-resolution policy (**Q-010**) and revision/version tracking (**DECISION D-010, D-020**).
- **Acceptance criteria:**
  1. Concurrent edits to the same entity from two devices resolve per the documented per-entity policy (**Q-010**); the loser's change is not silently lost (audited/recorded) (test).
  2. Tombstoned deletes propagate on pull; a deleted entity does not reappear (**DECISION D-020**, test).
  3. Revision/version monotonically increases per entity; stale-write attempts are rejected (test).
- **Required tests:** Conflict-policy test per entity class; tombstone-propagation test; stale-revision-rejection test.
- **Allowed files/areas:** `packages/sync`, `supabase/migrations/`. *Guidance.*
- **Architecture impact:** high.
- **Security impact:** medium.

### RF-058 — Realtime enhancement (KDS live updates)
- **Milestone:** M2 · **Workstream:** Sync/Offline · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Medium
- **Dependencies:** RF-057
- **Scope:** Supabase Realtime as an **enhancement only** for KDS live updates — never the source of truth or only sync mechanism (**DECISION D-010**). Provider limits/fallback polling per **Q-014**.
- **Acceptance criteria:**
  1. With Realtime disabled, KDS still receives updates via pull sync (test proves Realtime is non-essential) (**DECISION D-010**).
  2. Realtime channels are tenant-scoped; a subscriber in Org A receives no Org B events (isolation test) (**RISK R-003**).
  3. On Realtime drop, the client falls back to polling at the **Q-014** interval without data loss (test).
- **Required tests:** Realtime-optional test; channel-isolation test; fallback-polling test.
- **Allowed files/areas:** `packages/sync`, KDS app. *Guidance.*
- **Architecture impact:** low — enhancement layer.
- **Security impact:** medium — channel isolation (**RISK R-003**).

### RF-059 — Full RLS + membership/branch/device-scoped policies
- **Milestone:** M2 · **Workstream:** Security · **Owner:** Claude Code · **Reviewer:** Human · **Priority:** Highest
- **Dependencies:** RF-014, RF-015, RF-016
- **Scope:** Complete policy set across all tenant tables: membership/role + branch/device scoping; platform-admin isolation as a separate, explicitly audited path (**DECISION D-011, D-012, D-013**). Requires **human RLS sign-off**.
- **Acceptance criteria:**
  1. Every tenant-scoped table has explicit SELECT/INSERT/UPDATE/DELETE policies; a coverage check finds no table with RLS enabled but no policy.
  2. Branch/device-scoped roles cannot read/write outside their scope (tests for cashier, kitchen_staff, device identity).
  3. Platform-admin access uses a separate path and every access writes an audit event (**DECISION D-013**).
  4. Human reviewer signs off on the policy set (governance gate, **RISK R-003 CRITICAL**).
- **Required tests:** Policy-coverage test; per-role scope tests; platform-admin-audited-path test.
- **Allowed files/areas:** `supabase/migrations/` (policies). *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** high — complete isolation surface (**DECISION D-012**, **RISK R-003**).

### RF-060 — Tenant-isolation & permission test suite (mandatory cases)
- **Milestone:** M2 · **Workstream:** QA/Testing · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Highest
- **Dependencies:** RF-059
- **Scope:** Implement the full canonical isolation/permission test set from [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md) on the RF-019 harness, including the platform-admin separation tests **SECURITY T-008..T-011** (**DECISION D-026**): a membership cannot grant platform-admin; a platform-admin grant is not a membership; platform-admin access is audited; the privileged platform-admin path is enforced.
- **Acceptance criteria:**
  1. All canonical cases pass: Org A cannot read Org B orders; Cashier A cannot modify Restaurant B; KDS cannot read financial reports; a revoked device cannot sync new operations; a removed employee cannot create new valid operations; a cashier cannot void a paid order without permission; platform-admin access is explicitly audited.
  2. The platform-admin separation tests pass (**SECURITY T-008..T-011**, **DECISION D-026**): a `memberships` row cannot confer platform-admin; a `platform_admin_grants` row is not a membership; every platform-admin access writes an audit event; the privileged platform-admin path is enforced (no tenant-role bypass).
  3. The suite runs in CI and blocks merge on any failure.
  4. A deliberately broken policy makes the suite red (negative control documented).
- **Required tests:** The seven canonical isolation/permission tests above plus the platform-admin separation tests **SECURITY T-008..T-011**, all green in CI.
- **Allowed files/areas:** `test/`, `packages/*/test`. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** high — the gate for **RISK R-003 CRITICAL**.

### RF-061 — Device & employee revocation propagation (incl. offline)
- **Milestone:** M2 · **Workstream:** Security · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-016, RF-057
- **Scope:** On reconnect, the server rejects operations from a revoked device or removed employee; future access is removed even within the offline window (**Q-009**, **RISK R-007**, **DECISION D-018** device pairing `revoked`).
- **Acceptance criteria:**
  1. A revoked device's queued offline operations are rejected on sync and recorded; no new state is created from them (test) (**RISK R-007**).
  2. A removed employee cannot create new valid operations after removal; existing completed records are untouched (test).
  3. Revocation propagates to clients so the offline window cannot exceed **Q-009**; expired cached permissions force re-auth (test).
- **Required tests:** Revoked-device-reject-on-sync test; removed-employee-no-new-ops test; offline-window-bound test.
- **Allowed files/areas:** `packages/sync`, `supabase/migrations/`. *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** high — closes offline staleness (**RISK R-007**, **Q-009**).

---

# Milestone M3 — Hardware Pilot

### RF-070 — Printing adapter interface + ESC/POS driver
- **Milestone:** M3 · **Workstream:** Hardware/Printing · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-054
- **Scope:** Replaceable printing adapter interface with an ESC/POS implementation (**DECISION D-009**, **RISK R-001**). Owned by [PRINTERS_AND_HARDWARE_SPEC.md](PRINTERS_AND_HARDWARE_SPEC.md).
- **Acceptance criteria:**
  1. Printing is behind an interface; a fake/in-memory adapter can be substituted in tests with no driver changes (**RISK R-001** mitigation).
  2. The ESC/POS driver renders a known byte sequence for a golden ticket (golden-file test).
  3. Connectivity (network/USB/BT) is configurable per **Q-015**; unsupported config fails clearly.
- **Required tests:** Adapter-substitution test; ESC/POS golden-byte test.
- **Allowed files/areas:** `packages/printing`. *Guidance.*
- **Architecture impact:** medium — hardware abstraction.
- **Security impact:** low.

### RF-071 — Print job spool + state machine + retry + reprint audit
- **Milestone:** M3 · **Workstream:** Hardware/Printing · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-070
- **Scope:** `print_jobs` spool with the proposed state machine `created -> queued -> printing -> printed` (+ `failed -> retrying`, `cancelled`, `abandoned` after max retries); duplicate-print prevention; reprint reason audited (**DECISION D-013, D-018**).
- **Acceptance criteria:**
  1. A job follows the proposed enumeration; after max retries it reaches `abandoned` and stops (test).
  2. The same logical document is not printed twice without an explicit, audited reprint (duplicate-prevention test) (**DECISION D-013**).
  3. A reprint writes an `audit_events` row including reason (test).
- **Required tests:** Print-job state-transition test; duplicate-prevention test; reprint-audit test.
- **Allowed files/areas:** `packages/printing`. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** low — reprint audited.

### RF-072 — Kitchen ticket printing routing
- **Milestone:** M3 · **Workstream:** Hardware/Printing · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Medium
- **Dependencies:** RF-071, RF-034
- **Scope:** Route kitchen tickets to the correct station printer using the RF-033 routing rules.
- **Acceptance criteria:**
  1. Each kitchen ticket prints at exactly its routed station; misrouted tickets are flagged, not silently dropped (test).
  2. Ticket content matches the station's items for the order (golden-file test).
  3. Routing is tenant/branch/station-scoped (no cross-branch print).
- **Required tests:** Station-routing print test; golden-ticket-content test.
- **Allowed files/areas:** `packages/printing`, KDS integration. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** low.

### RF-073 — Customer receipt printing (ar/he/en, 58/80mm, raster fallback)
- **Milestone:** M3 · **Workstream:** Hardware/Printing · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-071, RF-054
- **Scope:** Localized customer receipts in Arabic/Hebrew/English with full RTL, 58mm and 80mm widths, and raster fallback for Arabic/Hebrew encoding (**DECISION D-014**, **Q-015**, **RISK R-006**).
- **Acceptance criteria:**
  1. Receipts render correctly RTL for `ar`/`he` and LTR for `en` at both 58mm and 80mm (golden-file tests per locale/width).
  2. When the printer lacks the codepage, the raster fallback produces a readable Arabic/Hebrew receipt (test) (**RISK R-006**).
  3. Receipt shows the per-branch authoritative receipt number (**DECISION D-021**) and integer `_minor` totals (**DECISION D-007**).
- **Required tests:** Per-locale/per-width golden receipt tests; raster-fallback test.
- **Allowed files/areas:** `packages/printing`, `packages/l10n`. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** low.

### RF-074 — Cash drawer kick
- **Milestone:** M3 · **Workstream:** Hardware/Printing · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Low
- **Dependencies:** RF-070
- **Scope:** Open the cash drawer on a cash payment via the printer adapter.
- **Acceptance criteria:**
  1. A completed cash payment triggers exactly one drawer-kick signal (test).
  2. Non-cash payments do not trigger a drawer kick (test).
  3. The kick uses the adapter interface (no hardware-specific code outside the driver).
- **Required tests:** Cash-triggers-kick test; non-cash-no-kick test.
- **Allowed files/areas:** `packages/printing`. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** low.

### RF-075 — Daily reports (sales, shift, voids/discounts)
- **Milestone:** M3 · **Workstream:** Backend/DB · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Medium
- **Dependencies:** RF-055
- **Scope:** Per-branch daily summary: sales, shift, voids and discounts. Money in integer `_minor` (**DECISION D-007**).
- **Acceptance criteria:**
  1. A daily report reconciles to the underlying orders/payments for a branch (sum check, zero drift beyond documented rounding) (test).
  2. Reports are tenant/branch-scoped; KDS/kitchen_staff role cannot read financial reports (canonical isolation test) (**RISK R-003**).
  3. Voids and discounts are reported with reasons sourced from audit data (**DECISION D-013**).
- **Required tests:** Report-reconciliation test; report-access-control test; void/discount-reason test.
- **Allowed files/areas:** `supabase/migrations/` (views/RPC), reporting module. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** medium — financial data access control.

### RF-076 — Pilot deployment in one restaurant/branch
- **Milestone:** M3 · **Workstream:** Hardware/Printing · **Owner:** Human · **Reviewer:** Claude Code · **Priority:** High
- **Dependencies:** RF-072, RF-073, RF-075
- **Scope:** Run a full day on-site in one real restaurant/branch; go/no-go decision. Owned operationally by [PILOT_PLAN.md](PILOT_PLAN.md). Note: pilot uses one restaurant/branch but the system must not assume single-tenant (**DECISION D-001, D-002, D-003**).
- **Acceptance criteria:**
  1. A full trading day completes with POS, KDS, and printing operating, including at least one offline period that reconciles on reconnect (**RISK R-002**).
  2. Daily reports reconcile against manual cash count within the documented variance.
  3. A written go/no-go with defect list is produced; blockers are filed as tickets.
- **Required tests:** On-site acceptance run (manual) per [PILOT_PLAN.md](PILOT_PLAN.md); offline-reconnect reconciliation observed.
- **Allowed files/areas:** deployment config, runbooks. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** medium — real data; revocation/audit verified live.

---

# Milestone M4 — Sellable SaaS

### RF-090 — Self-serve organization signup + onboarding
- **Milestone:** M4 · **Workstream:** Platform/SaaS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-059
- **Scope:** A new organization can provision itself, fully isolated, creating its first restaurant/branch and org_owner (**DECISION D-001, D-002, D-004**).
- **Acceptance criteria:**
  1. Signup creates an `organization` with `organization_id` isolation; the new org cannot see any other org's data (isolation test) (**RISK R-003**).
  2. The signing-up user becomes `org_owner` via a membership (not a global role) (**DECISION D-004, D-005**).
  3. Onboarding creates at least one restaurant and branch; no shared account/password is created (**SECURITY REQUIREMENT**).
- **Required tests:** New-org-isolation test; org_owner-membership test; no-shared-account test.
- **Allowed files/areas:** onboarding app/module, `supabase/migrations/` (RPC). *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** high — self-serve tenant creation must preserve isolation.

### RF-091 — Platform admin panel (isolated, audited)
- **Milestone:** M4 · **Workstream:** Platform/SaaS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** High
- **Dependencies:** RF-059
- **Scope:** Separate, explicitly audited platform-admin path for `platform_admin` role (**DECISION D-011, D-012, D-013**).
- **Acceptance criteria:**
  1. Platform-admin access runs through a separate path; every access writes an audit event (**DECISION D-013**, canonical test).
  2. Non-platform-admin users cannot reach the admin panel (authorization test).
  3. Platform-admin actions on tenant data are scoped and logged with actor/org/reason (test).
- **Required tests:** Admin-path-audited test; non-admin-denied test; admin-action-logging test.
- **Allowed files/areas:** admin app, `supabase/migrations/` (RPC/policies). *Guidance.*
- **Architecture impact:** medium.
- **Security impact:** high — privileged cross-tenant path (**DECISION D-013**).

### RF-092 — Owner/manager dashboard (multi-restaurant/branch)
- **Milestone:** M4 · **Workstream:** Platform/SaaS · **Owner:** Claude Code · **Reviewer:** Codex · **Priority:** Medium
- **Dependencies:** RF-075
- **Scope:** Cross-branch reporting UI for owners/managers spanning multiple restaurants/branches within their organization (**DECISION D-002**).
- **Acceptance criteria:**
  1. A restaurant-group org_owner sees aggregated reporting across Restaurant A (many branches) + Restaurant B (many branches) (**DECISION D-002**, test).
  2. A manager scoped to one branch sees only that branch's data (scope test).
  3. All figures are integer `_minor` and reconcile to RF-075 daily reports (test).
- **Required tests:** Multi-restaurant-aggregation test; branch-scope test; reconciliation test.
- **Allowed files/areas:** dashboard app, reporting module. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** medium — membership-scoped reporting.

### RF-093 — Subscription/billing (basic)
- **Milestone:** M4 · **Workstream:** Platform/SaaS · **Owner:** Claude Code · **Reviewer:** Human · **Priority:** Medium
- **Dependencies:** RF-090
- **Scope:** Basic subscription plans per organization (**Q-016**). Advanced billing is **DEFERRED**; only a basic plan ships.
- **Acceptance criteria:**
  1. An organization can be assigned a basic plan; plan state is per-organization and isolated (test).
  2. Plan limits/states are enforced at the org boundary without affecting other orgs (test).
  3. Money in billing is integer `_minor` (**DECISION D-007**); no floating point.
- **Required tests:** Per-org-plan-isolation test; plan-enforcement test; money-integer test.
- **Allowed files/areas:** billing module, `supabase/migrations/`. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** medium — billing data per-tenant.

### RF-094 — Production hardening, backups, monitoring, runbooks
- **Milestone:** M4 · **Workstream:** Operations · **Owner:** Claude Code · **Reviewer:** Human · **Priority:** High
- **Dependencies:** RF-013
- **Scope:** Backups, alerting, monitoring, and incident runbooks; RPO/RTO and DR region per **Q-013**. Owned by [OPERATIONS_AND_RECOVERY.md](OPERATIONS_AND_RECOVERY.md).
- **Acceptance criteria:**
  1. Automated backups run on schedule and a restore is verified to meet the **Q-013** RPO/RTO targets (restore drill recorded).
  2. Monitoring alerts fire on defined failure conditions (synthetic-failure test).
  3. Incident runbooks exist for the top failure modes (sync outage, RLS incident, printer failure) and are linked from [OPERATIONS_AND_RECOVERY.md](OPERATIONS_AND_RECOVERY.md).
- **Required tests:** Backup-restore drill; alert synthetic-failure test.
- **Allowed files/areas:** ops config, runbooks, monitoring config. *Guidance.*
- **Architecture impact:** low.
- **Security impact:** medium — backups/DR handle real tenant data.

---

## Dependency integrity

All dependencies reference an **earlier-or-concurrent** ticket that exists in this list; the graph is **acyclic** (a topological order is the ascending RF-number order shown above).

| Ticket | Depends on | Notes |
|---|---|---|
| RF-001 | — | Root. |
| RF-002 | RF-001 | |
| RF-003 | RF-002 | |
| RF-004 | RF-002, RF-003 | M0A gate. |
| RF-010 | RF-004 | |
| RF-011 | RF-010 | |
| RF-012 | RF-010 | |
| RF-013 | RF-004 | |
| RF-014 | RF-013 | |
| RF-015 | RF-014 | |
| RF-016 | RF-015 | |
| RF-017 | RF-014 | |
| RF-018 | RF-011 | |
| RF-019 | RF-014 | |
| RF-020 | RF-011 | |
| RF-021 | RF-013, RF-018 | Both deps are earlier M0B tickets. |
| RF-030 | RF-018 | |
| RF-031 | RF-030 | |
| RF-032 | RF-031 | |
| RF-033 | RF-032 | |
| RF-034 | RF-033 | |
| RF-035 | RF-031 | |
| RF-036 | RF-030 | |
| RF-037 | RF-031 | |
| RF-050 | RF-015 | |
| RF-051 | RF-016, RF-050 | |
| RF-052 | RF-014, RF-032 | |
| RF-053 | RF-017, RF-052 | |
| RF-054 | RF-052, RF-036 | |
| RF-055 | RF-037 | |
| RF-056 | RF-018, RF-052 | |
| RF-057 | RF-056 | |
| RF-058 | RF-057 | |
| RF-059 | RF-014, RF-015, RF-016 | |
| RF-060 | RF-059 | |
| RF-061 | RF-016, RF-057 | |
| RF-070 | RF-054 | |
| RF-071 | RF-070 | |
| RF-072 | RF-071, RF-034 | |
| RF-073 | RF-071, RF-054 | |
| RF-074 | RF-070 | |
| RF-075 | RF-055 | |
| RF-076 | RF-072, RF-073, RF-075 | |
| RF-090 | RF-059 | |
| RF-091 | RF-059 | |
| RF-092 | RF-075 | |
| RF-093 | RF-090 | |
| RF-094 | RF-013 | |

Every dependency id appears as a defined ticket above, and every dependency has a strictly smaller RF-number than its dependent — confirming no cycles and no forward references.

## Backlog-grooming recommendation (do NOT split now)

Several tickets are deliberately broad and are good candidates to be **split into sub-tickets during grooming, before their respective milestones begin** — but they remain **single tickets here and now**:
- **RF-016** (device identity, pairing, device/PIN sessions + RLS) — pairing vs device-session vs PIN-session could become separate sub-tickets before M0B execution.
- **RF-056** (outbox push + server inbox/ledger) — push transport vs ledger dedupe vs retry/poison handling before M2.
- **RF-057** (pull sync + conflict resolution + revisions) — pull transport vs per-entity conflict policy vs revision tracking before M2.
- **RF-094** (production hardening, backups, monitoring, runbooks) — backups/DR vs monitoring/alerting vs runbooks before M4.

This is a recommendation only; no split is performed in this revision. (RF-055 is intentionally **not** split despite delivering two RPCs — see **DECISION D-028**.)

## DEFERRED-scope guard (cross-check vs MVP_SCOPE)

Per [MVP_SCOPE.md](MVP_SCOPE.md), the following are **DEFERRED** and intentionally have **no** M1–M3 implementation task here:
- **Tips** (**Q-011**) — not in any task.
- **Refunds** (Payment `refunded` state, **DECISION D-018**) — explicitly not implemented by RF-054.
- **Card-present PIN-pad payments** — pulled into a flag-gated single-tenant pilot by **DECISION D-051** (BIZBOT-PAYMENTS-ZCREDIT-PILOT-001, 2026-10-21; see the Work-ID table below); online, wallet, gateway-hosted, kiosk, Storefront and web-order payments stay DEFERRED and appear in no task.
- **Multi-currency per order** — single currency per order only (**DECISION D-007**, **Q-007**).
- **Advanced subscription/billing** (**Q-016**) — only a *basic* plan at M4 (RF-093); nothing earlier.

No DEFERRED feature appears as an MVP/M1–M3 deliverable.

---

## Work planned after GOV-001 (Work IDs)

> **DECISION D-038 (GOV-001, 2026-09-20).** Work started after GOV-001 is identified by an owner/planner-approved **Work ID**, not by a Jira-generated `RF-<number>`. This section is the human-readable list of such planned work. It is a **planning aid only**: the execution, review and merge status of any item lives in its Git branch / GitHub PR, and the detail of an item lives in its approved plan / execution packet — do not duplicate either here, and do not mirror this list into [TASK_TRACKER.md](TASK_TRACKER.md). The 48 `RF-*` tasks above are unchanged and are never renumbered.

| Work ID | Title | Notes |
|---|---|---|
| `GOV-001` | Remove Jira as a required workflow dependency | The change that introduced this section. Docs/governance only (**DECISION D-038**). |
| `STOREFRONT-UI-001` | Storefront customer UI from the approved design handoff | First planned work item after GOV-001, named by the owner at GOV-001 approval; not started when GOV-001 was written. Its implementation plan is a separate, already-reviewed execution packet; GOV-001 does not start, edit or reopen it. |
| `STOREFRONT-READ-001` | First real Storefront read: server-rendered live menu path, `public.storefront_menu`, profile / media schema, browse-only live mode | Implemented **locally** on `feat/STOREFRONT-READ-001-live-menu-read` from the sealed integration plan (`worktrees/output/storefront-read-001-plan-20260923T152536Z/`, outside git); **PROPOSED DECISION D-039**; D-037 ratified with one narrow amendment (owner decision D1). Migration `20260923120000` is **not** applied to hosted; the implementation packet makes no push, PR, build or provider change. Follow-ups, each its own Work ID: hosted drift watch + apply ([DEPLOYMENT](DEPLOYMENT.md) §16), provider env / protection, Dashboard profile editor + media publish, `web_order_requests` / real ordering, localization (Q-025), delivery (Q-026). |
| `STOREFRONT-PUBLISH-001` | Dashboard Storefront profile editor + storefront media publication (logo / hero) through one caller-JWT Edge Function running focused, pinned WASM codecs (Option C2, recipe `storefront-media-c4`) | Implemented **locally** on the publication branch `feat/STOREFRONT-PUBLISH-001-v2-focused-codecs` (created from `main` `6cf6c20f`) from the sealed plan (`worktrees/output/storefront-publish-001-plan-20260924T085908Z/`, outside git) as amended by the Option C spike and two owner packets of 2026-09-25 (the Option C full local implementation; the Q031 remediation + correction pass), including the Dashboard Settings → Storefront card. The correction pass replaced the first implementation's ImageMagick engine (recipe c3) with focused jSquash codecs — no copyleft component found by the licence inventory of the vendored files (an engineering inventory, not legal advice), the notices shipped inside the deploy bundle and hash-pinned — and addressed the independent review's findings (`worktrees/output/storefront-publish-001-independent-review-20260925T105015Z/`) in code, tests and docs; the worker-environment check (TNV-9), the strengthened end-to-end assertions (TNV-10) and the SEC-1 refusal of a real GoTrue anonymous session ran in the v2 local end-to-end run ([TESTING_STRATEGY](TESTING_STRATEGY.md) §6). Residuals, each recorded: the gateway half of SEC-2 and a real Dashboard-client publish (hosted canary, [DEPLOYMENT](DEPLOYMENT.md) §17.4 items 4, 5 and 8), the hosted Storage copy / move check (**Q-036**), long-lived worker memory accumulation (not proven locally; a STOP item of the hosted canary, [DEPLOYMENT](DEPLOYMENT.md) §17.4 item 3) and an optional Branding-card warning for receipt logos outside the storefront envelope; the first implementation's branch `feat/STOREFRONT-PUBLISH-001-profile-editor-media` (head `3e0c3ccb`) is evidence only and is **never pushed** (**OPEN QUESTION Q-031**). **Pending independent review of the v2 branch.** **PROPOSED DECISION D-040**; [API_CONTRACT](API_CONTRACT.md) §4.43–§4.44 (with the Dashboard client rules), [STATE_MACHINES](STATE_MACHINES.md) §13, T-018; local evidence in [TESTING_STRATEGY](TESTING_STRATEGY.md) §6 (the `db-tests` job is advisory, so a green run is a pre-merge checklist item). Migration `20260925100000` is **not** applied to hosted and the Edge Function `storefront-media-publish` is **not** deployed; no push, PR, build or provider change. Follow-ups, each separately approved: the owner's publication approval of the v2 branch, the hosted migration PRE / apply / POST, the hosted canary / performance gate and the function deploy ([DEPLOYMENT](DEPLOYMENT.md) §17); **OPEN QUESTION Q-032** (removal of retracted, orphaned and unwanted objects), **Q-033** (a state-aware storage gate), **Q-034** (the READ-001 opening-hours validator defect), **Q-035** (publish blockers for a suspended or soft-deleted tenant and `payload_limit`; the media write path ignores tenant status), **Q-036** (the canonical recipe is enforced by the function, not by the database), **Q-037** (a branch-time-zone pause-end editor; v1 is device-local by owner decision of 2026-09-25, DASH-4 accepted), **Q-038** (server / public-read canonicalization of touching opening-hours windows; the Dashboard's weekly editor refuses them, while touching boundaries through date exceptions and touching periods persisted by Unpublish and save remain accepted residuals); item images as their own Work ID (PUBLISH-002 in the sealed plan). |
| `STOREFRONT-CANARY-GATE-001` | Hosted canary gate of D-040 reconciled with Supabase Edge Runtime semantics (docs, then a test-only follow-up) | The dedicated architecture / contract-change Work ID ([AGENT_WORKFLOW](AGENT_WORKFLOW.md) §9) for [DEPLOYMENT](DEPLOYMENT.md) §17.2–§17.4, **PROPOSED DECISION D-041** (with dated notes in D-040), [API_CONTRACT](API_CONTRACT.md) §4.44, [TESTING_STRATEGY](TESTING_STRATEGY.md) §6, [SECURITY_AND_THREAT_MODEL](SECURITY_AND_THREAT_MODEL.md) §3 Layer 3 and **OPEN QUESTION Q-039**, **Q-040** and **Q-041**; a branch stacked on the publication branch `feat/STOREFRONT-PUBLISH-001-v2-focused-codecs` (PR #288, unmerged), never targeting `main`. Its docs step makes no code, configuration, hosted, data or deploy change; a separately authorized test-only follow-up under this Work ID adds unit test F38 and the Dashboard's platform-failure test (no Dashboard runtime change). The first hosted canary run (2026-09-26) keeps its verdict **NOT PASSED — STOP**; a later canary run is its own owner-named Work ID and runs only on a bundle that carries STOREFRONT-MEDIA-MEMORY-001 and the gate's required test-only guards. *(STOREFRONT-INTEGRATE-001, 2026-10-12: PR #288 is integrated into `main` dark.)* |
| `STOREFRONT-MEDIA-MEMORY-001` | Fresh PNG decoder and resize module instances per call in `storefront-media-publish` (**DECISION D-041** point 3), with eager release of derive-owned buffers (STOREFRONT-MEDIA-MEMORY-001B) | Implemented in two sequential Work IDs, each with its own tests and independent review. STOREFRONT-MEDIA-MEMORY-001 (direction approved by the owner under STOREFRONT-CANARY-GATE-001) gives the PNG decoder and the resize module a fresh instance per call, so no codec heap or state accumulates across derives; the compiled module stays cached per worker. It also adds static guard S8. STOREFRONT-MEDIA-MEMORY-001B (a separate owner authorization after STOREFRONT-MEDIA-MEMORY-001's local proof) makes `derive()` release each intermediate raster it alone owns right after its last use (`ArrayBuffer.prototype.transfer(0)`), on every call whose encode returns. A refusal thrown between the decode and the encode (for example a JPEG `decode_warning`) still leaves its rasters to the GC; this is a named follow-up. Unchanged: vendored bytes, pins, the recipe, caps, quality, output bytes and the poisoning / retirement rule. The complete local proof of [DEPLOYMENT](DEPLOYMENT.md) §17.4 item 3 (negative control, 256 MiB, 192 MiB and simultaneous pairs) passes on the shipped tree of `b4845d6d` on edge runtime `v1.74.3` and `v1.77.1` (**DECISION D-040** point 3). The hosted canary is a separate gate: as of 2026-09-27 it had not run on a bundle containing these changes. |
| `STOREFRONT-MEDIA-ENGINE-FAILURE-001` | Classify a failure to create or initialise a fresh PNG decoder or resize instance in `storefront-media-publish` as an engine failure (`503 engine_unavailable`, `retryable:true`), not a source refusal (**PROPOSED DECISION D-042**) | Owner-authorized 2026-09-27 as a dedicated contract-change Work ID ([AGENT_WORKFLOW](AGENT_WORKFLOW.md) §9) on a branch from the publication branch `feat/STOREFRONT-PUBLISH-001-v2-focused-codecs` at `42dc70fa` (PR #288, unmerged), never targeting `main`. **Phase A (docs only):** D-042, [API_CONTRACT](API_CONTRACT.md) §4.44 (the `422` and `503` rows, the engine-failure paragraph and the Dashboard's refused-sources rule), the planned tests in [TESTING_STRATEGY](TESTING_STRATEGY.md) §6 and this row; no code, test, configuration, vendor, Dashboard runtime, hosted or deploy change. **Phase B (implementation): implemented locally** (commit `883d7aec` on the same branch lineage, not merged) — the split in `lib/codecs.mjs` (the marker `CodecInitError`) and `lib/recipe.mjs` (the per-call factory files stay the pinned glue text, L7; static guard S8 pins the new per-call text), the server tests R32–R38 / P2 / the S8 locks and probes, fourteen behavioural mutation probes killed, and the Dashboard tests proving that a `503 engine_unavailable` is never remembered as a source refusal (no Dashboard runtime change); the 74-vector parity check is 74/74 on Node 22 / Node 24 / edge `v1.74.3` / `v1.77.1` ([TESTING_STRATEGY](TESTING_STRATEGY.md) §6). Phase B changes the deploy bundle, so the local memory proof of [DEPLOYMENT](DEPLOYMENT.md) §17.4 item 3 (sealed on `b4845d6d`) has still to be established on its tree before any canary; whether Phase B also carries the three- and four-way co-residency measurement that **OPEN QUESTION Q-040**'s leaning names for the next Work ID touching the engine is the owner's call. Unchanged: the JPEG decoder and the WebP codecs, the recipe, caps, outputs, memory criteria, auth, CORS, retries, RPCs and RLS. *(STOREFRONT-INTEGRATE-001, 2026-10-12: PR #288 is integrated into `main` dark.)* |
| `ORDER-EDIT-001` | Editing a sent, open, unpaid order — design note and register transcription (docs only) | Slice 0 of the sent-order edit feature; no code. The design record is [ORDER_EDIT_DESIGN](ORDER_EDIT_DESIGN.md) (PR #302; owner decisions and defaults of 2026-10-08). The register transcription writes **DECISION D-043** (in-place delta edit of the SAME order; no new states) and **D-044** (kitchen change notification and paper), **OPEN QUESTION Q-042..Q-046**, threat TH-7 / test T-019, [API_CONTRACT](API_CONTRACT.md) §4.45–§4.47 and the STATE_MACHINES, MONEY_AND_TAX_SPEC, DOMAIN_MODEL, SECURITY_AND_THREAT_MODEL, OFFLINE_SYNC_SPEC, TESTING_STRATEGY and PRINTERS_AND_HARDWARE_SPEC amendments directly on `main`, without waiting for open PR #288 (owner instruction, design header rule c); the D-040..D-042 / Q-031..Q-041 / T-018 / §4.43–§4.44 gaps are recorded as held by #288. Done only when the transcription is merged; until then no slice below moves to Ready ([AGENT_WORKFLOW](AGENT_WORKFLOW.md) §9 step 6). Each slice below is its own branch and PR with pgTAP and/or Flutter tests, an independent read-only review and the owner's approval before merge; the slice Work IDs below are proposals pending owner approval (ORDER_EDIT_DESIGN §10). Out-of-scope follow-ups, each under its own Work ID, are listed in ORDER_EDIT_DESIGN §13. |
| `KITCHEN-DISPATCH-HARDEN-001` | Fail-closed kitchen dispatch creation; dispatch payloads carry live lines only (no behaviour change today) | ORDER-EDIT slice 1, a precursor for **DECISION D-044**. `app.create_kitchen_dispatch` gets an explicit `void` arm and RAISES on an unknown dispatch type (today its ELSE maps any type to `void:<order_id>`); `kitchen_dispatch_payload_initial` and `_round` exclude voided and cancelled lines. Depends on: ORDER-EDIT-001. |
| `POS-ORDER-DETAIL-IDS-001` | `pos_order_detail` modifier ids and display-order snapshots; the POS parser keeps line and modifier ids | ORDER-EDIT slice 2 ([API_CONTRACT](API_CONTRACT.md) §4.45.10). Re-emits `app.pos_order_detail` from the live `20260826090000` body, adding per modifier `modifier_option_id` and the display-order snapshots; the POS parser keeps `order_item_id`, `menu_item_id`, item `status` and the modifier ids. Depends on: ORDER-EDIT-001. |
| `ORDER-EDIT-001A` | Sent-order edit — DB core (ships dark, branch switch OFF) | ORDER-EDIT slice 3 ([API_CONTRACT](API_CONTRACT.md) §4.45, §4.46). Schema: `order_edits`, `orders.edit_count`, the `order_items` and `order_service_rounds` provenance columns, `branches.order_edit_enabled` / `order_edit_finished_food_manager_only` with `app.set_branch_order_edit_settings` + its INVOKER public wrapper, the `order_edit` dispatch type and write-once supersession guard, the `sync_operations` CHECK. Functions: `app.edit_order` (incl. `app.edit_tax_minor`), `app.kitchen_ack_order_edit`, the `app.sync_push` re-emit, the `app.void_order` ack-required re-emit, `app.order_rounds_all_served`, the item-count readers. The audit writers `order.edited`, `order.edit_denied`, `order.edit_acknowledged`, `order.edit_ack_denied` and `settings.branch.order_edit_updated` ship **with their complete API §4.33 coverage in the same PR** (`audit_safe_detail` / `audit_action_has_detail`, pgTAP writer and `audit_category` tests, Dashboard `kAuditActionRegistry` entries with ar/he/en titles, `_displayableKeys` labels, `auditRegistryViolations` guard green), so this slice also touches `packages/l10n` and `apps/dashboard` — the owner-approved exception to the shared-package split. Carries the T-019 pgTAP coverage. Depends on: KITCHEN-DISPATCH-HARDEN-001. |
| `ORDER-EDIT-001B` | Sent-order edit — read and sync surface | ORDER-EDIT slice 4 ([API_CONTRACT](API_CONTRACT.md) §4.15, §4.45.10; [OFFLINE_SYNC_SPEC](OFFLINE_SYNC_SPEC.md) §14.1). The `sync_pull` / `sync_pull_changes` `order_edits` entity under the KDS containment; the remaining `pos_order_detail` fields, re-emitted from the body as left by POS-ORDER-DETAIL-IDS-001; the `pos_order_snapshots` fields incl. `kitchen_edit_ack_pending` and `has_active_round`; the `pin_session_capabilities` projection (advisory `void_order`, `branch_features`). Depends on: POS-ORDER-DETAIL-IDS-001, ORDER-EDIT-001A. |
| `ORDER-EDIT-001C` | Sent-order edit — shared packages | ORDER-EDIT slice 5, its own Work ID because it changes shared packages (CLAUDE.md §4). KDS mapper post-pass, the `orderChange` kitchen document kind and its labels ([PRINTERS_AND_HARDWARE_SPEC](PRINTERS_AND_HARDWARE_SPEC.md) §13.1), the spool type and decoder for the `order_edit` dispatch, the `order_edits` pull entity, l10n keys (added mid-file) for the POS, the KDS and every ORDER-EDIT-001G Dashboard string (Order edits block, Edited ×N badge, branch toggles and the printer-only note, staff label). No audit strings (they ship with each writer in ORDER-EDIT-001A). Depends on: ORDER-EDIT-001B. |
| `ORDER-EDIT-001D` | Sent-order edit — KDS app | ORDER-EDIT slice 6 (**DECISION D-044**). Change overlay on the work-unit card, standalone change card for an emptied unit, "Got it" (`order.edit_ack`), visual re-alert per edit, print-on-Acknowledge re-derived after the pull, the money-free change chit, and the voided-order admission rule (a whole-order void supersedes pending edit confirmations). Depends on: ORDER-EDIT-001C. |
| `ORDER-EDIT-001E` | Sent-order edit — POS edit flow | ORDER-EDIT slice 7. Action gate `canEditOrder` (the `canAddItems` interlocks plus `!submitUnacknowledged`; entry point in `OrderActionRow` only — Orders sheet, detail preview / open-orders strip, table recovery sheet; the order confirmation screen is out of scope), edit controller, durable edit journal, cart edit mode, "apply to all N / just 1" split, diff engine, footer, reasons, rebase, typed refusals, `has_active_round` status labels. Depends on: POS-ORDER-DETAIL-IDS-001, ORDER-EDIT-001B, ORDER-EDIT-001C. |
| `ORDER-EDIT-001F` | Sent-order edit — POS paper channel (printer-only branches) | ORDER-EDIT slice 8 (**DECISION D-044**). Awaited, exactly-once change slip, acknowledgement of the `order_edit` dispatch claimed by the acting POS, "Print again" with newer-edit retirement, spool import and print-claim consult, local supersession sweep, reprint marker. Depends on: ORDER-EDIT-001C, ORDER-EDIT-001E. |
| `ORDER-EDIT-001G` | Sent-order edit — reports, Dashboard and settings | ORDER-EDIT slice 9 ([API_CONTRACT](API_CONTRACT.md) §4.47). "Order edits" report block via the new `owner_order_edits` reader, "Edited ×N" badge and timeline, `has_active_round` status labels, Dashboard branch toggles over the ORDER-EDIT-001A setter, staff label. On a `printer_only` branch the finished-food toggle shows that it has no effect without a kitchen screen; the value is kept (**OPEN QUESTION Q-046**). Activity Log titles are not here; they ship with each writer in ORDER-EDIT-001A. Depends on: ORDER-EDIT-001A, ORDER-EDIT-001C. |
| `ORDER-EDIT-001R` | Sent-order edit — release and enablement (operations, no code) | ORDER-EDIT slice 10 ([ORDER_EDIT_DESIGN](ORDER_EDIT_DESIGN.md) §11). Deploy the dark, backward-compatible migrations; update every KDS, then every POS of the branch ([ANDROID_FLEET_UPDATE_AND_ROLLBACK](ANDROID_FLEET_UPDATE_AND_ROLLBACK.md)); only then turn on "Allow editing sent orders" for the branch — the switch is the gate and the fast rollback; run the smoke checklist plus the edit scenarios in both kitchen modes. Depends on: every slice above. |
| `STOREFRONT-INTEGRATE-001` | Integrate the Storefront publication branch (PR #288, head `9d817a34`) into `main`, dark | Owner decision of 2026-10-12 (binding). The recursive hosted-canary loop is stopped: no further canary-003 revision, seal, status-page parser, historical-log rule, multi-review cycle or temporary Admin key is authorized, and the existing canary evidence is archived unchanged. A fresh integration worktree from `origin/main` (`2177a9ec`) merges `9d817a34`; the five register conflicts keep both sides, #288's entries first, and the "held by open PR #288" placeholders are dropped ([ORDER_EDIT_DESIGN](ORDER_EDIT_DESIGN.md) header, rule c) — no ID is renumbered: **DECISION D-040..D-042**, **OPEN QUESTION Q-031..Q-041**, T-018 and [API_CONTRACT](API_CONTRACT.md) §4.43–§4.44 land ahead of D-043, Q-042, T-019 and §4.45. Storefront security, RLS, auth, image, memory and cleanup behaviour is unchanged. The feature stays **dark**: the Dashboard's Storefront editor is compiled off by default (`RESTOFLOW_STOREFRONT_EDITOR`, set by no production build, so the Settings card shows its "not connected" note and no profile or media publication can start from a shipped Dashboard); the Edge Function `storefront-media-publish` is not deployed; no real restaurant publication is authorized ([DEPLOYMENT](DEPLOYMENT.md) §17). Migration `20260925100000` was already applied to hosted on 2026-09-25 and is merged unchanged (the same git blob). One verification cycle — format / analyze, the repository CI, pgTAP / RLS, the Storefront Dashboard tests and the Edge Function tests — and one independent integration review precede the owner's merge approval. Follow-up, its own Work ID after the merge: one bounded, time-boxed (90 minutes) hosted pilot against the exact merged `main` commit — a synthetic owner, manager and tenant; one logo and one hero publish; the exact derivative; cross-tenant denial; forged-JWT rejection; one worst-case supported image for CPU / memory; cleanup and temporary-key revocation — judged only on the logs and request ids it generates; a genuine product or security miss fails it, while a harness-only or provider-observability issue is reported separately and does not restart the engineering cycle; its gate is recorded through the architecture-change procedure before it runs (**DECISION D-041** point 7). Still not authorized: a permanent Edge Function deployment, a real restaurant publication, unreviewed production data changes. |
| `STOREFRONT-PRODUCTION-ENABLE-001` | Production enablement of the Storefront editor and the permanent `storefront-media-publish` deployment | Owner authorization of 2026-10-12, after STOREFRONT-HOSTED-PILOT-001 passed and HOSTED-MIGRATION-RECONCILE-001 applied the nine pending `main` migrations. Permanently deploys the pilot-proven function bundle (`ezbr_sha256` `f305de03…`) with a bounded no-data smoke; the Dashboard activation guard: with `RESTOFLOW_STOREFRONT_EDITOR` closed Settings shows no Storefront card at all, with it open normal owners and managers get the editor (the server still decides who may edit), and platform support mode gets no Storefront seams, card, RPC or function call even when it is open; `tools/vercel_build_web.sh` passes the gate to the Dashboard only, `true` only in a Vercel Production build (`VERCEL_ENV=production`) whose variable is exactly `true`, and the deployment filter's `BUILD_SCRIPT_HASH` pin follows the script. The owner's Production variable is set right before the merge, so the merge's own production build is the enabling deployment ([DEPLOYMENT](DEPLOYMENT.md) §17). No migration, Edge Function runtime, publication-semantics, POS, KDS or Kiosk change; ORDER-EDIT stays off; no real restaurant is published. |
| `WEB-ORDERS-001` | Secure, disabled pending customer-order backend | Owner-approved 2026-10-13. Isolated implementation of private tenant/branch-scoped requests, server-priced pickup submission, hash-only customer status, expiry, idempotency and bounded admission. No canonical order, inbox, acceptance, payment or kitchen action; ordering remains OFF. Proposed D-045 and [WEB_ORDERS_001](WEB_ORDERS_001.md) define the contract. Focused API/SQL/concurrency verification, one independent review and normal CI; hosted migration/deploy and merge require separate authorization. |
| `POS-ONLINE-INBOX-001` | Authenticated POS pending pickup inbox and atomic Accept/Reject | Owner-approved implementation 2026-10-14 from `7db70760`. Isolated branch; real device/PIN/staff/shift authority, immutable quote revalidation and canonical orchestration under one transaction; memory-only responsive AR/HE/EN POS inbox and uncertain recovery. D-046 and [POS_ONLINE_INBOX_001](POS_ONLINE_INBOX_001.md). Avoid active PR #314/#315 files. One focused cycle and independent review; PR only, no merge/hosted migration/deployment/ordering activation. |
| `WEB-ORDERS-CHECKOUT-001` | Real disabled pickup checkout/status, direct Edge transport, capability-only recovery and per-item notes | Owner-approved implementation 2026-10-14 from PR #322/main `59f3eb59`; decisions A/B/C recorded in D-047. Isolated Codex worktrees, strict 24-hour tab/tenant identity storage, memory-only live cart/customer payload, exact retry recovery, authoritative totals and existing canonical notes on trusted acceptance. Focused tests, one independent review, normal CI; no hosted migration/function deploy/real order/ordering or delivery activation. [Execution packet](WEB_ORDERS_CHECKOUT_001.md). Merge/rollout require separate authorization. |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001` | Card-present POS payments through a Z-Credit PIN pad — flag-gated single-tenant pilot (Maps Burger), TEST mode first (**DECISION D-051**, **D-052**, **D-053**, **D-054**, **D-055**, **D-056**, **D-057**, **D-058**, **D-059**, **D-060**) | Umbrella Work ID approved by the owner on 2026-10-21 (command-room override). Preflight and handoff evidence live outside git. Sequence: H0 (vendor-material housekeeping, done locally, no tracked change) → 001A → 001B → 001D → 001E → 001C (as required) → 001F → deploy with all flags OFF → owner-sealed Q-047 / Q-049 evidence (hard gate, **D-058** points 1–2) → owner-approved TEST secret setup → owner-approved test-card run (TEST mode, order-less, never `record_payment`) → evidence review → later production pilot approval. Execution packet: [BIZBOT_PAYMENTS_ZCREDIT_PILOT_001](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001.md). Storefront/Codex files, functions and worktrees stay reserved. No Z-Credit call, card use, terminal operation, hosted secret write, migration, deployment or live enablement without a separate owner approval after code review. |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001A` | Design and decision packet (docs only) | This ticket: **D-051** / **D-052** (amended in place on 2026-10-23, correction round 6), **Q-047..Q-056** (Q-047 / Q-049 reclassified **Open**, Q-056 resolved), the MVP scope carve-out, canon annotations (STATE_MACHINES §5, MONEY §1/§2/§8/§11/§12.3/§17/§19, SECURITY §12 / TH-8 / T-023 / §15, PILOT_PLAN §2.2, PRODUCT_SPEC §7), the execution packet and this table. No code, schema or secret. |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001B` | Provider contract (docs only): [API_CONTRACT](API_CONTRACT.md) §4.55 (the Edge boundary with a read-only context proof, service-only ledger mutations, the `app.sync_push` claim guard, typed RETURN codes, audit actions), §4.7 amendment, §4.7a note (no provider void; `void_payment` stays contract text), §4.14 note, §4.30b / §4.30c additive keys, §4.33 action rows, §4.35 item 4; DOMAIN_MODEL §8.4 ledger + §8.5 exact-device terminal mapping with `credential_ref`; OFFLINE_SYNC §10.1 online-only rows; TESTING_STRATEGY lanes; DEPLOYMENT §18 secret NAMES, grant posture and kill-switch order; RUNBOOKS §8 incident runbook 5; OPERATIONS §3.2 / §3.3; OPEN_QUESTIONS Q-057; **D-053** and the dated D-051 / D-052 amendments; packet §7 (001D audit-coverage allowlist) | Own Work ID (API-contract change, CLAUDE.md §4). Depends on 001A. Command-room review correction of 2026-10-21 (PR #363): authenticated ledger mutations removed, server-side exclusion while a claim is active, orphan policy, confirmation-bound `free_order`, one exact device, per-restaurant `credential_ref`, TEST retention, hand-recorded-card rule; Q-051 / Q-053..Q-057 resolved by **D-053**. Round 2 (2026-10-22): **D-054** recording-recovery exception; `owner_reconciled` / `orphan_void_only` removed; mode- and scope-aware credential records; exact unquoted JSON-number money serialization; `free_order` evidence limited to provider sources; stack synchronized with `main` `ec134ded`. Round 3 (2026-10-22, final independent review): **D-055** frozen shift / drawer / initiator context, same-context recording, `shift.close` exclusion (`card_payment_in_progress`), canonical lock order, owner-read projection of the frozen context and actors; the vendor's free-text return message no longer persisted; D-054 / D-055 cross-references; exact Resume identity wording. Round 4 (2026-10-22, correction of the final review): **D-056** — the paid-order pre-call guard, the recoverable-recording policy (`permission_denied` in, `revoked_device` out), the provider anomaly, the scope-bound finish, the private operator / security events, one TEST audit rule and the TEST classification, credential revalidation, card-sensitive sync safety, `max_live_amount_minor`, the inbound amount grammar, the per-attempt poll cap and the text UUID v4 identity; DOMAIN_MODEL §8.6 added. Round 5 (2026-10-23, correction of the Claude Code read-only review): **D-057** — the identity-first provider recording gate and the strict `recorded` join, the provider recording leg without `expected_revision` (a provider-leg sibling record), the active-manager Resume authority with bounded evidence, the operator-only terminal binding `app.set_payment_terminal` with its lifecycle and one-device rule, claim freshness, the attested operator approver, sticky management revocation and the minor contract corrections; the MVP_SCOPE §5 Dashboard exception; correction round 6 (**D-058**): the shared identity and terminal admission locks, the pre-ledger TEST refusal, the physical TEST procedure, the service-only `free_order`, the full-identity key digests, the field-specific no-card-data rules, the explicit Resume comparison with the two-path parse, the private-event wording, the claim returning the keys it stores, the essential provider fields, the purge barrier with key-carrying tombstones and the operator revision store (DOMAIN_MODEL §8.7). |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D` | Private provider-attempt ledger: `app` table with forced RLS and deny policies; the read-only context proof (`authenticated`); the service-only claim / adapter-read / finish / mark-release-requested / mark-recording-result RPCs (`service_role` on both layers; the claim, and the adapter read for a `sent` / `unknown` / `released` attempt, re-validate the passed credential and terminal maps in SQL and write the private security event on a mismatch, **D-056** point 7); the manager `free_order` bounded by the provider-evidence confirmation (`provider_report` / `provider_back_office` + reference + reason); `app.card_claim_guard` and `app.card_recording_resume_guard` with the one re-creation of `app.sync_push` that calls the guard in the six arms of §4.55.3 (the five money arms plus the **D-055** `shift.close` exclusion) and applies the **D-054** reopen only in the valid-device path's ledger-claim step for `rejected` `payment.create` rows (the revoked-device path replays terminal rows unchanged and never reaches the guard); re-creates the Activity-log functions for the `card_attempt.*` family only — `app.audit_category` (the payments rule), `app.audit_safe_detail` / `app.audit_action_has_detail` (its safe keys) and the `p_sensitive_only` set of `app.owner_audit_events` (§4.33); the frozen `shift_id` / `cash_drawer_session_id` / initiating-actor columns, `provider_approved_at`, `provider_return_class` (no free-text message column) and the Resume history; the canonical lock order with its stress test (`app.record_payment` and the four other bodies untouched; the rest of `app.sync_push` proven byte / semantic identical); the operator revision pinned to the pilot org/branch; the exact-device `payment_terminals` mapping (opaque `terminal_ref` + `credential_ref`, `mode`, one LIVE `credential_ref` per restaurant, the TEST `credential_ref` development-scoped and owned by none, mode-aware claim checks failing closed, no branch default); `retention_until` / incident hold and the operator-only audited TEST purge; the operator-only orphan resolution; `card_attempt.*` audit family with its Dashboard registry entries and ar / he / en titles (the ORDER-EDIT-001A exception pattern, approved with this ticket); the additive `card_attempt_in_progress` snapshot key and the `card_terminal_enabled` / `card_terminal_mode` branch features; the **D-056** additions — the paid-order pre-call guard, `provider_anomaly_code` / `charge_may_exist` and the anomaly rules, the scope-bound `card_attempt_finish`, the private `app.card_provider_private_events` table and the attested owner approver with the recorded executor on every operator RPC (**D-057** point 6), the zero-tenant-audit TEST rule and the TEST projection, the role gate, scalar `detail` and envelope keys of the guard (`server_ts` and the payload `order_id`, or `shift_id` for `shift.close`), the card-sensitive single-operation check and transient classification in the same single `app.sync_push` re-creation (six changes in all since **D-058**; seven since **D-060**), `max_live_amount_minor` on the operator revision, the text `local_operation_id` UUID v4 CHECK and the owner-read allowlist with its TEST filter; **D-057**: the identity-first provider recording gate (`test_attempt_not_recordable`, `provider_recording_refused`) and the strict `recorded` join, the active-manager Resume proof with bounded Resume evidence and `resume_authority_required`, the protected `recording_resume` parse (`invalid_payload`), the operator TEST closure `test_closed` on `app.card_attempt_resolve_orphan`, the operator-only `app.set_payment_terminal` with the lifecycle, the creation gate, the one-current-row-per-device and one-enabled-or-draining constraints and `operator.payment_terminal_updated`, `claim_created` / `replayed` from the claim, `executor_principal` and the event-level TEST hold, the TEST minimisation CHECKs and the fail-closed TEST cap, immutable resolutions with `security.card_resolution_contradicted`, the closed refusal token list, sticky `device_revoked` and `device_session_unavailable`, the transient SQLSTATE classes with the prefix allowlist, `app.card_safe_text_ok`, the Dashboard exception files of the packet §7 and the PRE / POST source, hash and ACL of every re-created function; pgTAP incl. T-023 (one forward-only migration, dark); **D-058**: the internal lock helpers `app.card_identity_lock` / `app.card_terminal_lock`, the pre-ledger TEST refusal and the explicit Resume comparison in the single `app.sync_push` re-creation (six changes; seven since **D-060**), `card_attempt_free_order` service-only, the `bytea` key digests and the versioned key formatter (implemented once, in the claim, which returns a fresh row's version and outbound keys), the field-specific `app.card_safe_text_ok` with the essential / non-essential provider-field split, the two private-event deduplication indexes and the immutability trigger, the identity tombstone set `app.card_attempt_identity_tombstones` (identities, digests and outbound keys) kept by the TEST purge under the terminal lock and the purge barrier, and the append-only operator revision store `app.card_payments_pilot_revisions` | Depends on 001B and on a separate exact-scope approval, tied to the eventual #363 merge commit, never #362 alone (**D-057** point 8). *(2026-10-25: the local database / test phase (with corrections C1 / C2, **D-059** / **D-060**) and the local integration continuation — a clean-history branch and the Dashboard audit UI — were approved and implemented locally; the composition with #366 / #368 is held until both merge independently and their ownership is released; nothing is pushed, merged or deployed — [001D execution packet](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001D_EXECUTION.md) §15.)* *(2026-10-26: after both merged, the composition with `main` — the union regeneration, the D1 guard, the runner's `db-tests` step and the acceptance-ETA regression — was implemented and verified locally; nothing is pushed, merged or deployed — [001D execution packet](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001D_EXECUTION.md) §16.)* Precedents `app.pos_claim_order_alert_deliveries` / `app.pos_finish_order_alert_delivery`, `app.storefront_manual_order_pilots`, `app.set_mapsburger_web_orders`. |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E` | Edge provider adapter (name proposed `pos-card-charge`): caller-JWT boundary with the read-only context proof on a caller-scoped client, then the service-only ledger mutations on a service-role client held in the ledger module only (static guard: no service-only call before a successful proof); start / status / release / free_order; exact money serialization (canonical two-decimal lexeme as an unquoted JSON number token; request-bytes tests; bounded inbound lexeme); mode-aware credential records; the full-identity provider keys as the claim returns them (the two domain-separated digests and the versioned formatter live in 001D's claim; 001E validates and passes the sealed **Q-049** `key_format` version and sends exactly the returned keys — `provider_unavailable` and zero provider calls without a sealed version); the vendor's free-text return message classified transiently into `provider_return_class` and dropped (never logged, stored or returned); storefront-strength static guards; `config.toml` block; explicit CI test step; master flag default OFF; **D-056**: the canonical UUID v4 `attempt_id` check, the configuration maps passed to `card_attempt_adapter_read` on every `status` / `release` (the SQL re-validates the attempt's frozen references and writes the private security event, 001D) and no provider request on its `provider_unavailable`, scope-bound finish arguments from the same request, the inbound amount grammar with a raw-token reader; **D-057**: the provider commit call only for a claim answered `claim_created` (zero on a replay or a concurrent loser), the tip rule, a late commit reply finishing only a still-`sent` row; `free_order` on the service-role client only after a successful `manager`+ context proof, the sealed `key_format` version and the field rules on provider replies (a failing essential field → `out_of_contract`; **D-058**) | Depends on 001D. Secrets by NAME only; mode- and scope-aware credential records by `credential_ref`; fakes only; no deploy in-ticket. |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001C` | Shared transport / capability + l10n: `packages/data_remote` capability interface with its own timeout, `packages/auth_identity` guard forwarding (the #358 / #359 lesson), ar/he/en strings | Own Work ID (shared packages, CLAUDE.md §4). As required by 001F, after the 001E contract is fixed. |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F` | POS Payment Lab: `PaymentAttemptSender` decorator, provider-leg journal sibling key, new outcomes (provider declined, charged-unrecorded, provider status unavailable), per-device default-OFF TEST-mode lab screen (UX only), status polling, recovery UX, the manager-only explicit Resume recording that resends the same `payment.create` identity, target, client timestamp, type and payload with only the fingerprint-excluded `recording_resume` envelope key added (= the count acted on) while the journal keeps the base attempt `approved_unrecorded` (**D-054**) and surfaces `card_context_lost` / `card_payment_in_progress` as typed non-retryable refusals (**D-055**), the legacy `card` tender hidden on a LIVE terminal-enabled till (`card_terminal_mode='live'`) and the seven typed codes of API §4.35 item 4 rendered as non-retryable refusals (each through the classifier of the flow that owns it — the base payment classifier only for `payment_in_progress` / `card_terminal_required` on a non-provider tender, with no new base key; the provider-leg codes in the sibling record; `card_payment_in_progress` in the shift-close path (`apps/pos/lib/src/data/shift_repository.dart`); `payment_in_progress` on `order.edit` / `order.void` / `order.discount` / `order.items_add` through their own classifiers (`apps/pos/lib/src/data/order_edit_response.dart`, `apps/pos/lib/src/state/addition_controller.dart`, `apps/pos/lib/src/data/void_repository.dart`, `apps/pos/lib/src/data/discount_repository.dart`; packet §7); every guard envelope carries `server_ts` and the payload `order_id` / `shift_id`); **D-056**: card-sensitive operations pushed one per call, a `transient_failure` resent under the same identity (the shift close included), the manager Resume of a `permission_denied` / `revoked_employee` recording with no reinstatement, a `provider_anomaly` shown as a possible charge that cannot be freed, TEST attempts shown as `test_<state>`; **D-057**: the provider-approved recording path — the 26-key base `PaymentAttempt` schema unchanged and a separately versioned provider-leg sibling record holding the canonical recording operation, persisted before its first send and serialized without `expected_revision` (PDR-003 unchanged for every other tender), reused by every send, restart and Resume; a never-delivered leg resendable by any active cashier+ on the same device; the leg held back until a fresh context proof succeeds (a pairing outage never memoizes `revoked_device`); `resume_authority_required` resent only under a manager session; the Resume offered only to a manager session (the server proves it); `test_attempt_not_recordable` / `provider_recording_refused` rendered typed (a `test_attempt_not_recordable` answered without a sync row, **D-058** point 7); a Resume resends the stored target and client timestamp unchanged (**D-058** point 11) | Depends on 001C / 001D / 001E; after #314 merges or closes (`order_action_row.dart` untouched by design); no receipt change (**Q-052**, **D-053** point 8). |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001G-DASHBOARD-VERIFICATION` | Dashboard / report verification (tests only; prove `method='card'` reporting; 001G itself changes no production Dashboard code — the pilot's only Dashboard change is 001D's exact [MVP_SCOPE](MVP_SCOPE.md) §5 exception, **D-051** point 3; a production fix would be a separate Work ID) | Parallel with 001F. Work ID approved by the owner on 2026-10-21 (**D-053** point 10). |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001H-PILOT-OPS` | Pilot operations (owner-executed): gates, operator allowlist, the designated device binding (its UUID recorded only in the 001H evidence outside git, never in the repository), deploy with every flag OFF, the sealed non-settling TEST facility evidence (**Q-047**) and key-format evidence (**Q-049**) — hard owner gates before any provider secret, provider call, test-card use or terminal payment action (**D-051** point 7, **D-052** point 2) — TEST secret setup (operator actions naming an attested `org_owner` / `restaurant_owner` approver with a sealed operator reference, the executor recorded — **D-056** point 5, **D-057** point 6), the terminal binding only through `app.set_payment_terminal` (`configured → enabled → draining → retired`; the TEST row retired before the LIVE row; **D-057** point 4), the read-only Card Attempts incident view consuming `owner_card_attempts` (a documented read-only query an in-scope owner, manager or accountant runs in their own session; no new app surface), the TEST closure `test_closed` of any TEST attempt no lookup resolves, the physical TEST run of DEPLOYMENT §18.4 in TEST mode (reworded 2026-11-14: the earlier name was a label defined nowhere), sealed evidence review, reconciliation, rollback and checklist, later production pilot approval (the LIVE revision with its required `max_live_amount_minor`, **D-056** point 9; the LIVE activation gate with **Q-048** resolved or its interim accepted and `DASHBOARD-COLLECTED-LABEL-001` deployed or the owner's acceptance of the mislabel and the fallback, **D-057** points 4 and 8, **D-058** point 4); the physical TEST run — the facility armed first, an owner-arranged quiet window, one session kept from before the sealed PRE to POST, the kill steps on abort and the exact compared set (counts, maxima, row digests) of DEPLOYMENT §18.4 (**D-058** point 8) | After all merges; each step separately owner-approved; no live enablement or provider call without a later approval; H0 must stay in force. Work ID approved by the owner on 2026-10-21 (**D-053** point 10). *(2026-11-14: its bounded documentation step — DEPLOYMENT §18.1–§18.5, RUNBOOKS §8, OPERATIONS_AND_RECOVERY §3.3, TESTING_STRATEGY §6 and the pilot packet §1 — records the accepted order: dark deployment (`providerProfile: null`, no provider activation) → signed pilot APK with 001C, 001F and D9 → owner-present TEST configuration and `configured` binding, every flag OFF → reviewed provider-profile wiring after the configuration, flag OFF → PRE / POST and hold / closure preparation and rehearsal → separately authorized owner-present physical TEST; with the D8 rule, the D9 precondition (GR-01), decision A, the quiet-window and intake rules, and 001D / G1 recorded as applied (a dated hosted observation of 2026-11-13). It executes nothing; every hosted and physical step keeps its own approval.)* |
| `BIZBOT-PAYMENTS-ZCREDIT-HYGIENE-001` | Tracked `.gitignore` block for vendor-private paths, `tools/check_secrets.sh` provider / vendor deny patterns with a fixture test; never adds, copies, inspects or commits vendor evidence | Independent of 001A / 001B; follow-up to the local H0 housekeeping. Work ID approved by the owner on 2026-10-21 (**D-053** point 10). *(Landed 2026-11-14: PR #400, merge commit `009597d4`; `main` CI run 43589538752, push, attempt 1, success; GR-18 of the 001H readiness register is closed in the command room's status.)* |
| `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-D9-SAFETY-COPY-001` | D9: one owner-approved ar / he / en TEST-only safety sentence on the POS card view (GR-01 of the 001H readiness register) | Copy approved by the owner, relayed by the command room on 2026-11-14. Localization key `posCardTestOrderHoldSafety`; English: "An unresolved TEST attempt keeps this order blocked on this till until a status check confirms a final result or a manager/operator closes the attempt." Shown in the TEST-only notice area of `ProviderCardPaymentView`, beside the existing TEST notice, for TEST attempts only — never for LIVE. It describes the existing restriction and changes no controller, action, timer, transport, persistence, Resume, money handling or payment state transition. Paths: the view, its widget test `apps/pos/test/provider_card_sheet_test.dart`, the three ARBs and the four regenerated localization files (a `packages/l10n` change under its own Work ID). Its implementation or merge does not close GR-01: only the sentence present in the installed signed pilot APK does (DEPLOYMENT §18.1 step 5). |
| `DASHBOARD-COLLECTED-LABEL-001` | Relabel the Dashboard all-tender "Cash collected" rows (Daily summary; mixed-currency split) to a tender-neutral "Total collected" equivalent in the supported locales and defuse the latent `sales_summary` fallback that mirrors gross into cash | Pre-existing defects found in the pilot preflight: the label (l10n) and the Dart `sales_summary` fallback mapping in `apps/dashboard/lib/src/data/real_owner_reports_repository.dart` (**D-057** point 8(b), **D-058** point 4), with focused tests; not mixed into 001G; not part of the pilot. Work ID approved by the owner on 2026-10-21 (**D-053** point 10). The pilot's production LIVE gate requires it deployed or the owner's recorded acceptance of the mislabel and of the fallback (**D-057** point 8, **D-058** point 4). |
| `BIZBOT-PAYMENTS-ZCREDIT-DEMO-CONTRACT-001` | Architecture contract (docs only): one isolated BIZBOT demonstration scope for a single explicitly authorized LIVE card attempt, and one global handover rule for the operator revision (**DECISION D-080**, APPROVED BY OWNER FOR THE ARCHITECTURE CONTRACT ONLY) | Work ID approved by the owner for the documentation stage only (2026-12-15 and 2026-12-16), with Design A and a local simulation as the first proof stage as the architectural direction. On 2026-12-16 the owner approved **D-080** for the architecture contract only: not implemented or operationally active, payments remain OFF, and the six Work IDs below stay proposed and not authorized. A dedicated architecture / contract-change Work ID ([AGENT_WORKFLOW](AGENT_WORKFLOW.md) §9). Writes **D-080** with its dated notes in **D-051**, **D-053**, **D-060** and **D-075**; **OPEN QUESTION Q-058** and **Q-059**; [API_CONTRACT](API_CONTRACT.md) §4.55.11 with dated notes in §4.55.4, §4.55.8, §4.55.9 and §4.55.10; the [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.4, §8.5 and §8.7 notes and §8.8; [SECURITY_AND_THREAT_MODEL](SECURITY_AND_THREAT_MODEL.md) §12 and T-024; the [DEPLOYMENT](DEPLOYMENT.md) §18.5 note and §18.6; [RUNBOOKS](RUNBOOKS.md) §8; [TESTING_STRATEGY](TESTING_STRATEGY.md) §6; the [MVP_SCOPE](MVP_SCOPE.md) §2.5 and §5 notes; a cross-reference in the pilot packet; the [execution packet](BIZBOT_PAYMENTS_ZCREDIT_DEMO_001.md) and these rows. No code, SQL, migration, test, build, hosted access, provider call, device action or payment. Nothing in it is in force, and no change to `app.card_attempt_claim` or to other executable code is approved. The contract is reviewed, approved and merged before any dependent engineering starts. |
| `BIZBOT-PAYMENTS-ZCREDIT-DEMO-SQL-001` | Demo scope — one forward migration with its database tests and concurrency scenarios (proposed Work ID) | **Proposed — not approved, not started.** The schema and functions of [API_CONTRACT](API_CONTRACT.md) §4.55.11 and [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.8, T-024, concurrency scenarios C17 and C45–C63 and the updated pins, with the dependency and permission review of the two replaced setter signatures and a re-run of the earlier card suite and its ACL expectations. It is the SQL proving layer of T-024 — database state, privileges, attempts and deterministic concurrency — and proves no provider count. Gate: the contract merged ([AGENT_WORKFLOW](AGENT_WORKFLOW.md) §9), and its own approval. A need to change the claim beyond the fence of **D-080** point 7 stops the ticket. |
| `BIZBOT-PAYMENTS-ZCREDIT-DEMO-LOCAL-PROOF-001` | Demo scope — local integration proof with a fake provider and synthetic tenants (proposed Work ID) | **Proposed — not approved, not started.** The harness and the evidence of the [execution packet](BIZBOT_PAYMENTS_ZCREDIT_DEMO_001.md) §6, on a disposable local database. It is the integration proving layer of T-024 — the real handler with a fake provider: the provider counts, the recording, the reports and the integrated isolation evidence — and carries the integration legs of T-024 items 8, 9, 14, 16 and 17. Gate: the SQL ticket reviewed, and its own approval. A local success grants no permission to charge. |
| `BIZBOT-PAYMENTS-ZCREDIT-DEMO-OPS-001` | Demo scope — operator tool generation, run sheet, measured drain bound and a rehearsal on a clone (proposed Work ID) | **Proposed — not approved, not started.** Outside the repository, plus the final text of [DEPLOYMENT](DEPLOYMENT.md) §18.6 and [RUNBOOKS](RUNBOOKS.md) §8. Measures the effective database timeout and the longest time from the flag check to the last possible claim, queued requests included; without a defensible drain bound or an equivalent protection it stops before any hosted handover. It also shows the three route proofs of [DEPLOYMENT](DEPLOYMENT.md) §18.6 — each setter call one statement in its own transaction, with its final outcome reported; the master flag effectively unset from step 2 until it is set at step 13, with every change positively confirmed; the arming history readable independently — and without them it stops at the operations review. Gate: both proving layers complete — the SQL and local-proof tickets accepted, with no T-024 item pending — and its own approval. |
| `BIZBOT-PAYMENTS-ZCREDIT-DEMO-HOSTED-APPLY-001` | Demo scope — apply the migration on hosted; it writes no row (proposed Work ID) | **Proposed — not approved, not started.** Gate: its own exact owner approval, a fresh authorized baseline and a reviewed apply route (the migration-provenance decision, U11 in the execution packet §11). |
| `BIZBOT-PAYMENTS-ZCREDIT-DEMO-LIVE-SESSION-001` | Demo scope — two separately gated phases: the non-charging preparation (the pin, the configuration, the binding and the unpaid order), then one attempt and the session's close (proposed Work ID) | **Proposed — not approved, not started.** Two phases, each with its own gate ([DEPLOYMENT](DEPLOYMENT.md) §18.6). **Phase A — preparation, non-charging:** its own approval and the readiness and external gates that apply to it (the execution packet §11); the pin under its own separate written approval; payments OFF, the master flag unset and no start possible throughout; the binding row and the unpaid order created and read back privately. It needs no payment authorization and implies none, and no hosted step is inferred from this row. **Phase B — the session:** every external gate of the execution packet §11 — **Q-058** answered, **Q-059**, **Q-052**, **Q-048** and **Q-049** among them — and a separate written owner authorization, issued after Phase A, that names the actual binding row and order, the till, the approved transaction, the amount in ILS and the expiry. No placeholder and no retroactive approval: a changed binding, another order or a material change to the approved transaction voids the match, which is rechecked before the arming. |
| `BIZBOT-PAYMENTS-ZCREDIT-DEMO-CLOSURE-001` | Demo scope — the permanent closure and the reconciliation record (proposed Work ID) | **Proposed — not approved, not started.** Gate: the owner's decision to end the demonstration. |

No status column is kept here on purpose: whether an item is in progress, in review or merged is read from its branch / PR.
