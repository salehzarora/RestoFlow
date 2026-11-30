# BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-PROVIDER-RECOVERY-SEMANTICS-001 — execution packet: the provider's confirmed lookup semantics, and the pre-deadline hold of `status` for `released`

Work ID: `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-PROVIDER-RECOVERY-SEMANTICS-001`, a bounded local correction of the
card-present Edge adapter of [BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_EXECUTION.md)
(umbrella [BIZBOT-PAYMENTS-ZCREDIT-PILOT-001](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001.md)). It records **DECISION D-071**, the
next verified free ID. Controlling contract: [API_CONTRACT](API_CONTRACT.md) §4.55.4, §4.55.5, §4.55.6 and §4.55.10 as
amended by **D-071**. Sections 1 to 6 are the pre-code record of the policy and the scope; §7 onwards are added by a
later commit of this branch.

## 1. Authorization and boundary

- Command-room decision "ZC-GUARD-DEPLOYMENT-AND-PROVIDER-RECOVERY-016" of 2026-11-30, §2: the gap assessment of the
  function against the provider's answer of 2026-11-30 is accepted as the basis of this separate, focused
  implementation unit, with the requirements G1, G2 and G3 (§3 below) and these limits: no approved or declined result
  from a cancellation; no clearing of an existing charge risk or anomaly history without authorized conclusive
  evidence; the strict approval amount and currency validation preserved; the complete reader-to-SQL outcome validated
  with focused local cases, contradictory responses, malformed fields and the actual persistence of dropped-field
  events included; no migration, APK change or unrelated refactor; and a limitation of the SQL contract reported before
  any change of it.
- Command-room decision "ZC-CONSOLIDATED-DEPLOYMENT-017" of 2026-11-30, §2: decision 016 is amended so that the
  implementation begins at once, without waiting for a guard-only deployment, on an isolated branch that preserves the
  merged correction of pull request #415 (**D-070**); every technical requirement of decision 016 stays; the result is
  focused validation and one implementation review package. Its §3 orders one later deployment that carries both
  corrections, after this unit is reviewed, published and merged with the mandatory CI passing.
- Local only: no push, pull request, merge, hosted action, deployment, migration, SQL change, secret or configuration
  change, provider request, terminal or test-card use, and no APK build. Payments stay OFF.
- In scope: the engine's lookup classification and the closed schema of its wire profile; the wired candidate's code
  data; the `status` guard's condition; the directly affected tests; the corresponding contract and decision
  documentation. Out of scope: SQL and migrations; the POS; the reply reader's field rules; the commit and release
  classifications; `start`, `release` and `free_order`; any mapping beyond the two confirmed replies; a declined
  transaction's status reply (**Q-048**).
- The historical TEST attempt of 2026-11-29 stays held and `test_closed`, and the unpaid order of that session stays
  unchanged; nothing here reads or changes either. The provider clarification goes on in parallel (decision 017 §4).

## 2. Source anchor (preflight 2026-11-30, read-only)

| Item | Value |
|---|---|
| Branch | `fix/BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-PROVIDER-RECOVERY-SEMANTICS-001-lookup-semantics` (local, no upstream) |
| Base | `main` at `a59f89fd3ce5045ed4a0675f4683b4f129099c46`, the merge of pull request #415 (**D-070**); the remote `main` at the preflight |
| `supabase/functions/pos-card-charge/` at the base | tree `0c542960c4327bb32354094efc2ca6b185831440` (38 files), the reviewed tree that decision 016 names |
| The function as deployed | still the source before #415: the guard deployment of 2026-11-30 stopped with nothing changed (decision 017 §1) |
| Open pull requests | one, #414 (a draft); none of its 11 files is a file of this unit |
| CI form of the function's suite | `node --test supabase/functions/pos-card-charge/test/*.test.mjs` from the repository root |
| The suite on the base | 205 tests at the same code ([the D-070 packet](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_PREMATURE_LOOKUP_GUARD_001_EXECUTION.md) §7.2); re-run in §7 |

## 3. The policy (DECISION D-071)

**Why.** The provider confirmed on 2026-11-30 (relayed by the owner; a local record outside Git) that the not-found
status reply is `{"HasError":true,"ReturnCode":-80,"StatusCode":0,"CurrencyTypeCode":0}`, that `HasError` true with
`StatusCode` 900 is an incomplete PIN-pad attempt and not a J5 authorization, that `HasError` false with 900 is an open
J5, and that no status query may be made while `CommitFullTransaction` is in progress. At the base the first reply is
the `out_of_contract` anomaly with a dropped-currency event, the second the `preauthorization` anomaly — both store
"a charge may exist" — and a `released` attempt is looked up at once although its commit may still be open.

