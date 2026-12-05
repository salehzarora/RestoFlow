# BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001 — execution record: the POS manager free of a held LIVE card attempt

Work ID: `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001` (accepted by the command-room decision
"LIVE-ENGINEERING-EXECUTION-036" of 2026-12-05, §3, relayed by the owner; a local record outside Git). No backlog row
is added to [IMPLEMENTATION_CHECKLIST](IMPLEMENTATION_CHECKLIST.md) here. Sections 1–6 cover the POS part (T4).
Section 7 covers the server change for the anomaly / no-charge gap and the reference rule of every free (T3,
**D-074**): decision 037 §3 accepts its direction, and its migration is applied only under its own approval.

## 1. Authorization and boundary

- Decision 036 §3: a held order and a blocked shift on the working till are not acceptable as the normal containment
  for the first LIVE payment. "Prepare and locally implement the focused POS recovery action for the existing
  evidence-bound free_order server contract." The action must require authenticated manager authority and documented
  provider evidence. It must bind that evidence to the exact attempt. It must never infer no charge from `not_found`
  or a timeout, and it must prevent duplicate charging and duplicate payment recording. It must keep historical records
  and refuse contradictory evidence. Ordinary shift closure follows only after a safe resolution. No direct table edits
  and no forced shift closure. "Complete this work before the first real charge."
- Decision 036 §7: no hosted mutation, deployment, migration application or APK publication. Payments remain OFF.
- The server contract is unchanged: [API_CONTRACT](API_CONTRACT.md) §4.55.6 (`free_order`), **D-058** point 9. The
  Edge function already carries the action (`supabase/functions/pos-card-charge`, body grammar in `lib/request.mjs`).
  Only the POS lacked it (readiness package 035 §2.1).

## 2. The change

| File | Change |
|---|---|
| `apps/pos/lib/src/data/provider_card_free.dart` (new) | when the POS offers the free (`providerCardMayBeFreed`); the evidence value type with its first checks |
| `apps/pos/lib/src/data/provider_card_edge.dart` | `freeOrder`: one `free_order` exchange, the existing session proof and body shape |
| `apps/pos/lib/src/state/provider_card_controller.dart` | `freeOrder`: manager proof, a fresh operator status check, then one free; the refusal-to-note mapping |
| `apps/pos/lib/src/widgets/provider_card_free_order_dialog.dart` (new) | the evidence dialog: source, provider reference, reason |
| `apps/pos/lib/src/widgets/provider_card_payment_view.dart` | the manager button in the waiting and released phases |
| `apps/pos/lib/src/format/provider_card_presentation.dart` | the note texts and the busy text |
| `packages/l10n` (3 ARB files + committed generated output) | 19 new keys (en, ar, he) |
| `apps/pos/test/provider_card_free_order_test.dart` (new), `apps/pos/test/support/provider_card_fakes.dart` | 22 tests; the fake Edge's `free_order` in the SQL body's order |

**When the free is offered.** Only for a LIVE attempt the server last reported `unknown` or `released` with the
classification `in_progress`. The attempt must be unresolved and unrecorded, with no local safety stop. It is never
offered for `sent` (inside the start window), approved, declined, freed or resolved attempts, or for TEST attempts. It
is never offered for any `provider_anomaly`: the contract refuses those (`charge_may_exist`), and they stay with the
provider and the operator's void or refund.

**The flow.** (1) The manager's PIN session is proven through `pin_session_capabilities` (manager, restaurant_owner or
org_owner); a cashier gets the manager-required note and nothing reaches the Edge. (2) A fresh operator status check
runs first. If the provider's latest word moved the attempt on (approved, declined, an anomaly), no free is sent and
the attempt shows its own state. (3) Exactly one `free_order` is sent, with the exact body of `lib/request.mjs`:
`action`, `pin_session_id`, `device_id`, `device_session_token`, `attempt_id`, `reason`, `confirmation_source`,
`confirmation_reference`. (4) The server's envelope is applied. A freed attempt keeps its state (never a decline) and
its order is unlocked for another tender or a new card payment. A refusal is a note and changes nothing: each of
`charge_may_exist`, `attempt_not_freeable`, `confirmation_required`, `out_of_contract` and `permission_denied` has its
own text. A 400 / 403 before processing is shown as refused. An uncertain or unreadable answer says "not confirmed":
Check status then shows whether the order was freed. The free is never retried automatically.

