# BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-TIMING-AND-POLL-GUARDS-001 — execution packet: `status` holds an `unknown` attempt until its start deadline (O1), and the automatic poll cap counts every role (O3)

Work ID: `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-TIMING-AND-POLL-GUARDS-001`, a bounded correction of the card-present
Edge adapter of [BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_EXECUTION.md). It records
**DECISION D-073**, the next verified free ID. Controlling contract: [API_CONTRACT](API_CONTRACT.md) §4.55.5 as amended
by **D-073**. Sections 1 to 5 are the pre-code record of the policy and the scope; §6 onwards are added by a later
commit of this branch.

## 1. Authorization and boundary

- Command-room decision "LIVE-ENGINEERING-EXECUTION-036" of 2026-12-05 (relayed by the owner; a local record outside
  Git), §2: approves O1 and O3 — hold unknown attempts until their start deadline; apply the automatic polling cap to
  every role; preserve manual recovery and all existing financial safeguards; amend the relevant API contract and
  decision records; proceed through focused implementation, review and CI. Do not assume the next deployed function
  version is 14 (version-only metadata drift to 17 was observed); bind the deployment to verified source, artifact and
  current hosted identity. Deployment requires separate owner approval. O2 remains dependent on the provider's
  documented PIN timeout and recovery semantics.
- §7: no hosted mutation, deployment or production charge is authorized by that decision; payments stay OFF.
- The change was verified as code on an export of `main` under decision "TEST-COMPLETION-AND-LIVE-PREPARATION-035"
  (local records outside Git); this branch carries the same replacements, with the comments naming **D-073**.
- Not in scope: O2 (the start window and the commit budget), SQL, migrations, grants, the wire profile and its pins,
  the reply reader, the POS, the APK, any other action.
- *Amended by the review fix R1 (§10).* Command-room decision "LIVE-PUBLICATION-AND-ATTEMPT-CAP-037" of 2026-12-05
  (relayed by the owner; a local record outside Git), §2: publish, run the independent review and CI, and "fix concrete
  review findings without unnecessary approval cycles"; §5: "Confirm that the automatic polling limit and hold remain
  effective under concurrent requests." The independent review of PR #419 found that they did not; the fix (**D-073**
  point 5) brings exactly one additive migration, its service-only function pair and their tests into this Work ID.
  Everything else in the list above stays out of scope; nothing hosted is authorized by that decision.

## 2. Source anchor

Branch `fix/BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-TIMING-AND-POLL-GUARDS-001-unknown-hold-poll-cap` from `main` at
`8fbbe970918fafc81b09f1629295cc6f3dfa0333`. Function tree `supabase/functions/pos-card-charge` at that commit:
`dde85746b3f93221f5c841fb8cd0b14fd5baf39e`, the same tree as the **D-072** merge `0f1fba4c` (no commit touches the
function between them), the source of the function deployed by the **D-072** update of 2026-12-02 (hosted version 13,
artifact SHA-256 `83a8f885bdf793b671d034ceffc2a8b830b585933bfba4e8493a61121351d86e`; read back at version 17 with the
same artifact and update time before the TEST session of 2026-12-05 — local records outside Git).

## 3. The policy (DECISION D-073)

1. **O1.** The `status` hold of **D-070** / **D-071** covers `sent`, `released` and `unknown`: before the start deadline
   (`start_deadline_passed = false`) the verified stored envelope with no lookup, no finish, no stamp and no poll count,
   for every source and role; without a boolean `start_deadline_passed`, `unavailable` (503) before any provider request;
   from the deadline on, the lookup exactly as before. One condition over the three states, after the scope and
   resolution checks and before every lookup step.
2. **O3.** `poll_limit` at the unchanged cap (`AUTO_POLL_CAP = 90` per attempt, `auto_poll_count`) for every role's
   `source='auto'` polling; a `source='operator'` call is never capped, whatever the role.
3. **Unchanged.** `start`, `release`, `free_order`; the cap's value, the 3 s interval, the commit budget, the start window;
   configuration, profile and stored-key checks; SQL (`card_attempt_adapter_read` computes `start_deadline_passed` as
   `start_deadline_at <= clock_timestamp()` for every state); the POS (it stops automatic checks on `poll_limit` for
   every role and a manual check clears the note).

## 4. Exact files

