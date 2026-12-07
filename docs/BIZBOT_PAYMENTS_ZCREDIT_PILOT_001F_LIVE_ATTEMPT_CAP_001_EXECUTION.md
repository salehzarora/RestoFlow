# BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 — execution record: one newly created LIVE attempt per explicitly bounded pilot revision

Work ID: `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001` (required by the command-room decision
"LIVE-PUBLICATION-AND-ATTEMPT-CAP-037" of 2026-12-05, §4, relayed by the owner; a local record outside Git). No
backlog row is added to [IMPLEMENTATION_CHECKLIST](IMPLEMENTATION_CHECKLIST.md) here. The rule is **D-075** in
[DECISIONS](DECISIONS.md).

**Status: IMPLEMENTED AND VALIDATED LOCALLY; NOT PUBLISHED; NOT APPLIED.** Pushing the branch, merging it and applying
its migration each need the owner's approval. Payments stay OFF.

## 1. Authorization and boundary

- Decision 037 §4: "The operational restriction alone is NOT accepted." It requires a server-enforced maximum of one
  newly created LIVE attempt per explicitly bounded pilot revision, atomic within the claim transaction; the correct
  revision and pilot-scope association; concurrent claims that cannot both succeed; no replenishment of the allowance
  by a decline, an unknown outcome or an anomaly; an idempotent replay; status recovery, recording, reconciliation and
  protective shutdown that stay available; TEST unchanged; and no accidental permanent one-payment limit on regular
  restaurant operations. "Do not infer revision identity from the order revision or timestamps alone." The change is
  to be the smallest safe schema and contract change, validated for concurrent starts, different orders, replay,
  decline, unknown, expiry and recovery, and coordinated with T3 (**D-074**), with no hosted application.
- Decision 037 §7: no LIVE activation, real charge, hosted migration application, function deployment or APK
  publication. Payments remain OFF.
