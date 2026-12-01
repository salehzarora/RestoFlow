# BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-COMPLETE-NOT-FOUND-REPLY-001 — execution packet: the provider's complete not-found reply

Work ID: `BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-COMPLETE-NOT-FOUND-REPLY-001`, a bounded correction of the card-present
Edge adapter of [BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_EXECUTION.md). It records
**DECISION D-072**, the next verified free ID. Controlling contract: [API_CONTRACT](API_CONTRACT.md) §4.55.5 as amended
by **D-072**. Sections 1 to 5 are the pre-code record of the policy and the scope; §6 onwards are added by a later
commit of this branch.

## 1. Authorization and boundary

- Command-room decision "ZC-COMPLETE-NOT-FOUND-CORRECTION-022" of 2026-12-01 (relayed by the owner; a local record
  outside Git), §2: approves this Work ID and the focused correction; within the exact confirmed not-found signature
  only, accept the absent amount or the canonical JSON numeric zeros `0`, `0.0` and `0.00`; no string, negative zero,
  exponent, non-zero amount or contradicting allowlisted field; neither the sentinel currency nor the sentinel amount
  is forwarded to SQL; every financial safeguard kept; `not_found` stays non-concluding; no speculative mapping of
  -50015, 342 or other status-900 replies; profile pins, documentation and tests updated; the complete function suite
  must pass; no migration, APK change or unrelated refactor.
- §3: implementation, publication and CI proceed subject to the owner's explicit push, merge and deployment approvals;
  no further general command-room review when the approved scope and the tests pass. One function deployment is
  prepared separately (payments OFF, the retention gate, both historical TEST attempts preserved, the deployed
  artifact as the rollback target).
- Not in scope: SQL, migrations, grants, the handler, the POS, the APK, polling or timing behaviour (decision 022 §4),
  any other reply reading.

## 2. Source anchor

Branch `fix/BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-COMPLETE-NOT-FOUND-REPLY-001-complete-not-found` from `main` at
`0caf0a33d5e2b9a8a73c68cf1f6c9aefa9a97a21` (the merge of #416, **D-071**; function tree
`d63e0b7a3fd82223b31104b06d11bf264cf9ec6b`, the tree of the function deployed as version 10). The deployment guard's
pins of the candidate at that commit: version `zcredit-ws-pinpad-candidate-2`, source
`fe14b5358a6ab1ffec9d7db41fccb1a77cdf25b1883baf00620452d98eb59bb0`, whole
`634992c71963a55944c9d68b84ab4b5921cf0520b93850d3c4add46bfcd43111`, recovery
`5d7f8986575d9e6541a3ebdad75f50f8ea9907e8438411274d83129045be0b61`.

## 3. The policy (DECISION D-072)

1. `codes.lookup_not_found_reply` may name one more member, `provider_amount`: a non-empty, duplicate-free list of
   strings drawn from exactly `"0"`, `"0.0"` and `"0.00"`, for an amount member that accepts a JSON number. Anything
   else, and any other optional member, refuses the profile.
2. With it, the reply's amount member is absent (the absent rule of **D-058** point 10: no member, JSON null or blank
   text) or exactly one of the named tokens as a JSON number token. Every other condition of **D-071** G1 stays.
3. The not-found outcome forwards only the error flag, the return code and the status, with the class `not_found`; the
   zero currency and the zero amount are sentinels of the shape and never reach `card_attempt_finish`; no dropped-field
   token is written for them.
4. The wired candidate names all three zeros; its version becomes `zcredit-ws-pinpad-candidate-3`.
5. A profile without the member reads every reply as **D-071** does. Every near miss — a string, a negative zero, an
   exponent, a third fraction digit, another spelling, a non-zero amount, a zero amount beside a contradicting member or
   a changed code — is classified exactly as before.

## 4. Exact files