| File | Change |
|---|---|
| `supabase/functions/pos-card-charge/handler.mjs` | the guard's condition names `unknown`; the cap's condition drops the role exemption |
| `supabase/functions/pos-card-charge/lib/constants.mjs` | the cap's comment (value unchanged) |
| `supabase/functions/pos-card-charge/CONTRACT.md` | the `status` paragraph |
| `supabase/functions/pos-card-charge/test/fixtures.mjs` | an `unknown` adapter read defaults to a passed deadline (the recovery case); the hold tests set it to `false` |
| `supabase/functions/pos-card-charge/test/premature_lookup_guard.test.mjs` | `unknown` held before the deadline for every source and role, fail closed without the evidence, looked up from the deadline on; the commit-budget life case |
| `supabase/functions/pos-card-charge/test/provider_recovery_semantics.test.mjs` | G3's `unknown` cases; the source test names the three states |
| `supabase/functions/pos-card-charge/test/status.test.mjs` | the cap for every role (89 below, 90 and 400 capped), operator calls uncapped |
| `docs/DECISIONS.md`, `docs/API_CONTRACT.md`, `docs/RUNBOOKS.md`, `docs/BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_EXECUTION.md`, this packet | the decision and its references |

## 5. Test plan

- The function's suite in CI's form: `node --test supabase/functions/pos-card-charge/test/*.test.mjs` from the
  repository root; every test passes.
- RED: the updated tests fail on the handler of `8fbbe970`, so they test the change and not the fixture.
- Literal expectations only; no test takes the handler's own guard as its oracle.

## 6. Results (local; the code and the tests are those of `81fbc6ba`; the commit after it changes this packet only)

### 6.1 Commits and source identity

| Commit | What |
|---|---|
| `1708167dcb68aa0f86b3e65890cd16b2ed342b21` | docs first: D-073, API_CONTRACT §4.55.5, RUNBOOKS §8, the 001E packet notes, this packet §1-5 |
| `81fbc6ba2a1719a67fe6d7acb74ede61914ff861` | the handler, the constant's comment, CONTRACT.md and the tests |

| Path | `8fbbe970` | `81fbc6ba` |
|---|---|---|
| function tree `supabase/functions/pos-card-charge` | `dde85746b3f93221f5c841fb8cd0b14fd5baf39e` | `c303d0a77d1b719d3f40fbdc1578b49f71b2c2fa` |
| `handler.mjs` | `4f7944aea78a21c47a199a5cc8e17d54b277e3da` | `1073a4d81b8248d644755304bcf7d9b2cb9489a2` |
| `lib/constants.mjs` | `e3360cc0f069a66264d0c4ad764b6cdfa7b98762` | `fed43961d86fcdfa2f6f785fa6d64fbc9c6401cb` |
| `CONTRACT.md` | `3ff2e339984dd359c724d79f67bc722859ebca08` | `97a398ce689551fbc92e125420470859aada9f66` |
| `test/fixtures.mjs` | `b7af3d512eb47c848852a933b3f7fc0a964caa8a` | `de3d7fcdd5b5cc124edaab9f8a46a20dd9e4966e` |
| `test/premature_lookup_guard.test.mjs` | `2adbba092183a8e97559e361248c6083956dd483` | `fec4fb816f6ee2d8af36989b95c1345b6e152163` |
| `test/provider_recovery_semantics.test.mjs` | `8df6d87032036b8b0e382ccb681eab90017f3cc3` | `4dd16fe30ffb439615531a777e3ca2c1844d149d` |
| `test/status.test.mjs` | `b7fc8760af1558a6057eaf98abe2ce21bcbc46fb` | `43f05541d73478107a7a62ba967a39d98e92dcbb` |

The wire profile module and its deployment-guard pins are unchanged.

### 6.2 Suites and focused checks

- CI's form (`node --test supabase/functions/pos-card-charge/test/*.test.mjs` from the root of a line-feed export of
  `81fbc6ba` holding `supabase/` and `.github/`): **237 of 237 pass** (Node 22.14.0).
- RED (a copy of the same tree with `handler.mjs` and `lib/constants.mjs` of `8fbbe970`): **5 of 237 fail** — exactly
  the five updated tests (the `unknown` hold for every source and role, the commit-budget life case, G3's `unknown`
  cases, the source test of the three states, the cap for every role).