**Two optional schema entries.** `codes.lookup_not_found_reply` (four members: the error flag exactly `true`; the
return code, status and currency member each one canonical integer token as a string; refused unless canonical, the
return code within the return-code shape, the tokens in no return list, no status list and no currency mapping, and
each member mapped and accepting the token's JSON type) and `codes.preauthorization_incomplete_on_error` (a
duplicate-free list of the profile's own pre-authorization statuses). Without them a profile behaves exactly as before.
The wired candidate takes `{error_flag: true, provider_return_code: "-80", provider_status_code: "0",
provider_currency: "0"}` and `["900"]` and the version `zcredit-ws-pinpad-candidate-2`.

**G1 — the not-found reply** (a readable lookup reply: a 2xx JSON object).

| The reply | Outcome sent to `card_attempt_finish` |
|---|---|
| The error flag the JSON boolean `true`; return code, status and currency member each exactly the profile's JSON number token; every other allowlisted member read in that mode absent (no member, JSON `null` or blank text — **D-058** point 10; a TEST attempt's discarded members stay unread, **D-057** point 8); members outside the allowlist never read | `not_found` with `error_flag`, `provider_return_code`, `provider_status_code` and the class `not_found`; no `dropped_fields`, no currency |
| Any near miss: another value, spelling or JSON type of one of the four tokens; the flag `false`, absent or not a boolean; an absent status or currency member; one more allowlisted member present | exactly as at the base: the **D-063** precedence, its unreadable members as `dropped_fields` (**D-062**) |

**G2 — the incomplete PIN-pad attempt** (inside the existing pre-authorization branch of the lookup classification).

| The reply, with a status of the incomplete-on-error list | Outcome |
|---|---|
| No failing essential field; the error flag exactly `true`; no approval type; no phone-authorization request; no tip above zero; no success or duplicate return code (a readable amount and a mapped currency may stand beside it) | `not_found` with the readable codes and the class `error` |
| The error flag `false` (the open J5) or absent | unchanged: the `preauthorization` anomaly |
| An unreadable essential field — the zero currency member among them | unchanged: `out_of_contract` |
| An approval type of any kind, a phone-authorization request, a tip above zero, a success or duplicate return code | unchanged: the `preauthorization` anomaly |
| A status of the pre-authorization list outside the incomplete-on-error list (901–904 for the candidate) | unchanged |

`not_found` is the existing lookup outcome that concludes nothing and says what the provider reports — that no
authorization exists; `pending` would say that the transaction is still in progress, `failed` that the provider
reported nothing.

**G3 — `released` is held like `sent`** (the `status` action, after the existing answers for a resolved, an approved
and a non-provider-bound attempt).

| Stored state | `start_deadline_passed` in the adapter read | Answer |
|---|---|---|
| `sent` or `released` | exactly `false` | the verified stored envelope; no provider lookup, no `card_attempt_finish`, no stamp, no poll count; every source and role |
| `sent` or `released` | absent, or not a boolean | `unavailable` (503); no provider request |
| `sent` or `released` | `true` | unchanged: poll cap, minimum interval, own records servable, one lookup, the lookup finish |
| `unknown` | any | unchanged |
| approved, declined, or any state with a `resolution` | any | unchanged: the envelope (answered before the guard) |

SQL moves a row to `released` only from `sent` and only before its start deadline, so a released attempt before its
deadline is exactly one whose one commit may still be open at the provider.

**Unchanged.** SQL, migrations, grants and tables; the POS and the APK; the reply reader's field rules (**D-058** point
10, **D-062**, **D-063**, **D-064**); the commit and release classifications; the amount and currency checks of an
approval; the candidate's not-found and pending lists (still empty); `start`, `release` and `free_order`.

**Known limits of the exact recognition.** Recognition is by the confirmed shapes only. A not-found reply that also
carries another allowlisted member (for example a zero `TransactionSum`), or an incomplete attempt's reply that carries
the zero currency member, stays fail-closed exactly as at the base, until the provider's complete replies are known and
a later decision covers them. Decision 016 forbids generalizing the zero currency beyond the not-found shape.

## 4. Exact files

