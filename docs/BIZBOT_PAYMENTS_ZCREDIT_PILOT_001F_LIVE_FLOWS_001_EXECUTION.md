# BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001 — execution record: the POS manager free of a held LIVE card attempt

Work ID: `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001` (accepted by the command-room decision
"LIVE-ENGINEERING-EXECUTION-036" of 2026-12-05, §3, relayed by the owner; a local record outside Git). No backlog row
is added to [IMPLEMENTATION_CHECKLIST](IMPLEMENTATION_CHECKLIST.md) here. This record covers the POS part (T4). The
server proposal for the anomaly / no-charge gap (T3) is a separate, stacked change that needs its own review and
approval before publication.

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
- **Anomalies.** An attempt whose provider reply could not be read (`out_of_contract`) can still not be freed. That gap
  is the T3 proposal: a server change that needs specific review and approval (decision 036 §3).

## 6. Remaining gates

1. Owner approval to push this branch and open its pull request.
2. Independent review (Codex) and the required CI checks.
3. Owner approval of the merge.
4. The signed release build (Work ID `BIZBOT-ANDROID-RELEASE-V84`) after this merge (decision 036 §5).