- `tools/check_secrets.sh` and `tools/check_no_float_money.sh`: OK.

### 6.3 The local bundle (nothing uploaded)

By the accepted artifact-first route (the sealed bundle tool of the 2026-11-18 deployment preparation: a `git archive`
export checked against the commit tree, the pinned edge-runtime image `v1.74.1` run by its id with `--pull never`, no
network; the upload body is `EZBR` + a Brotli stream of the eszip):

| Bundle | eszip | upload body (`ezbr_sha256`) |
|---|---|---|
| control: `8fbbe970` (tree `dde85746`) | 170686 B, `480eec1f858cf57020b801d191cf1d3d928ab4b30ca9e97492e2623d630dc212` — equal byte for byte to the frozen eszip of the **D-072** deployment | 39498 B, `83a8f885bdf793b671d034ceffc2a8b830b585933bfba4e8493a61121351d86e` — the deployed artifact digest |
| candidate: `81fbc6ba` (tree `c303d0a7`) | 171114 B, `4066241a79fb3a4ae5d1a48a8bb8f38cf0be1cdabf0386cab2ce33c2a8be9185`; a second independent bundle is byte-equal | 39606 B, `d8b5c40e11c17701fff351da3105462d2eeabd1e44cffc75e5e405652322f358` |

Both bundles hold the same 16 module specifiers; of them, exactly `handler.mjs` and `lib/constants.mjs` changed (the
other changed files, `CONTRACT.md` and the tests, are not bundled). The candidate values hold for the merge only if the
merge commit keeps the function tree `c303d0a7`; otherwise the bundle is made again from the merge commit.

## 7. The deployment binding (D-073 point 4; prepared, not approved)

1. **Source.** The merge commit of this Work ID on `main`; its function tree must equal the tree bundled for the
   approval (now `c303d0a7`).
2. **Artifact.** A new export of the merge commit bundles byte-equal to the frozen candidate eszip; the upload body's
   SHA-256 is written into the approval text before anything is sent.
3. **Hosted identity, read immediately before.** The function exists, is ACTIVE, and equals the accepted post-update
   identity of the **D-072** deployment (artifact `83a8f885…`, its update time, every other field) except an integer
   version not below 17, the last version observed. Any other difference — another artifact, another update time, a
   lower or non-integer version, a missing field — stops the deployment with nothing sent.
4. **Posture.** Payments OFF (no current operator revision ON, the master flag absent); the historical TEST attempts
   exactly as last recorded, untouched; no LIVE binding.
5. **Read-back after.** ACTIVE, the artifact digest of point 2, a new update time and a version above the one read in
   point 3, whatever its number — never an expected 14. The new identity becomes the accepted baseline.
6. **Rollback.** The current artifact (`83a8f885…`, eszip `480eec1f…`), rebuilt byte-equal from `dde85746` (§6.3).

## 8. NOT VALIDATED here

- The function under the platform's Deno runtime as deployed (the deployment's own checks and the read-back do that).
- A real provider reply or a real terminal: every reply in the tests is synthetic.
- The hosted deployment, the identity baseline after it, any physical TEST.

## 9. Remaining gates (none is approved by this record)

The owner's explicit approvals, each on its own: the push and the pull request; the merge after CI; the one function
deployment under §7, with a deployment token of its own.

## 10. Review fix R1 — the atomic lookup reservation (DECISION D-073 point 5)

### 10.1 The finding

The independent review of PR #419 at `00b0adbe` (local, read-only, 2026-12-05) reported one P2: for an unresolved
`unknown` attempt past its start deadline with 89 automatic polls and no recent lookup, two concurrent `source='auto'`
requests both passed the checks of the adapter read and both reached the provider, because the database locked the row
and counted the poll only inside `card_attempt_finish` after the lookup — the count could reach 91; concurrent operator
calls likewise bypassed the 3 s cadence. The race predates **D-073**; the pre-deadline hold itself stayed effective.
Decision 037 §5 requires the polling limit and the hold to stay effective under concurrent requests, so the finding is
fixed inside this Work ID (§1).

### 10.2 The fix

