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

## 7. Results (local; the code and the tests are those of `1384230f`; the commits after it change this packet only)

The consoles, tools and result files behind this section are in the unit's review package, outside Git.

### 7.1 Commits and source identity

| Item | Value |
|---|---|
| Commits (local, no upstream; nothing is pushed) | `fb86554d76c1129b630da293db37fc50fe6b3c8c` — the documentation before code (**D-070**, the contract lines, §1 to §6 of this packet); `1384230f66d6df4178b97ed8b6298f2b6ac7208d` — the guard, `CONTRACT.md` and the tests; `5105ba1e289a556519b741e5fcc348b922546ea8` — §7 to §9 of this packet; and the commit that adds the whole POS suite's run to §7.2 and §8 — this packet only |
| `supabase/functions/pos-card-charge/` at `1384230f` | tree `0c542960c4327bb32354094efc2ca6b185831440`: the base's 37 files and the new test file |
| `handler.mjs` | blob `95ca0a1db519d4191d043bff5a67b0c21e2620da` → `e89af436d0f979e3b38003270352e2cca5951af2`; 16 lines added and 4 removed: the head comment (one added clause, re-wrapped) and the guard block |
| Scope | the changed paths are exactly §4's nine; inside the function folder only `handler.mjs`, `CONTRACT.md` and three files of `test/` differ from the base; nothing under `supabase/migrations`, `supabase/tests`, `supabase/config.toml`, `.github/` or an application folder changed |
| Line endings | every committed blob is LF |

### 7.2 Suites and focused checks

Every run was started from the repository root in CI's form, with Node v22.14.0 (CI pins Node 24 through
`storefront/.nvmrc`).

| Run | Result |
|---|---|
| The function's suite on the base (`7f26c664`) | 190 tests, 190 pass |
| The base's tests with the guard added to the handler | 190 tests, 189 pass, 1 fail: the `status.test.mjs` expectation that pinned the lookup of a `sent` attempt before its deadline — the one existing expectation this unit changes |
| RED: the branch's three test files laid over a scratch export of the base (`supabase/` and `.github/`), after a control run of the base's own tests there (190 of 190) | 205 tests, 192 pass, 13 fail: the 11 tests of the new file that pin the guard, the amended `status.test.mjs` test and the added `zcredit_profile.test.mjs` test. The 3 tests of the new file that pin unchanged behaviour (the recovery lookup from the deadline on; `unknown`, `released`, final and resolved attempts; `release` and `free_order`) pass on the base too |
| The function's suite at `1384230f` | 205 tests, 205 pass |
| The same suite under Deno 2.9.8, on an export of `1384230f`, by the isolated recipe of the earlier GR-30 runs (the same pinned executable and base image, no network) | 205 passed, 0 failed (18 test files) |
| A focused mutation check of the guard, on a scratch export of `1384230f`: 18 mutants, each valid code, each run against the whole suite — no guard; the window test inverted; the window answering `unavailable`; the fail-closed line removed, answering the envelope, or reading the evidence as "not passed" or by truthiness; the recovery lookup removed; the guard widened to `unknown` and `released`; narrowed to automatic polls, to cashiers or to TEST attempts; moved after the poll cap, after the cadence, after the configuration check, or before the resolved and approved answers; the master flag gating `status`; `release` guarded too | 18 killed, each by at least one behaviour test (the source-order pin is never the only one); the suite is 205 of 205 again afterwards |
| `dart test packages/data_remote` at `1384230f` (its static card test reads `handler.mjs`) | 177 tests, all passed |
| `flutter test apps/pos/test/card_charge_transport_composition_test.dart` at `1384230f` (the POS test that loads the real handler) | 11 tests, all passed |
| `flutter test apps/pos`, the whole POS app suite in CI's form, at `5105ba1e` (the same code and tests as `1384230f`) | 5743 passed, 27 skipped, none failed |
| `bash tools/check_secrets.sh` and `bash tools/check_no_float_money.sh` at `1384230f` | exit 0 and exit 0 |

No pin of the function's static guard (`test/static_guard.test.mjs`) or of the Dart static card test needed a change.

### 7.3 The local end-to-end scenario

One scenario, run twice on a disposable local Supabase stack — the database, PostgREST and the gateway on the loopback
address; the 195 migrations of the base byte for byte, plus the one later migration of the open pull request #414,
which that stack already held — seeded with the repository's shared synthetic card fixture (the fixture prefix of
`supabase/tests/bizbot_zcredit_001e_drop_evidence_test.sql`, the pilot revision switched to TEST and one terminal
bound): once with the base's handler as the control, and once with this branch's handler.

