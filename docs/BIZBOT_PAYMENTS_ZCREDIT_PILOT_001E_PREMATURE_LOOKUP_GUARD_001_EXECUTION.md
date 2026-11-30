# BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-PREMATURE-LOOKUP-GUARD-001 — execution packet: `status` makes no provider lookup for a still-`sent` attempt before its start deadline

Work ID: `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-PREMATURE-LOOKUP-GUARD-001`, a bounded local correction of the card-present
Edge adapter of [BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_EXECUTION.md) (umbrella
[BIZBOT-PAYMENTS-ZCREDIT-PILOT-001](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001.md)). It records **DECISION D-070**, the next
verified free ID. Controlling contract: [API_CONTRACT](API_CONTRACT.md) §4.55.4, §4.55.5 and §4.55.10 as amended by
**D-070**. Sections 1 to 6 are the pre-code record of the policy and the scope; §7 onwards are added by a later commit
of this branch.

## 1. Authorization and boundary

- Command-room decision "ZC-PREMATURE-LOOKUP-CORRECTION-014" of 2026-11-30: the incident finding of the phase-1 TEST
  session of 2026-11-29 is accepted as the basis of a narrowly scoped implementation correction, and this Work ID is
  approved for **local implementation on a fresh isolated branch**. It is not a merge, deployment or TEST approval.
- Local only: no push, PR, merge, hosted action, deployment, migration, secret or configuration change, provider
  request, terminal or test-card use, APK build, and no change of the provider profile. Payments stay OFF.
- In scope: the `status` action of the handler, the directly affected tests, and the corresponding contract and
  decision documentation. Out of scope: every other action, the reply reader, the classifiers, the code lists, SQL,
  the POS, and any mapping of provider codes.
- The historical TEST attempt of 2026-11-29 stays held and `test_closed`; nothing here reads or changes it.

## 2. Source anchor (preflight 2026-11-30, read-only)

| Item | Value |
|---|---|
| Branch | `fix/BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-PREMATURE-LOOKUP-GUARD-001-status-guard` (local, no upstream) |
| Base | `main` at `7f26c6642ce5c0863cf723a5207461b6fef80d1e` (the remote `main` at the preflight) |
| The deployed function's source pin | `6814560fe158bde714937f06823d2caa706927ad`, an ancestor of the base (9 commits later) |
| `supabase/functions/pos-card-charge/` at the pin and at the base | the same tree, `8dfce6859e91babde91914b09c0b1e08951c4196` (37 files, every blob equal) |
| Commits after the pin that touch the function, `docs/API_CONTRACT.md`, `docs/DECISIONS.md` or `supabase/config.toml` | none |
| Open pull requests | one, #414 (POS customer suggestions); it touches no file of this unit |
| Other unmerged remote branches touching the function or the two documents | two superseded 001D branches of 2026-10-26 |
| CI form of the function's suite | `node --test supabase/functions/pos-card-charge/test/*.test.mjs` from the repository root |
| The suite on the base | 190 tests, 190 pass |

The correction is therefore written against exactly the source the deployed function was built from.

## 3. The policy (DECISION D-070)

**Why.** `start` answers within a short window while its one commit goes on for the whole terminal interaction, and
the POS polls `status` meanwhile. Until now each such poll made a provider lookup, also for an attempt that was still
`sent` before its start deadline. Two existing SQL rules then meet: a lookup anomaly moves a `sent` row to `unknown`,
and a commit reply finishes only a still-`sent` row. A lookup answered while the terminal is still waiting can so take
the attempt out of `sent` and shut the commit's own reply out — an approval included. What the provider answers to a
lookup of an attempt still in progress is not documented (**Q-048**).

**The rule.** In `status`, after the context proof, the adapter read, the scope check and the envelope validation, and
after the existing answers for a resolved, an approved and a non-provider-bound attempt:

| Stored state | `start_deadline_passed` in the adapter read | Answer |
|---|---|---|
| `sent` | exactly `false` | the verified stored envelope; no provider lookup, no `card_attempt_finish`, no stamp, no poll count; every source and role |
| `sent` | absent, or not a boolean | `unavailable` (503); no provider request |
| `sent` | `true` | unchanged: poll cap, minimum interval, own records servable, one lookup, the lookup finish |
| `unknown`, `released` | any | unchanged |
| approved, declined, or any state with a `resolution` | any | unchanged: the envelope (answered before the guard) |

**Placement.** The guard stands before the poll cap, the minimum interval and the configuration check. Inside the
window no provider call is made, so those checks have nothing to bound: the answer does not depend on the poll count,
the stamps, the function's configuration or the wire profile. The SQL re-validation of the attempt's own configuration
records inside `card_attempt_adapter_read` is unchanged and answers first.