**The evidence.** The dialog offers only the contract's two sources (provider report, provider back office). It takes a
reference of 1–64 characters of `A-Z a-z 0-9 . _ : / -` and a reason of 1–200 characters with a visible letter or
digit. Both must have fewer than 12 digits and no control characters. These are first checks only; the server applies
its full rule (`app.card_safe_text_ok`). Nothing is kept on the device. A later provider approval of a freed attempt
becomes `orphan_approved` (never recorded in-app) and blocks the close of its frozen shift until the operator resolves
it (§4.55.7, unchanged).

**Shared package.** The 19 keys are additive. The dedicated-ticket rule for shared-package changes (CLAUDE.md §4) was
not followed separately: the strings belong to this action alone. The generated output was rebuilt by the package's
documented procedure (`generate` flipped for the run only; `pubspec.yaml` unchanged).

## 3. Results (local, 2026-12-05)

| Check | Result |
|---|---|
| `flutter pub get --offline --enforce-lockfile` | exit 0; `pubspec.lock` unchanged |
| `dart format --output=none --set-exit-if-changed` (the 12 changed and new Dart files) | 0 changed |
| `git diff --check` | clean |
| `dart analyze .` from the repository root (CI's `melos run analyze`; `tools/print_bridge` resolved first, as CI does) | No issues found |
| Focused card tests (free order, controller, edge mapping, sheet, static, journal, recording, transport composition) | 223 passed |
| `flutter test apps/pos` | 5,765 passed, 27 skipped, 0 failed |
| `flutter test packages/l10n` | 95 passed |
| `check_l10n`, `check_no_hardcoded_strings`, `check_no_float_money`, `check_secrets` | all OK |
| RED: the new test file against main `8fbbe970` | does not compile (`provider_card_free.dart` missing; `ProviderCardFreeEvidence`, `providerCardFreeReferenceOk` undefined); exit 1 |

## 4. Not validated

- No run on a device or emulator; no screenshot of the dialog.
- No call to the hosted Edge function or database; no provider request.
- The Arabic and Hebrew strings have not been reviewed by a native speaker.

## 5. Dependencies and residual risk

- **The start window.** The server's in-progress free does not check the attempt's start deadline (120 s after the
  claim). An attempt can turn `unknown` before that deadline when the commit exchange fails, and the terminal may
  still finish a charge then. A lookup at that moment can find nothing yet. The POS cannot see the deadline. Until the
  T7 fix (every `status` lookup of a `sent`, `unknown` or `released` attempt held until its start deadline,
  **D-073**) is deployed, the run sheet must forbid this free until the payment window has closed. Once it is
  deployed, every provider lookup, and so the `last_lookup_at` this free requires, comes at or after the start
  deadline. T3 adds no start-window rule to this path (decision 037 §3 kept it narrow; section 7). The note for
  `confirmation_required` names the payment window. A free given too early is not silent: a later approval becomes
  `orphan_approved`, which blocks the shift close and goes to the operator's refund.
- **Anomalies.** Under the merged contract, an attempt whose provider reply could not be read (`out_of_contract`) can
  still not be freed. T3 closes that gap once its migration is applied (section 7; decision 037 §3).

## 6. Remaining gates

1. Owner approval to push this branch and open its pull request.
2. Independent review (Codex) and the required CI checks.
3. Owner approval of the merge.
4. The signed release build (Work ID `BIZBOT-ANDROID-RELEASE-V84`) after this merge (decision 036 §5).

## 7. The no-charge free and the reference rule of every free (T3; **D-074**, direction accepted)

**Status: DIRECTION ACCEPTED; NOT APPLIED.** Decision 036 §3 asked for the smallest safe server-side design of the
anomaly / no-charge gap. Decision 037 §3 (2026-12-05, relayed by the owner; a local record outside Git): "Accept the
narrow D-074 design direction, but do not apply the migration yet." The branch
`feat/BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001-no-charge-proposal` carries the T3 commits on the reviewed
heads of #421 (T4, the POS part above), #420 (T5), #419 (T7, with the lookup reservation of **D-073** point 5) and
#414 (B4), joined by merge commits. The migration order is `20261126170723` (B4), `20261205120000` (T7), then
`20261205130000` (this one); the attempt cap of BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 follows it.
Pushing the branch, merging it and applying the migration each need the owner's approval. The migration is applied to
the hosted project before the POS changes of this section merge. The rule itself is **D-074** in
[DECISIONS](DECISIONS.md).

### 7.1 The change

| File | Change |
|---|---|
| `supabase/migrations/20261205130000_bizbot_zcredit_001f_live_flows_no_charge_001.sql` (new) | adds the nullable column `app.card_provider_attempts.charge_evidence_at` (no default, no backfill) and re-emits `app.card_attempt_free_order`, `app.card_attempts_guard` and `app.card_attempts_insert_guard` with CREATE OR REPLACE (signatures, owners and ACLs kept); each body is the `20261104141959` body plus only the blocks marked D-074; nothing else changes and no row is written. LF-byte SHA-256 `999898f4722384b55e0a13589a047979cac158a37e7d998bdbdc1f68d1045bce` |
| `supabase/tests/bizbot_zcredit_001f_live_flows_no_charge_test.sql` (new) | 50 pgTAP assertions (NC-00 to NC-47, with NC-22b and NC-32b) on the shared ZC001D fixture, copied verbatim |
| `supabase/tests/bizbot_zcredit_001d_schema_acl_test.sql` | SA-026: the table's column list gains `charge_evidence_at` (67 columns) |
| `supabase/tests/bizbot_zcredit_001d_claim_identity_test.sql` | the C2 helper frees each fresh set with its own reference (`zc-report-c2-<set>`): with one reference per attempt on every free (**D-074** point 2), the shared reference was refused from the second set on (CI-374 to CI-389) |
| `supabase/tests/support/run_bizbot_zcredit_001d_concurrency.mjs` | scenario C43: the reference race across both manager-free paths (section 7.4) |
| `supabase/tests/support/cinematic_001b_migration_contract.mjs`, `cinematic_001b_migration_wrapper.test.mjs` | the reviewed-migration pin extended by this file (name and LF-byte SHA-256 `999898f4…`), as for every earlier successor |
| `apps/pos/lib/src/data/provider_card_free.dart`, `apps/pos/lib/src/widgets/provider_card_payment_view.dart`, `apps/pos/lib/src/state/provider_card_controller.dart` (comments) | the free is also offered for an `out_of_contract` anomaly, in the reconciliation view |
| `packages/l10n` (3 ARB files + committed generated output) | two changed texts: the dialog asks for the reference of the provider's record for this card request, showing no charge and nothing still pending, and says that one reference frees one card request; the `confirmation_required` note names the payment window, an incomplete confirmation and an already-used reference |
| `apps/pos/test/provider_card_free_order_test.dart`, `apps/pos/test/support/provider_card_fakes.dart` | 13 tests for this section (35 in the file); the fake Edge emulates either the D-074 server (`noChargeFree`: the reference rule on every LIVE free and the no-charge predicate) or the merged one |
| [DECISIONS](DECISIONS.md) **D-074**, [API_CONTRACT](API_CONTRACT.md) §4.55.5 and §4.55.6, [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.4, [RUNBOOKS](RUNBOOKS.md) §8, [DEPLOYMENT](DEPLOYMENT.md) §18.3, [TESTING_STRATEGY](TESTING_STRATEGY.md) (the card-present pgTAP entry) | the rule, marked in each place as accepted in direction and in force only once applied |

### 7.2 Decision 036 §3, requirement by requirement

| Requirement | How the change meets it (pgTAP case) |
|---|---|
| Authenticated manager authority | the unchanged role-first proof in the Edge and in the body; a cashier is refused `permission_denied` with no attempt detail (NC-08) |
| Documented provider evidence | one of the two provider sources, a sanitized reference and a reason (NC-09) |
| Evidence bound to the exact attempt and transaction | the evidence is stamped on that attempt's row in the same write; a reference another attempt carries is refused, case-insensitively, under an advisory lock, on every free (NC-15, NC-16, NC-24, NC-29 to NC-32b; C43); the provider must have been asked about this attempt's own transaction after the start deadline and after the attempt left `sent` (NC-17, NC-18, NC-33 to NC-36) |
| Never infer no charge from `not_found` or a timeout | no lookup result frees anything; only the manager's evidence does, and `not_found` stays non-concluding (**D-071** point 4) |
| No duplicate charging or payment recording | refused while the terminal could still start the charge (before the start deadline, NC-05); a later approval is never recorded in-app: it becomes `orphan_approved` (`order_freed`) for the operator's void or refund (NC-22), and the recording leg for it is rejected (NC-22b) |
| History and auditable resolution evidence | the state is unchanged, the anomaly code and the marker are kept, the free stamp and the evidence stay on the row, and one `card_attempt.order_freed` carries `anomaly_code` (NC-10, NC-11); the owner projection is unchanged (NC-13) |
| Refuse contradictory evidence and unresolved uncertainty | a stored authorization number, voucher number or deposit id, the stored success return code 0, an approving or open provider class, and each of the six other anomaly codes are refused `charge_may_exist` (NC-21), also when a later lookup has overwritten them (the marker: NC-37 to NC-41); the ledger guard refuses the same at the table (NC-25 to NC-28, NC-35, NC-39), also when the free's own write would store such evidence (NC-43 to NC-45) |
| Ordinary shift closure only after a safe resolution | the freed attempt no longer blocks the close (NC-12); a later anomaly blocks it again (NC-23) |
| No direct table edits, no forced shift closure | the free runs only through the existing service-only RPC behind the Edge proof; a direct write of the free stamp under a broken predicate raises 42501 (NC-26), a bare clearing of `charge_may_exist` is a silent no-op (NC-25), a direct write of a reference another attempt carries raises 23514 (NC-32), and a direct free stamp whose own write stores evidence of a charge raises 42501 (NC-43, NC-44) |

### 7.3 Decision 037 §3, condition by condition

| Condition | How the corrected migration meets it |
|---|---|
| The reference lock and the duplicate check applied only to the no-charge path; the in-progress free could still write a reference without them. "Verify and close any cross-path reference-reuse race. Require a concurrent regression test." | Verified: against the first proposal, the in-progress free accepted a reference that the no-charge free had bound, and the guard accepted a direct write of it (RED, section 7.4: NC-24 and NC-29 to NC-32 fail). Closed: every LIVE free with a reference takes the lock `card-free-reference/v1:<organization>:<lower reference>` and refuses a reference that another attempt carries (NC-24, NC-29 to NC-31); the guard takes the same lock on every write of a reference and raises 23514 (NC-32, NC-32b). Concurrent regression test: C43 |
| "Documented provider confirmation is transaction-specific and establishes that no charge exists and no commit remains pending." | The evidence is the provider's record for this card request, bound to this attempt by its reference (one reference, one attempt). The POS dialog asks for exactly that record ("show that it did not charge and that nothing is still pending"), and [RUNBOOKS](RUNBOOKS.md) §8 says the same. The server checks the source, the reference's form and uniqueness, and the reason; the content of the record stays the manager's accountable confirmation |
| "The start deadline alone is not treated as proof that the provider cannot complete an earlier request." | The deadline is a precondition only. The no-charge free also needs a provider lookup recorded at or after both the start deadline and the row's leaving `sent`: a lookup before the deadline is refused `confirmation_required` (NC-34), and the guard refuses the same write (NC-35); after a later lookup the free passes (NC-36). A **D-073** reservation never stamps `last_lookup_at` |
| "Prior contradictory provider evidence remains disqualifying." | The column `charge_evidence_at`, set by the ledger guards at the first write that holds contradicting evidence (the insert, or the first accepted update) and kept: rows whose current values look clean after a later lookup, but that once held a pending or duplicate class, an amount mismatch or the success return code, are refused `charge_may_exist` (NC-37, NC-38), and the guard refuses the same write (NC-39); the marker is set on exactly the expected rows (NC-40), no writer can clear, move or set it (NC-41), an insert cannot supply it, and a LIVE row inserted with evidence is marked at once and keeps it (NC-46, NC-47) |
| "Later approval after a free continues through orphan recovery and never creates an automatic second payment." | Unchanged rules, now tested end to end: after a no-charge free, an exact approval classifies `orphan_approved` (reason `order_freed`) (NC-22), and the recording leg the POS would send for it is rejected: no payment row, the order unsettled, `recorded` false (NC-22b) |
| "Keep the anomaly history and audit evidence intact." | The anomaly code and the marker stay; every refusal writes its denial evidence; the free adds `anomaly_code` to its audit detail (NC-05, NC-10, NC-11, NC-38) |
| TEST unchanged | A TEST attempt is approved, and its binding drained and retired, before the LIVE fixture; it keeps the marker NULL (NC-00, NC-42); a TEST row inserted directly with a supplied marker stores NULL (NC-46) |

**The independent review (Codex, 2026-12-05).** The review of the corrected commit `a888a753` reported two findings (P2 each); both are fixed in the commit that follows it. (1) The guard's no-charge predicate read only the old row, so one direct privileged UPDATE could write the free stamp together with new contradicting evidence (for example the success return code 0) and leave a freed row holding it. The guard now also requires the values that same write stores to hold no evidence of a charge (NC-43 to NC-45). (2) The insert guard did not touch `charge_evidence_at`: a direct insert could supply any marker on LIVE or TEST, and a LIVE row inserted with evidence stayed unmarked until its next update. `app.card_attempts_insert_guard` is re-emitted (its `20261104141959` body plus one D-074 block) and sets the marker on a LIVE row inserted with evidence and NULL on every other row, whatever the insert supplies (NC-46, NC-47). The in-progress free (no anomaly) keeps its merged guard predicate; decision 037 §3 adds only the reference rule there. A second independent review (Codex, 2026-12-05) of the fix (`a888a753..3f662310`) reported no material findings: both earlier findings are closed and the guard paths, the trigger behaviour, the function contracts, the new cases and the documents are consistent; it ran the migration pin tests (38 passed) and reviewed the SQL cases without executing them.

### 7.4 Results (local, 2026-12-05)

The SQL runs used the disposable local stack (197 migrations, no attempt rows). Each test file ran twice inside one
transaction that it rolls back: with the T7 migration (base) and with the T7 migration and this one (cand). The
harness is this record's per-file runner, not CI's.

| Check | Result |
|---|---|
| The new pgTAP file, cand | 50 passed, 0 failed |
| The new pgTAP file, base (no migration) | 11 passed, 23 failed, then errors |
| RED: the new file against the first proposal (`02392ba1…`) | NC-24 and NC-29 to NC-32 fail, then NC-32b aborts the transaction (29 passed, 5 failed) |
| RED: a scratch copy of the file without section 7 and without the NC-37 setup check, against the first proposal | NC-34, NC-35, NC-36, NC-38 and NC-39 fail, and NC-40 stops on the missing marker column (30 passed, 5 failed) |
| RED (review fix): the file against the reviewed commit `a888a753` (`3e80a7f9…`) | NC-43 and NC-44 fail (the first combined write is accepted and frees the row), then NC-45 aborts the transaction (45 passed, 2 failed) |
| RED (review fix): a scratch copy without NC-43 to NC-45, against `a888a753` | NC-46 and NC-47 fail: the supplied markers are kept on LIVE and TEST, and the rows inserted with evidence stay unmarked (45 passed, 2 failed) |
| All 338 pgTAP files (the `zz_` concurrency files excluded), base and cand; run again after the review fix with the same result (the new file: 50 passed) | identical except: the new file (above); schema and ACL 138 passed and 1 failed (SA-026) in base, 139 passed in cand; claim identity 397 passed in both after the C2 reference fix (before it, 9 failed in cand: CI-374 to CI-377, CI-384, CI-385, CI-387 to CI-389). The 17 files of the next row stop with errors in both runs here (they need the pgTAP extension created first). Two storefront files stop with errors in both runs, identically (`storefront_seo_discovery_001`, 229 error lines; `storefront_rollout_001c_controlled_submit`, 50 passed and 24 error lines): they do not fit this harness |
| The 17 files that need the pgTAP extension created first (kitchen dispatch, order edit, POS order detail and sync), base and cand | identical, 0 failed (25, 22, 55, 55, 62, 64, 79, 33, 64, 41, 38, 44, 42, 14, 14, 19 and 30 passed) |
| The local stack after every run | 197 migrations before and after; 0 attempt rows; neither the T7 nor this migration's objects left behind |
| Function bodies after the migration (the committed LF bytes, local replay) | `md5(prosrc)`: free order `2f78e112de43dc8a3683cbab390ebd82`, guard `bdbc8622278e2172318551539464c3d7`, insert guard `5ca6c5e003e04da528a0e6fe0656ca8a` (before: `e42dae439d20e6e6a6cefc6ba9ff5e3e`, `9b5eeead86b333830d3d1f86223103f9`, `25ef49919903c682de4692ff45f97cd5`); all three SECURITY DEFINER with an empty `search_path`; owners and ACLs unchanged |
| Concurrency (a scratch copy of the card runner on the disposable stack; the second source database a clone with T7 and this migration) | C43: passed, 70 assertions; every waiting leg waited on the advisory lock of the reference. The whole runner: 43 scenarios passed, 1,442 assertions; after the review fix (the source clone rebuilt with the corrected migration) 43 scenarios passed, 1,443 assertions, C43 again 70 (the timed lock-order stress C13 counts between 274 and 276 assertions from run to run) |
| Edge function suite (`node --test supabase/functions/pos-card-charge/test/*.test.mjs`) | 244 passed |
| Cinematic migration pin (`node --test supabase/tests/support/cinematic_001b_migration_wrapper.test.mjs`) | 38 passed |
| POS: `dart format --output=none --set-exit-if-changed` on the five changed Dart files | 0 changed (after one format of the test file) |
| `flutter analyze` in `apps/pos` and in `packages/l10n` | No issues found (both) |
| The seven `provider_card_*` test files | 225 passed |
| The whole POS suite (`flutter test` in `apps/pos`) | 5,787 passed, 27 skipped, 0 failed |
| `flutter test` in `packages/l10n` | 95 passed |
| Guardrails: `check_l10n.dart`, `check_no_float_money.sh`, `check_secrets.sh`, `check_no_hardcoded_strings.sh`; `git diff --check` | all exit 0 |

### 7.5 Not validated

- A full `supabase db reset` replay with the migration in its place in the sequence. CI's database job does that.
- How the provider's report or back office names one exact card request, and whether it states that no commit remains
  pending. This is an owner-procedure item that depends on the provider's documented semantics.
- No hosted call and no device run.
- The changed Arabic and Hebrew texts have not been reviewed by a native speaker.

### 7.6 The hosted application (prepared; not approved)

0. **Preconditions.** T7's migration `20261205120000` is applied first, under its own approval (**D-073** point 4 as
   amended). This branch's independent review and CI have passed.
1. **PRE (read immediately before, direct reads).** The hosted ledger as last accepted, with `20261205120000` and
   without `20261205130000`; the column `charge_evidence_at` absent; `md5(prosrc)` of `app.card_attempt_free_order`
   `e42dae439d20e6e6a6cefc6ba9ff5e3e`, of `app.card_attempts_guard` `9b5eeead86b333830d3d1f86223103f9` and of
   `app.card_attempts_insert_guard` `25ef49919903c682de4692ff45f97cd5`, with their owners and ACLs recorded; no LIVE attempt (`mode = 'live'`: 0 rows) and no attempt with a
   `confirmation_reference`; payments disabled. Any difference stops the application with nothing sent.
2. **The application.** Exactly this one migration, from its committed LF bytes (SHA-256
   `999898f4722384b55e0a13589a047979cac158a37e7d998bdbdc1f68d1045bce`), nothing else.
3. **POST.** One more ledger row, version `20261205130000`; the column present (`timestamp with time zone`, nullable,
   no default) and NULL on every row; `md5(prosrc)` `2f78e112de43dc8a3683cbab390ebd82` (free order),
   `bdbc8622278e2172318551539464c3d7` (guard) and `5ca6c5e003e04da528a0e6fe0656ca8a` (insert guard), all three SECURITY DEFINER with an
   empty `search_path`, owners and ACLs
   equal to the PRE read; no other change to the card family. A difference stops every later step and is reported.
4. **After it.** No function deployment is needed. The POS changes of this branch may then merge, under the owner's
   approval. The migration is forward-only: a defect needs a new, reviewed migration.

### 7.7 Merge order and gates

1. Independent review (Codex) of the T3 change: two findings, both fixed; the second review of the fix reported no material findings (section 7.3).
2. Owner approval to push this branch and open its pull request; then every applicable CI check.
3. The pull requests it builds on merge first (#414, #420, #421, #419); this branch then takes `main` in by a merge
   commit (the cinematic pin list and the decision log keep every entry) and CI runs again.
4. The hosted application of section 7.6, under its own exact owner approval, after T7's migration.
5. Owner approval of the merge. The POS changes then reach the signed release build.
