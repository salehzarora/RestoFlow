# BIZBOT-ADMIN-HUB-DB-001

Approved admin phases 1–2. Worktree admin-reads, branch
`feat/BIZBOT-ADMIN-HUB-DB-001-reads`. This additive read uses the existing
D-026 operator plane and owner report. No tenant permission, policy, financial
rule, pairing, support session, or dashboard write path changes. Local test
and review only. A hosted migration needs separate approval.

## Read contract

`public.platform_admin_operations(p_reason text, p_days int = 7, p_offset int = 0, p_limit int = 50)`
returns a JSON object with `as_of`, `days`, `total`, `roster_hash`, and
`restaurants`. The page is ordered by restaurant UUID and scoped to
nondeleted restaurants of nondeleted organizations. Suspended accounts
remain visible. Reject offsets below zero, limits outside 1–100, and
periods other than 1, 7 or 30. A page reads its own database snapshot.
Clients must restart if the roster changes between pages. The fingerprint
covers the ordered restaurant IDs, not changing business metrics.

- Each restaurant has its identity, organization, statuses, creation time,
  optional organization plan/status/period end and branch list. Counts
  and net sales in minor units come from the existing owner report per
  restaurant, grouped separately by currency in the UI. Daily order
  counts run oldest first through each branch's local today, excluding
  branches with no timezone and draft, voided, cancelled and deleted
  orders. Nullable `last_order_at` covers the latest eligible order
  regardless of the reporting window.
- Branches expose configured storefront/ordering/delivery/alert switches,
  current order admission (pickup or delivery), public menu slug when
  published, device summaries, unexpired pending web request counts and
  the subset waiting at least ten minutes.
- Devices expose type, label, ID, active state, pairing, last reported
  activity, optional verified-session build number and server-side alert
  eligibility. An eligible registration cannot prove actual sound or
  Android notification permissions. Activity is sampled and can lag.
- An active platform grant, a linked active account, AAL2 and a reason
  are mandatory. Each successful read appends one
  `platform.operations.read` audit event. No staff/customer identity,
  order payload, credentials, registration IDs or alert tokens are exposed.

## Acceptance

Exercise authenticated and anonymous access, grant revocation, isolation
of sibling branches, publication and pause, stale pending requests, device
revocation and session binding, sales parity, deleted records, stable paging
above 200 and audit attribution on a fresh local database with synthetic data.
Apply the device build migration first. Pin both migrations for Cinematic
without changing historical fixtures. No hosted action as part of preview.
