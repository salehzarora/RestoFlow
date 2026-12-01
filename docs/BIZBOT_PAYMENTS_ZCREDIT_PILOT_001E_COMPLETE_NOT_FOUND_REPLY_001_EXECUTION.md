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