- Migration `20261205120000_bizbot_zcredit_001e_lookup_reservation_001.sql` (additive, forward-only; 9576 bytes,
  SHA-256 of its committed bytes `2c58ef515056497226ebbd6d4d230d632947b9558ba7af9285f7f4c8fa3fdf92`): the nullable
  column `app.card_provider_attempts.lookup_reserved_at` (no default, no backfill) and the scope-bound pair
  `app.card_attempt_lookup_reserve` (`SECURITY DEFINER`, `search_path = ''`) / `public.card_attempt_lookup_reserve`
  (`SECURITY INVOKER`), executable by `service_role` only on both layers. Under the attempt row lock it re-decides, on
  the clock read after the lock: an unresolved `sent` / `unknown` / `released` attempt; its start deadline passed; for
  `auto`, fewer than 90 automatic polls (`lookup_refusal='poll_limit'` at the cap); for every source, no recorded lookup
  and no reservation in the last 3 s (a stamp ahead of the clock never suppresses a call and never hides the other
  stamp). Only then it stamps `lookup_reserved_at` and, for `auto`, increments `auto_poll_count`.
- The function (`handler.mjs`, `lib/ledger.mjs`, the timing comment in `lib/constants.mjs`): right before the provider
  lookup it calls the reservation; a refused reservation answers the stored envelope (`poll_limit` at the cap) with no
  provider request; any answer other than the attempt's own envelope with a boolean `lookup_reserved` is `unavailable`
  (503) with no provider request; a reserved lookup is finished with `p_poll_source` NULL, so it is counted once.
