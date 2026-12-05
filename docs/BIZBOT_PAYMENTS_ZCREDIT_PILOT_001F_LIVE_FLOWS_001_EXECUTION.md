# BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001 — execution record: the POS manager free of a held LIVE card attempt

Work ID: `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001` (accepted by the command-room decision
"LIVE-ENGINEERING-EXECUTION-036" of 2026-12-05, §3, relayed by the owner; a local record outside Git). No backlog row
is added to [IMPLEMENTATION_CHECKLIST](IMPLEMENTATION_CHECKLIST.md) here. Sections 1–6 cover the POS part (T4).
Section 7 covers the server proposal for the anomaly / no-charge gap (T3, **D-074**, PROPOSED): a separate commit
stacked on the POS commit, which needs its own review and approval before publication or application.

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

- **The start window.** The server's free does not check the attempt's start deadline (120 s after the claim). An
  attempt can turn `unknown` before that deadline when the commit exchange fails, and the terminal may still finish a
  charge then. A lookup at that moment can find nothing yet. The POS cannot see the deadline. Until either the T7 fix
  (unknown attempts held until their start deadline) is deployed or the T3 proposal is applied, the run sheet must
  forbid this free until the payment window has closed. The note for `confirmation_required` already says so. A free
  given too early is not silent: a later approval becomes `orphan_approved`, which blocks the shift close and goes to
  the operator's refund.
- **Anomalies.** Under the merged contract, an attempt whose provider reply could not be read (`out_of_contract`) can
  still not be freed. That gap is the T3 proposal (section 7): a server change that needs specific review and approval
  (decision 036 §3).

## 6. Remaining gates

1. Owner approval to push this branch and open its pull request.
2. Independent review (Codex) and the required CI checks.
3. Owner approval of the merge.
4. The signed release build (Work ID `BIZBOT-ANDROID-RELEASE-V84`) after this merge (decision 036 §5).

## 7. The no-charge free proposal (T3; **D-074**, PROPOSED)

**Status: PROPOSED.** This is one commit stacked on the POS commit, on the branch
`feat/BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001-no-charge-proposal`. Decision 036 §3: "Any new financial
resolution contract or hosted migration requires specific review and approval before publication or application."
Nothing in this section is published, merged or applied. The rule itself is **D-074** in [DECISIONS](DECISIONS.md).

### 7.1 The change

