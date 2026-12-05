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