- **Real in both runs:** the handler as `index.ts` builds it (the wired profile candidate and the function's own timing
  constants); the gateway and PostgREST; every card RPC — the context proof with a caller JWT, and the service-only
  claim, adapter read and finish; the database's own rules.
- **A stand-in in both runs:** the provider, inside the test process. It holds the commit and answers it with an
  approval only after three status requests (two automatic, one an operator's), and it answers every lookup with a
  reply made for this run: a listed pre-authorization status, the first time beside a currency member the reader
  refuses. Those lookup replies are an assumption of the control; they are not replies a provider sent.

| | Control: the base's handler | This branch's handler |
|---|---|---|
| `start` (TEST, 8.00 ILS) | `sent` | `sent` |
| The three status requests before the approval | `unknown`, `unknown`, `unknown` | `sent`, `sent`, `sent` |
| Requests the provider stand-in received | 1 commit and 3 lookups, the first lookup before the approval | 1 commit and no lookup |
| The status request after the approval | `unknown` (`test_unknown`) | `approved` (`test_approved`) |
| The attempt row | `unknown`; anomaly code `preauthorization`; `charge_may_exist` true; return code -50008; status code 900; no approval type; it left `sent` 3.091 s after its creation, the start deadline 116.908 s ahead | `approved`; no anomaly code; `charge_may_exist` false; return code 0; the approval type stored; no lookup stamp; poll count 0; it left `sent` 8.161 s after its creation, when the approval arrived |
| Private events the run added | one `security.card_provider_field_dropped` with the tokens `provider_currency` / `format` / `lookup` | none |
| Tenant audit rows of card attempts | 0 | 0 |

The control's row ends with the state, the anomaly code, the charge flag, the return code and the status code of the
row of 2026-11-29 and with the same dropped-field tokens, and the approval is discarded. With the guard the same
approval concludes the attempt as an approved TEST attempt, with no anomaly code and no dropped-field event. A local
judge checked 27 statements over the two runs; all are as expected. Among them: the rules that the TEST session's
PRE / POST comparison (local records outside Git) applies to a new TEST attempt and to new private events — its stop
rule for an anomaly code or a charge risk and its stop rule for a `security.*` event both fire on the control, and
none of them fires on this branch's run.

## 8. NOT VALIDATED here

- Hosted behaviour: nothing was deployed, and nothing hosted was read or written. No provider request, no terminal,
  no card.
- Linux CI: no CI run exists for this branch (nothing is pushed). CI runs the function's suite under Node 24; the local
  runs used Node v22.14.0 and one isolated Deno 2.9.8 run.
- The other suites of the `validate` job and the `db-tests` job were not run: the branch changes no Dart file and no
  SQL. Of the Dart and Flutter suites, the two that read or load the handler were run whole: `packages/data_remote` and
  the POS app suite (§7.2).
- The Supabase Edge runtime: the handler ran under Node and under Deno, not inside the Edge runtime.
- The provider's side. The end-to-end run's provider is a stand-in, and its lookup replies are made for the control.
  What the provider answers to a lookup of an attempt still in progress, or to a lookup after the deadline of an
  attempt without a card, is not known (**Q-048**); the question is being put to the provider's support.
- The commit's reply to a real approval on the TEST terminal: not yet observed.
- The TEST session's own PRE / POST comparison was not run on the local scenario (it needs a whole session's captures);
  the local judge applied its rules for a new TEST attempt and for new private events to the run's row and events.

## 9. Remaining gates (none is approved by this record)

1. The command room's acceptance of this unit's review package.
2. Publication: a push of this branch, a pull request to `main` with CI on it, and the merge — by the process of
   [AGENT_WORKFLOW](AGENT_WORKFLOW.md), each with the human owner's approval.
3. Deployment of `pos-card-charge` from the exact merged commit, under its own owner approval, by the pilot's accepted
   function-deploy procedure ([DEPLOYMENT](DEPLOYMENT.md) §18.3 and the deployment records of the track, outside Git),
   with a run of this suite on the exact deploy commit as its runtime evidence
   ([TESTING_STRATEGY](TESTING_STRATEGY.md)). The function alone: no migration, no secret or configuration change, no
   provider-profile change and no APK. Its rollback is a redeploy of the previous function source (the base's tree
   `8dfce6859e91babde91914b09c0b1e08951c4196`); neither direction changes data.
4. After the deployment: the operational follow-ups of the 2026-11-29 session, and a new physical TEST only under its
   own authorization.
5. **Q-048** stays Open until the provider's answer is recorded. A mapping of any provider code is a separate change,
   bound to that evidence.

Payments stay OFF throughout.