| File | Change |
|---|---|
| `supabase/migrations/20261205130000_bizbot_zcredit_001f_live_flows_no_charge_001.sql` (new) | re-emits `app.card_attempt_free_order` and `app.card_attempts_guard` with CREATE OR REPLACE (signatures, owners and ACLs kept); each body is the `20261104141959` body plus only the blocks marked D-074; no table, constraint, index, policy or grant changes, and no row is written |
| `supabase/tests/bizbot_zcredit_001f_live_flows_no_charge_test.sql` (new) | 28 pgTAP assertions (NC-01 to NC-28) on the shared ZC001D fixture, copied verbatim |
| `supabase/tests/support/cinematic_001b_migration_contract.mjs`, `cinematic_001b_migration_wrapper.test.mjs` | the reviewed-migration pin extended by this file (name and raw-byte SHA-256 `02392ba1…`), as for every earlier successor |
| `apps/pos/lib/src/data/provider_card_free.dart`, `apps/pos/lib/src/widgets/provider_card_payment_view.dart`, `apps/pos/lib/src/state/provider_card_controller.dart` (comments) | the free is also offered for an `out_of_contract` anomaly, in the reconciliation view |
| `apps/pos/test/provider_card_free_order_test.dart`, `apps/pos/test/support/provider_card_fakes.dart` | 12 new tests (34 in the file); the fake Edge emulates either the proposed server (`noChargeFree`) or the merged one |
| [DECISIONS](DECISIONS.md) **D-074**, [API_CONTRACT](API_CONTRACT.md) §4.55.5 and §4.55.6, [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.4, [RUNBOOKS](RUNBOOKS.md) §8 | the proposed rule, marked PROPOSED and not in force in each place |

### 7.2 Decision 036 §3, requirement by requirement

| Requirement | How the proposal meets it (pgTAP case) |
|---|---|
| Authenticated manager authority | the unchanged role-first proof in the Edge and in the body; a cashier is refused `permission_denied` with no attempt detail (NC-08) |
| Documented provider evidence | one of the two provider sources, a sanitized reference and a reason (NC-09) |
| Evidence bound to the exact attempt and transaction | the evidence is stamped on that attempt's row in the same write; a reference another attempt carries is refused, case-insensitively, under an advisory lock (NC-15, NC-16); the provider must have been asked about this attempt's own transaction (its stored status key) after the attempt left `sent` (NC-17, NC-18) |
| Never infer no charge from `not_found` or a timeout | no lookup result frees anything; only the manager's evidence does, and `not_found` stays non-concluding (**D-071** point 4) |
| No duplicate charging or payment recording | refused while the terminal could still start the charge (before the start deadline, NC-05); a later approval is never recorded in-app: it becomes `orphan_approved` (`order_freed`) for the operator's void or refund (NC-22) |
| History and auditable resolution evidence | the state is unchanged, the anomaly code is kept, the free stamp and the evidence stay on the row, and one `card_attempt.order_freed` carries `anomaly_code` (NC-10, NC-11); the owner projection is unchanged (NC-13) |
| Refuse contradictory evidence and unresolved uncertainty | a stored authorization number, voucher number or deposit id, the stored success return code 0, an approving or open provider class, and each of the six other anomaly codes are refused `charge_may_exist` (NC-21); the ledger guard refuses the same at the table (NC-25 to NC-28) |
| Ordinary shift closure only after a safe resolution | the freed attempt no longer blocks the close (NC-12); a later anomaly blocks it again (NC-23) |
| No direct table edits, no forced shift closure | the free runs only through the existing service-only RPC behind the Edge proof; a direct write of the free stamp under a broken predicate raises 42501 (NC-26), and a bare clearing of `charge_may_exist` is a silent no-op (NC-25) |

### 7.3 Results (local, 2026-12-05)

The SQL runs used the disposable local stack (197 migrations, no attempt rows). Each test file ran twice inside one
transaction that it rolls back: once as it stands, once after the migration.

| Check | Result |
|---|---|
| The new pgTAP file, after the migration | 28 of 28 passed |
| RED: the same file without the migration | 11 passed, 17 failed |
| RED: the same file against the first draft (no success-return-code rule) | 26 passed, 2 failed (NC-21, NC-26) |
| The nine existing card pgTAP files, without and with the migration | identical results, all passing: claim identity 397, field rules 343, lifecycle and retention 244, recording recovery 273, regression 177, schema and ACL 139, test isolation 140, 001E drop evidence 91, 001G filter coverage 29 |
| The local stack after every run | 197 migrations before and after; 0 attempt rows |
| Edge function suite (`node --test supabase/functions/pos-card-charge/test/*.test.mjs`) | 237 passed |
| Cinematic migration pin (`node --test supabase/tests/support/cinematic_001b_migration_wrapper.test.mjs`) | before the pin: 20 of 38 failed (`Unexpected migration sequence after the #379 target`); after it: 38 passed |
| RED (POS): the new free-order test file against the POS commit | 25 passed, 9 failed (exactly the D-074 tests) |
| POS, from the repository root as CI runs it: `flutter pub get --offline --enforce-lockfile`, then `dart format --output=none --set-exit-if-changed` on the five changed Dart files | 0 changed |
| `git diff --check` | clean |
| `dart analyze .` (after `dart pub get` in `tools/print_bridge`, as CI's analyze job) | No issues found |
| The eight focused card test files (`provider_card_*`, `card_charge_transport_composition_test.dart`) | 235 passed |
| The whole POS suite (`flutter test apps/pos`) | 5,777 passed, 27 skipped |
| Guardrails: `check_l10n.dart`, `check_no_hardcoded_strings.sh`, `check_no_float_money.sh`, `check_secrets.sh` | all OK |

### 7.4 Not validated

- The card concurrency runner (`supabase/tests/support/run_bizbot_zcredit_001d_concurrency.mjs`), which races
  `free_order` against other writers. It accepts only one local stack that is not used by a standing rule, or CI. CI
  runs it after the push.
- A full `supabase db reset` replay with the migration in its place in the sequence. CI's database job does that.
- How the provider's report or back office names one exact attempt (which reference the manager records). This is an
  owner-procedure item.
- No hosted call and no device run.

### 7.5 Merge order and gates

1. Review of this proposal by Codex and the command room ("specific review and approval").
2. Owner approval to push this branch (it carries the POS commit as well) and open its pull request; then CI.
3. The merge should not come before the approval of the hosted application. Once merged, the POS offers the free for
   an `out_of_contract` anomaly; a server without the migration refuses it `charge_may_exist`. That refusal is a note
   and changes nothing, so it is safe, but the action does not work until the migration is applied.
4. A separate owner approval of the hosted migration application, with ledger checks before and after.
5. Another branch that adds a migration first (for example the release branch's `20261126170723`) or another decision
   entry (**D-073** on the timing branch) means a rebase here: the pin and the decision log keep both entries.