| File | Change |
|---|---|
| `supabase/functions/pos-card-charge/lib/provider/engine.mjs` | the two optional schema entries (validation and normalization); `isNotFoundReply` and `lookupOutcome` (G1); the incomplete-attempt rule inside the pre-authorization branch of `classifyLookup` (G2); the provider's `lookup` answers through `lookupOutcome`; comments |
| `supabase/functions/pos-card-charge/lib/provider/zcredit_profile.mjs` | the version, the two code entries and one header paragraph |
| `supabase/functions/pos-card-charge/handler.mjs` | the condition of the `status` guard (`sent` or `released`) and its comment |
| `supabase/functions/pos-card-charge/CONTRACT.md` | the `status`, replies and gates paragraphs |
| `supabase/functions/pos-card-charge/test/provider_recovery_semantics.test.mjs` | new: G1, G2 and G3 on the synthetic profile |
| `supabase/functions/pos-card-charge/test/zcredit_profile.test.mjs` | the schema expectations, the deployment-guard pins and mutation lists, the literal allowlist, four reply tests and one handler test with the candidate's vendor names, one comment |
| `supabase/functions/pos-card-charge/test/premature_lookup_guard.test.mjs` | the head comment; `released` leaves the test of attempts looked up whatever their deadline evidence; the master-flag test's released case is past its deadline |
| `supabase/functions/pos-card-charge/test/status.test.mjs` | the head comment; the provider-bound-states test (a released attempt past its deadline; the hold before it for `sent` and `released`) |
| `supabase/functions/pos-card-charge/test/lookup_status_policy.test.mjs` | the D-063 handler test reads its released attempt past the deadline |
| `docs/API_CONTRACT.md` | §4.55.4 (one clause), §4.55.5 (the window, the fail-closed sentence, the lookup set, the **D-063** note, the anomaly list, the **D-071** outcomes, the gating sentence), §4.55.6 (one clause), §4.55.10 (the adapter read's row) |
| `docs/DECISIONS.md` | the changelog line and **D-071** |
| `docs/BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_EXECUTION.md` | the `status` row of §4.2 and the `status.test.mjs` row of §10, each marked as amended |
| `docs/BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_W1_PROFILE_CANDIDATE_001_EXECUTION.md` | one dated **D-071** note (the codes and §8) |
| `docs/OPEN_QUESTIONS.md` | one dated note on **Q-048** (partly answered; still Open) |
| this packet | new |

No other file changes: no migration, no SQL test, no configuration, no CI file, no application code.

## 5. Test plan (scripted RPC tests; the database in §7's end-to-end run)

| Case of the decision | Where |
|---|---|
| G1: the exact reply is `not_found` with its codes, no anomaly and no dropped field, TEST and LIVE; non-allowlisted members and absent allowlisted ones do not change it | `zcredit_profile.test.mjs` (the candidate, literal); `provider_recovery_semantics.test.mjs` |
| G1: every near miss — the four tokens' other values, spellings and JSON types, the flag `false` or absent, an absent status or currency, one more allowlisted member — is classified as at the base | `zcredit_profile.test.mjs` (25 literal cases, both modes); `provider_recovery_semantics.test.mjs` (a differential over 48 replies, both modes) |
| G1: listed not-found, pending, approved and declined replies keep their outcomes; the reply is never enumerated | `provider_recovery_semantics.test.mjs` |
| The schema: both entries optional; each refused shape refused; the closed codes object | `provider_recovery_semantics.test.mjs`; `zcredit_profile.test.mjs` (the candidate's data) |
| G2: 900 with the flag `true` and nothing contradicting is `not_found` (class `error`) | `zcredit_profile.test.mjs`; `provider_recovery_semantics.test.mjs` |
| G2: the open J5 (flag `false`), the flag absent, contradictory evidence, malformed fields (the zero currency included) and 901–904 keep their results | `zcredit_profile.test.mjs`; `provider_recovery_semantics.test.mjs` (differential and literal) |
| G3: `released` before its deadline — every source, role and mode; missing or malformed evidence fails closed; nothing of the lookup path decides inside the window; from the deadline on as before (cap and cadence); resolved attempts; `unknown` unchanged; one attempt's life with the release itself unchanged | `provider_recovery_semantics.test.mjs`; `status.test.mjs` and `premature_lookup_guard.test.mjs` (amended) |
| The reader-to-finish path with the wired candidate, G3 included | `zcredit_profile.test.mjs` (the handler test) |
| The deployment guard: new pins; the two entries move the recovery projection (incompatible) | `zcredit_profile.test.mjs` |
| The guard's place in the source | `provider_recovery_semantics.test.mjs` (the last test); `premature_lookup_guard.test.mjs` (unchanged source test) |
| Reader to SQL: G1, G2 and their contradictory and malformed neighbours, the persistence of dropped-field events, G3 | the local end-to-end run on a disposable local stack (§7) |

Four existing tests change, and none is removed: the D-070 tests that looked a `released` attempt up whatever its
deadline evidence (`premature_lookup_guard.test.mjs`, two tests), the provider-bound-states test of `status.test.mjs`
and the D-063 handler test of `lookup_status_policy.test.mjs` now read a released attempt past its deadline where they
expect a lookup. The schema and guard tests of `zcredit_profile.test.mjs` take the new data and pins. The new tests
fail on the base where they pin a change (run in a scratch copy of the base; the result is in §7).

## 6. SQL: the existing rules this unit rests on (no change)

| Rule | Where |
|---|---|
| A `not_found` lookup leaves the state as it is, except that a `sent` row past its start deadline becomes `unknown` | `app.card_attempt_finish` (the 001E drop-evidence migration): the lookup branch and the step before the apply |
| A `not_found` lookup never changes `provider_anomaly_code` or `charge_may_exist` and approves or declines nothing | `app.card_attempt_finish`: the apply step |
| Every lookup finish stamps `last_lookup_at` and counts an automatic poll | `app.card_attempt_finish` |
| The readable return code, status and return class are stored; a currency must match `^[A-Z]{3}$` | `app.card_attempt_finish`: the field rules |
| Each `dropped_fields` entry writes one `security.card_provider_field_dropped` event and sets the essential flag | `app.card_attempt_finish` (the drop-evidence migration) |
| A release moves only a `sent` row before its start deadline to `released` | `app.card_attempt_finish`: the release branch |
| The adapter read returns `start_deadline_passed` for every state (database clock) | `app.card_attempt_adapter_read` (the 001D ledger migration) |

The existing contract represents the confirmed semantics: `not_found` already concludes nothing and touches neither
the anomaly code nor the charge risk. No SQL change is needed, and none is made. These rules are proven by the existing
pgTAP suites of 001D and of the drop-evidence correction and, for this unit's replies, by the end-to-end run of §7.

## 7. Results (local; the code and the tests are those of `3f3b5b03`; the commit after it changes this packet only)

The consoles, tools and result files behind this section are in the unit's review package, outside Git.

### 7.1 Commits and source identity

| Item | Value |
|---|---|
| Commits (local, no upstream; nothing is pushed) | `cd88c428eed4549179f80d5c2e6bfe8b38404380` — the documentation before code (**D-071**, the contract lines, §1 to §6 of this packet, the dated notes); `3f3b5b0308ba25b572d49c21f0642f9a46e90d35` — the correction, `CONTRACT.md` and the tests; and the commit that adds §7 to §9 — this packet only |
| `supabase/functions/pos-card-charge/` at `3f3b5b03` | tree `d63e0b7a3fd82223b31104b06d11bf264cf9ec6b`: the base's 38 files and the new test file |
| `handler.mjs` | blob `e89af436d0f979e3b38003270352e2cca5951af2` → `4f7944aea78a21c47a199a5cc8e17d54b277e3da`; 5 lines added and 2 removed: the guard's condition and its comment |
| `lib/provider/engine.mjs` | blob `54a7dee46c444931aa2e8d83e23ba58d3e71a072` → `9b7bbbe069d4f4ec51bd79b607054f13603262f4`; 122 lines added and 8 removed |
| `lib/provider/zcredit_profile.mjs` | blob `e7e6623bf8868f9acd7b8abe6e99ff5a3884ea28` → `009101038d55f0faffc3d17fe530b2eb03c0ead2`; version `zcredit-ws-pinpad-candidate-2`; the deployment guard's pins: source `fe14b5358a6ab1ffec9d7db41fccb1a77cdf25b1883baf00620452d98eb59bb0`, whole `634992c71963a55944c9d68b84ab4b5921cf0520b93850d3c4add46bfcd43111`, recovery `5d7f8986575d9e6541a3ebdad75f50f8ea9907e8438411274d83129045be0b61`, credential members unchanged (`password`, `terminal_number`); the same tool reproduces the base's pins |
| Scope | the changed paths are exactly §4's fifteen; nothing under `supabase/migrations`, `supabase/tests`, `supabase/config.toml`, `.github/` or an application or package folder changed |
| Line endings | every committed blob of the changed paths is LF |

### 7.2 Suites and focused checks

Every run of the function's suite was started from the repository root (or a scratch export's root) in CI's form.

| Run | Result |
|---|---|
| The function's suite on the base (`a59f89fd`), in a scratch export of `supabase/` and `.github/` | 205 tests, 205 pass |
| RED: the fix commit's five changed or new test files laid over that export, on the base's code | 211 tests, 203 pass, 8 fail: the new file (it cannot load on the base: the engine there exports neither `lookupOutcome` nor `isNotFoundReply`), the amended provider-bound-states test of `status.test.mjs` (G3), and of `zcredit_profile.test.mjs` the schema test, the deployment-guard pins, the literal allowlist and the three tests that pin the provider's replies (the G1 reply, the G2 reply and the handler test). The near-miss and fail-closed tests pass on the base too: they pin behaviour that does not change |
| The function's suite at `3f3b5b03`, Node v22.14.0 | 228 tests, 228 pass |
| The same suite, Node v24.22.1 (CI pins Node 24 through `storefront/.nvmrc`) | 228 tests, 228 pass |
| The same suite under Deno 2.9.8, on an export of `3f3b5b03`, by the isolated recipe of the earlier GR-30 runs (the same pinned executable and base image, no network) | 228 passed, 0 failed (19 test files) |
| A focused mutation check on a scratch export of `3f3b5b03`: 30 mutants, each valid code, each run against the whole suite — G3 removed, widened to `unknown`, replacing the D-070 hold, holding a released attempt for ever, or answering its missing evidence with the envelope; G1 removed, ignoring further members, accepting a string token, reading the flag by truthiness, keeping the dropped-currency token, concluding `pending`, or reading a TEST attempt's discarded members; the schema without its mapped-currency, status-list, accepted-type or subset check; G2 accepting an absent flag, ignoring the flag, the approval type, the phone request, the tip or the success / duplicate code, applying to every pre-authorization status, decided before the essential-field check, or concluding `pending`, the class `not_found` or `failed`; the candidate listing 901, naming no not-found reply, or keeping the previous version | 30 killed, 29 by at least one behaviour test; the one killed only by the schema, deployment-guard and literal-allowlist tests is the version-only mutant, which changes no behaviour. The suite is 228 of 228 again afterwards. One equivalent mutant was not run: the not-found shape's own check that the only dropped field is the currency member (under the shape it always is) |
| `dart test packages/data_remote` at `3f3b5b03` (its static card test reads `handler.mjs`) | 177 tests, all passed |
| `flutter test apps/pos/test/card_charge_transport_composition_test.dart` at `3f3b5b03` (the POS test that loads the real handler) | 11 tests, all passed |
| `flutter test apps/pos`, the whole POS app suite in CI's form, at `3f3b5b03` | 5743 passed, 27 skipped, none failed |
| `bash tools/check_secrets.sh` and `bash tools/check_no_float_money.sh` at `3f3b5b03` | exit 0 and exit 0 |
| Characters the branch adds | no invisible or direction-control character |

No pin of the function's static guard (`test/static_guard.test.mjs`) or of the Dart static card test needed a change.

### 7.3 The local end-to-end scenarios

Ten scenarios, run twice on a disposable local Supabase stack — the database, PostgREST and the gateway on the loopback
address; the 195 migrations of the base byte for byte, plus the one later migration of the open draft pull request
#414, which that stack already held — seeded with the repository's shared synthetic card fixture (as in the D-070
unit's run): once with the base's function as the control, and once with the fix commit's function.

- **Real in both runs:** the handler as `index.ts` builds it (the wired profile candidate and the function's own timing
  constants); the gateway and PostgREST; every card RPC — the context proof with a caller JWT, and the service-only
  claim, adapter read, release mark and finish; the database's own rules, the dropped-field events included.
- **A stand-in in both runs:** the provider, inside the test process. It answers every commit with the provider's
  described cancellation (`HasError` true, `ReturnCode` -50008) — at once, so the attempt is `unknown`, or, for R1,
  only after the status requests — and every lookup with the reply named for that attempt. The replies are synthetic
  renderings of the shapes the provider described and of their neighbours; none is a reply a provider sent.

| Scenario (the stand-in's lookup reply) | Control: the base's function | This branch's function |
|---|---|---|
| R1 — released while its commit is held; three status requests before the start deadline, one after it | lookups at 3.1 s and 6.7 s, while the commit was still open (it answered at 14.1 s), and at 125.0 s; the row `released`, `out_of_contract`, the charge risk, one dropped-currency event; two automatic polls counted | no lookup before the deadline (the three requests answered the stored `released` envelope); one lookup at 125.1 s; the row `released`, no anomaly, no charge risk, codes -80 / 0 / class `not_found`, no dropped field, no poll counted; the commit's late answer not applied |
| L1 — the not-found reply | `unknown`, `out_of_contract`, the charge risk, a dropped-currency event | `unknown`, no anomaly, no charge risk, -80 / 0 / `not_found`, no event |
| L2 — status 900 with `HasError` true | `unknown`, `preauthorization`, the charge risk | `unknown`, no anomaly, no charge risk, -50008 / 900 / `error` |
| L3 — status 900 with `HasError` false (the open J5) | `preauthorization`, the charge risk | the same row |
| L4 — 900, `HasError` true and an approval type | `preauthorization`, the charge risk, the type stored | the same row |
| L5 — 900, `HasError` true and the zero currency member | `out_of_contract`, the charge risk, a dropped-currency event | the same row and event |
| L6 — the not-found reply and a zero amount | `out_of_contract`, the charge risk, a dropped-currency event | the same row and event |
| L7 — the not-found reply with the return code as a string | `out_of_contract`, the charge risk, dropped return-code and currency events | the same row and events |
| L8 — the open J5, then the not-found reply | the second reply turns the anomaly into `out_of_contract`, with a dropped-currency event | the anomaly (`preauthorization`) and the charge risk stay; codes -80 / 0 / `not_found`; no event |
| L9 — the open J5, then 900 with `HasError` true | `preauthorization` again | the anomaly and the charge risk stay; codes -50008 / 900 / `error` |

In both runs: ten TEST attempts of 8.00 ILS, none approved, declined or resolved; no tenant audit row of a card
attempt; no private event other than the dropped-field events. A local judge checked 53 statements over the two runs;
all hold. The database was reset after the last run; the stack and Docker Desktop were stopped afterwards.

## 8. NOT VALIDATED here

- Hosted behaviour: nothing was deployed, and nothing hosted was read or written. No provider request, no terminal,
  no card.
- Linux CI: no CI run exists for this branch (nothing is pushed).
- The other suites of the `validate` job and the `db-tests` job were not run: the branch changes no Dart file and no
  SQL. Of the Dart and Flutter suites, `packages/data_remote` and the POS app suite — the two that read or load the
  handler — were run whole (§7.2).
- The Supabase Edge runtime: the handler ran under Node and under Deno, not inside the Edge runtime.
- The provider's side: the end-to-end run's provider is a stand-in, and its replies are renderings of the described
  shapes. Whether the provider's real not-found reply or incomplete-attempt reply carries further members (a
  `TransactionSum`, for example) or the zero currency member is not known; such a reply stays fail-closed (§3). A
  declined transaction's status reply is not known (**Q-048**).
- A real lookup of the historical TEST attempt: not made, and not authorized.

## 9. Remaining gates (none is approved by this record)

1. The command room's acceptance of this unit's review package.
2. Publication: a push of this branch, a pull request to `main` with the mandatory CI passing, and the merge — by the
   process of [AGENT_WORKFLOW](AGENT_WORKFLOW.md), each with the human owner's approval.
3. One deployment of `pos-card-charge` carrying both corrections (**D-070** and **D-071**), from the exact merged
   commit, by the accepted route, as decision 017 §3 orders: a fresh token scoped to the exact project with
   `edge_functions_read` and `edge_functions_write`, the owner's permission selection verified before the approval is
   consumed and never by an attempted write; only the other permissions the route needs; the rollback artifact pinned
   to the function as actually deployed at that time; fresh execution folders; one consolidated owner approval. The
   profile change is an incompatible one under the W1 profile-candidate packet §8: at the deployment no attempt may be
   `sent`, `unknown` or `released` without a resolution ([DEPLOYMENT](DEPLOYMENT.md) §18.5).
4. After the confirmed deployment: the new TEST identity baseline, and the session identity pins updated once against
   it; a new physical TEST only under its own authorization.
5. **Q-048** stays Open; the provider's complete replies and a declined transaction's reply are asked for in parallel.

Payments stay OFF throughout.