**The evidence.** `start_deadline_passed` is computed by `app.card_attempt_adapter_read` on the database clock
(`start_deadline_at <= clock_timestamp()`), and the claim sets the deadline 120 seconds after the row is inserted.
The function reads no clock of its own for this rule.

**Unchanged.** `start` (the master flag gates it, and only it), `release`, `free_order`; the reply reader, both
classifiers, the code lists and the wire profile; SQL and migrations; the POS. No flag gates `status`. Nothing is
mapped for status 900, return code -50008 or a form of the currency member.

## 4. Exact files

| File | Change |
|---|---|
| `supabase/functions/pos-card-charge/handler.mjs` | the guard in `status` (one block; no other line) |
| `supabase/functions/pos-card-charge/CONTRACT.md` | the `status` paragraph |
| `supabase/functions/pos-card-charge/test/premature_lookup_guard.test.mjs` | new: the guard's own cases |
| `supabase/functions/pos-card-charge/test/status.test.mjs` | the one affected expectation (a `sent` attempt before its deadline was looked up; it now answers its envelope) and the file's head comment |
| `supabase/functions/pos-card-charge/test/zcredit_profile.test.mjs` | one added test: the guard with the wired candidate's vendor names (the one test file that may import the candidate) |
| `docs/API_CONTRACT.md` | §4.55.4 (one clause), §4.55.5 (the in-flight window; the gating sentence), §4.55.10 (the adapter read's row) |
| `docs/DECISIONS.md` | the changelog line and **D-070** |
| `docs/BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_EXECUTION.md` | the `status` row of §4.2 and the `status.test.mjs` row of §10, each marked as amended |
| this packet | new |

No other file changes: no migration, no SQL test, no configuration, no CI file, no application code.

## 5. Test plan (scripted RPC tests, not PostgreSQL runs)

The suite's world is a scripted fake PostgREST and a scripted fake provider; every unscripted call fails the suite.

| Case of the decision | Where |
|---|---|
| `sent` before the deadline: automatic and operator status, every role, TEST and LIVE: no provider lookup, no finish, no poll mutation | `premature_lookup_guard.test.mjs` (the first two tests); `status.test.mjs` (the amended test) |
| `sent` after the deadline: the existing recovery route, the poll cap and the minimum interval | `premature_lookup_guard.test.mjs`; `status.test.mjs` (the dying-worker recovery, unchanged) |
| Missing or malformed deadline evidence: no provider request | `premature_lookup_guard.test.mjs` |
| A delayed approval while several status requests occur | `premature_lookup_guard.test.mjs` (one attempt over its life, against a script of the three SQL rules of §6) |
| A delayed decline; a commit that times out; a worker that ends first | `premature_lookup_guard.test.mjs` |
| Overlapping status requests | `premature_lookup_guard.test.mjs` |
| Flag OFF: no new start, recovery still available | `premature_lookup_guard.test.mjs`; `status.test.mjs` (the kill-switch test, unchanged) |
| Wrong scope, invalid session, invalid envelope, final and resolved attempts | `premature_lookup_guard.test.mjs`; `status.test.mjs` (unchanged) |
| Unchanged essential-field validation | `premature_lookup_guard.test.mjs`; `zcredit_profile.test.mjs` (the added test); every existing lookup test, unchanged |
| `release` and `free_order` unchanged | `premature_lookup_guard.test.mjs`; `release.test.mjs` and `free_order.test.mjs`, unchanged |
| The guard's place in the source; no flag in `status`, `release` or `free_order` | `premature_lookup_guard.test.mjs` (the last test) |

One existing expectation changes and none is removed: the `status.test.mjs` test that looked a `sent` attempt up
"before and after its deadline" keeps its after-deadline, `unknown` and `released` cases and now expects the stored
envelope before the deadline. The new tests fail on the base handler where they pin the guard (run in a scratch copy
of the base; the result is in §7).

## 6. SQL: the existing rules this unit rests on (no change)

| Rule | Where |
|---|---|
| The claim stamps `start_deadline_at` 120 seconds after the insert | `app.card_attempt_claim` (the 001D ledger migration) |
| The adapter read returns `start_deadline_at` and `start_deadline_passed` (database clock) | `app.card_attempt_adapter_read` (the 001D ledger migration) |
| A commit reply finishes only a still-`sent` row | `app.card_attempt_finish` (the 001E drop-evidence migration): the early return for `p_source = 'commit'` and a state other than `sent` |
| A lookup anomaly moves a `sent` row to `unknown` and sets `charge_may_exist` | `app.card_attempt_finish`: the apply step |
| A `sent` row past its start deadline with no conclusive outcome is `unknown` | `app.card_attempt_finish`: before the apply step |

These rules are proven by the existing pgTAP suites of 001D and of the drop-evidence correction. This unit changes
none of them and adds no SQL test.