- Unchanged: `card_attempt_finish`, `card_attempt_adapter_read`, the guard triggers, every other routine, table, policy
  and grant of the family (SA-120 proves the rest of the family's ACL digests equal to the earlier captures), the wire
  profile and its pins, the POS and the APK.

### 10.3 Exact files

| File | Change |
|---|---|
| `supabase/migrations/20261205120000_bizbot_zcredit_001e_lookup_reservation_001.sql` | new: the column and the service-only pair |
| `supabase/functions/pos-card-charge/handler.mjs`, `lib/ledger.mjs`, `lib/constants.mjs` | the reservation before the lookup; the finish without a poll source; the timing comment |
| `supabase/functions/pos-card-charge/test/lookup_reservation.test.mjs` | new: the reservation before every lookup and no second count; refusals with and without `poll_limit`; fail-closed answers; no reservation when the read already answers; two concurrent automatic polls at 89 and two concurrent operator checks on one stale read (one provider lookup each time) |
| `supabase/functions/pos-card-charge/test/{binding,fixtures,lookup_status_policy,premature_lookup_guard,provider_recovery_semantics,static_guard,status}.test.mjs` | the reservation in the fixtures and the expectations; the static guard's pins |
| `supabase/tests/bizbot_zcredit_001e_lookup_reservation_test.sql` | new pgTAP lane (57 assertions) |
| `supabase/tests/bizbot_zcredit_001d_schema_acl_test.sql`, `supabase/tests/public_surface_acl_remediation_001_test.sql` | the pair in the ACL pins (57 functions, 14 service-only; seven service-only wrappers in the D1 guard) |
| `supabase/tests/support/run_bizbot_zcredit_001d_concurrency.mjs` | scenario C42 |
| `supabase/tests/support/cinematic_001b_migration_contract.mjs`, `cinematic_001b_migration_wrapper.test.mjs` | the new migration as the ninth pinned successor (197 files) |
| `docs/DECISIONS.md`, `docs/API_CONTRACT.md`, `docs/DOMAIN_MODEL.md`, `docs/SECURITY_AND_THREAT_MODEL.md`, `docs/DEPLOYMENT.md`, `docs/TESTING_STRATEGY.md`, `supabase/functions/pos-card-charge/CONTRACT.md`, this packet | **D-073** point 5 and its references |

### 10.4 Commit and source identity

| Item | Value |
|---|---|
| commit | `5e4836ade4a071627650de8b7343747a25bde8bb` (on `00b0adbe`) |
| function tree `supabase/functions/pos-card-charge` | `18a5db3808946102893812b40042a237b63303a1` |
| migration blob | `87d83fe75030437d28232cb12adbead2eaec7122` (line feeds; SHA-256 `2c58ef51…fdf92`) |

### 10.5 Results (local; payments disabled; nothing hosted touched)

- The function's suite in CI's form (`node --test supabase/functions/pos-card-charge/test/*.test.mjs`): **244 of 244 pass**.
- pgTAP, per file with `psql` on the disposable local stack (197 migrations; not CI's runner, which stays the
  authority): each of the 336 non-concurrency files run as it stands (base) and after the migration in the same
  transaction (cand), every file rolled back (the ledger stayed at 197 rows, 0 attempt rows, no reservation function
  afterwards). cand: 0 `not ok` lines. The card lanes in cand: claim identity 397, field rules 343, lifecycle 244,
  recording 273, regression 177, schema ACL 139, test isolation 140, drop evidence 91, lookup reservation 57, owner
  report 29, public surface 62 `ok`, none failing. The only base/cand differences are the three intended lanes (schema
  ACL, public surface and the new lane fail in base by design) and `storefront_seo_discovery_001`, whose own guard
  refuses this database in both runs (in base the rest of the file still ran; inside the cand transaction the refusal
  aborts it — a harness effect). 17 files that call `plan()` without creating pgtap were run again with pgtap created
  inside the transaction: identical base/cand counts, 0 `not ok`, 0 errors. `storefront_rollout_001c_controlled_submit`
  errors identically in base and cand (its `dblink` needs a password here).
- Concurrency, the runner with the migration applied to a disposable schema clone: **C42 PASS** (16 assertions; each
  waiting call proven blocked on the attempt row's lock) and the **whole runner PASS: 42 scenarios, 1374 assertions**;
  the race database dropped and the dump removed; no provider request and no production contact by construction.
- Cinematic migration wrapper: **38 of 38 pass**. `tools/check_secrets.sh` and `tools/check_no_float_money.sh`: OK.

### 10.6 The local bundle (nothing uploaded)

By the same artifact-first route as §6.3, from a new pristine export of `5e4836ad` (export equal to the commit tree):

| Bundle | eszip | upload body (`ezbr_sha256`) |
|---|---|---|
| candidate R1: `5e4836ad` (tree `18a5db38`) | 173238 B, `6d36d9e8f3c0a0524092b69c289e6cdfa88a1d7b9987124cb82864dec9b0952b`; a second independent bundle is byte-equal | 40095 B, `9641de76381a823b6fc4c8055a58f0a59d0b3a133bf726b70331446d7252e6b4` |

The same 16 module specifiers as the control; of them, exactly `handler.mjs`, `lib/constants.mjs` and `lib/ledger.mjs`
changed against `8fbbe970`. The §6.3 candidate (`81fbc6ba`) is superseded. The values hold for the merge only if the
merge commit keeps the function tree `18a5db38`; otherwise the bundle is made again from the merge commit.

### 10.7 The deployment binding as amended (supersedes §7 where they differ)

0. **The migration first, under its own exact approval.** PRE (read immediately before): the hosted ledger as last
   accepted, without `20261205120000`; the column and the pair absent; payments OFF. The application: exactly the one
   migration with the committed bytes of §10.2, nothing else. POST: one more ledger row, version `20261205120000`; the
   column present (nullable, no default); the pair present with `service_role` EXECUTE only on both layers; no other
   change to the family. A difference stops the deployment with nothing sent.
1. **Source.** The merge commit of this Work ID on `main`; its function tree must equal the tree bundled for the
   approval (now `18a5db38`).
2. **Artifact.** As §7 point 2; the upload body's SHA-256 (now `9641de76…`) is written into the approval text.
3. **Hosted identity, read immediately before.** As §7 point 3 (artifact `83a8f885…`; an integer version not below 17).
4. **Posture.** As §7 point 4.
5. **Read-back after.** As §7 point 5, with the artifact digest of point 2.
6. **Rollback.** The function to the current artifact (`83a8f885…`, eszip `480eec1f…`, rebuilt byte-equal from
   `dde85746`, §6.3). The migration stays: the earlier function never calls the reservation and keeps counting inside
   the finish, so no database change is needed for the rollback.

### 10.8 Remaining gates (none is approved by this record)

The independent re-review and CI on the pushed head; the merge (if PR #414 merges first, both change the cinematic
successor list: this branch then takes `main` in by a merge commit — ten pinned successors, 198 files — and CI runs
again before the merge); the hosted application of `20261205120000` under §10.7 point 0; the one function deployment
under §10.7.
