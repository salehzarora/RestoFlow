# BIZBOT-PAYMENTS-ZCREDIT-DEMO-001 — isolated BIZBOT demonstration scope for one authorized LIVE card attempt (execution packet)

Work ID: `BIZBOT-PAYMENTS-ZCREDIT-DEMO-CONTRACT-001` (the documentation contract — the only approved Work ID of this family; the follow-up Work IDs of §12 are proposals).
Decision: **DECISION D-080** — **APPROVED BY OWNER FOR THE ARCHITECTURE CONTRACT ONLY** (the owner's decision of 2026-12-16). Not implemented or operationally active. Payments remain OFF. No migration exists.
Open questions: **Q-058** (mandatory before the first real LIVE attempt) and **Q-059**, both **Open**; **Q-048**, **Q-049** and **Q-052** keep their status.
Base of this packet: `origin/main` `5ca34720` (2026-12-16).
Evidence (outside git): the owner's instructions of 2026-12-15 and 2026-12-16, the owner's decision of 2026-12-16 on **D-080**, the command-room review of 2026-12-16, the second independent review of the same day and the two later command-room reviews of that day, kept unchanged in the owner's local decision archive. None is attached to this repository.

This packet records the approval status, the proof plan and the gates of the demo scope. It contains **no**
credential, terminal number, PIN-pad identifier, serial, card number, provider payload, tenant or device
identifier, merchant detail or personal data, and never will. `<DEMO_ORG>`, `<DEMO_RESTAURANT>`,
`<DEMO_BRANCH>`, `<DEMO_TILL>`, `<DEMO_BINDING>`, `<DEMO_ORDER>` and `<GO_REF>` stand for private values.

It redefines no rule. The rules are owned by the documents of §3, and this packet cites them by section
and by rule name. **Nothing in this packet has been implemented, tested or run.** Every test, scenario and
proof below is a plan for a future disposable local database, under its own ticket and approval.

## 1. Status and approvals on record

| Item | Status |
|---|---|
| Design A, with a local simulation as the first proof stage | Approved by the owner as the architectural direction, for the documentation stage only (2026-12-15) |
| This documentation — the documents of §3 | Approved to prepare (2026-12-15 and 2026-12-16), and one focused correction pass after the second review (2026-12-16). Committed and published for review on 2026-12-16, after the review of the corrected draft. It is merged only on the owner's separate approval |
| The review positions N-1 to N-8 (§4) | Review recommendations, incorporated in this draft as design text. The owner's record of 2026-12-15 accepts all eight for the documentation stage. That record is a local one outside Git and is not attached. The owner's decision of 2026-12-16 on **D-080** approves all eight as incorporated, at the level of the architectural design only. No record approves implementing any of them |
| The revised stop boundary (N-2; §9.4 item 1) | Restated by the owner's record of 2026-12-16 as design text only: the fence F-1 to F-5, at its two specified positions. The owner's decision of 2026-12-16 on **D-080** approves that boundary at the level of the architectural design only. Implementing it is not approved: no change to the claim is approved |
| The earlier addendum to the proposal | CHANGES REQUESTED by the command-room review of 2026-12-16. Its corrections are incorporated here (§13.1 to §13.3) |
| The first documentation draft | CHANGES REQUESTED by the second independent review of 2026-12-16: two blockers, three major findings and minor notes. Its corrections are incorporated here (§13.4 and §13.5). The corrected draft went back to review (the next row) |
| The corrected documentation | APPROVE, for the documentation only, by two command-room reviews of 2026-12-16: of the corrected draft, and of the published documentation. Both are local records outside Git, and neither is attached. Neither authorizes an implementation, a merge or a payment |
| A change to `app.card_attempt_claim` or to any other executable code; SQL; a migration; a test; a build | **Not approved** |
| Hosted access, a credential, a provider call, a device action, a deployment, LIVE | **Not approved** |
| **D-080** | **APPROVED BY OWNER FOR THE ARCHITECTURE CONTRACT ONLY.** Not implemented or operationally active. Payments remain OFF. Set by the owner's decision of 2026-12-16, a local record outside Git that is not attached |
| An external gate of §11 | **None is cleared** — not by a review of this draft, not by the owner's approval of the architecture contract, and not by this packet. **Q-058** stays a stop before the first real LIVE attempt |
| A real demonstration payment | **Not authorized.** It needs every gate of §11 and a separate written owner authorization, issued after the non-charging preparation and naming the actual binding row and order (§11, X10 and X13) |
| The historical TEST investigation | Closed. Its records and holds are preserved unchanged, and this work does not reopen it |

**The owner's decision of 2026-12-16.** It approves the corrected architectural design of the documents of
§3, BIZBOT's isolated demo scope and the review recommendations incorporated in the design — N-1 to N-8,
with the boundary of N-2 — at the level of the architectural design only. It approves no implementation and
no operation, clears no gate of §11, answers neither **Q-058** nor **Q-059**, and authorizes none of the
follow-up Work IDs of §12: each stays proposed and not authorized. The design is approved as it is written
here: what these documents name as not adopted, as a residual or as unverified stays so. §13 is kept as the
record of the reviews that came before the decision: where §13 says that **D-080** stays PROPOSED, that a
choice is the review's, or that none is approved, it describes the documentation before this decision.

Owner-reported on 2026-12-15: a merchant account now exists for BIZBOT's own business, and the first
planned payment is an independent BIZBOT demonstration, separate from the pilot tenant. No agent verified
that report. It implies no merchant, provider, accounting or LIVE clearance.

## 2. Scope and non-goals

**The design, once implemented under later approvals, would allow:** one isolated demo scope — one
organization, restaurant and branch, pinned privately — in LIVE mode only; one card attempt per written
owner authorization; one exact integer ILS amount between 1 and 5 000 minor units; a window of at most
120 minutes; one designated till, one designated terminal binding and one designated order; and one
handover rule that serializes every writer of the operator revision in both scopes. The ceiling and the
maximum window are limits on a future authorization. They grant no specific amount and no session.

**It does not include, and nothing here proposes:**

- a TEST mode in the demo scope, a third scope or a generic table of scopes;
- website, kiosk, Storefront, web-order or general restaurant payments;
- a change to the Edge function, the POS, the Dashboard, a vocabulary or a column of the attempt ledger;
- any write to the pilot tenant's financial, customer or kitchen records;
- reuse of the pilot tenant's pairing or credential, or a credential shared between merchants;
- the removal of a CHECK, or opening the pilot scope to other tenants;
- an automatic second charge, an invented resolution, or a closure used to settle an outcome;
- any access to, or change of, the historical TEST records and their holds.

## 3. Document map

| Topic | Owning document |
|---|---|
| The decision, its alternatives and its residuals | [DECISIONS](DECISIONS.md) **D-080**, with dated notes in **D-051** point 1, **D-053** point 6, **D-060** point 2 and **D-075** (point 4, one alternative, residuals ii and vi) |
| Scopes; the global lock, its order and fresh state (L1–L7); a new revision row (W-I, W-0, W-A to W-J); the setters and their answers; the fence (F-1 to F-5) and the admission trigger (G-0 to G-9); the authorization reference; approvers and the terminal rules (T-1 to T-9); open outcomes and the environment rules (E-1 to E-8); the closure; answers by state; the RPC surface | [API_CONTRACT](API_CONTRACT.md) §4.55.11, points 1 to 12 |
| The pin table; the revision store's new columns, constraints and index; the ledger's third trigger; the demo binding | [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.4, §8.5, §8.7 and §8.8 |
| Isolation and identifier confidentiality; the mandatory test list | [SECURITY_AND_THREAT_MODEL](SECURITY_AND_THREAT_MODEL.md) §12 and T-024 (18 assertions) |
| The hosted order with the two phases of the session ticket, migration PRE / POST, the drain bound, the route proofs, the flag as the last start control, the handover sequence, the interruption table, the three stops, configuration, the demo comparison interval and rollback | [DEPLOYMENT](DEPLOYMENT.md) §18.5 (dated note) and §18.6 |
| The operator's runbook entries | [RUNBOOKS](RUNBOOKS.md) §8 |
| Test lanes | [TESTING_STRATEGY](TESTING_STRATEGY.md) §6 |
| The open questions | [OPEN_QUESTIONS](OPEN_QUESTIONS.md) **Q-058** and **Q-059** |
| The scope guardrail | [MVP_SCOPE](MVP_SCOPE.md) §2.5 and §5 |
| Work IDs | [IMPLEMENTATION_CHECKLIST](IMPLEMENTATION_CHECKLIST.md) |
| The pilot tenant's own packet (unchanged scope, one dated cross-reference) | [BIZBOT_PAYMENTS_ZCREDIT_PILOT_001](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001.md) |

## 4. Review positions N-1 to N-8 and their acceptance boundaries

These are the review's recommendations with the boundary it attached to each, incorporated in this draft
as design text. The owner's record of 2026-12-15 accepts all eight for the documentation stage, and the
record of 2026-12-16 restates N-2 as design text only. The owner's decision of 2026-12-16 on **D-080**
approves all eight as incorporated, the boundary of N-2 included, at the level of the architectural design
only. All three are local records outside Git, and none is attached. None is an approval to implement, and
none clears an external gate.

| # | Position | Acceptance boundary | Written in |
|---|---|---|---|
| N-1 | **Q-058** is answered before the first real LIVE attempt | The answer documents what counts as definitive evidence for this transaction, who may act, the supported resolution path and how a later contradiction is handled. If that path needs new logic, a separate decision and its proof come before LIVE | **D-080** points 11 and 12; **Q-058**; §11 X12 |
| N-2 | The revised stop boundary is accepted for the design, as design text only | Only F-1 to F-5 inside the claim, at the two mode-specific positions. **D-060** is preserved. A new input, a changed check order, a blocking wait or a broader change to the claim reopens the stop | **D-080** point 7; [API_CONTRACT](API_CONTRACT.md) §4.55.11 point 5; §9.4 item 1 |
| N-3 | The existing typed errors are reused | Stale, absent and ineligible inputs are told apart. Unexpected database failures propagate. The provider's and the client's vocabularies are unchanged | **D-080** point 5; §4.55.11 point 4 |
| N-4 | The fence's lock request does not wait | A fresh claim that cannot take the shared lock at once is refused. C57 and C58 confirm it. No wait is introduced to simplify testing | **D-080** points 4 and 7; §4.55.11 points 2 and 5; §8 |
| N-5 | The pilot's existing owner-only direct-insert behaviour is kept for this scope | **D-075** residual (i) and the existing paired-row validation are preserved. The exact-revision guarantee is limited to the application claim path. No application role may insert an attempt. A change of that premise reopens review | **D-080** point 7; §4.55.11 point 5 |
| N-6 | The pilot binding's existing retirement behaviour is kept for this scope | The demo scope's stricter rotation and retirement gates stay mandatory. The original recovery records stay usable for every open attempt — verified in the local proof (§6.7, groups LG and LK) — and operational removal or retargeting is barred | **D-080** points 9 and 11; §4.55.11 points 7 and 8 |
| N-7 | The drain bound is measured and established in the operations ticket | The effective database timeout, and the maximum time from the flag check through the last possible claim, queued requests included. A client timeout or a quiet sample alone is insufficient. Without a defensible drain bound or an equivalent protection, stop before a hosted handover | **D-080** point 12; [DEPLOYMENT](DEPLOYMENT.md) §18.6; §9.4 item 12; §11 |
| N-8 | The first revision is an explicit OFF | No implicit initial revision. Before the pin, an authorized pilot OFF. The authorization, valid-input and integrity checks stay on every OFF | **D-080** point 5; §4.55.11 point 3 (W-0, W-H) |

## 5. Requirement → proof map

Every row is a plan. None is implemented or tested.

**Kind.** **S** — a server guarantee once the migration is applied. **E** — existing server behaviour,
unchanged, to be proven for the demo scope. **O** — an operator procedure. **X** — an external party.
**Cases.** pgTAP groups are those of §7; C*n* is a concurrency scenario of §8; L*x* is a local proof group
of §6.7.

### 5.1 Global control and safe switching

| # | Requirement | Enforced by | Kind | Cases | Expected evidence |
|---|---|---|---|---|---|
| R1 | Revisions of both scopes commit in their own order | The global lock before the draw in every setter (L1–L3). A direct owner write is the trusted-writer exception: its number is drawn before the trigger takes the lock, and W-I is its only ordering backstop | S | C45; pgTAP: a direct row with a held-back number | One enabled latest row. The other setter `conflict`. The low-numbered row 23514 |
| R2 | No scope is switched on over the other scope's enabled row; an ended window still counts | W-A, W-D | S | pgTAP: both directions, and both again after the window ended | Refused each time. Nothing written. The latest revision unchanged |
| R3 | Work in flight is drained and rechecked before a switch | The exclusive lock waits for every claim past its fence (L4); W-B and W-E read open outcomes after the grant | S | C50; pgTAP: each open-outcome case of §4.55.11 point 8 | The ON refused while the outcome is open, and accepted after it ends |
| R4 | A claim that observed an older revision creates no attempt | The fence F-1 to F-5; G-3 and G-9 | S | C48, C49, C57, C59; LE | `card_payments_disabled`. Zero attempts (SQL layer). Zero provider requests (integration layer: LE) |
| R5 | The same holds for pilot and TEST claims: **D-075** residual (ii) is closed for the application claim path | The fence, in every scope and mode | S | C49, C57; C44 leg (e), re-expected | As R4. A direct owner insert is outside it (**D-075** residual i, unchanged) |
| R6 | A stale or repeated OFF is safe | W-0 | S | C47; pgTAP: an OFF replay, after expiry, after the closure, over an open outcome, in the earlier call shape | Each accepted. The latest row OFF. A start refused in both scopes |
| R7 | A stale or repeated ON grants nothing | W-H on the setters; W-F; the unique index | S | C53, C56; pgTAP: the same reference again, a stale and a missing expected revision, an ON in the earlier call shape | One enabled row per reference. `conflict`, `invalid_request` or `precondition_failed`. Nothing written |
| R8 | An ON and an OFF at the same moment end safe | The global lock; W-H | S | C46, C58 | OFF first: the ON is `conflict`. ON first: the OFF follows. The final latest row is OFF. No attempt is admitted after the OFF |
| R9 | A scope is switched only by its own approver; either scope's OFF stops both | The scope approver check (§4.55.11 point 7); the latest-row rule | S | pgTAP: each approver on the other scope's setters, binding, closure and orphan resolution; restricted and revoked memberships. C55: a membership revoked while the call waits. C62: a membership revoked, or the device deactivated, during the credential-reference wait | `permission_denied` per case; a deactivated device, the refusal its first read gives. T-024 items 11 and 18 |
| R10 | The emergency stop does not depend on the database | The master flag, read by `start` before any database read (existing) | E | LE: the flag removed in mid-session | `start` refused. `status` and recording still work |
| R11 | An OFF is never refused for state, and counts as confirmed only after its transaction ends | W-0; L4 | S + O | C47, C52, C58, C60 | The OFF's wait proven from the lock view. Then the revision its own call returned, read back as the latest row. Never identified by its reference alone |
| R12 | Operations work in both directions, and the three stops are told apart | W-A to W-E; [DEPLOYMENT](DEPLOYMENT.md) §18.6 | S + O | C51; LE | Each ON accepted only after the confirmed OFF and the end of the open outcome |

### 5.2 One authorization, one attempt, strict limits

| # | Requirement | Enforced by | Kind | Cases | Expected evidence |
|---|---|---|---|---|---|
| R13 | One written authorization gives one arming | The partial unique index on the normalized reference; W-F | S | pgTAP, LB: a re-arm after a decline, an unknown outcome, an expiry and an OFF with no attempt; through the canonicalizing setter, a case variant, a padded variant and a compatibility-form variant of a spent reference | Refused each time. One enabled row per normalized reference. A committed arming is spent with zero taps |
| R14 | One arming gives one attempt | The **D-075** bound and index (existing); G-2 | E + S | C61; LB, LM | One attempt row at most. After a decline, while the revision is still enabled, a fresh operation with the current order revision is refused with one `live_attempt_cap` denial |
| R15 | Another attempt needs a fresh written authorization | R13 forces a new reference. The link from the reference to the signed document is sealed operator evidence | S + O | None: a new reference without a new signed authorization is a procedure breach the server cannot see | The sealed authorization names the reference. The armed row carries the same reference |
| R16 | The demo scope is LIVE only | CHECK; no mode argument; G-1; T-3 | S | pgTAP: a demo TEST revision, binding and attempt | 23514. Refusal. `ZC075` |
| R17 | The attempt count is present and equal to one | Null-safe CHECK | S | pgTAP: NULL and 2 by direct write | 23514 |
| R18 | The amount is present, between 1 and 5 000 minor units | Null-safe CHECK; the setter | S | pgTAP: NULL, 0, −1 and 5 001 refused; 1 and 5 000 accepted — at the constraint and at the setter, by separate writes | One result per value and per layer (§7.1) |
| R19 | The currency is explicit and ILS | CHECK; the setter checks the order's currency; G-7 | S | pgTAP: NULL, `USD`, `ils`; an order in another currency; an attempt in another currency | Refused at each point |
| R20 | The exact approved amount, apart from the ceiling | Setter: the order total equals the amount. Claim: `amount_mismatch`, `max_live_amount_exceeded`. G-6 | S | §6.5; LF | As §6.5 |
| R21 | A finite approved window | CHECK: at most 120 minutes. W-G and the setter on the database clock. The claim's window checks, F-5 and G-3 | S | pgTAP: past, now, 121 minutes, infinite; exactly 120 accepted. §6.5 | Refusals. No attempt after the end |
| R22 | One designated till and one designated binding | Columns not NULL; the setter; G-4, G-4b; W-J | S | pgTAP, LF, C63: a rebound till, a second till, a NULL designation. G-4b on its own: the disposable direct fixture of C63 (c) | `card_payments_disabled`. No attempt. For G-4b, a control that is admitted |
| R23 | One designated order | Column not NULL; the setter; G-5 | S | LF: another unpaid order of the same total on the same till | `card_payments_disabled`. No attempt |
| R24 | An OFF stays available after expiry and takes no limit from its caller | W-0; the demo OFF has no amount, currency, window or designation argument | S | pgTAP: an OFF after the window end | Accepted. The stored row has NULL amount, currency and designation columns and a non-null, server-set `window_until` (§7.1) |
| R25 | A missing limit is refused at the constraint and at the setter | `IS NOT NULL` per operand, the arm tested `IS TRUE`; the setter refuses before any write | S | pgTAP: each column NULL by direct write; each argument NULL through the setter — separate writes | 23514 at the constraint. `invalid_request` at the setter |
| R26 | A visible Card action proves no allowance | The posture read is advisory (existing). The session's judge reads the allowance directly | E + O | LF: after a decline, the allowance spent, the revision still enabled and its window open, the posture still true; then a fresh operation with the current order revision | Posture true. That start refused with one `live_attempt_cap` denial |

### 5.3 Recovery across environment changes

| # | Requirement | Enforced by | Kind | Cases | Expected evidence |
|---|---|---|---|---|---|
| R27 | A pending lookup needs its own environment and references | E-4 fails closed (existing); E-2 and E-3 are the operator's gates | E + O | LG: an `unknown` attempt, the gateway restarted under the other environment, then restored. Separately: the credential record removed, then restored | `provider_unavailable`. No provider call. The attempt unchanged. After the restore, one eligible lookup under the original identity. Private mismatch events listed as declared deltas |
| R28 | No pending attempt needs the outgoing configuration at a switch | The operator's gate read: zero attempts that need the provider in the outgoing mode, in every organization | O | The gate run with one pending TEST attempt, and with one freed LIVE attempt | The gate stops. Counts only, no identifier |
| R29 | The server refuses to arm over an open outcome, even after an early switch | W-B, W-E; E-1 | S | LG: a pilot TEST attempt `sent`; the production configuration installed; a demo arming | The arming refused `attempt_unresolved`. The TEST attempt completes once the configuration is restored |
| R30 | Every stop leaves recovery available | The existing recovery paths; none reads the revision | E | LE, LH: OFF, flag removed, binding draining, closure — each with an attempt `sent`, `unknown`, and approved but unrecorded | Status, finish, recording and Resume succeed in every case |
| R31 | Credentials stay while required | E-3: additive configuration | O | LG: a record removed while an attempt needs it | `provider_unavailable`. Nothing lost. The restored record resumes |
| R32 | The closure prevents reactivation, deletes nothing and strands nothing | The closure (§4.55.11 point 9); a forward-only migration; append-only stores | S | C55, C62; pgTAP; LH | Recovery completes. An ON refused. An enabled demo row found as the latest: exactly one OFF row and one event appended, atomically with the closure. Already stopped: none appended. The closure record verified in both cases; a repeat writes nothing. Attempts, history and recovery intact. DELETE refused |
| R33 | A persistently inconclusive LIVE attempt keeps its gates | No server exit exists today | S; open: **Q-058** | LK | Every later demo arming refused; a pilot activation refused when it is a demo attempt; the production configuration kept. The answer is **Q-058**'s |

### 5.4 Proof quality

| # | Requirement | Enforced by | Kind | Cases | Expected evidence |
|---|---|---|---|---|---|
| R34 | Never two provider commits for one attempt; the counts are stated per scenario | The claim identity and the Edge flow (existing): a commit only for a newly created claim | E | §6.4; LA–LC, LM | Zero commits when the claim's answer is lost before dispatch. One when the provider's answer is lost after dispatch. Never two |
| R35 | One recorded payment, on the right order and shift | `card_claim_guard`, `record_payment` (existing) | E | LA, LD | One payment row: card, completed, the order's total, the frozen shift and drawer. The same attempt and operation on a retry |
| R36 | A paid order and one receipt reservation | `record_payment`; the branch receipt counter | E | LA | Order settled. Demo counter +1. Pilot counter +0. No claim about paper |
| R37 | Report attribution | The real owner report RPCs, membership-scoped | E | §6.6; LA, LI | As §6.6 |
| R38 | Denial evidence is told apart from business effects | An otherwise eligible start from the scope that is not the enabled one is refused at the configuration check, the fence or the admission trigger, which write no evidence. A start refused earlier keeps that refusal's own evidence, in its own organization. Demo denials stay in the demo organization | S + E | LE, LI | Pilot organization, for that start: no new row beyond the declared technical delta — the calling till's device-session renewal. Earlier refusals: their own evidence, declared beforehand. Demo organization: evidence rows listed apart from business rows |
| R39 | No demo-attributable business write to another merchant | No write path; proof by comparison over the demo comparison interval | S | LI after every scenario; the clones and declared deltas of §6.3 | Every unexpected delta of a protected tenant is a failure. A pilot OFF used for emergency containment is a declared pilot write, recorded as a separate intervention: that run reports no unchanged pilot baseline. Recovery of an existing pilot attempt and the pilot tenant's own trading keep working |
| R40 | A repairable recording, an orphan and a late approval are told apart | The resend and the **D-054** Resume (existing); the orphan classes; the scope-aware resolution | E + S + O | LD, LK | One payment under the original identity. Or no payment and one resolution in the right scope, on real provider evidence (synthetic, and marked so, in the local proof) |
| R41 | No local proof establishes settlement | Stated in every record | O + X | None | The closing sentence of §6.8. After a real payment, the processor's report of the transaction and the actual bank credit are separate evidence: neither stands for the other, and no local run proves either |

### 5.5 Release boundaries and pilot-tenant isolation

| # | Requirement | Enforced by | Kind | Cases | Expected evidence |
|---|---|---|---|---|---|
| R42 | Public artifacts carry no demo identifier, credential or personal data | The private pin; synthetic tenants; placeholders; pilot constants read at run time | S + O | A review check on the migration and its tests | No UUID literal beyond the three pilot literals that are already public. The private comparison's record carries a boolean only |
| R43 | The demo scope is one, and never the pilot | Key 1; a CHECK against the pilot organization; foreign keys | S | pgTAP: pin the pilot organization; pin twice; a branch of another restaurant; a third key — guard and constraint by separate writes | 23514. Refused. 23503 |
| R44 | Credential, terminal and pairing isolation | `payment_terminals_guard` and the credential-restaurant rule (existing); the scope-aware terminal setter | E + S | pgTAP, LF: the demo credential reference on a pilot device; a demo device under the pilot's record; a KDS device; a revoked actor; a wrong branch; an unrelated tenant | 23514. `card_payments_disabled` with a private mismatch event. Refused |
| R45 | The historical TEST attempts and their holds are preserved | No attempt column added; no purge; no hold change; no purge or hold form in the demo tools | S + O | LU | Every protected value equal after the migration and after a demo attempt. The real historical rows are no part of the proof |
| R46 | Pilot behaviour is unchanged except where named | §10 lists every change | S | The existing card pgTAP files and scenarios C1 to C44 | The same results as a same-day baseline of the same source, the named changes apart |
| R47 | Permitted use, settlement recipient and accounting document | Outside the system | X | None | The external confirmations of §11. No approval by inference |

### 5.6 Start order, cutoff and the two phases (added after the second review)

| # | Requirement | Enforced by | Kind | Cases | Expected evidence |
|---|---|---|---|---|---|
| R48 | On the demo route no start reaches the claim before the arming is committed and verified | The master flag stays unset through the arming and its committed read-back, and is set last ([DEPLOYMENT](DEPLOYMENT.md) §18.6, steps 2 to 13). The refusal of `start` before any database read is existing Edge behaviour | O + E | LE and LN: the flag unset with an armed row | A valid start against an armed row is refused before any database read, with zero provider requests (integration layer). It is an operator ordering: no test presents it as a server guarantee, and the route proofs of §11 are its gate |
| R49 | An arming's outcome is a final transaction outcome, and a committed arming is spent with zero taps | W-F and the append-only store; L4; the route proofs of the operations ticket | S + O | C47, C53; LN (iv) to (ix) | Spent or unspent is declared only on the completed call's result on a proven route, or after a fresh OFF above N and an independent read of the arming history by normalized reference. A conflicting row, an unreadable result or a transaction in doubt: stop and reconcile |
| R50 | An enabling call reads its approver again — and a demo terminal call its device — after its last lock acquisition | The cutoff ([API_CONTRACT](API_CONTRACT.md) §4.55.11 point 7); the one lock order of T-4, the credential-reference lock included | S | C55; C62, the credential-reference legs; pgTAP group 9 | Revoked or deactivated during the wait: refused, with no changed binding, no retirement and no success event. Unchanged eligibility: succeeds. No lock on a membership or device row to the commit is claimed. Residual: a wait inside a write itself (**D-080** residual xii) |
| R51 | The first pin can be authorized by an owner of the demo tenant alone | The pin's actor is checked against the proposed triple only | S | pgTAP group 3; §7.2 | A demo-only owner with no pilot membership: written. An owner of an unrelated organization, and an owner restricted to another restaurant or branch: `permission_denied` |
| R52 | The payment authorization names identities that already exist | Phase A before Phase B ([DEPLOYMENT](DEPLOYMENT.md) §18.6); X10 and X13 of §11. The server's part is W-J, G-4, G-4b and G-5 | O + S | None for the document itself: the server cannot read it. LF and C63 for the server's part | The written authorization is issued after the binding row and the unpaid order were read back, and names both by id. A changed binding, another order or a material change to the approved transaction: a new authorization first |

## 6. Local proof plan (the first proof stage)

**Nothing here was run.** The local proof needs no hosted access, no secret and no provider. It runs only
under its own ticket, on a disposable local stack that the ticket's approval names — never one of the
stacks the owner protects.

### 6.1 Layers, and what each can prove

| Layer | Real | Not real | Proves | Cannot prove |
|---|---|---|---|---|
| A. pgTAP (§7) | PostgreSQL and every SQL object | One session, no HTTP | Constraints, setters, triggers, approvers, privileges | Lock waits, the Edge function, the POS, and anything the handler sends: no provider count |
| B. Concurrency runner (§8) | PostgreSQL, independent sessions | No HTTP | Serialization, handover, absence of deadlock | The Edge function, the POS, and anything the handler sends: no provider count |
| C. Local integration (this section) | PostgreSQL, PostgREST, the SQL RPCs, the Edge handler modules, the POS card-flow classes | The provider, auth issuance, the device, the PIN pad, the Edge runtime | The path from the cashier's action to a paid order; the provider counts at the fake; the recording; the reports; the integrated isolation evidence | The provider's production behaviour, the deployed function, the device, settlement |
| D. Existing Edge suite | The handler's logic | Database and provider are both mocked | Regression of the handler only | Any database fact |
| E. Hosted PRE and POST (future, own approval) | The hosted database, by reads | — | The applied objects; the pilot tenant's card-family rows over the demo comparison interval | Behaviour |
| F. One real payment (future, separate written authorization) | Everything | — | A real charge. Later, each as separate evidence: the processor's report of the transaction, and the actual bank credit | — |

**Two proving layers, two tickets.** Layers A and B are the **SQL layer** (ticket 2): database state,
privileges, attempts and deterministic concurrency. Layer C is the **integration layer** (ticket 3): the
real handler with a fake provider — the provider counts, the recording, the reports and the integrated
isolation evidence. A session that sends no HTTP request cannot prove what the handler sends, so a
provider count is never taken from the SQL layer. Both layers are required before the operations ticket
(ticket 4). An assertion with a leg in each layer is proven only when both legs pass: a missing leg leaves
it **pending**, never passed.

| T-024 item | SQL layer (ticket 2) | Integration layer (ticket 3) |
|---|---|---|
| 1 to 7, 10 to 13, 15 and 18 | The whole item | — |
| 8, the fence | No attempt under a superseded revision; the busy-writer and exact-revision legs; the precedence leg (C49) | Zero provider requests after a fence refusal, through the real handler (LE) |
| 9, designation | Each refusal and its evidence; G-4b on its own (C63 (c)) | Zero provider requests for each refused start, and exactly one for the admitted one (LA, LF) |
| 14, interrupted handover | Every interruption at SQL level (C47, C53, C56) | The start order of the demo route: the flag unset with an armed row (LN, LE) |
| 16, protected tenants | The row comparison of P and X in the runner's clones | The integrated comparison, the provider counts and the reports (LI, §6.6) |
| 17, closure and recovery | The closure's rows and its record (C55, C62; §7 group 14) | The recovery paths through the real handler (LH) |

### 6.2 Real and simulated components

| Component | In the proof | Note |
|---|---|---|
| PostgreSQL, all migrations, RLS, triggers | Real | |
| PostgREST and the `public` wrappers | Real | The handler's ledger module calls them over HTTP |
| The SQL path: session proof, context, claim, adapter read, lookup reservation, finish, marks, free, `sync_push`, `card_claim_guard`, `record_payment`, the receipt counter, the setters, the triggers | Real | The recording path |
| The Edge function's handler and library modules, with the provider profile | Real modules, in a local gateway | Not the Edge runtime, not the entry file, not the deployed function |
| The POS card controller, attempt client, journal store, capability read and transport | Real classes, driven by a test driver on the host | Not an APK, not a device, not the widgets |
| The provider | **Simulated**: a scripted fake at the handler's fetch seam | A reserved `.test` host. No socket is opened |
| Auth issuance | Simulated: a locally minted JWT signed with the local stack's own secret | PostgREST verification and `auth.uid()` are real |
| Pairing, PIN entry, device credential | Simulated: fixtures write the rows the product flows would | The session proof that reads them is real |
| The operator route | Simulated: SQL as the database owner in the clone | Stands in for the hosted operator route |
| The Dashboard | A simulated client: the owner report RPCs called with each tenant's owner JWT | No Dashboard UI |
| KDS, printer, PIN pad, the cashier's taps | Simulated or absent | The driver calls the controller |
| The acquirer, the bank, the provider's production service | Absent | No settlement proof |

Every record names the simulated components.

### 6.3 Tenants, clones and declared deltas

- **P**, pilot-shaped. It carries the three pilot literals that are already public in the migration, as the
  existing pgTAP suite does. Everything else about it is synthetic.
- **D**, the demo. Random identifiers generated at run time and pinned through `app.set_card_demo_scope`,
  the same path as on hosted.
- **X**, an ordinary third tenant. It shows that no third scope exists.
- Configuration: `environment: production`; one synthetic `live` credential record for D's restaurant;
  records for P and a `test` record where a scenario needs them. Every secret is a synthetic string,
  marked as synthetic.

| Clone | Content | Used for |
|---|---|---|
| Clean, demo-only | P, D and X. P and X hold equal, untouched business rows. Only D acts | LA–LD, LF, LH–LJ, LM, LN |
| Interference | The same, plus the scenario's deliberate P writes: P revision rows, a pending P TEST attempt, its `test_closed` | LE, LG, LK |
| Upgrade | Built at the base migration chain, seeded, then migrated | LU |

**Declared before each run:** the exact fixture actions and the technical deltas they cause. **Every
unexpected delta of P or X stops the run** (§9.4 item 4), and no demo-attributable business write to P or X
is permitted in any clone. The comparison covers report amounts, receipt allocation and the upgrade case.

**The demo comparison interval** runs from after the pin to before any pilot hand-back. The pre-pin setup
and the hand-back write P rows by design: they lie outside the interval and are compared on their own.
Inside it every planned OFF is the demo OFF, by the demo route. Recovery of an existing P attempt and P's
own trading are P's actions: where a scenario uses them, they are declared fixture actions.

| Stage | P, pilot-shaped | X, third tenant | Shared stores |
|---|---|---|---|
| Candidate migration applied | None | None | No row written |
| Pre-pin setup: the store's first row, an explicit OFF | One P revision row and its event — a pilot OFF, by design. Outside the interval | None | That row |
| Pin | None | None | One row in the pin table |
| Demo binding, demo ON, every planned demo OFF | None | None | Rows that carry D's scope only |
| An otherwise eligible start from a P till while D is enabled — refused at the configuration check, the fence or the admission trigger | The calling till's own device-session renewal and last-seen stamp, declared as a technical delta. No ledger row and no denial evidence | None | None |
| A start from a P till that is refused earlier — request shape, caller binding or the proof | That refusal's own evidence, as today, declared beforehand | None | None |
| A full demo attempt | None | None | D's attempt, events and revision rows only |
| A pilot OFF used for emergency containment inside the interval | One P revision row and one P event. Recorded as a separate intervention: the run reports no unchanged pilot baseline | None | That row and its event |
| Pilot hand-back | P rows, by design. Outside the interval, compared on its own | None | Those rows |
| Interference clone | Exactly the rows its scenario writes on purpose, declared beforehand | None | Those rows |

On hosted, later, only attributable changes are compared, and the pilot tenant's trade is never stopped
([DEPLOYMENT](DEPLOYMENT.md) §18.6, POST of a session).

### 6.4 Evidence per route, counts per scenario, and the dispatcher

**Three kinds of evidence are matched per route**, never as one total: the dispatcher's count for that
route; the database's own call counter of the routine behind it; and the business-row deltas. The expected
triple of each route is declared before the run.

- The three need not be equal numbers. A read or a replay calls a routine and writes zero business rows. A
  lost SQL reply leaves a committed claim, a dispatcher record without an answer, and no provider commit.
- Statistics collection and timing are controlled: function tracking is switched on in the disposable
  stack, the counters are reset before each scenario, and they are read only after an explicit flush, so a
  delayed report is never read as zero.
- The adapter's early configuration refusal (a wrong environment or a missing record: `provider_unavailable`,
  no lookup, one private mismatch event) is told apart from the later poll timing and limits: before the
  start deadline, no lookup; eligible, one lookup; inside the minimum interval, none; beyond the automatic
  poll limit, none. The expected values come from the handler's own constants and are confirmed when the
  harness is written.
- After a configuration is restored, only an eligible lookup is expected to reach the fake.
- Denial evidence is counted in its own column, apart from business rows.

| # | Scenario | Claims created | Provider commits | Provider lookups | Payments | Receipt allocations |
|---|---|---|---|---|---|---|
| 1 | Approval, recorded | 1 | 1 | 0 | 1 | 1 |
| 2 | Decline | 1 | 1 | 0 | 0 | 0 |
| 3 | Refused before or at the claim: flag, configuration, context proof, typed refusal, fence, trigger, cap | 0 | 0 | 0 | 0 | 0 |
| 4 | Replay of the same identity while the revision is enabled | 0 new | 0 new | 0 | 0 new | 0 new |
| 5 | Claim committed, its answer lost before any send | 1 | **0** | 1 or more, none before the start deadline | 0 | 0 |
| 6 | Claim committed, request not sendable or not servable | 1 | **0** | As row 5 | 0 | 0 |
| 7 | Commit sent, its answer lost, the lookup finds the approval | 1 | **1** | 1 or more | 1 | 1 |
| 8 | Commit sent, its answer lost, the lookup finds a decline | 1 | **1** | 1 or more | 0 | 0 |
| 9 | Commit sent, its answer lost, lookups find nothing | 1 | **1** | 1 or more | 0 | 0 |
| 10 | Two independent starts on one order, through the real handler (LM; the SQL-level legs are C61) | 1 | 1 | 0 | 1 at most | 1 at most |
| 11 | Recording answer lost, then the resend or the Resume | 1 | 1 | 0 | 1 | 1 |

No scenario has two commits for one attempt. Every count in this table is an integration-layer fact,
counted through the real handler: none is taken from a database session. Rows 5, 6 and 9 end with an open
outcome ([API_CONTRACT](API_CONTRACT.md) §4.55.11 point 8); when it persists it is the case of **Q-058**.
A reserved receipt number, a printed receipt, a provider approval, a recorded payment, the processor's
report of the transaction and the actual bank credit are six different facts, and each needs its own
evidence. The processor's report is not the bank credit, and no local run proves settlement.

**The dispatcher.** The handler hands one fetch seam to its caller proof, its ledger and its provider. The
proof gives it an explicit dispatcher.

| Destination | Handling |
|---|---|
| The clone's own PostgREST origin, on the loopback interface; method POST; an RPC path of one of the handler's own routes | A real socket. A redirect is an error |
| The synthetic provider: `https`, a reserved `.test` host | Answered in memory by the scripted fake. No socket |
| Anything else, and any redirect | Refused and recorded. One such record fails the run |

The POS driver's HTTP client is limited in the same way. Artifacts hold route names, status classes and
counts — no authorization header, payment data, identifier or secret.

### 6.5 Amount and window, for an example approved amount of 2 000 minor units

Each case uses a current order revision and a matching submitted total, so that the intended check is the
one reached.

| Case | Refused by | Answer | Evidence |
|---|---|---|---|
| Order total 1 999, request 1 999, current order revision | The admission trigger, G-6 | `card_payments_disabled` | None |
| Order total 2 001, request 2 001, current order revision | The claim's cap check | `precondition_failed` / `max_live_amount_exceeded` | One denial row |
| A stale order revision | The claim | `conflict` | None |
| A submitted total or currency that differs from the order | The claim | `amount_mismatch` | None |
| An arming at 5 001 | The setter: `out_of_contract`. A direct write: the CHECK, 23514 | — | Nothing written |
| A start at exactly `window_until` | The claim: the comparison includes equality | `card_payments_disabled` | None |
| A claim that waits on its order row across the end | The fence, F-5 | `card_payments_disabled` | None |
| An insert that waits behind another row across the end (bounded LIVE) | The existing post-insert check. The row is undone | `card_payments_disabled` | None |
| An attempt created before the end | Not refused | It completes after the end: status, finish, recording, Resume | — |

### 6.6 Report proof

- The real `owner_report_range`, called as D's owner, with the same branch, time window and business day
  before and after the attempt. Also `owner_order_detail` and the owner's order history for that order.
- `owner_daily_report` is tested only as the supported fallback, for `today`, when the range RPC is missing.
- Expected for D after one recorded approval: card tender count +1; collected total plus the exact amount;
  cash unchanged; the frozen shift's collected total plus the exact amount.
- Expected for P and X: every report equal before and after. A cross-tenant call is refused.
- A decline, an uncertain outcome and an approval that is not yet recorded give no increase in collected
  money.
- `owner_card_attempts` lists attempts. It proves no revenue and is never used for that.

### 6.7 Scenario groups

| Group | Scenarios | Main assertions |
|---|---|---|
| LA Approval | Pin, binding, order, arming, start, the fake approves, recording | §6.4 row 1. One attempt, recorded. One payment on the designated order, in the frozen shift and drawer. Order settled. One receipt reservation in D. Audit rows in D only. D's reports show it (§6.6) |
| LB Decline | The fake declines | No payment. The allowance is spent. After the decline, while the revision is still enabled, a second start — a fresh operation, the current order revision — is refused with one `live_attempt_cap` denial. The same reference cannot arm again. The decline ends the open outcome |
| LC Unknown outcome | The commit's answer dropped; polls before and after the start deadline; one run where the lookup finds an approval, one a decline, one nothing | No lookup before the deadline. The lookup uses the original identity. §6.4 rows 7 to 9. Never a second commit |
| LD Recording | The recording answer lost, then the resend; a recoverable refusal, then the Resume; an order no longer chargeable | One payment under the original identity and operation. Or `orphan_approved`, no payment, and a resolution by D's approver only — the pilot approver is refused — on provider evidence that is synthetic and marked so |
| LE Handover and stops | An otherwise eligible P-till start while D is enabled; a D start while P is enabled; a claim that reaches its fence while a writer holds or awaits the lock, and a staged claim whose revision is superseded before its fence; a valid D start against an armed row while the master flag is unset; OFF, flag and drain at each point of an attempt; the three stops; a pilot OFF used as containment | Refusals with no row in the other tenant beyond the declared technical delta, and zero provider requests. A claim at its fence is refused, not queued, and the staged claim is refused at its fence: neither is followed by a provider request. With the flag unset the start is refused before any database read. Zero attempts after the handover. Status and recording never blocked. Every OFF confirmed by the revision its own call returned, after its transaction's end. The pilot OFF writes one P revision row and one P event, recorded as a separate intervention |
| LF Limits | Wrong order; wrong till; a rebound till; a NULL designation by direct write; the order edited to one unit under and one unit over the approved amount; the window end and exactly `window_until`; the posture after the allowance is spent | Each refused by the layer §6.5 and §7.1 name. No attempt. An OFF accepted after expiry |
| LG Environment and records | An `unknown` attempt, the gateway restarted under the other environment, restored. Separately: its credential record removed, restored. A P TEST attempt pending while the production configuration is installed | `provider_unavailable` and no provider call while wrong. After the restore, only an eligible lookup reaches the fake, under the original identity. The arming refused while the TEST attempt's outcome is open. The original recovery records stay usable |
| LH Closure | The closure over an attempt with an open outcome; an arming after the closure; a binding after the closure; the closure of an enabled demo row; the closure of an already stopped scope; a second closure | Recovery completes. The arming is refused. The binding only drains and retires. An enabled demo row found: exactly one OFF row and one event, written with the closure. Already stopped: no OFF row and no event. The closure record is verified in both cases. The repeat writes nothing. Attempts and history unchanged |
| LI Isolation | After every scenario, over the demo comparison interval (§6.3) | P and X compared table by table against their PRE digests: only the declared delta. Cross-tenant reads refused. Report amounts and receipt allocation of P and X unchanged |
| LJ Privileges | Client roles call the new functions and read the new table | Every call refused (T-024 item 18) |
| LK Open outcome | The commit's answer dropped and lookups find nothing. The manager frees the order. OFF. Then: a new authorization for the same order; one for another order; a pilot hand-back. In separate runs: a late approval; a later anomaly; a conclusive decline | Every arming and the hand-back are refused while the outcome is open. Recovery works under the original identity and with the original records. Late approval: `orphan_approved`, no payment, still refused until its resolution. Conclusive decline: no longer refused. Never a second commit. No manual payment, invented refund or forced closure anywhere in the run |
| LM Lost answers | The claim's answer dropped before any send. The commit's answer dropped. Two starts at once through the real handler modules | §6.4 rows 5 and 7 to 10 |
| LN Interrupted handover | The sequence of [DEPLOYMENT](DEPLOYMENT.md) §18.6 driven through the simulated operator route and interrupted: (i) before the fresh OFF of step 3 is confirmed; (ii) with that OFF's answer lost while an older OFF exists; (iii) by a second OFF between steps 9 and 11; (iv) with the arming's answer lost and its commit delayed; (v) with the arming's result seen only inside a transaction that has not ended; (vi) with a failed read-back at step 12; (vii) by a later OFF after step 12; (viii) with the flag change of step 13 uncertain; (ix) with the window ended, or the session abandoned, and zero taps; (x) with a late admitted claim found after the stop | No stale activation succeeds: an ON that names a superseded revision is `conflict` and writes nothing. The older OFF is never taken as N, and N is never refreshed in place. An OFF is confirmed by the revision its own call returned, never by its reference alone. No arming, flag change or start is ever sent again to finish a step. A missing row is inconclusive until a final transaction outcome: the completed call's result on the proven route, or a fresh OFF above N and an independent read of the arming history. A committed arming is spent with zero taps. The enabled row is read back by normalized reference with its full designation, scope, amount, currency, window and revision, and the spent reference is read apart from the unused allowance. While the flag is unset, a valid start against the armed row is refused before any database read and sends no provider request. A late admitted claim is the session's one attempt: followed by `status` and recorded under its original identity. An attempt committed before an OFF stays recoverable by status and recording |
| LU Upgrade and the historical shape | A clone at the base chain. Synthetic TEST attempts in the shape of the dated TEST baseline — two unknown attempts closed `test_closed` and one approved attempt — with their private events and incident holds. A digest. The candidate migration. A comparison. An otherwise eligible demo activation. A full demo attempt. A second comparison. Negative controls, each in its own clone: a pending TEST attempt; a LIVE attempt freed by a manager and still `unknown` or `released` | Zero open outcomes from the seeded rows, and the activation succeeds. Every protected value, record and hold is equal at both comparison points. No step writes a purge or a hold. Each negative control refuses the activation. The real historical rows are no part of this proof, and the fixture pins no hosted count |

Under a wrong configuration each poll writes one private `security.card_credential_mismatch` event in the
attempt's own organization. LG lists those rows as declared denial evidence, apart from business rows.

### 6.8 Evidence and rules

- Files per run: a result per assertion; the protected-tenant comparison; the provider call log (route kind
  and field names, never a value); catalogue digests; a manifest with the harness file hashes and the
  commit; the exit status.
- Negative controls run in throwaway clones only. With a rule removed in a clone, its scenarios must fail.
  The working tree is never edited for a control.
- Each run records the base commit and a same-day baseline of the existing suites. No "all pass" statement
  is made without the exit status beside it.
- A scenario that can pass only through a manual payment, a fabricated refund or a forced closure is a stop
  (§9.4 item 11).
- Every record ends with the same sentence: **no local proof establishes the provider's production
  behaviour or bank settlement, and a local success grants no permission to charge.**

## 7. Database tests (pgTAP) — plan

Planned, not written. One new file (its name is the SQL ticket's to fix), run as real roles with P, D and
X present. Tenants, identifiers and references are synthetic; the three pilot literals are read at run
time from the installed scope constraint's own definition, kept in session state, and printed as
placeholders only.

1. **Catalogue.** The pin table, the new columns, constraints, index, triggers and functions. The claim's
   14 parameters, wrapper and privileges unchanged. The two new setter signatures present and the two
   earlier ones absent.
2. **Privileges and the no-client-write boundary** (T-024 item 18). No EXECUTE and no table privilege for
   PUBLIC, `anon`, `authenticated` or `service_role` on any new or re-created operator object. No client and
   no `service_role` session can write the revision store, the pin table or the attempt ledger directly, or
   execute a setter.
3. **Pin.** Once; the pilot organization refused; a foreign branch refused; no update but the one closure;
   no delete; no truncate. The actor is checked against the proposed triple alone: an owner who belongs to
   the demo tenant only, with no pilot membership, writes the first pin. Negative controls: an owner of an
   unrelated organization, and an owner of that organization restricted to another restaurant or branch.
4. **Scope, authority and reference.** The cases of §7.2.
5. **Limits.** The matrix of §7.1.
6. **Reference.** One enabled demo row per normalized reference. Through the setter, which canonicalizes
   its input: a case variant, a padded variant and a compatibility-form variant of a spent reference are
   each refused. An OFF row may repeat a reference. The direct-write cases are group 17.
7. **Writer rules.** W-0 in every state: after expiry, after the closure, over an open outcome, in the
   earlier call shape, at any isolation level. W-A to W-G and W-J, one test each. W-H on both pilot setters
   and on the demo arming: a missing expected revision `invalid_request`, a stale one `conflict`, an empty
   store. A same-scope pilot renewal accepted with the exact expected revision. An ON in the earlier call
   shape refused. A row written directly by the database owner carries no expected revision and still meets
   W-I and every constraint; it has no paired event, and it is outside the setters' ordering guarantees.
   Every setter's success envelope carries the revision of the row it wrote.
8. **Open outcomes.** Each case of [API_CONTRACT](API_CONTRACT.md) §4.55.11 point 8 against both
   activations: any open attempt refuses a demo ON; an open demo attempt refuses a pilot ON; a pilot
   attempt's own open outcome alone does not refuse a pilot ON; completed TEST rows — approved, declined,
   closed `test_closed` — refuse nothing; a missing or invalid derivation result counts as open.
9. **Approvers** (T-024 item 11). Each scope's approver on the other scope's actions; restricted
   memberships; a revoked membership. One session cannot change a membership while its own call waits:
   the waiting cases — a membership revoked, or a device deactivated, during a lock wait — are C55 and
   C62, not this group.
10. **The terminal setter.** The demo LIVE lifecycle; TEST refused; T-5 to T-8; a pilot device answered as
    today. After a demo creation and after a demo replacement, the transaction's lock set holds the
    credential-reference lock of the new row. That it is taken before any row is changed is shown in C62,
    whose refused call leaves the old row unretired.
11. **The orphan resolution.** The scope approver; the existing refusal order.
12. **The admission trigger, by direct insert.** A direct pilot insert meets G-0 and G-9 only. A direct
    demo insert meets G-0 to G-8. G-4b is proven on its own in the disposable direct fixture of C63 (c): a
    refusal by the mapping check or by the cap proves nothing about it. Pilot rows are unaffected while no
    enabled demo row is the latest. The test that pins **D-075** residual (i) keeps its result.
13. **The fence, in one session.** Every refusal that returns before the fence keeps today's answer and
    evidence. One session cannot show the caller denial beating a superseded revision, because that needs
    a wait: the precedence leg is in C49 (§8), on the order-row barrier of C34 (a2), and this group makes
    no such claim (**D-060** point 2). The window by kind of revision: bounded LIVE keeps its checks at the
    admission and at the end of the insert; TEST and unbounded LIVE are checked at the fence.
14. **Closure.** No enabled row after it. Over an enabled demo row as the latest: exactly one OFF row and
    one event, in the closure's own transaction. Over an already stopped scope: no OFF row and no event.
    The closure record is verified in both cases. A second closure writes nothing. Attempts and history
    are unchanged.
15. **Events.** The demo ON, the demo OFF and the closure's OFF write `operator.card_payments_pilot_updated`
    with the existing keys, each in the organization of its own revision row: a demo OFF writes nothing in
    P, and a pilot OFF writes one P revision row and one P event. The pin and the closure write no event of
    their own.
16. **Isolation level** (L5). Each state-dependent path is refused before any write outside READ COMMITTED:
    the fence, an attempt insert, an enabled revision row through a setter and through the trigger, the pin,
    the closure, a demo terminal call other than a drain. An OFF by a setter and a drain are accepted at any
    level.
17. **Guard and constraint, each on its own** (T-024 item 15). A trigger's refusal and a constraint's
    refusal are proven by separate writes. An otherwise valid demo OFF row isolates the revision-to-pin
    foreign key. For the reference, by direct writes: a non-canonical one — padded, or in a compatibility
    form — meets the trigger's canonical-form refusal (23514); two canonical references that differ only
    in case meet the trigger's normalized comparison (23514); and the unique index's own named failure
    (23505) is shown with those same two references in a disposable control in which that trigger rule is
    absent. One failing write never proves two errors.

### 7.1 Which layer refuses which limit

A fixed setter value has no argument, so nothing is tested at the setter for it.

| Limit | Demo setter | Store, by direct write | Claim and admission |
|---|---|---|---|
| Mode | No argument: fixed `live` | A demo row with another mode: 23514 | A TEST start in the demo scope: `card_payments_disabled` at the configuration check. A TEST binding: refused (T-3). A TEST attempt by direct insert: G-1 |
| Attempt count | No argument: fixed 1 | NULL or 2: 23514 | After a decline, while the revision is still enabled: a fresh operation with the current order revision is refused `card_payments_disabled`, with one `live_attempt_cap` denial (C61) |
| Amount | NULL: `invalid_request`. 0, −1, 5 001: `out_of_contract`. 1 and 5 000 accepted | NULL, 0, −1, 5 001: 23514 | §6.5 |
| Currency | NULL: `invalid_request`. `USD`, `ils`: `out_of_contract`. An order not in ILS: `out_of_contract` | NULL, `USD`, `ils`: 23514 | A request whose currency differs from the order's: `amount_mismatch`. A non-ILS attempt by direct insert: G-7 |
| Window | NULL: `invalid_request`. Past, now, 121 minutes, infinite: `out_of_contract`. Exactly 120 accepted | Not later than its recording, or more than 120 minutes after it: 23514 | §6.5 |
| Till, binding, order | NULL: `invalid_request`. Not valid: `out_of_contract` | NULL on an enabled demo row: 23514 | G-4, G-4b, G-5: another till, a rebound till, another order of the same total |
| OFF | Takes no limit from its caller: no amount, currency, window or designation argument | Amount, currency and designation NULL. `window_until` keeps its NOT NULL storage, set by the server as today. No rule reads it on an OFF row | — |

### 7.2 Scope, authority and reference

Direct constraint failures are told apart from typed refusals. The codes of the pin, of the closure and of
the isolation refusal are proposals inside the existing vocabulary; the SQL ticket fixes them.

| Input | By direct write | Through the function |
|---|---|---|
| A revision row with a NULL key and a non-pilot triple | Scope CHECK, 23514 | Not reachable |
| A revision row with key 2, a "third scope" | Scope CHECK, 23514 | Not reachable |
| A demo revision row before the pin, or naming another tenant | Foreign key to the pin row, 23503 | Demo ON: `permission_denied` |
| A demo revision row with a wrong branch of the same organization | Foreign key to the pin row, 23503 | Not reachable |
| A pilot revision row, NULL key | Accepted. The foreign key skips it by design | As today |
| A pin for the pilot organization | CHECK, 23514 | `precondition_failed` / `out_of_contract` |
| A pin for a branch of another restaurant or organization | Foreign key to `branches`, 23503 | `precondition_failed` / `out_of_contract` |
| A second pin | The one-row rule | `conflict` |
| An owner restricted to another branch or restaurant | — | `permission_denied`, on every action, the pin included |
| The first pin by an owner of the demo tenant alone, with no pilot membership | — | Written: the actor is checked against the proposed triple only |
| A pin by an owner of an unrelated organization | — | `permission_denied` |
| A revoked or deleted membership | — | `permission_denied` |
| A pilot approver on a demo action, and the reverse | — | `permission_denied` |
| A spent reference again: in another case, padded, or in a compatibility form | The direct-write cases are the next row | The setter canonicalizes its input, so each variant meets the spent reference: `precondition_failed` / `out_of_contract` |
| By direct write: a non-canonical reference; two canonical references that differ only in case | Non-canonical: the trigger's canonical-form refusal, 23514. Case only: the trigger's normalized comparison (W-F), 23514 — and, in a disposable control without that trigger rule, the unique index's own named failure, 23505. Separate writes | Not reachable: the setter stores the canonical form |
| Closure: a second UPDATE, a partial one, a change of a pin field | The pin table's guard | `conflict` |
| A pin or a closure with a missing reason, reference, approver or executor | NOT NULL and field-rule constraints | `invalid_request`, `permission_denied` or `out_of_contract` |

## 8. Concurrency scenarios C17 and C45–C63 — plan

**These are plans for a future disposable local database. No test and no lock is authorized by this
packet.** Technique: independent sessions, every wait proven from the server's own activity and lock
views, both winning orders wherever two exist. "Claim staged" means a LIVE claim held at its order row by
another session's row lock. **A scenario that cannot prove its pause point is reported inconclusive, never
passed.** No production hook, no sleep as proof and no weakened rule.

| # | Scenario | Passes when |
|---|---|---|
| C17 (existing, re-expected) | A concurrent OFF, and an ON prepared before it. Today the runner expects both to succeed | The stale ON is `conflict`, with no extra revision and no event. A separate leg: a newly prepared ON that names the confirmed OFF's revision succeeds. The lock sets show the global lock before the pilot-scope lock |
| C45 | One ON per scope, released together, both prepared against the same revision | Revisions in commit order. One enabled. The other `conflict` |
| C46 | ON against OFF, both orders. The ON by the unbounded pilot setter, by the bounded pilot setter and by the demo arming. The OFF from either scope | OFF first: the ON is `conflict`. ON first: the OFF follows. The final latest row is OFF. No attempt is admitted after the OFF |
| C47 | An OFF prepared before a handover, delivered after it. Added: an OFF whose answer is lost while an older OFF exists. Added: two OFF rows that carry the same reference | Accepted. Both scopes off. The demo reference stays spent. Once the later OFF has committed, an ON that names the older OFF's revision is `conflict`. The lost OFF is never looked up by its reference, which an earlier OFF row may share: a fresh OFF is sent and confirmed by the revision its own call returned, read back as the latest. A late commit of the lost OFF then shows as drift at the next recheck |
| C48 | Claim staged, demo direction. Then, in separate legs: a demo OFF; a pilot OFF; demo OFF → pilot ON; demo OFF → pilot ON → pilot OFF. Release | Refused at the fence in every leg. Zero attempts — the SQL layer's fact. That no provider request follows is the integration leg (LE): a database session cannot show it |
| C49 | Claim staged, pilot direction. Legs: a pilot OFF; pilot OFF → demo ON; pilot OFF → demo ON → demo OFF; a pilot renewal. Release. Added, the precedence leg, on the order-row barrier of the existing scenario C34 (a2): the fresh claim of an eligible caller is observed waiting there, after its first revision read; a caller restriction and an OFF are both committed during the wait; release. Controls on the same barrier: the OFF alone; the caller change alone; nothing changed | The same. No writer was delayed by the staged claim. Precedence leg: `permission_denied` — the final caller check answers before the fence (**D-060** point 2) — with no attempt and no event attributable to the claim. Controls: the OFF alone, `card_payments_disabled`; the caller change alone, `permission_denied`; nothing changed, exactly one attempt. The fixture's own writes — the restriction and the OFF — are counted apart from the claim's |
| C50 | A claim past its fence keeps its transaction open. An OFF, then the other scope's ON prepared against that OFF, are issued — in both directions | The OFF waits, proven, and commits after the claim. The ON is then refused `attempt_unresolved`. The attempt stays recoverable |
| C51 | Pilot session, demo session, pilot session, in sequence. Second run: the demo attempt stays `unknown` and its order is freed. Third run: it ends in a conclusive decline. Added: a pilot attempt with an open outcome, then a pilot renewal | Each ON accepted only after the OFF and the end of the open outcome. Second run: the pilot ON stays refused. Third run: accepted. The pilot renewal is not refused by the pilot attempt's own open outcome, while the operator's handover gate still stops |
| C52 | An OFF while a claim past its fence keeps its transaction open — real same-till contention | The OFF waits until that transaction ends, not until a statement ends. Then it commits and is read back as the latest row |
| C53 | The same demo arming twice at once. Added: the first arming held uncommitted — a lost answer and a delayed commit — and then resent. Added, the uncertain outcome: while the first arming is uncommitted a fresh OFF is issued; then the arming commits, and in a second run it rolls back | One row. The loser `conflict`. While the first is uncommitted, a read-back by normalized reference finds no row and is treated as inconclusive: a result seen inside an unfinished transaction is no outcome. After the delayed commit the resend is refused, and the read-back finds the enabled row with its full designation. Uncertain outcome: the fresh OFF waits behind the uncommitted arming, proven, and commits above N. After the commit, the arming stays readable beneath that OFF by its normalized reference: spent, with zero attempts. After the rollback no such row exists: unspent |
| C54 | No-deadlock probe, repeated: a claim reaches its fence while an arming validates the same order; a demo terminal call against an arming; a demo terminal call against a claim on the same till | No 40P01 in any round. The arming never waits for a row lock |
| C55 | The pin against an arming. The closure against an arming, in both winning orders and from a prior stale snapshot. The closure over an enabled demo row, with a claim staged under that row. An approver whose membership is revoked while the call waits. Each path in an unsupported isolation level | Serialized. After the closure: the latest row is OFF, the scope is closed, the staged claim is refused, and no enabled demo revision survives. A pilot ON with the exact expected revision is not refused by W-A. The revoked approver is refused under the lock, nothing written. An unsupported isolation level is refused before any write |
| C56 | A stale ON on each pilot route: prepared against N, delivered after a demo ON and OFF, and also between them. An ON in the earlier call shape. An OFF in the earlier call shape. Added: a second OFF between the recheck and the arming | `conflict`, nothing written, the stop stands. Earlier-shape ON: `invalid_request`. Earlier-shape OFF: accepted |
| C57 | TEST, OFF → ON in the same scope. (a) *Busy writer.* A writer keeps the exclusive lock in an open transaction; a TEST claim arrives. (b) *Exact revision.* The staging below. (c) A claim that first reads after the fresh ON | (a) Refused at F-2 at once. (b) The pause is recorded as real from the server's own activity and lock views, in the test leg and in its control. The paused claim is refused with zero new attempts; the unchanged-revision control admits exactly one otherwise valid attempt. That no provider request follows a fence refusal is the integration leg (LE), pending until the local-proof ticket shows it. (c) Admitted: an ordinary start under the row current when it reads |
| C58 | Queued writers. A separate synthetic session holds only the shared global lock. An exclusive OFF queues behind it, observed. A fresh, eligible claim reaches its fence. The holder is released and the OFF confirmed. Then an ON prepared against the earlier revision | The fresh claim is refused at once and never queues. The OFF commits after the holder's release. The stale ON is `conflict` |
| C59 | The gap before an environment change. Claim staged under revision R. A confirmed OFF. The operator's read. Release. Reverse leg: the claim passes its fence first | The staged claim is refused. The read is unchanged. Zero attempts. Reverse leg: the OFF waits, and the read then shows the attempt, so the gate stops |
| C60 | Open transactions. A setter is left in an open transaction and claims arrive; then a rollback; then a committed OFF. Each scope is the authorized active one in its own run | Claims of the active scope are refused at once, none queued. After the rollback: admitted under the unchanged row. After the OFF: refused at the configuration check |
| C61 | Two independent starts on one order, at SQL level — real same-till contention. An active claim and a settled order are separate legs. After a decline, while the revision is still enabled: a fresh operation with the current order revision. The same identity again, before the OFF and after it | While the first is open: the second waits, then `payment_in_progress`. After success: `order_already_settled`. After the decline: `card_payments_disabled` with one `live_attempt_cap` denial. The same identity before the OFF: the stored answer, one row. After the OFF: the replayed start is refused, and recovery is by `status` |
| C62 | The closure against each terminal path, in both winning orders and from a prior stale snapshot: configure, enable, re-enable, replacement on the same till, drain, retire. Each path in an unsupported isolation level. Added, the credential-reference legs: a holder session takes exactly the credential-reference advisory lock of the binding row to be written; a demo creation, and in a second run a demo replacement, is observed waiting on that lock with its terminal lock, its binding rows and the shared global lock already held; during the wait the approver's membership is revoked — and, in a leg of its own, the till's device is deactivated — by a declared fixture write; release. Control: the same wait with eligibility unchanged | Closure first: only the drain and the gated retirement are accepted. Terminal call first: the closure waits, then closes. No configure, re-enable or replacement commits after the closure. A binding enabled before it stays until drained and admits no new charge. An attempt admitted earlier stays recoverable. Both the enabled mapping and its immutable identity are asserted. Credential-reference legs: the call is refused at its cutoff — `permission_denied` for the revoked approver, `invalid_request` for the deactivated device — with no changed binding, no retirement of the old row and no success event; the control succeeds. The lock views show one order — terminal, binding rows, global, credential reference — and no reverse acquisition |
| C63 | By reachable state. (a) From an `enabled` binding: an arming that names it against its drain, in both winning orders and from a prior stale snapshot. (b) From a `draining` binding, with starts OFF: the replacement through the setter, then the enabling of the new row; then an arming that names the old binding row, and one that names the new row under a fresh authorization. (c) G-4b on its own, in the disposable direct fixture described below. (d) Recovery of an earlier attempt, in a leg of its own: an attempt admitted under the first binding; the OFF; the binding drained and a replacement attempted while the attempt's outcome is still open; then the rotation, once the outcome has ended. The arming, the enabling and the replacement in an unsupported isolation level | (a) Arming first: the drain waits, proven, and is then accepted, after which no start is admitted; a replacement attempted while the revision is enabled is refused (T-6). Drain first: the arming waits, then is refused by W-J. Whichever comes second decides on the state it reads after its wait, never on its earlier snapshot. (b) The arming that names the old binding row is refused by W-J; the one that names the new row is accepted. No arming is raced against a replacement: a replacement needs a `draining` binding, which W-J already refuses. (c) Refused by G-4b alone; the control is admitted. (d) With the OFF as the latest row and the outcome open, the replacement is refused by T-7 (`attempt_unresolved`) — T-6 no longer applies, and today's replacement has no gate of its own — and the attempt recovers under its original identity, with the references frozen on its row. After the rotation those references are unchanged. An unsupported isolation level is refused before any write; the drain is accepted at any level (T-8). Zero charges under a superseded authorization. Both the enabled mapping and its immutable identity are asserted |

**Why C58 uses a synthetic holder.** A real first claim holds its terminal lock, so a second claim from
the same till can stop before it reaches F-2. A session that holds only the shared global lock isolates
the rule under test. Real same-till contention stays in C52 and C61.

**Why C60 runs each scope on its own.** A claim of the scope that is not the authorized active one can fail
its configuration check and never reach F-2.

**C57 (b), candidate staging of the exact-revision rule.** Commit timestamps and the enabled mode alone
cannot tell two equally eligible revisions apart, so the busy-writer leg does not prove F-4.

1. In a disposable clone only, a dedicated holder session takes a test-only ACCESS EXCLUSIVE lock on the
   relation `app.card_attempt_identity_tombstones`. That delays the read of this relation in the claim's
   identity check.
2. Premise, to be confirmed on the SQL ticket: in the claim, the initial revision read precedes this
   relation access, and no proposed writer depends on this relation.
3. A fresh TEST claim is observed waiting on that precise relation and blocker, with its earlier locks held.
   The observation is recorded from the server's own activity and lock views, in this leg and in its
   control: a pause that is not recorded is not proven, and the leg is then inconclusive.
4. While it is paused, a valid OFF and a replacement TEST ON commit — the same scope, mode, eligible amount,
   mapping and a valid window.
5. Before the holder is released: no queued and no active writer on the global lock.
6. The claim must reject, with zero new attempts. A control in which the revision did not change — the same
   holder and the same recorded pause — admits exactly one otherwise valid attempt. Neither leg says
   anything about a provider request: that is the integration leg (LE).
7. If the final implementation changes the read path, an equivalent controlled fixture replaces this one.

**Why C63 is split by reachable state.** W-J needs an `enabled` binding. A replacement needs a `draining`
one and creates a `configured` row, which a later call enables. So an arming can race a drain, and it can
follow a rotation. It cannot race a replacement: in the only state in which a replacement is accepted, the
arming is already refused. A race that starts from a state one of its calls cannot reach proves nothing.

**C63 (c), the fixture that isolates G-4b.** In a disposable clone only, and by direct owner writes that
pass by the setter — the setter itself refuses them (T-6): the latest revision is an enabled demo row that
designates binding row B1; B1 is no longer `enabled`; another row B2 of the same till is `enabled`, with
valid synthetic references that match the configuration the claim checks; and no attempt carries the
revision, so the allowance is unused. An otherwise valid start from that till then passes the mapping
check and the cap, reaches the admission trigger and is refused there. The same row by direct insert is
refused in the same way. The control differs in one thing only — B1 is the enabled row — and is admitted.
A refusal by the mapping check, by the cap or by another rule of the trigger proves nothing about G-4b.
The SQL ticket fixes the exact fixture writes from the final guards.

**C62, the credential-reference legs.** The holder takes the same advisory key that the terminal table's
guard takes at an INSERT — the credential reference of the row to be written — and nothing else. The
waiting call must appear in the server's lock view as waiting on exactly that key, with its terminal lock,
its binding-row locks and the shared global lock granted: a wait anywhere else makes the leg inconclusive.
The revocation of the membership and, in its own leg, the deactivation of the device are declared fixture
writes committed during the wait. Whether the product's own revocation path would wait behind the call's
locks is not established here (§14.2) and is no part of the leg. The leg proves the re-read at the cutoff,
the first statements after the grant. It claims nothing about a change that commits after the cutoff
(**D-080** residual xii).

**Changes to existing scenarios and tests, each named (§10.4).** Four cases are distinct. (1) A setter
waits only behind a claim that has passed its fence: that claim holds the global lock shared until its
transaction ends. (2) A claim that has not reached its fence — one that waits on a row, or one that
returned earlier — and a replayed request hold no global lock, so no setter waits for them. (3) A claim
that reaches its fence while another session's setter holds or awaits the global lock is refused, never
queued. (4) A claim in the same transaction as its setter re-enters the lock and is unaffected.

## 9. Acceptance criteria and stop conditions

### 9.1 The contract ticket (documents only)

- The diff touches `docs/` only.
- No existing sentence is replaced: every change is an added line, paragraph or section, or a dated note
  appended to the end of an existing line.
- **D-080** carries the status the owner gave it and names its Work ID. Nothing marks it as in force.
- The independent review passed. The owner's approval is recorded. The merge follows the owner's route.

### 9.2 The SQL ticket

- The migration holds exactly the objects of §10.2 and writes no row.
- It holds no UUID literal beyond the three pilot literals that are already public.
- The SQL layer of T-024 passes: every item, and every leg of an item, that §6.1 assigns to this ticket.
  The integration legs of items 8, 9, 14, 16 and 17 stay **pending** until ticket 3, and those items are
  not reported as passed here. The pgTAP groups of §7 pass.
- No provider count is asserted from a database session.
- C17 and C45 to C63 pass, each in every order and every leg it names. No 40P01 in any round. No scenario
  is passed without a proven pause point, and each staged pause is recorded from the server's own views, in
  the test leg and in its control.
- The existing card pgTAP files and scenarios C1 to C44 give the same results as a same-day baseline of the
  same source, apart from the named changes of §10.4. The full earlier suite and its ACL expectations are
  rechecked.
- The claim keeps its signature, wrapper and privileges. The two pilot setters carry the family's revokes
  on their new signature, after a dependency and permission review of the two dropped signatures.
- Pilot parity is claimed only outside the behaviour §10.1 names: for pilot inputs with a correct expected
  revision, every other answer is as before.
- Results are reported with exit statuses. Known failures of the local suite are named, never folded into
  "all pass".

### 9.3 The local proof ticket

- Groups LA to LK, LM, LN and LU pass.
- The integration legs of T-024 items 8, 9, 14, 16 and 17 pass, and the report names each beside its SQL
  leg (§6.1). An item with a leg missing in either layer stays pending, and the operations ticket does not
  open on it.
- Per scenario, the counts of claims, provider commits, provider lookups, payments and receipt allocations
  equal §6.4. No attempt has two commits.
- The dispatcher's refusal record is empty.
- The three kinds of evidence agree with the triple declared per route.
- The protected-tenant comparison, taken over the demo comparison interval, shows only the delta declared
  for its stage (§6.3). A run that used a pilot OFF as containment reports that intervention on its own and
  claims no unchanged pilot baseline.
- Each negative control fails as designed.
- The evidence bundle is complete, hashed, and free of identifiers, headers and secrets.
- The closing sentence of §6.8 is present.

### 9.4 Stop conditions

Any of these means stop and report. No workaround.

1. A need to change `app.card_attempt_claim` in any way other than the revision fence — F-1 to F-5 at its
   two mode-specific positions: its parameters, its wrapper, its grants, its answers, its evidence, its
   replay rule or the order of its existing steps; a new input; a blocking wait; any wider change. Or a
   need to change the Edge function, the POS, a vocabulary or a column of the attempt ledger.
2. A failing test outside the named expectation changes, or an existing assertion that would have to be
   weakened.
3. A deadlock in the runner.
4. Every unexpected delta of a protected tenant. The fixture actions and the technical deltas are declared
   before each run.
5. A need to put a real tenant identifier, a credential or personal data into a public artifact.
6. Main moved with a change to the card family, the migration order or the numbering.
7. A baseline that shows an enabled revision, an open outcome, or any state the plan did not expect.
8. Any step that needs hosted access, a provider call, a device or a build that its ticket does not
   authorize.
9. Any change in the position of the claim's caller-binding checks relative to its lock waits (**D-060**
   point 2).
10. A fixture or scenario that can pass only by weakening the expected-revision rule, the fence or the
    open-outcome rule.
11. A test that can pass only through a manual payment, a fabricated refund or a forced closure.
12. No defensible drain bound and no equivalent protection: stop before any hosted handover (N-7).
13. A route proof of the operations ticket that cannot be shown (§11): stop at the operations review. No
    hosted handover runs on an unproven route.
14. A T-024 item with a leg missing in either proving layer when the operations ticket is to open.
15. A written authorization that names a binding row or an order that does not exist yet, or one that no
    longer matches what was read back: no arming. A new authorization comes first.

## 10. Pilot behaviour changes, object counts and hypotheses

### 10.1 Behaviour changes for the pilot scope — every one named

1. Every claim that reaches the fence's position, pilot and TEST included, passes it: one non-waiting
   shared lock and one more read of the latest revision. For a LIVE claim that is after its last lock wait
   and its final caller check; for a TEST claim, just before its insert. A claim that returns earlier, and
   a replayed request, never reach it.
2. **D-075** residual (ii) ends for the application claim path. A claim that observed an older revision
   creates no attempt. A same-scope renewal therefore refuses claims in flight under the older row.
3. The fence checks the window on the database clock for every revision.
4. Every pilot ON needs the expected revision.
5. A pilot ON has more typed refusals: `invalid_request`, `conflict`, and the two of W-A and W-B.
6. Both pilot setters have a new signature. Earlier ON forms are refused. Earlier OFF forms still work.
7. The terminal setter and the orphan resolution are re-created. For pilot inputs their answers must be
   identical; the existing tests are the proof.
8. A claim, an enabled revision row and an attempt insert are refused outside READ COMMITTED.
9. While a writer holds or awaits the global lock, every claim that reaches its fence is refused, not
   queued. A setter left in an open operator transaction therefore lets no start create an attempt until it
   ends. That each setter call on the hosted route is one auto-committed statement is an assumption (A-6)
   until the operations ticket proves it (§11).
10. A pilot ON reads its approver's eligibility again under the lock and is refused `permission_denied`
    when the membership was revoked meanwhile.

### 10.2 What the one migration would contain — estimates of the design, not a ceiling

| Object | Count | Detail |
|---|---|---|
| New table | 1 | `app.card_demo_scope`, with its constraints, forced RLS, deny policy and revokes |
| New columns | 5 | On the revision store: the scope key, the currency and the three designations. All nullable. No backfill |
| CHECK replaced | 1 | The scope CHECK, widened by the demo arm. Dropped and re-added in one transaction; the store is never without it |
| CHECK added | 1 | The demo bounds, including "pilot rows keep the new columns NULL" |
| Foreign key added | 1 | Demo revision row to the pin row |
| Index added | 1 | The partial unique index on the normalized reference |
| Trigger functions | 3 | On the revision store, on the attempt ledger and on the pin table; four triggers in all |
| New functions | 6 | The scope approver check, the open-outcome predicate, the pin, the closure, the demo ON and the demo OFF |
| Existing routines re-created | 5 | The claim (its body only), both pilot setters under a new signature, the terminal setter, the orphan resolution |
| Signatures dropped | 2 | The two earlier pilot setter signatures, after a dependency and permission review |
| Rows written | 0 | |

Not touched: the columns, CHECKs and indexes of the attempt ledger, the terminal table, the event store
and the tombstones; `sync_push`; `record_payment`; every wrapper.

### 10.3 Hypotheses — none warrants a production action

| Hypothesis | Status | Proof it still needs |
|---|---|---|
| `app.card_attempt_claim` is unchanged | **False.** Its body gains the fence | — |
| The claim's public inputs are unchanged | Holds on paper | Catalogue pins: 14 parameters, wrapper, privileges |
| One migration is sufficient | Plausible. A hypothesis | The SQL ticket's review |
| The Edge function's code is unchanged | Holds on paper. Every new refusal arrives as `card_payments_disabled` or as a thrown claim | The existing Edge suite; the local proof through the real modules |
| The POS code is unchanged | Holds on paper. The new refusals show the existing message | The driver rebuilt at the candidate commit |
| The Dashboard is unchanged | Holds on paper | The report proof (§6.6) |
| No new APK | Conditional on four proofs: the installed build is the reviewed source; its release decision; the device is the designated till; its pairing is in the demo scope. The pilot shop's pairing is never reused | A fresh authorized read at the baseline. None exists today |
| Operator tooling is unchanged | **False.** A new generation is needed (§10.5) | The operations ticket |
| A hosted apply route is ready | **None is ready** | U11, its own owner decision |

What would falsify "no Edge, POS or APK change": a distinct client-visible refusal for the demo rules; one
environment per credential record; a Card action that reflects the remaining allowance or shows the
designated order. None is proposed. Each would be its own decision.

### 10.4 Named intentional changes to existing tests

No existing assertion is weakened, and each changed expectation is listed with its reason.

1. Every fixture call that today writes an enabled pilot row passes the expected revision. A fixture that
   starts from an empty store writes an OFF first. Calls that are refused today keep their answers.
2. Catalogue and privilege pins: the two new setter signatures and the two dropped ones, the six new
   functions, the five columns, the renamed scope CHECK, the index expression.
3. Lock-set checks of the runner: a claim past its fence shows the global lock, shared. A setter shows the
   global lock before its pilot-scope lock.
4. C17 changes its expectation as §8 states. A setter now waits behind another session's claim only when
   that claim has passed its fence. A claim that waits before its fence, one that returned earlier, and a
   replayed request delay no setter. A claim that reaches its fence while another session's setter holds or
   awaits the global lock is now refused. The SQL ticket lists every affected scenario from a full read.
5. C44 keeps its results. Its arming helper passes the expected revision. Its leg (e) is refused at the
   fence, with the same answer and no evidence.
6. A claim in the same transaction as its setter re-enters the lock and is unaffected.
7. Direct attempt inserts are unaffected by the fence. A direct pilot insert meets G-0 and G-9 only. A
   direct demo insert would meet G-0 to G-8, and no existing test makes one. The test that pins **D-075**
   residual (i) keeps its result.

### 10.5 Operator tooling — a new generation, not assumed ready

The earlier session tools were written for one bounded LIVE attempt in the pilot scope and live outside
the repository. A demo session additionally needs:

- two scopes in every check: the session's own, and the pilot tenant as protected;
- the expected revision in every ON form, pilot forms included;
- the binding in the authorization package and in the arming form;
- forms for the pin and for the closure — the closure form verifies the closure record in both cases: one
  OFF row and one event when the closure found an enabled demo row, none when the scope was already
  stopped;
- the private comparison of the three identifiers;
- the drain reads, the open-outcome reads and the read of attempts that need the provider;
- the fresh OFF of step 3, and the confirmation of every OFF by the revision its own call returned, read
  back as the latest — never by its reference alone;
- the committed read-back of step 12: the final transaction outcome first, then the enabled row by
  normalized reference, with "reference spent" read apart from "allowance unused";
- the independent read of the append-only arming history by normalized reference, for an arming whose
  outcome is uncertain;
- the master flag as the last start control: a positive confirmation that it is unset from step 2 until it
  is set at step 13, that change with a confirmation of its own, and a drift read before the till proceeds;
- the demo route for every planned OFF inside the demo comparison interval, and a separate intervention
  record for a pilot OFF used as containment;
- the private reads of Phase A — the binding row and the unpaid order — and the Phase B match of both, by
  id, against the written authorization;
- a judge that checks exactly one enabled row per reference and a latest row that is OFF at the close. It
  does not count OFF rows: a valid OFF may repeat, from either scope, any number of times.

Every pin of an earlier session — counts, versions, digests, builds — is re-derived at a fresh authorized
baseline. Nothing is carried over.

## 11. External gates and open decisions

Each is outside engineering. None is verified, and none is implied by this packet. No gate below is cleared
by a review of this draft or by the owner's approval of the architecture contract (**D-080**, 2026-12-16).
Whether this use is permitted is a question for the acquirer, the provider and
the accountant, each within their role — never for an agent. The existing LIVE gates of
[DEPLOYMENT](DEPLOYMENT.md) §18.1 step 9 apply unchanged, in addition.

**Two phases of the session ticket.** The proposed session ticket (§12, row 6) has two separately gated
phases ([DEPLOYMENT](DEPLOYMENT.md) §18.6, Order). **Phase A** is the non-charging preparation: the pin,
the configuration, the demo binding created `configured`, and the unpaid order — with the latest revision
OFF, the master flag unset and no start possible from its first step to its last. It needs its own
approval and the gates the table marks for it; it needs no payment authorization and implies none.
**Phase B** is the session. It needs every gate below, **Q-058** included, and the written authorization
X10. That authorization is issued only after Phase A, because it names identities that Phase A creates:
an approval given before those identities exist, or applied to them afterwards, authorizes nothing.

| # | Gate | Who | Needed before | State |
|---|---|---|---|---|
| X1 | Confirmation that BIZBOT's merchant account may be used for this exact demonstration: the exact transaction, the payer, the goods or service, and the permitted use of the terminal | The acquirer, to the owner | Phase B: the written authorization | Not confirmed. **Q-059** |
| X2 | The settlement recipient and its timing | The acquirer | Phase B: the written authorization | Not confirmed |
| X3 | Accounting guidance for the exact transaction: the document type and its issuer, the receipt wording, the timing, the tax treatment, and the handling of a cancellation or a refund | The accountant | Phase B: the written authorization (**Q-052**, **D-053** point 8, **Q-059**) | Open for the exact transaction |
| X4 | Production terminal provisioning and LIVE credentials | The provider | Phase A: the configuration step | Awaited (owner-reported) |
| X5 | The physical PIN pad and the merchant mapping of the production terminal, confirmed by the provider | The provider | Phase A: the configuration step | Not confirmed |
| X6 | The provider's LIVE answers still open in the register (**Q-048**, and **Q-049** for LIVE) | The provider | Phase B: the session | Open |
| X7 | The demo tenant and its own separately paired Android POS, created through the normal product flows | The owner | Phase A: the pin | Unknown |
| X8 | Hosted readiness — migration ledger, card state, Edge digest, installed build — by an authorized readiness check | A fresh authorized baseline | The hosted apply | Unknown. Not read |
| X9 | A new deployment token for the master flag | The owner | Phase B: the flag change of step 13. Phase A too, if the proven route that confirms the flag unset needs it | The earlier token was revoked (owner-confirmed) |
| X10 | A separate written authorization for exactly one attempt, issued after Phase A. It names the actual binding row and the actual order by their ids, the till, the approved transaction, the amount in ILS and the expiry. No placeholder and no retroactive approval. A different binding row, another order or a material change to the approved transaction voids it. The match is rechecked at step 10, before the arming | The owner | Phase B: the arming | Not given. Nothing here asks for it |
| X11 | A verified build: the installed POS build proven to be the reviewed source, with its release decision, on the designated till, paired in the demo scope | A fresh authorized read | Phase A: the order is created on that till. Rechecked for Phase B | Unknown |
| X12 | An answer to **Q-058** (N-1) | The owner, on the provider's evidence | Phase B: the first real LIVE attempt | Open |
| X13 | The approval of Phase A and, apart from it, the written approval of the pin. Neither authorizes a payment | The owner | Phase A | Not given. Nothing here asks for it |
| — | The measured drain bound (N-7) | The operations ticket | Any hosted handover | Not measured |
| — | The three route proofs ([DEPLOYMENT](DEPLOYMENT.md) §18.6): each setter call one statement in its own transaction, with its final outcome reported; the master flag effectively unset, with every change positively confirmed; the arming history readable independently | The operations ticket | Any hosted handover | Not shown |
| U11 | The hosted apply route: the migration provenance on hosted against `main` | A separate owner decision and workstream | The hosted apply | Open. No route is ready today |
| U12 | The merchant of record and the permitted use | The owner, with the acquirer, the provider and the accountant, each within their role | Phase B: the written authorization | Open. **Q-059** |

**Design positions this draft is written on.** The review found them suitable for the draft, subject to
its corrections. They are not approvals to implement.

| # | Position |
|---|---|
| U1 | The demo scope is identified by a private, one-time pin. The branch foreign key is kept. The three identifiers are compared privately before and after. The pin's approval is separate |
| U2 | A strict final revision check for every new claim on the application claim path, in both scopes, outgoing TEST included. Stored attempts stay recoverable |
| U3 | The authorization reference is spent when the arming commits |
| U4 | One attempt. An exact ILS amount between 1 and 5 000 minor units. A window of at most 120 minutes. These are ceilings; each written authorization names the actual amount and expiry |
| U5 | Both pilot setters return existing typed refusals. The database backstops are kept. Unexpected errors propagate |
| U6 | The pin and closure rows serve as the record, with full immutable attribution. The activation event is kept. No new event action |
| U7 | Recovery stays available while any outcome is open. A re-arming is refused, in the same environment too. No cutoff by time or by freeing. **Q-058** stays open |
| U8 | An opt-in harness in the repository, with one mandatory evidence run for this work. Existing CI is kept. The disposable local stack is created only under its own ticket |
| U9 | An owner-controlled permanent closure. The immediate OFF is separate |
| U10 | Compatible earlier TEST records stay under their original references. No retargeting and no sharing across merchants. Recovery is checked in both directions. The provider's own support is the provider's to state (X5, X6) |

## 12. Ticket sequence

Only the first Work ID is approved, and for documentation only. The others are proposals for the planner.
The contract is reviewed, approved and merged before any dependent engineering starts.

| Order | Work ID | Content | Touches | Gate before it starts |
|---|---|---|---|---|
| 1 | `BIZBOT-PAYMENTS-ZCREDIT-DEMO-CONTRACT-001` | This documentation contract | `docs/` only | Approved for documentation. Independent review, then the owner's merge approval |
| 2 | `BIZBOT-PAYMENTS-ZCREDIT-DEMO-SQL-001` (proposed) | One forward migration, pgTAP, concurrency scenarios, updated pins. The **SQL proving layer** of T-024 (§6.1): it asserts no provider count | `supabase/migrations`, `supabase/tests` | The contract merged ([AGENT_WORKFLOW](AGENT_WORKFLOW.md) §9). Its own approval |
| 3 | `BIZBOT-PAYMENTS-ZCREDIT-DEMO-LOCAL-PROOF-001` (proposed) | The local integration harness and its evidence. The **integration proving layer** of T-024: the legs of items 8, 9, 14, 16 and 17, through the real handler and a fake provider | Opt-in test support only | Ticket 2 reviewed. Its own approval |
| 4 | `BIZBOT-PAYMENTS-ZCREDIT-DEMO-OPS-001` (proposed) | The new operator tool generation, the run sheet, the measured drain bound, the three route proofs, a rehearsal on a clone | Outside the repository; the final text of [DEPLOYMENT](DEPLOYMENT.md) §18.6 and [RUNBOOKS](RUNBOOKS.md) §8 | Both proving layers complete: tickets 2 and 3 accepted, with no T-024 item pending. Its own approval |
| 5 | `BIZBOT-PAYMENTS-ZCREDIT-DEMO-HOSTED-APPLY-001` (proposed) | Apply the migration on hosted. It writes no row | The hosted database | Its own exact approval. A fresh baseline. U11 settled |
| 6 | `BIZBOT-PAYMENTS-ZCREDIT-DEMO-LIVE-SESSION-001` (proposed) | Two separately gated phases. **Phase A**, non-charging: the pin, the configuration, the demo binding created `configured`, and the unpaid order. **Phase B**: one attempt and the session's close | Hosted, device, provider | Phase A: its own approval and the pin's separate written approval (X13), with the gates §11 marks for it; no payment authorization. Phase B: §11 complete, **Q-058** answered, and the written owner authorization X10, issued after Phase A |
| 7 | `BIZBOT-PAYMENTS-ZCREDIT-DEMO-CLOSURE-001` (proposed) | The demo closure and the reconciliation record | Hosted | The owner's decision to end |

## 13. Mapping of the two reviews of 2026-12-16 to the corrected clauses

§13.1 to §13.3 map the command-room review of the earlier addendum. §13.4 and §13.5 map the second
independent review, of the first documentation draft. Where the second review corrected a clause that the
first mapping cites, the row of §13.1 or §13.2 is brought up to date, and §13.4 carries the detail.

### 13.1 Blockers and major findings

| Finding | Correction | Corrected clauses |
|---|---|---|
| **Blocker 1** — one definition for an open outcome | The shortcut by class labels is removed. An attempt's outcome is open while the server's existing `unresolved` boolean is true, or it is `sent`, `unknown` or `released` with no resolution — derived from its actual outcome fields by the existing, unchanged classifier. A missing or invalid result is not proof of zero. The case table, the activation scope table (W-E: any open attempt; W-B: an open demo attempt; the operator's handover gate stricter than a same-scope renewal) and the narrowed scope of **Q-058** follow | [API_CONTRACT](API_CONTRACT.md) §4.55.11 point 8, and points 3 and 4 (W-B, W-E); **D-080** points 5 and 11; [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.4 note; T-024 item 6; **Q-058**; [DEPLOYMENT](DEPLOYMENT.md) §18.6 steps 5 and 9 and "Back to the pilot scope"; [RUNBOOKS](RUNBOOKS.md) §8; this packet §5 (R3, R29, R33), §6.7 (LK, LU with its seeds and negative controls), §7 group 8, §8 (C50, C51) |
| **Blocker 2** — fresh state for the closure and terminal changes | READ COMMITTED is required for the permanent closure and for every state-dependent demo terminal call, as for a new admission and an activation. The ordered lock comes first; the state is read in a new statement after the grant; the lock is kept to the commit; an unsupported isolation level is refused before any write. A separately authorized, ordinary OFF and a drain stay available at any level. The pin row's own update is in the lock inventory, the terminal-first order is kept, and approver eligibility is read again at the call's cutoff — its first statements after its last lock acquisition — before every enabling write (§13.4, B2) | §4.55.11 point 2 (L3, L5, the mode and path tables), point 7 (when the approver is checked; T-4 to T-8) and point 9; **D-080** points 4, 9 and 10; [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.8; T-024 items 11, 12, 13 and 17; this packet §7 groups 10, 14 and 16, §8 (C55, C62, C63) |
| **Major 1** — confirm the exact stop and never infer a rollback | An interruption before the confirmed step 3 is treated as unknown. A fresh authorized OFF is issued and confirmed by the revision its own call returned, read back as the latest; its revision is N, and an earlier OFF never substitutes. Steps 9 and 11 compare against that same N; any drift stops the activation, and N is never refreshed in place. A missing row during an arming in flight is inconclusive; a reference is declared spent or unspent only on a final transaction outcome (§13.4, B1); the enabled row is read back by normalized reference with its full designation, scope and revision; an ON is never resent blindly. An attempt committed earlier may still reach the provider after an OFF, so status and recording stay available. The session stop, the emergency containment and the permanent closure stay distinct | [DEPLOYMENT](DEPLOYMENT.md) §18.6 (steps 3, 9, 11, 12 and 14, "Why step 3 always writes an OFF", the interruption table, the three stops) and the §18.5 note; **D-080** points 5 and 6; §4.55.11 points 2 (L4) and 6; [RUNBOOKS](RUNBOOKS.md) §8; T-024 item 14; this packet §6.7 (LN), §8 (C47, C53, C56) |
| **Major 2** — make the proof distinguish the intended failure | C17 changes its expectation. C57 keeps its busy-writer leg and gains a separate exact-revision proof with a staged pause. C58 uses a synthetic holder of the shared lock. C60 runs each scope as the active one. C61 separates an active claim from a settled order and tests replay before and after the OFF. C62 and C63 assert the enabled mapping and its immutable identity and separate setter-mediated rotation from direct fixtures; C63 is now split by reachable state (§13.4, M2). A scenario without a proven pause point is inconclusive | T-024 items 8 and 15; [TESTING_STRATEGY](TESTING_STRATEGY.md) §6; this packet §8 (the table, the two "why" notes and the C57 staging), §9.2, §9.4 items 10 and 11 |

### 13.2 Other contract and evidence corrections

| # | Correction | Corrected clauses |
|---|---|---|
| 1 | The expected-revision rule is limited to an ON written through a setter. A direct database-owner row carries no expected revision: the trusted-writer limit is stated, and the no-client-write privilege boundary is tested. A same-scope pilot renewal is kept, and so is the missing-revision refusal of earlier ON forms | §4.55.11 point 3 (W-H and its limit) and point 4; **D-080** point 5 and residual (ix); T-024 items 4, 5 and 18; this packet §7 groups 2 and 7 |
| 2 | An admission that reaches the fence is told apart from the refusals that return earlier — TEST configuration denials, identity refusals and replay. **D-060** refusal precedence is preserved; its test needs a wait and is the precedence leg of C49, on the order-row barrier of C34 (a2) (§13.4, M2). The post-insert window recheck applies to bounded LIVE only; TEST and unbounded revisions get the fence-time check | §4.55.11 point 5; **D-080** point 7; the dated notes in **D-060** point 2 and in **D-075** residual (vi); T-024 items 8 and 10; this packet §7 group 13 and §8 (C49) |
| 3 | Guard and constraint tests are separate: an otherwise valid OFF isolates the revision-to-pin foreign key; the unique index's own failure is shown in a disposable control, apart from the trigger's two refusals (§13.4, minor b); one failing write never proves two errors | T-024 item 15; [TESTING_STRATEGY](TESTING_STRATEGY.md) §6; this packet §7 group 17 and §7.2 |
| 4 | Dispatcher, database and business evidence are matched per route, with statistics collection and timing controlled, the adapter's early refusal told apart from poll timing and limits, and only an eligible lookup expected after a restoration | This packet §6.4; [TESTING_STRATEGY](TESTING_STRATEGY.md) §6 |
| 5 | The run stops on every unexpected protected-tenant delta. Fixture actions and technical deltas are declared before each run. No demo-attributable business write to the protected tenants. Report amounts, receipt allocation and the upgrade case are checked | This packet §6.3, §6.6 and §9.4 item 4; T-024 item 16 |
| 6 | Object counts are estimates. Dropping the earlier signatures needs a dependency and permission review. The full earlier suite and its ACL expectations are rechecked on the SQL ticket. Pilot parity is promised only outside the explicitly changed behaviour. One migration and an unchanged Edge function, POS, Dashboard and APK stay conditional | §4.55.11 point 11; [DEPLOYMENT](DEPLOYMENT.md) §18.6, Migration PRE / POST; **D-080** residual (xi); this packet §9.2, §10.2 and §10.3 |
| N-1 to N-8 | Each position with its acceptance boundary | This packet §4 |

### 13.3 Readings and choices made while consolidating — for the reviewer

Each of these goes beyond the review's text, or is a choice of form. None is approved.

- **The closure also re-reads its approver** under its lock. The review asked for revalidation before
  sensitive enabling writes; the closure is not an enabling write.
- **The credential-reference lock** is now taken by the demo terminal setter itself, before its cutoff and
  before any row is changed; the terminal table's guard re-enters it (§13.4, B2). The earlier draft left
  that wait after the approver re-read.
- **A same-state terminal call** is answered as today, with no write, and is not a transition under T-5 to
  T-7.
- **The pilot terminal path** (T-9) gets no revalidation and no global lock.
- **Refusal codes** of the isolation rule, of the pin and of the closure are proposals inside the existing
  vocabulary. The SQL ticket fixes them.
- **The trusted writer.** A direct owner write at another isolation level, or with its own revision number,
  is outside the ordering guarantees; W-I is its only backstop.
- **A tenth pilot behaviour change** follows from the revalidation: §10.1 item 10.
- **D-060 point 2** says the final caller check immediately precedes the first action-specific write. Under
  **D-080** the non-waiting fence runs between the two. The dated note in **D-060** point 2 records it.
- **T-024 has 18 assertions.** The earlier addendum had 14; the list was restructured to carry the review's
  corrections.
- **Form of the edits.** No existing sentence is replaced. [API_CONTRACT](API_CONTRACT.md) §4.55.11 point 11
  holds a forward-amendment table instead of rewritten sentences, and the text of T-023 is not edited:
  T-024 item 18 extends its enumeration.
- **The interruption cases** are legs of C47, C53 and C56 and the local group LN. No scenario number beyond
  C63 is allocated.
- **The LU fixture** describes its synthetic rows by shape and pins no hosted count.

### 13.4 The second review — findings and revised clauses

The second independent review of 2026-12-16 read the first documentation draft and returned CHANGES
REQUESTED: two blockers, three major findings and minor notes. Each row names the correction, the clauses
that carry it, and what stays open.

| Finding | Correction | Revised clauses | Remaining gap |
|---|---|---|---|
| **B1** — the payment path could open before the read-back was complete | On the demo route the master flag stays unset from step 2 through the arming (step 11) and its committed read-back (step 12). It is set only afterwards, at step 13, as the last start control, by the separately approved operator, with a positive confirmation and a drift read before the till proceeds. The comparisons against N are unchanged — steps 5, 9 and immediately before the arming — and N is never silently replaced. The read-back verifies the enabled row by normalized reference: exactly one, the exact designation, the scope by the private comparison, the amount, ILS, an unexpired window, still the latest; it reads "reference spent" apart from "allowance unused". The order is the operator's, across two systems: nothing presents it as atomic or as a server guarantee, and a route that cannot keep the flag effectively unset stops at the operations review. The pilot's own procedures and the emergency kill order, the flag first, are unchanged. The interruption table gains an uncertain arming, a failed read-back, a later OFF, an uncertain flag change, an expiry or an abort with zero taps, and a late admitted claim. Containment is the flag unset, a fresh authorized OFF confirmed as the latest, the drain, and reconciliation by the original identity, with recovery available. A committed arming spends its reference with zero taps, and no ON, flag change or start is sent again automatically. An arming's outcome is a final transaction outcome: the completed call's result on a route proven to run one statement in its own transaction, never a result seen inside an unfinished transaction. When that is uncertain: a fresh OFF confirmed above N, then an independent read of the append-only arming history by normalized reference — a committed matching row is spent; a conflicting row, an unreadable result or a transaction in doubt means stop and reconcile. An OFF is confirmed by the revision its own call returned, never by a reference that another OFF may repeat | [DEPLOYMENT](DEPLOYMENT.md) §18.6 — "Route proofs", "The flag as the last start control", the handover sequence (steps 2, 3, 9, 11, 12, 13 and 14), "Back to the pilot scope", the interruption table and "Containment, in every row above" — and the §18.5 note; [API_CONTRACT](API_CONTRACT.md) §4.55.11 point 2 (L4), point 5 (Limits) and point 6 (the read-back row, the final transaction outcome, the flag order); **D-080** point 6, residual (xiii) and the alternative "the master flag set before the arming"; [RUNBOOKS](RUNBOOKS.md) §8 ("Confirming an OFF", "The flag last, on the demo route", "A refused or unanswered ON", "An arming without a tap, and other interruptions"); T-024 item 14; [IMPLEMENTATION_CHECKLIST](IMPLEMENTATION_CHECKLIST.md), the OPS row; this packet §5.6 (R48, R49), §6.7 (LE, LN), §8 (C47, C53), §9.4 item 13, §10.5, §11 (the route-proofs row) and §14.1 (A-6, A-7) | The flag order is a procedure, not a server rule (**D-080** residual xiii). The three route proofs are not shown until the operations ticket |
| **B2** — a credential-reference wait remained after the final approval check | One lock order for a demo terminal call: the terminal lock, the binding rows, the global lock shared and — for a creation or a replacement — the credential-reference lock. The setter now takes that lock itself, before its final re-read and before any row is changed, the retirement of the old row in a replacement included; the table guard then re-enters it. No reverse acquisition exists, and the no-wait-cycle argument covers it. The recheck has a precise cutoff: the call's first statements after its last lock acquisition, where it reads again the device row, the approver of an enabling call and the mutable gates. The stop path — OFF, drain, retirement — is checked once, before the lock. The pilot path (T-9) and the N-2 boundary of the claim are untouched. Nothing claims a lock on a membership or a device row to the commit. A local concurrency plan holds exactly that credential-reference lock and revokes the membership, or deactivates the device, during the wait: refusal with no changed binding, no retirement and no success event, and an unchanged-eligibility control. The pin's actor is checked against the proposed triple alone; the check for an approver of an already known scope belongs to the terminal binding and the orphan resolution only. So an owner of the demo tenant alone can authorize the first pin, and an unrelated owner and a wrong branch are negative controls | [API_CONTRACT](API_CONTRACT.md) §4.55.11 point 2 (the path table, L7 and the no-wait-cycle paragraph), point 4 (d) and point 7 (the Pin row, "When it is checked", "What the cutoff attests", T-4); **D-080** point 9, residual (xii) and two alternatives; [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.5 note; T-024 item 11; this packet §5.1 (R9), §5.6 (R50, R51), §7 groups 3, 9 and 10, §7.2, §8 (C62 and its note) and §13.3 | A wait inside a write itself can follow the cutoff and is not re-checked (**D-080** residual xii). The alternative that would cover it is named in **D-080** and is not adopted in this draft (§13.5) |
| **M1** — the setup dependency cycle, and the precision of the approvals | The proposed session ticket has two separately gated phases. Phase A is the non-charging preparation, under its own approval, with the latest revision OFF and no start possible throughout: the pin under its own separate written approval; the additive configuration; the demo binding created `configured` by the phase's operator through `app.set_payment_terminal`, under an attested owner of the demo scope, and read back privately; the unpaid order created on the designated till by the normal product flow, and read back privately. No hosted permission is inferred: each hosted step needs its own approval. Phase B needs every session gate, **Q-058** included, and a written authorization issued after Phase A. It names the actual binding row and order by their ids, the till, the approved transaction, the amount in ILS and the expiry: no placeholder and no retroactive approval. A different binding row, another order or a material change voids the match, which step 10 rechecks before the arming. The approvals are recorded as they stand: N-1 to N-8 are review recommendations incorporated as design text; the owner's record of 2026-12-15 accepts all eight for the documentation stage, and the record of 2026-12-16 restates N-2 as design text only; neither is attached, none approves implementing, and no external gate is cleared | [DEPLOYMENT](DEPLOYMENT.md) §18.6 (Order, items 5 and 7; step 10); **D-080** Status and point 12; [RUNBOOKS](RUNBOOKS.md) §8 ("One authorization, one attempt"); [IMPLEMENTATION_CHECKLIST](IMPLEMENTATION_CHECKLIST.md), the LIVE-SESSION row; this packet §1, §4 (its introduction), §5.6 (R52), §9.4 item 15, §11 (the phase paragraph, X9 to X13) and §12 row 6 | The owner's records are cited, not attached: a reader of the repository cannot check them. X13 and the content of Phase A are proposals of this draft (§13.5) |
| **M2** — test acceptance that is achievable and specific | Each assertion is assigned to its proving layer. The SQL layer (ticket 2) verifies database state, privileges, attempts and deterministic concurrency. The integration layer (ticket 3) verifies the real handler against a fake provider: counts, recording, reports and the integrated isolation evidence. A session without HTTP proves no provider count. Both layers are required before the operations ticket, and an item with a missing cross-layer leg stays pending. C57 keeps its control and requires recorded evidence that the pause is real, in the test leg and in the control. The precedence of the caller denial over a superseded revision needs a wait: it is the precedence leg of C49, on the order-row barrier of C34 (a2), with the OFF-only, caller-change-only and unchanged controls, and with the fixture's own writes counted apart. C63 is split by reachable state: an arming against a drain from `enabled`, in both orders; a rotation and an enabling with starts OFF, after which the old binding row cannot arm; G-4b alone, in a disposable direct fixture with a valid matching synthetic mapping on the same till, a different binding row and an unused allowance, with an admitted control; and the recovery of an earlier attempt in a leg of its own | T-024 — its introduction, the layer named in each item, and items 8, 9, 11, 13 and 16; [TESTING_STRATEGY](TESTING_STRATEGY.md) §6, both bullets; **D-080** point 12; [IMPLEMENTATION_CHECKLIST](IMPLEMENTATION_CHECKLIST.md), the SQL, LOCAL-PROOF and OPS rows; this packet §5.1 (R4), §5.2 (R22), §6.1 (the layer table, "Two proving layers, two tickets" and the item table), §6.4, §6.7 (LE), §7 groups 12 and 13, §8 (C48, C49, C57, C62, C63 and the notes), §9.2, §9.3, §9.4 item 14 and §12 rows 2 to 4 | The staging premise of C57 (b) and the exact fixture writes of C63 (c) are settled on the SQL ticket, from the final code (§14.2). Nothing was run |
| **M3** — protected-tenant and closure evidence made consistent | A *demo comparison interval* is defined: from after the pin to the last step before a pilot hand-back, each phase inside it with its own PRE and POST. The pre-pin setup and the hand-back write pilot rows by design and lie outside it. Inside it every planned OFF is the demo OFF, by the demo route, and writes nothing in the pilot organization. Either scope's authorized OFF stays available for emergency containment; a pilot OFF used so writes one pilot revision row and one event, is recorded as a separate intervention, and that run reports no unchanged pilot baseline. The zero-write statement is restricted to an otherwise eligible start from the scope that is not enabled, refused at the configuration check, the fence or the admission trigger. The declared device-session renewal, an earlier refusal's own evidence, existing recovery and independent trading are kept, and so is the bar on demo-attributable business writes to the pilot or a third tenant. A closure that finds an enabled demo row appends exactly one OFF row and its event, atomically with the closure; an already stopped scope needs none; the closure record is verified in both cases; a repeat writes nothing; attempts, history and recovery stay intact. Unchanged total row counts and an unconditional closure-owned OFF are no longer required | [API_CONTRACT](API_CONTRACT.md) §4.55.11 point 4 (Events), point 5 ("What returns before the fence") and point 9; **D-080** points 8 and 10 and its Consequences; [DEPLOYMENT](DEPLOYMENT.md) §18.5 note and §18.6 ("Why step 3 always writes an OFF", the three stops, "POST of a session — the demo comparison interval", Rollback); [RUNBOOKS](RUNBOOKS.md) §8 ("Scope handover and stop"); [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.7 (Writers); the requirement line of [SECURITY_AND_THREAT_MODEL](SECURITY_AND_THREAT_MODEL.md) §12 and T-024 items 16 and 17; this packet §5.3 (R32), §5.4 (R38, R39), §6.3, §6.7 (LE, LH, LI), §7 groups 14 and 15, §9.3 and §10.5 | None identified in this pass |
| **Minor (a)** — an OFF's limits, and the qualifiers of the cap refusal | A demo OFF takes no limit from its caller: no amount, currency, window or designation. The stored `window_until` stays non-null, set by the server. The cap refusal after a decline carries the qualifiers of C61 wherever it is stated: after the decline, the revision still enabled, a fresh operation with the current order revision | §4.55.11 point 4 (c); **D-080** points 3 and 8; [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.7 (the bounds CHECK); T-024 item 2; this packet §5.2 (R14, R24, R26), §6.7 (LB) and §7.1 | None identified |
| **Minor (b)** — reference tests | Padded and compatibility variants are tested at the canonicalizing setter. By direct write, a non-canonical reference meets the trigger's canonical-form refusal; two canonical references that differ only in case meet the trigger's normalized comparison and, in a disposable control without that trigger rule, the unique index's own named failure | T-024 items 3 and 15; [TESTING_STRATEGY](TESTING_STRATEGY.md) §6; this packet §5.2 (R13), §7 groups 6 and 17, §7.2 and §13.2 row 3 | None identified |
| **Minor (c)** — which waits, and which rules of the admission trigger | Only a claim that has passed its fence, and so holds the global lock shared, makes a writer wait on that lock. A wait or a return before the fence, a replayed request and a re-entry in the same transaction are distinct cases. Of the admission trigger, a direct pilot insert meets G-0 and G-9 only, and a direct demo insert G-0 to G-8 | §4.55.11 point 2 (L2, L4) and point 5 (b), the sentence after the G table; **D-080** point 7 (b) and residual (vi); this packet §7 group 12, §8 ("Changes to existing scenarios and tests"), §10.1 items 1 and 9 and §10.4 items 4, 6 and 7 | None identified |
| **Minor (d)** — the setters' guarantees against the trusted direct writer; private audit data | Lock-before-draw and the paired event are properties of a row written through a setter, and of the closure's OFF row. A row written directly by the database owner is the exception: its number is drawn before the trigger takes the lock, and it has no paired event. The pin row retains actor identifiers and executor metadata, described as private audit data | §4.55.11 point 2 (L1), point 3 (the trusted-writer limit) and point 4 (its introduction); **D-080** point 4; [DOMAIN_MODEL](DOMAIN_MODEL.md) §8.7 ("Trigger and lock", Writers) and §8.8 (tenant scoping, access); the requirement line of [SECURITY_AND_THREAT_MODEL](SECURITY_AND_THREAT_MODEL.md) §12 and T-024 item 4; this packet §5.1 (R1) and §7 group 7 | None identified |
| **Minor (e)** — the processor's report against the bank credit | The processor's report of a transaction and the actual bank credit are separate evidence: six different facts are listed where five were. No local run proves settlement | [DEPLOYMENT](DEPLOYMENT.md) §18.6 (POST of a session); the requirement line of [SECURITY_AND_THREAT_MODEL](SECURITY_AND_THREAT_MODEL.md) §12 and the closing paragraph of T-024; [TESTING_STRATEGY](TESTING_STRATEGY.md) §6; this packet §5.4 (R41), §6.1 (layer F), §6.4 and §14.4 | None identified |

### 13.5 The second review — choices beyond its text, and what stays open

Each of these goes beyond the review's text, is a choice of form, or is a gap that this pass does not
close. None is approved.

- **A wait inside a write (B2).** The cutoff follows the call's last lock acquisition. A uniqueness or a
  foreign-key check inside one of the call's own writes can still wait behind another transaction's row,
  and nothing is read again after it. The claim's insert has the same limit after its final caller check.
  It is **D-080** residual (xii). A re-read as the last statements of every enabling call, undoing the
  call's own writes when it fails, would cover it: **D-080** lists it as an alternative that this draft
  does not adopt, and the choice is the review's. The SQL ticket lists every such wait from the final code.
- **The flag order is a procedure (B1).** No server rule ties the arming, its read-back and the flag change
  together. It is **D-080** residual (xiii). Its protection is the three route proofs of the operations
  ticket and the stop at the operations review. None of the three is shown today.
- **X13 and the content of Phase A (M1).** The review asked for two separately gated phases. This draft
  adds the gate row X13 — the approval of Phase A and, apart from it, the pin's written approval — names
  the phase's operator as the one who creates the `configured` binding, under an attested owner of the demo
  scope, and puts the unpaid order in Phase A. Each is a proposal.
- **The owner's records (M1).** N-1 to N-8 are recorded as review recommendations incorporated as design
  text. The draft also states that the owner's record of 2026-12-15 accepts all eight for the
  documentation stage. That record is a local one and is not attached, so a reader of the repository
  cannot check the statement.
- **Where the precedence leg lives (M2).** In C49, because the barrier of C34 (a2) is a pilot-scope LIVE
  fixture. T-024 item 8 owns the assertion.
- **Legs, not new numbers (M2).** The credential-reference legs are part of C62, and the four parts of C63
  keep its number. No scenario number above C63 is allocated, and T-024 keeps 18 items.
- **The integration leg of the fence (M2).** Group LE carries it. LE now also stages a claim whose revision
  is superseded before its fence, so the handler's behaviour after a fence refusal is counted for the
  busy-writer case and for the superseded-revision case.
- **Added rows.** §5.6 (R48 to R52), §9.4 items 13 to 15, the route-proofs row and X13 of §11, and
  assumption A-7 are new. No existing section, requirement, scenario or gate is renumbered.
- **A defined term (M3).** "Demo comparison interval" is introduced so that the pre-pin setup and the pilot
  hand-back, which write pilot rows by design, are never compared against an unchanged pilot baseline.
- **Kept as the review asked.** C61's wording; C17's distinction between a stale and a freshly prepared
  ON; the separate F-2 and F-4 legs of C57; C58's synthetic holder; the active scope per run of C60; the
  exact comparisons against N; the one-use reference; and the distinction between a lost claim answer and
  a lost provider answer.
- **Form of this pass.** Only this draft's own proposed clauses and dated additions were edited. No
  sentence of the base is replaced. **D-080** stays PROPOSED, and the next free IDs are unchanged.

## 14. Assumptions, unverified behaviours, and what a local proof cannot establish

### 14.1 Assumptions

Each is an **ASSUMPTION**. None is verified.

- **A-1.** The demo tenant — organization, restaurant, branch, owner, employee, menu item and a separately
  paired Android POS — is created through the normal product flows before any pin. This design adds no
  onboarding shortcut.
- **A-2.** The demo scope's merchant of record is BIZBOT's own business, represented by
  `<DEMO_RESTAURANT>`. Owner-reported; **Q-059**.
- **A-3.** The hosted store's latest revision is an OFF row and no attempt has an open outcome. To be read
  under a fresh authorized baseline.
- **A-4.** The hosted configuration's `environment` is unknown. The design does not depend on its present
  value.
- **A-5.** The demonstration is one payment. A later attempt needs a fresh written authorization.
- **A-6.** Every writer runs in READ COMMITTED, as the PostgREST route does today. Under **D-080** the
  server refuses the state-dependent paths otherwise. That each operator setter call is one statement in
  its own transaction, and that the route reports that transaction's final outcome, stays an assumption
  until the operations ticket proves it ([DEPLOYMENT](DEPLOYMENT.md) §18.6, route proofs).
- **A-7.** The master flag can be kept effectively unset on every running instance of the function, and
  each change of it can be positively confirmed. Unverified. It is a route proof of the operations ticket,
  and without it the procedure stops at the operations review.

### 14.2 PostgreSQL behaviours stated from general knowledge, not from a run

Each has a named test in §7 or §8.

- A non-waiting lock request is not granted while a conflicting request already waits.
- A parameter cannot be added by `CREATE OR REPLACE`.
- An identity value is drawn before a BEFORE INSERT trigger runs.
- A multi-column foreign key skips a row with a NULL column.
- A transaction does not conflict with its own advisory lock.
- In READ COMMITTED a new statement of a VOLATILE function reads a fresh snapshot.

Also unverified: the database-side timeout of a claim (N-7); the premise of the C57 staging (§8); the
bodies of the existing concurrency scenarios other than the heads of C17 and C44 and the leg (a2) of C34;
that a uniqueness or a foreign-key check inside a write can wait behind another transaction's row — the
basis of **D-080** residual (xii), which has no test of its own in this plan; which writes of the
re-created routines can wait in that way, since they were not enumerated from the source; whether the
product's own revocation and deactivation paths wait behind a demo terminal call's locks; and how the
operator route confirms a flag change and ends a setter call's transaction (§11, the route proofs).

### 14.3 Isolation and release status

| Area | Status |
|---|---|
| Organization, branch, owner, order and binding | The design specifies the scope. Runtime proof is pending, including an unrelated tenant, a wrong branch, a device, a KDS and a revoked actor |
| Authorization and private audit | Operator-only access, an attested owner and a recorded executor, explicit revokes, server-held credentials and an independent owner sign-off are kept. No personal or payment data in evidence |
| Money and state | One exact integer ILS amount, one order and one attempt per committed authorization. The existing state machine is preserved. No automatic recharge and no invented resolution |
| Hosted, hardware and external approvals | Unverified. U11, U12 and the gates of §11 are kept; X12 follows N-1; X13 and the route-proofs row are new in this draft. Nothing is inferred from a merchant number, a submitted form, local tests, a source revision or a review of this draft |
| Scope of the review | A read-only source and design comparison. All future tests are unexecuted |

### 14.4 What a local proof cannot establish

A local pass of both proving layers would prove the database rules and the handler's behaviour against a
fake provider, the recording path included. It establishes nothing about the provider's production
behaviour, the PIN pad, the deployed function, the installed build, the hosted state, the processor's
report of a transaction, the bank credit or settlement, and it replaces no gate of §11. **A local success
grants no permission to charge.**