| File | Change |
|---|---|
| `supabase/functions/pos-card-charge/lib/provider/engine.mjs` | the optional member in the validator; the match in `isNotFoundReply`; the forwarded codes in `lookupOutcome` |
| `supabase/functions/pos-card-charge/lib/provider/zcredit_profile.mjs` | the three zeros in the not-found reply; the version |
| `supabase/functions/pos-card-charge/CONTRACT.md` | the not-found paragraph |
| `supabase/functions/pos-card-charge/test/zcredit_profile.test.mjs` | the literal profile, the version, the guard's pins (the version example moves to `-4`; three D-072 incompatible changes added), the module's literal allowlist, the near-miss list (the zero amount moves out of it), two D-072 tests, the complete reply in the handler test |
| `supabase/functions/pos-card-charge/test/complete_not_found_reply.test.mjs` | new: the schema of the member, the match, the differential against **D-071** alone, the never-enumerated reply |
| `docs/DECISIONS.md`, `docs/API_CONTRACT.md`, `docs/OPEN_QUESTIONS.md`, `docs/BIZBOT_PAYMENTS_ZCREDIT_PILOT_001E_W1_PROFILE_CANDIDATE_001_EXECUTION.md`, this packet | the decision and its references |

## 5. Test plan

- The function's suite in CI's form: `node --test supabase/functions/pos-card-charge/test/*.test.mjs` from the
  repository root, on a line-feed export of the commit; every test passes.
- RED: the new and changed tests fail on the source of `0caf0a33` (the unchanged engine and profile), so they test the
  change and not the fixture.
- Literal expectations only: no test takes the engine's own reader or classifier as its oracle; the differential test
  compares two profiles through the same engine and is anchored by literal cases.

## 6. Results (local; the code and the tests are those of `ea6776e3`; the commit after it changes this packet only)

### 6.1 Commits and source identity

| Commit | What |
|---|---|
| `5df3d4d9435b8beae6a8d8ef2ebd4c5771cd3c89` | docs first: D-072, API_CONTRACT §4.55.5, Q-048, the W1 packet note, this packet §1-5 |
| `ea6776e3bafbe051820fd2c7d654abf53c31d4f2` | the engine, the profile, CONTRACT.md and the tests |

| Path | `0caf0a33` | `ea6776e3` |
|---|---|---|
| function tree `supabase/functions/pos-card-charge` | `d63e0b7a3fd82223b31104b06d11bf264cf9ec6b` | `dde85746b3f93221f5c841fb8cd0b14fd5baf39e` |
| `lib/provider/engine.mjs` | `9b7bbbe069d4f4ec51bd79b607054f13603262f4` | `4abebf216b0703b31b87d5cac567132c21bccc39` |
| `lib/provider/zcredit_profile.mjs` | `009101038d55f0faffc3d17fe530b2eb03c0ead2` | `d0e9ed5a06a62e688e98da5aab9f4402488dff66` |
| `test/zcredit_profile.test.mjs` | `248d0d57177b06894c76f93e40013c50172a9d70` | `556a1d8824c88abb65700376629014c0b72055d0` |
| `test/complete_not_found_reply.test.mjs` | (none) | `7c027647968cb810e7da813c1279929d17348e7f` |

The deployment guard's new pins of the candidate: version `zcredit-ws-pinpad-candidate-3`, source
`1e6cdacc66d42d8093a7bfc3c4dd17a8abf19e0cf7942dfbf5171019be6ce92b`, whole
`6a87878579b3a0d6ff485e64027d2465c717ffee30fc450f644a5d998ed59df9`, recovery
`a7a2e9a1d570f305c7f8b9156d1032df3e95b5d00a82fd59917ef4a5b52bbd4e` (the recovery projection moved: an incompatible
change under the W1 packet §8). The same helpers as the test, run on the module of `0caf0a33`, give back its pins
exactly.

### 6.2 Suites

- CI's form (`node --test supabase/functions/pos-card-charge/test/*.test.mjs` from the root of a line-feed export of
  `ea6776e3` holding `supabase/` and `.github/`): **237 of 237 pass** (Node 22.14.0). At `0caf0a33`: 228 of 228.
- RED (the same export with the engine and the profile of `0caf0a33`): 6 of 231 fail - the new test file (its D-072
  profile is refused by the old validator, so it cannot load), the candidate's literal profile, the complete reply's
  acceptance, the handler's complete-reply case, the guard's pins and the module's literal allowlist. The near-miss
  tests pass there too, as they must: they prove "as before".

## 7. NOT VALIDATED here

- The function under the Deno runtime of the platform and its bundle (the deployment's own checks do that).
- A real provider reply: every reply in the tests is synthetic.
- The hosted deployment, the identity baseline after it, and any physical TEST.

## 8. Remaining gates (none is approved by this record)

The owner's explicit approvals, each on its own: the push and the pull request; the merge after CI; the one function
deployment (payments OFF, the retention gate, both historical TEST attempts preserved, the deployed artifact as the
rollback target), after which the TEST identity baseline is established anew.