- The branch `feat/BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001-one-live-attempt` starts from the T3 head
  `c4b7bcee` (the reviewed heads of #421, #420, #419 and #414, joined by merge commits, then T3). The migration order
  is `20261126170723` (B4), `20261205120000` (T7), `20261205130000` (T3), then `20261205140000` (this one).

## 2. The change

| File | Change |
|---|---|
| `supabase/migrations/20261205140000_bizbot_zcredit_001f_live_attempt_cap_001.sql` | New, additive and forward-only (578 lines; SHA-256 of the LF bytes `a5f05f345d95dc135f8e849913df73c23dc56ce4fe36c268d7ef63a1c2feaf57`): the column `max_live_attempts` and the CHECK `card_pilot_revisions_live_attempts` on the revision store; the columns `pilot_revision` and `pilot_live_attempt_bounded` and the partial unique index `card_attempts_one_live_per_bounded_revision` on the ledger; the trigger `card_attempts_pilot_revision_guard`; the re-emitted `app.card_attempt_claim` and `app.card_event_detail_ok`; the new operator RPC `app.set_card_payments_pilot_bounded`. It writes no row. |
| `supabase/tests/bizbot_zcredit_001f_live_attempt_cap_test.sql` | New pgTAP lane, 45 assertions (CAP-01 to CAP-45). |
| `supabase/tests/bizbot_zcredit_001d_schema_acl_test.sql` | The catalog pins follow the change: 69 ledger columns (SA-026) and 15 revision-store columns (SA-029); 59 family functions with their EXECUTE matrix, owners, `search_path`, overloads and ACL digests (SA-035 to SA-053, SA-120, SA-130); 12 triggers (SA-089, SA-090); the CHECK set (SA-092); the call-site and binding-placement checks (SA-109, SA-139). |
| `supabase/tests/bizbot_zcredit_001d_lifecycle_retention_test.sql` | LR-182: the six operator RPCs, the bounded revision added. |
| `supabase/tests/support/run_bizbot_zcredit_001d_concurrency.mjs` | The scenario C44 (section 3). |
| `supabase/tests/support/cinematic_001b_migration_contract.mjs`, `supabase/tests/support/cinematic_001b_migration_wrapper.test.mjs` | The migration pinned as the twelfth reviewed successor (200 migrations) and excluded from both historical plans. |
| `packages/l10n/lib/l10n/app_{en,ar,he}.arb` and the generated localizations; `apps/dashboard/lib/src/data/audit_log_presentation.dart`; `apps/dashboard/test/card_attempt_activity_log_test.dart`; `packages/l10n/test/order_edit_labels_test.dart` | The owner's Activity log names the new denial reason `live_attempt_cap` ("The one allowed card attempt was already used"; Arabic and Hebrew) instead of showing the raw token. The l10n test's pinned `activityLog*` key count goes from 273 to 274. |
| [DECISIONS](DECISIONS.md) (D-075), [API_CONTRACT](API_CONTRACT.md) (§4.33, §4.55.4, §4.55.9, §4.55.10), [DOMAIN_MODEL](DOMAIN_MODEL.md) (§8.4, §8.6, §8.7), [SECURITY_AND_THREAT_MODEL](SECURITY_AND_THREAT_MODEL.md), [RUNBOOKS](RUNBOOKS.md) (§8), [DEPLOYMENT](DEPLOYMENT.md) (§18.1 step 9, §18.3), [TESTING_STRATEGY](TESTING_STRATEGY.md), this record | The contract and its proofs. |

Unchanged: the Edge function and its request, envelope and refusal vocabularies (the cap answers the existing
`card_payments_disabled`); the POS and the APK; `app.set_card_payments_pilot`; TEST; every other function, table,
policy and grant.

## 3. Decision 037 §4, requirement by requirement

| Requirement | How it is met | Proof |
|---|---|---|
| Server-enforced: one newly created LIVE attempt per explicitly bounded revision | `max_live_attempts = 1` on the revision, written only by `app.set_card_payments_pilot_bounded`; the claim's refusal; the partial unique index | CAP-08 to CAP-10, CAP-16 to CAP-20, CAP-42 |
| Atomic within the claim transaction; concurrent claims cannot both succeed | The LIVE claims of the one admitting binding (`payment_terminals_one_admitting_per_org`) serialize on its terminal lock; the unique index stops any other writer | C44, legs (a) and (b), each committed and rolled back |
| The correct revision and pilot scope; no inference from the order revision or timestamps | The claim records the revision its configuration check read; the trigger checks it against the store (enabled, LIVE, the row's own organization, restaurant and branch, the same bound) and keeps it immutable | CAP-17, CAP-38, CAP-40 |
| A decline, an unknown or an anomaly does not replenish the allowance | The index ignores the state, and LIVE rows are never deleted | CAP-22 to CAP-24, CAP-27, CAP-28, CAP-30, CAP-31, CAP-33 |
| The replay stays idempotent | The cap check runs after the replay | CAP-18 |
| Status recovery, recording, reconciliation and protective shutdown stay available | No other function changes; only a claim that would create an attempt is refused | CAP-25, CAP-26, CAP-29, CAP-32, CAP-34, CAP-41 |
| TEST unchanged | TEST rows carry no revision; TEST claims are not capped | CAP-05, CAP-38 |
| No permanent one-payment limit on regular operations | Only a revision of the bounded setter carries the bound; `app.set_card_payments_pilot` writes unbounded revisions; the next revision replaces the bound | CAP-23, CAP-35, CAP-36 |
| Expiry | From `window_until` on, the configuration check refuses every claim whose transaction began at or after it. A claim of a bounded revision that began earlier is checked again on the database clock (`clock_timestamp()`) at the admission, after its lock waits, and once more when its insert ends, after the insert's own waits (the row is then undone). Every one of these refusals writes no evidence, whatever the allowance | CAP-37, CAP-43, CAP-44, CAP-45; C44, legs (e) and (f) |
| Validation: concurrent starts, different orders, replay, decline, unknown, expiry, recovery | As above | C44; CAP-17 to CAP-37, CAP-43 to CAP-45 |
| Coordination with T3 | Built on the T3 head; the cap changes no free rule; a free does not replenish the allowance | CAP-26, CAP-27 |

**C44** (the card concurrency runner): on the enabled till, (a) claim A of a bounded revision commits while claim B
for another order waits on the terminal lock; B is then refused `card_payments_disabled` with one `card_attempt.denied`
(`live_attempt_cap`) and creates no row; when A rolls back instead, B is created. (b) A direct insert of an attempt of
the same bounded revision on another device stays uncommitted while claim B, holding its terminal and identity locks
and the shared purge barrier, waits on that transaction at the unique index; when the insert commits, B is refused
`card_payments_disabled` with exactly the keys `ok`, `error` and `server_ts`, no evidence and no raw unique violation;
when it rolls back, B is created. (e) A bounded window ends while B waits on the terminal lock behind claim A, and A
rolls back after the end: B is refused `card_payments_disabled` without evidence, and no attempt exists under that
revision. (f) The window ends while B, past the admission, waits at the unique index behind a direct owner row of the
revision, and the row rolls back after the end: B's insert completes after the end and is undone, B is refused
`card_payments_disabled` without evidence, and no attempt exists under that revision. The scenario ends with the test
attempts declined and a fresh unbounded LIVE revision for the scenarios after it.

## 4. Results (local, 2026-12-05 UTC)

The SQL runs used the disposable local stack (197 migrations, no attempt rows). Each pgTAP file ran inside one
transaction that it rolls back: without the three migrations (base) and with T7, T3 and this migration (cand). The
harness is this record's per-file runner, not CI's. After the review fix of section 8, item 1, every SQL, mutation,
concurrency and cinematic check below ran again on the corrected migration; the figures are those of the re-runs. The
Dart checks ran on `9f123d57`; the fix changes no Dart file.

| Check | Result |
|---|---|
| The new pgTAP file, cand | 45 passed, 0 failed |
| The new pgTAP file, base | stops on the missing column (0 passed, 174 error lines) |
| Schema and ACL, base / cand | 121 passed and 18 failed / 139 passed |
| Lifecycle and retention, base / cand | 243 passed and 1 failed (LR-182) / 244 passed |
| Mutation: the claim without its cap check | 33 passed, 12 failed (CAP-19, CAP-20, CAP-22 to CAP-24, CAP-27, CAP-28, CAP-30, CAP-31, CAP-33, CAP-35, CAP-42) |
| Mutation: without the cap check and without the index | 30 passed, 15 failed (CAP-02, CAP-36, CAP-38 and the twelve above) |
| Mutation: without the trigger | 41 passed, 4 failed (CAP-03, CAP-38, CAP-40, CAP-42) |
| Mutation: without the window check at the admission | 43 passed, 2 failed (CAP-45, CAP-42) |
| Mutation: without the window check after the insert | 43 passed, 2 failed (CAP-44, CAP-42) |
| Mutation: without both window checks | 41 passed, 4 failed (CAP-43, CAP-44, CAP-45, CAP-42) |
| All 339 pgTAP files (the `zz_` concurrency files excluded), base and cand | identical except the three files above; no failed assertion in cand. The 17 files of the next row and the two storefront files of the row after it stop with errors in both runs, identically |
| The 17 files that need the pgTAP extension created first (kitchen dispatch, order edit, POS order detail and sync), base and cand | identical, 0 failed (25, 22, 55, 55, 62, 64, 79, 33, 64, 41, 38, 44, 42, 14, 14, 19 and 30 passed) |
| The two storefront files (`storefront_rollout_001c_controlled_submit`: 50 passed and 24 error lines; `storefront_seo_discovery_001`: 229 error lines) | identical with and without the migration: each stops at its own environment guard, as in the T3 runs |
| The local stack after every run | 197 migrations before and after; 0 attempt rows; none of the three migrations' objects left behind |
| Function bodies after the migration (the committed LF bytes, local replay) | `md5(prosrc)`: claim `0d60b433f2a0654a559c62cd74e20e94` (before: `f66f65f56e29a49828bc7fb410b47a96`), detail allowlist `6a3080cc5d5760937f0a8e9ffe10fe0c` (before: `a7abae05f383d2e8002eac6292fde8f3`), pilot revision guard `a2f68323f9d244bcadbfca87a8528e81` and bounded setter `72d0a83e61df955f73d12a0bcf7d593a` (new); the claim's ACL `{postgres=X/postgres,service_role=X/postgres}` unchanged |
| Concurrency (a scratch copy of the card runner on the disposable stack; the second source database a clone with T7, T3 and this migration) | C44: passed, 43 assertions. The whole runner: 44 scenarios passed, 1,486 assertions (the timed lock-order stress C13 counted 275) |
| RED: C44 against the migration without its cap check | fails at leg (a): the waiting claim is refused only by the unique index, with no `card_attempt.denied` (`live_attempt_cap`) |
| RED: C44 against the migration without its window check after the insert | fails at leg (f): the claim whose insert completed after the window ended is created |
| RED: C44 against the migration without both window checks | fails at leg (e): the claim that waited on the terminal lock across the window's end is created |
| Cinematic migration pin (`node --test supabase/tests/support/cinematic_001b_migration_wrapper.test.mjs`) | 38 passed |
| `dart format --output=none --set-exit-if-changed` (the seven changed Dart files) | 0 changed |
| `flutter analyze` in `apps/dashboard` and in `packages/l10n` | No issues found (both) |
| `dart run tools/check_l10n.dart` | OK |
| `flutter test packages/l10n` | First run: 1 failure, `order_edit_labels_test.dart` "ORDER-EDIT-001C adds no audit (activityLog*) strings": its pinned `activityLog*` key count (273) did not include the new label. The pin is now 274, as the test's own comment directs for a later ticket that adds such keys. Second run: 95 passed |
| `flutter test apps/dashboard/test/card_attempt_activity_log_test.dart` | 15 passed |
| `flutter test apps/dashboard` (the whole suite) | 3,249 passed, 16 skipped |
| `tools/check_no_float_money.sh`, `tools/check_secrets.sh`, `tools/check_no_hardcoded_strings.sh` | exit 0 each |
| `git diff --check`; trailing spaces in the two new SQL files | clean; 0 lines |

## 5. Not validated

- A full `supabase db reset` replay with the migration in its place in the sequence. CI's database job does that.
- The Edge function and the POS against a database with the cap. Both are unchanged, and the cap's refusal is the
  existing `card_payments_disabled`, which the POS shows as payments disabled; the integration validation of
  decision 037 §6 covers it.
- No hosted call and no device run.
- The Arabic and Hebrew label texts have not been reviewed by a native speaker.

## 6. Residual risk

The residuals (i)–(vi) of **D-075**: a direct owner insert without the pair is not counted; the claim reads the
current revision without the pilot-scope lock (each allowance belongs to the revision the claim read); the index path
writes no denial evidence; a spent revision refuses every new LIVE claim until the next revision; rows written before
the migration carry NULL; unbounded and TEST revisions keep the configuration check on the transaction's start
(unchanged since 001D). Point 7 of **D-075**: a claim's commit can follow `window_until` by the time it takes to write
its start audit and commit; its admission was decided before the end.

## 7. The hosted application (prepared; not approved)

0. **Preconditions.** `20261205120000` (T7) and `20261205130000` (T3) are applied first, each under its own approval.
   This branch's independent review and CI have passed. Payments disabled.
1. **PRE (read immediately before, direct reads).** The hosted ledger as last accepted, with `20261205130000` and
   without `20261205140000`; the three columns, the CHECK, the index, the trigger and
   `app.set_card_payments_pilot_bounded` absent; `md5(prosrc)` of `app.card_attempt_claim`
   `f66f65f56e29a49828bc7fb410b47a96` and of `app.card_event_detail_ok` `a7abae05f383d2e8002eac6292fde8f3`, with their
   owners and ACLs recorded; the family's ordered ACL list as the schema-ACL pin SA-120 states it without the D-075
   pair (57 functions; digest `f462a1caaaa9bb84e4a5c94446bede30`, identity / ACL list
   `18408c2f67f1ef8e6f6a1a361e97154c`); no LIVE attempt (`mode = 'live'`: 0 rows); the current revision recorded. Any
   difference stops the application with nothing sent.
2. **The application.** Exactly this one migration, from its committed LF bytes (SHA-256
   `a5f05f345d95dc135f8e849913df73c23dc56ce4fe36c268d7ef63a1c2feaf57`), nothing else.
3. **POST.** One more ledger row, version `20261205140000`; `max_live_attempts` (`integer`, nullable, no default) NULL
   on every revision; `pilot_revision` (`bigint`) and `pilot_live_attempt_bounded` (`boolean`), nullable, no default,
   NULL on every attempt; the CHECK `card_pilot_revisions_live_attempts`, the partial unique index
   `card_attempts_one_live_per_bounded_revision` and the enabled trigger `card_attempts_pilot_revision_guard` present;
   `md5(prosrc)` claim `0d60b433f2a0654a559c62cd74e20e94`, pilot revision guard `a2f68323f9d244bcadbfca87a8528e81`,
   detail allowlist `6a3080cc5d5760937f0a8e9ffe10fe0c`, bounded setter `72d0a83e61df955f73d12a0bcf7d593a`; the claim's
   owner and ACL equal to the PRE read; the two new functions SECURITY DEFINER with an empty `search_path` and no
   EXECUTE for PUBLIC, `anon`, `authenticated` or `service_role`; the family's ordered ACL list as the schema-ACL pin
   SA-120 states it (59 functions; digest `ee2f3fd33204997bd71d661775d4edc0`, identity / ACL list
   `81eb571b9c9165ccc5ea4229eb1a1558`); the current revision unchanged. A difference stops every later step and is
   reported.
4. **After it.** No function deployment and no POS change are needed. The migration is forward-only: a defect needs a
   new, reviewed migration. A bounded revision is written later by the operator, under its own owner approval
   (decision 037 §7 authorizes no LIVE activation).

## 8. Merge order and gates

1. Independent review (Codex) of this change. The first review, of `9f123d57`, found one P2: a claim whose
   transaction began inside a bounded window and that waited on the terminal lock across its end could still create
   its attempt, because `now()` is the transaction's start. Fixed: the window is checked again on `clock_timestamp()`
   at the admission, and once more when the insert ends, since the insert's own waits (the unique index, a foreign-key
   check) follow the admission; CAP-43 to CAP-45, the C44 legs (e) and (f), and the three window mutants prove it. The
   second review, of the fix `bafc4b97` and then of the whole change against `c4b7bcee`, reported no material
   findings: the original P2 is closed, the window checks cover every wait up to the end of a bounded attempt's
   insert, and the start audit and the commit that may finish after the end, for an attempt admitted before it, are
   point 7 of **D-075** and leave no further admission gap. It ran the cinematic tests (38 passed), confirmed the
   migration's SHA-256 and the `md5(prosrc)` values of section 7, and reviewed the pgTAP and concurrency tests
   without running them.
2. Owner approval to push this branch and open its pull request; then every applicable CI check.
3. The pull requests it builds on merge first (#414, #420, #421, #419, then T3's); this branch then takes `main` in by
   a merge commit (the cinematic pin list and the decision log keep every entry) and CI runs again.
4. The hosted application of section 7, under its own exact owner approval, after T3's migration. No client depends
   on the migration, so its application and the merge of this branch need no fixed order between them.
5. Owner approval of the merge (it deploys the dashboard label with the dashboard).
