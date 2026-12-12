# STATE_MACHINES.md — RestoFlow State Machines (Authoritative for Transitions)

> **Status — FROZEN: M0A architecture baseline, approved at RF-004.** Authored under RF-001, independently reviewed by Codex (RF-002), corrected under RF-003, and verified in a final Codex pass; the architecture freeze was **approved by the human owner, Saleh, at RF-004**. The explicit RF-001 invariants remain binding; decisions **D-001..D-028** are the frozen M0A baseline. Open questions **Q-001..Q-024** remain **Accepted Open** (per **DECISION D-027** — tracked, gating only their dependent tickets; none resolved or guessed). Changes to this frozen baseline now require the architecture-change procedure (a new ticket, independent review, and human approval). Any remaining inline pre-freeze status notes are superseded by this RF-004 approval. See [DECISIONS.md](DECISIONS.md) and [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md).

**Status:** M0A architecture-baseline document, frozen as the M0A architecture baseline at RF-004 (approved into the frozen M0A baseline (RF-004)) (RF-001).
**Owner of this topic:** This document is the single source of truth for **state transitions** of every stateful entity in RestoFlow. It owns the *allowed transition tables*, *forbidden transitions*, *terminal states*, *who/condition/reason/audit/offline/reversibility* per transition.

**This document does NOT own:**
- Entity fields/relationships → see [DOMAIN_MODEL.md](DOMAIN_MODEL.md).
- Money/discount/void-vs-refund accounting rules and receipt numbering → see [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md).
- RLS, role permissions, isolation tests, audit-event storage → see [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md).
- Outbox/inbox, idempotency, conflict resolution mechanics → see [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md).
- RPC contracts that *execute* sensitive transitions → see [API_CONTRACT.md](API_CONTRACT.md).
- Print/hardware adapter behaviour → see [PRINTERS_AND_HARDWARE_SPEC.md](PRINTERS_AND_HARDWARE_SPEC.md).
- The decision log → see [DECISIONS.md](DECISIONS.md); the open-question register → see [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md).

The **state value enumerations** below are **PROPOSED** by **DECISION D-018** (pending ChatGPT + Codex review + Saleh approval; not frozen — RF-001 §8 explicitly directs us to evaluate, not assume the listed values are final). While this draft stands, this document MUST NOT add, rename, or remove a state value independently; it only defines transitions over those proposed values. The proposed enumerations in [DECISIONS.md](DECISIONS.md) (D-018) and this document MUST agree verbatim.

---

## 0. Conventions used in every transition table

Each transition row carries these columns. The legend applies to all 10 machines.

> **Convention — `(create)`:** A `(create) → <state>` row denotes the row insertion that brings an entity into its initial state; `(create)` is **not** a stored status value but the act of inserting the row directly into the named initial state.

| Column | Meaning |
| --- | --- |
| **From → To** | The state change, over the PROPOSED state values only. |
| **Actor** | Who may perform it: a membership role key (`org_owner`, `restaurant_owner`, `manager`, `cashier`, `kitchen_staff`, `accountant`), a *device identity* (POS/KDS), the *server* (system/RPC), or a *PIN session* human on a paired device. Roles are membership-scoped per **DECISION D-004**; `platform_admin` is **not** a membership role (**DECISION D-026**) — platform administration is a separate explicitly-audited grant, not a tenant membership, and its actions follow the separate admin path (**D-012**). `accountant` is **strictly read-only** (**DECISION D-028**; **OPEN QUESTION Q-017** — may not ship in MVP) and therefore performs **no** state transition or mutation in any machine. |
| **Conditions** | Preconditions that must hold (scope checks, prior state, related-entity state). Scope/permission enforcement is owned by [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md); this column states the *domain* precondition. |
| **Reason/Approval** | Whether a free-text reason and/or an explicit authorizing role is REQUIRED. |
| **Audit** | Whether an append-only `audit_events` row is REQUIRED (**DECISION D-013**). "Always" means every occurrence; "Yes(sensitive)" means it is a sensitive mutation that MUST flow through an RPC SECURITY DEFINER path (**DECISION D-011/D-012**). |
| **Offline** | `Yes-provisional` = may occur offline on the device, applied locally, server-authoritative on sync (**DECISION D-010/D-020**); `No-online-only` = requires server; `Server-only` = only the server may originate it. |
| **Reversible** | Whether the transition can be undone, and by which counter-transition (e.g. void vs cancel vs kitchen recall). Terminal-state entries are irreversible by definition. |

**Global rules (apply to all machines):**

- **SECURITY REQUIREMENT:** every transition marked `Yes(sensitive)` MUST execute through a PostgreSQL RPC SECURITY DEFINER function that authorizes the actor and writes the audit row atomically (**DECISION D-011, D-012**). No Flutter client may mutate these directly; no service-role key ships in clients.
- **SECURITY REQUIREMENT:** a transition performed offline is **provisional**. On reconnect the server re-validates actor authority, device validity, employee validity, and current entity revision (**DECISION D-022** idempotency via `device_id` + `local_operation_id`). A revoked device or removed employee acting during the offline window has its provisional transitions **rejected** on sync (**RISK R-007**, **OPEN QUESTION Q-009** offline validity window).
- Any transition NOT listed in a machine's allowed table is **FORBIDDEN**. The "Forbidden / invalid" subsection lists the high-value illegal moves explicitly to make tests concrete, but the *allowed table is exhaustive*.
- All money implications use integer minor units (**DECISION D-007**); no floating point appears in any payload accompanying a transition.
- Sync-relevant deletions are tombstones (`deleted_at`), never hard deletes (**DECISION D-020**); deletion is modelled as a state transition where the machine has one (e.g. `cancelled`/`voided`), not as row removal.

---

## 1. Order

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `draft → submitted → accepted → preparing → ready → served → completed`; plus `cancelled` (pre-production, terminal) and `voided` (post-submission, requires authorization+reason, terminal).
**Terminal:** `completed`, `cancelled`, `voided`.
**Takeaway rule (RESTAURANT-OPERATIONS-V1-001, review B3):** takeaway/pickup orders follow the **same** chain — `ready → served → completed`. `served` for a takeaway order **is the customer pickup**; the POS/KDS/Dashboard *display* it as **"Picked up"**, but the persisted state is `served` and there is **no** `picked_up` state. The pre-implementation draft of this rule ("takeaway skips `served`, `ready → completed`") is **superseded**: `ready → completed` is not a legal direct transition for any order type (the server's auto-completion of a served+settled order is a settlement **side effect** — ORDER-AUTO-COMPLETION-001 below — never a manual transition). Authoritative RPC behaviour: [API_CONTRACT.md](API_CONTRACT.md) §4.32.
**Takeaway rule — display clause narrowed (ORDER-EDIT-001, DECISION D-043):** the rule above is kept; only its "displayed Picked up" clause is narrowed. An order can rest at `served` while kitchen work of the order is still live: an Add-items round opened on a `served` order (§1.3), or — the case this narrowing is made for — a sent-order edit that closed an emptied original work unit (§1.1 edit rows) while the edit's own round holds its new or REMAKE lines. That edit-made `served` closes the original ticket only: it is **not** the customer pickup and **not** a table service. Therefore, while any service round of the order is active (`submitted`..`ready`; exposed to clients as `has_active_round`), the POS (`orderStatusLabelFor`, the table recovery sheet) and the Dashboard (`statusLabelFor`) MUST NOT display "Picked up" or "Served"; they display the active round's stage ("In kitchen" / "Ready"). "Picked up" / "Served" is displayed only once no round is active. The KDS is unchanged (it already admits a `served` parent with an active round for its round tickets only). The persisted state is still `served` (no `picked_up` state, **D-018**). Not yet implemented (no code yet): to be implemented by ORDER-EDIT-001E (POS) and ORDER-EDIT-001G (Dashboard); design record [ORDER_EDIT_DESIGN](ORDER_EDIT_DESIGN.md) §8.2 step 16.

### 1.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| draft → submitted | cashier / manager / restaurant_owner / org_owner (PIN session on paired device) | order has ≥1 non-voided order_item; branch_id + restaurant_id + organization_id set; receipt sequence provisional id reserved (**D-021**) | No | Always | Yes-provisional | Yes → via void/cancel only (no "unsubmit"); see Forbidden |
| submitted → accepted | server (on POS/KDS confirmation) / manager / cashier | order valid; price/modifier snapshots captured (**D-008**) | No | Always | Yes-provisional | No direct reverse (forward only; terminate via void) |
| submitted → cancelled | cashier / manager / restaurant_owner / org_owner | no production started (no order_item past `queued`/`preparing`) | Reason REQUIRED | Yes(sensitive) | Yes-provisional | Terminal |
| accepted → preparing | server / kitchen_staff / KDS device | ≥1 kitchen_ticket exists and is `acknowledged`/`in_preparation` | No | Always | Yes-provisional | No |
| accepted → cancelled | manager / restaurant_owner / org_owner | no production started | Reason REQUIRED | Yes(sensitive) | Yes-provisional | Terminal |
| preparing → ready | server / kitchen_staff / KDS device | all non-voided order_items `ready` (or kitchen tickets bumped) | No | Always | Yes-provisional | Reversible by kitchen recall at *ticket* level (see §3); order may return preparing if a recalled ticket reopens |
| ready → served | cashier / manager / server | **any order type** (review B3): dine-in = served at the table; takeaway = customer pickup (displayed "Picked up"). *(ORDER-EDIT-001, **D-043**: the server also applies this edge inside `app.edit_order` when an edit empties a `ready` original work unit while other live lines remain; the write-once `ready_at` is preserved, never cleared or changed, and that `served` is neither a pickup nor a table service — see the narrowed takeaway rule above and the note below the table.)* | No | Always | Yes-provisional | No |
| submitted → served *(ORDER-EDIT-001, **D-043**)* | server — only inside `app.edit_order` (sync op `order.edit`); never requested by a client | the edit emptied the ORIGINAL work unit (the order's lines with no `service_round_id`) while other live lines remain on the order; UNPAID order (no live `completed` payment); either kitchen mode; `ready_at` is **not** stamped (stays NULL) and no ready-feed occurrence is written | No separate reason (the edit's own reason rules apply, §2.1 note) | Always (via `order.edited`) | No-online-only | No |
| accepted → served *(ORDER-EDIT-001, **D-043**)* | server — only inside `app.edit_order` | as `submitted → served` above (emptied original unit in `accepted`; `ready_at` stays NULL) | No separate reason (as above) | Always (via `order.edited`) | No-online-only | No |
| preparing → served *(ORDER-EDIT-001, **D-043**)* | server — only inside `app.edit_order` | as `submitted → served` above (emptied original unit in `preparing`; `ready_at` stays NULL) | No separate reason (as above) | Always (via `order.edited`) | No-online-only | No |
| served → completed | cashier / manager / server | **any order type**; payment settled per money spec (see [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md)) | No | Always | Yes-provisional | No |
| submitted → voided | manager / restaurant_owner / org_owner, **and a cashier by default** (STAFF-CASHIER-PERMISSIONS-001; UNPAID orders only; disableable per-cashier via `permissions.void_order='false'`) | post-submission termination; **no `completed` payment** (paid-order void is REJECTED, D-023/D-024) | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only by default (see ASSUMPTION below) | Terminal |
| accepted → voided | manager / restaurant_owner / org_owner | post-submission termination | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| preparing → voided | manager / restaurant_owner / org_owner | post-submission termination; kitchen tickets cancelled as side-effect | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| ready → voided | manager / restaurant_owner / org_owner | post-submission termination | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| served → voided | manager / restaurant_owner / org_owner | allowed only when **no `completed` payment exists**; if any `payment` is `completed`, the void is **REJECTED in MVP** (would require the deferred refund flow, **D-024**) | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |

> **DECISION D-043 (ORDER-EDIT-001 — closing an emptied original work unit):** A sent-order edit (`order.edit` → `app.edit_order`, [API_CONTRACT §4.45](API_CONTRACT.md); design record [ORDER_EDIT_DESIGN](ORDER_EDIT_DESIGN.md) §8.2 step 16) reads an order as kitchen **work units**: the ORIGINAL ticket, whose stage is `orders.status`, and each service round (§1.3), whose stage is its own status. When an edit empties a round in `submitted`..`ready`, that round becomes `voided` (§1.3). When it empties the original unit in `submitted`..`ready` while other live lines remain, the server moves the order to `served` in the same transaction — through the three edit rows above or the existing `ready → served` edge. `ready_at` is never stamped by this jump: a unit closed from `submitted`/`accepted`/`preparing` keeps `ready_at` NULL, and a unit closed from `ready` keeps its existing write-once stamp (PSC-001C; `orders_ready_at_check` allows it on `served`). This `served` closes the emptied original ticket; it is **not** a customer pickup and **not** a table service, because the order still has an active round holding the edit's new or REMAKE lines. The jump exists because completion could otherwise never be reached; the order still completes only through the completion rules of §11. No state is added (**D-018**), and the table above stays exhaustive. Not yet implemented (no code yet): to be implemented by ORDER-EDIT-001A.

> **SECURITY REQUIREMENT (paid-order void):** In MVP a **paid** order (any associated `payments` row in `completed`) MUST NOT be voided at all — the void is **REJECTED** because reversing the completed payment would require the deferred refund flow (**D-024**; `completed → voided` is FORBIDDEN on the payment, **D-023**). Under **STAFF-CASHIER-PERMISSIONS-001** a cashier voids an **UNPAID** order **by default** (disableable per-cashier via `permissions.void_order='false'`); a cashier carrying that explicit deny CANNOT void. The canonical test's protected invariant (**T-006**) is preserved and strengthened: **no role — not even a privileged one — may void a PAID order in MVP** (`completed` payment ⇒ REJECTED). (Where no completed payment exists, the standard authorized-actor + reason + audit void path of §1.1 applies.) See [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md).

> **DECISION D-024 (order terminal + pre-completion cancel/void):** `completed` is **TERMINAL**: `completed → voided` and `completed → cancelled` are **FORBIDDEN**. Pre-completion `cancel`/`void` is allowed **only** when it is valid for the current state (per §1.1) **AND no `completed` payment exists** for the order. If a `completed` payment exists, any pre-completion `cancel`/`void` MUST be **REJECTED in MVP** — undoing it would require the deferred refund flow (refunds **DEFERRED**, see [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md)). Historical completed records are never rewritten to simulate a refund.

> **DECISION D-025 (pay-first / independence of payment and fulfillment):** Payment lifecycle (§5) and order fulfillment (§1) are **INDEPENDENT axes**; quick-service **PAY-FIRST** is supported. Eligible order states in which a payment may be **started** are `submitted`, `accepted`, `preparing`, `ready`, `served`; **excluded**: `draft`, `cancelled`, `voided`, `completed`. Cash payment does **not** require `ready`/`served` first. Payment completion does **not** auto-advance fulfillment (it does not imply food prepared/ready/served or order completed). An order reaches `completed` only when fulfillment is satisfied **AND** (for a chargeable order) payment is `completed`.

> **IMPLEMENTATION NOTE (ORDER-COMPLETION-001) — D-025 is now ENFORCED IN CODE, and `served → completed` is reachable.** Two long-standing gaps between this frozen document and the shipped backend are closed; **no decision changed**:
> 1. **The payment gate was never enforced.** D-025 above requires that an order reach `completed` only when payment is `completed`, but `app.update_order_status` contained **no payment check** — an UNPAID order could be completed. The state machine now enforces it: completing an order with no `completed` payment is refused with the stable domain error **`order_not_paid`**, and nothing is written. This affects **only** the `→ completed` transition, which no client previously performed, so no shipped behaviour regressed. **Caveat, since RESOLVED:** D-025 says *"for a **chargeable** order"*, and when this note was written **no chargeable flag existed in the schema** (the word appeared only in prose), so the gate applied to **every** order. **ORDER-AUTO-COMPLETION-001 gave it a definition — `grand_total_minor > 0` IS "chargeable"** — and a **zero-total** order is therefore NON-CHARGEABLE: it owes nothing, settles with no payment row, and `app.record_payment` now refuses to charge it at all (`order_not_chargeable`). See the note below and [API_CONTRACT §4.32d/§4.34](API_CONTRACT.md). Completion still creates **no** payment and changes **no** payments row — payment and fulfillment remain independent axes; the gate only makes fulfillment *wait*.
> 2. **No client could reach the transition.** The KDS is the only status writer and its highest value is `served`, so orders accumulated. `served → completed` is now reachable from the owner/manager **Dashboard** via `app.owner_complete_order` (see [API_CONTRACT §4.32c](API_CONTRACT.md)), a JWT front that delegates to the **same** single state machine (`app.apply_order_status_transition`) the PIN/device front uses. Authorized actors are `cashier` / `manager` / `restaurant_owner` / `org_owner` (the RPC's allowlist; `kitchen_staff` and `accountant` are denied). **NOTE:** the actor column in the §1.1 table above names *"cashier / manager / server"*, but **`server` is not one of the six frozen membership role keys** (D-017) — the RPC's allowlist is authoritative.
>
> **RESOLVED (RESTAURANT-OPERATIONS-V1-001, review B3):** the **takeaway** fork this note used to flag is gone. The shipped RPC behaviour — one shared chain, `ready → served` permitted for every order type, and — for every order that travels the production/served chain — `served → completed` being the route to `completed` (the zero-total `printer_only` submit exception in §1.2 is the one authorized path that never enters that chain) — **is** the canonical model, and this document, the shared Dart domain (`packages/domain` `OrderStateMachine`), and [API_CONTRACT.md](API_CONTRACT.md) §4.32 now all state it identically. A takeaway `served` is the customer **pickup** (display wording "Picked up"; no `picked_up` state). *(Narrowed — ORDER-EDIT-001, **D-043**: the server-side `served` of an edit that closed an emptied original work unit is not the pickup, and while any service round of the order is active the POS and the Dashboard display the round's stage, never "Picked up" / "Served"; see the narrowed takeaway rule in §1.)*

> **IMPLEMENTATION NOTE (ORDER-AUTO-COMPLETION-001) — `served → completed` now fires AUTOMATICALLY when the order is fully paid. No decision changed; no transition was added.** D-025 above already says an order reaches `completed` when fulfillment is satisfied **AND** payment is `completed`. Until now that conjunction had to be applied by a human clicking a button. It is now applied **by the system, in the same transaction as the operation that made it true**:
> - **Direction A** — a transition lands on `served` and the order is **already** fully paid (the KDS bump).
> - **Direction B** — an **already-`served`** order becomes fully paid (a POS payment / "pay later").
>
> Both chain the one internal helper `app.try_auto_complete_order` at the tail of the operation, under the order row lock the operation **already holds** (`orders FOR UPDATE` is the first lock both `app.apply_order_status_transition` and `app.record_payment` take) — so there is **no new lock, no new lock order and no deadlock**, and no polling job or scheduled worker exists. **The transition table above is UNCHANGED:** direction A chains a **second, already-legal single-step** transition (`served → completed`); it does not widen the machine, and an order still in the kitchen is never completed early.
>
> - **"Fully paid" is a SETTLEMENT test, not a marker test** (`app.order_is_fully_settled`): a live completed payment whose **`amount_minor >= orders.grand_total_minor`** (integer minor units, D-007). This matters because `app.apply_discount` recomputes `grand_total_minor` and is guarded only by *terminal* status — and since a paid order is deliberately still non-terminal (D-025), a later, smaller discount can raise the total back above the frozen payment amount. The payment is never falsified; **the target moves under it**. The same predicate now also hardens the **manual** D-025 gate, so "fully paid" has exactly one definition in the system. See [API_CONTRACT §4.32d](API_CONTRACT.md). (**The discount hole itself is now closed** by `MONEY-SETTLEMENT-CONSISTENCY-001` — see the note below — but the amount-aware test remains necessary regardless: it is what keeps an **under-covered** order visibly unsettled instead of falsely paid.)
> - **A served UNPAID order stays ACTIVE.** That is the point: it is a real exception and must stay visible in *Awaiting close*. The rule never fabricates a payment to force a closure.
> - **The automatic step does not re-run the role gate** — authorization already passed on the *triggering* operation, and the completion is a system-rule consequence of it, not a second human decision. (Concretely: direction A's actor is `kitchen_staff`, who **is** denied the *manual* `→ completed`; re-entering the role-gated core would emit a spurious denial on every KDS bump of a paid order.) The **manual** fronts keep the role gate exactly as frozen.
> - **The manual `owner_complete_order` (§4.32c) is now a RECOVERY action**, not the normal way an order closes — it remains for an order the rule did not close (served and paid before this shipped, or a fail-soft miss). Its audit is stamped `completion_mode='manual'`; the automatic one carries `completion_mode='automatic'` + `completion_trigger`, on the same canonical `order.status_updated` action key (still **money-free**, T-003).
> - **ZERO-TOTAL = NON-CHARGEABLE = SETTLED (human decision).** D-025 says an order completes when fulfillment is satisfied **AND** *(for a **chargeable** order)* payment is `completed` — and the ORDER-COMPLETION-001 note above recorded honestly that **no chargeable flag existed in the schema**. It now has a definition: **`grand_total_minor > 0` IS "chargeable".** A **zero-total** order (comped, 100%-discounted) **owes nothing**, so it is **settled with no payment row — and none is ever created for it.** It therefore auto-completes on `served` like any other settled order. A **positive-total** order is unchanged: it settles only when a live completed payment **covers** the current total. A **negative** total (unreachable under the `orders` CHECK) **fails closed**. All of this lives in the **one** predicate `app.order_is_fully_settled`, which the automatic paths and the manual recovery RPC both consult — there is no second zero-total exception anywhere.
>   - **The audit does not lie about it:** a zero-total completion records `payment_status = 'not_chargeable'`, never `paid` — `audit_events` is append-only (**D-013**) and must never assert a payment that was not taken.
>   - **Consequence — DECIDED, not left open (MONEY-SETTLEMENT-CONSISTENCY-001):** a comped order that auto-completes becomes **terminal and therefore NON-VOIDABLE**, where before it was voidable (it carries no completed payment, so the RF-062 void guard never fired). The human decision is that **`completed` stays TERMINAL, exactly like any other completed order — there is NO special `completed → void` path for a zero-total order** (that would be the first crack in D-024, and post-completion correction is a policy question of its own). What changed instead is the **surface**: the POS no longer offers a Cancel button on an order it knows is terminal, and no longer gates that button on the payment marker. See [API_CONTRACT §4.34](API_CONTRACT.md).
>   - **Post-completion correction (refund / reversal / re-open) remains DEFERRED** and needs its own policy ticket. It is deliberately NOT solved by widening the state machine.

> **IMPLEMENTATION NOTE (MONEY-SETTLEMENT-CONSISTENCY-001) — the DISCOUNT axis is now frozen at payment.** **DECISION D-025** keeps payment and fulfillment independent, which means a fully-PAID order is still `submitted`/`served` — **not terminal** — and `app.apply_discount` was guarded **only** by terminal status. It could therefore re-base `grand_total_minor` **underneath a settled payment**. Now: an order carrying a **live completed payment** refuses **any** discount mutation, in **either** direction (raising *or* lowering the total — after the guest is charged, a price change is a **refund**, and **D-023** makes a completed payment TERMINAL). The order row is locked `FOR UPDATE` first, so a payment cannot race the guard. A **non-chargeable** zero-total order carries no payment and stays discountable. No lifecycle state or transition changed. See [API_CONTRACT §4.5 and §4.34](API_CONTRACT.md).

> **ASSUMPTION (void offline):** `void` is treated as `No-online-only` because it is a privileged, audited financial reversal and offline authorization staleness is a live risk (**R-007**, **Q-009**). If the pilot requires offline voids, this becomes a provisional transition gated by a cached privileged PIN session within the offline window; flagged here rather than silently allowed.

> **ASSUMPTION (`accepted` is retained, not redundant):** The model distinguishes `submitted` (order captured by POS, idempotency id assigned) from `accepted` (kitchen/business acknowledgement that the order is admitted for production). One might argue `submitted` and `accepted` collapse for a single-station setup, but they are kept distinct because: (a) cancellation policy differs (cancel is permitted in both pre-production states but production may begin only after `accepted`); (b) multi-station/KDS acknowledgement (**§3** kitchen_ticket `acknowledged`) maps cleanly onto `accepted`; (c) future auto-accept vs manual-accept configuration. We therefore PROPOSE retaining both states rather than dropping one (approved into the frozen M0A baseline (RF-004)). No order state is considered redundant in this draft.

### 1.2 Forbidden / invalid transitions (non-exhaustive, illustrative)

- `completed → *`, `cancelled → *`, `voided → *` — all terminal; **FORBIDDEN**.
- `draft → cancelled` is **FORBIDDEN** as a distinct path: a `draft` order that is abandoned is discarded locally before submission (no receipt sequence consumed); `cancelled` applies only to *submitted/accepted* pre-production orders. (A draft never entered the server-authoritative lifecycle.)
- `draft → accepted` / `draft → preparing` — **FORBIDDEN** (must pass `submitted`).
- `submitted → completed` — **FORBIDDEN as a general edge**, with ONE narrow exception documented below: a **zero-total order on a `printer_only` branch**, which `app.submit_order` settles inside the submit transaction itself (a zero balance is already settled, **D-025**). No new state is introduced.
- `submitted → served` — **FORBIDDEN as a general edge**, with ONE narrow, server-only exception documented below (**KITCHEN-PRINT-DUAL-001C** / **KITCHEN-DISPATCH-ENFORCE-001**). No state is added or renamed by that exception (**D-018** is intact); it is a *dispatch* route, not a new lifecycle stage. *(Amended — ORDER-EDIT-001, **D-043**: the "ONE narrow, server-only exception" above now reads **exactly two server-only routes**, neither reachable by a client: (1) `app.apply_direct_print_dispatch`, the `printer_only` dispatch route of the note below, which stays the **only *dispatch* route** to this edge; and (2) `app.edit_order`, closing an emptied original work unit (§1.1 edit rows) on either kitchen mode, only while other live lines remain and only on an unpaid order. Neither route adds or renames a state.)*

> **IMPLEMENTATION NOTE (KITCHEN-PRINT-DUAL-001C + KITCHEN-DISPATCH-ENFORCE-001) — the `printer_only` dispatch route, and the ONE legal `submitted → served` edge.** This doc predated the dual kitchen-workflow model and forbade `submitted → served` outright while the shipped code already performed it; that contradiction is resolved here in favour of the implemented, now guard-enforced behaviour.
> - **Two orthogonal axes.** `branches.kitchen_workflow_mode ∈ {kds, printer_only}` is how a BRANCH consumes orders; `orders.dispatch_mode ∈ {kds, direct_print}` is how THAT order was dispatched. They are separate columns with separate CHECKs.
> - **The edge.** On a `printer_only` branch the kitchen ticket **is** the printed POS ticket — there is no KDS device to acknowledge/prepare/ready it. `app.apply_direct_print_dispatch` therefore promotes the freshly `submitted` order straight to `served` in the SAME `app.sync_push` transaction, stamps `dispatch_mode='direct_print'` + a write-once `ready_at`, serves its items and writes ONE money-free `order.status_updated` audit. A concurrent `sync_pull` can never observe an intermediate active state.
> - **This is the ONLY legal route to that edge.** It is server-internal (`app.apply_direct_print_dispatch` is granted to no client role) and it never fires on a `kds` branch. *(Amended — ORDER-EDIT-001, **D-043**: it remains the only **dispatch** route to `submitted → served` and still never fires on a `kds` branch, but it is no longer the only route to the edge. `app.edit_order` is the second server-only route: an edit that empties a `submitted` original work unit, on either kitchen mode, while other live lines remain on an unpaid order — see the `submitted → served` bullet above and the §1.1 edit rows.)*
> - **It is ENFORCED at ingest, not merely requested (KITCHEN-DISPATCH-ENFORCE-001).** `app.sync_push` validates the requested `dispatch_mode` against the AUTHORITATIVE `branches.kitchen_workflow_mode` — read from the SESSION-derived scope, never the payload — BEFORE `app.submit_order` runs, so a refusal creates no order at all. `direct_print` requires an affirmative `printer_only` read (taken `FOR SHARE`, which serializes acceptance against concurrent mode changes); anything else — including a missing or tombstoned branch row — fails CLOSED with the terminal typed error `dispatch_mode_not_allowed`. An unknown dispatch value is `invalid_payload`. A defensive belt inside `app.apply_direct_print_dispatch` re-proves the branch mode and raises a dedicated internal SQLSTATE that `sync_push` normalizes to the same typed error, so no raw SQLSTATE or branch-mode detail ever reaches a client. Before this, enforcement was CLIENT-ONLY and a forged `direct_print` on a KDS branch could strand an order invisible to both the board and the printer.
> - **Compatibility.** A client that OMITS `dispatch_mode` (every pre-001C build, and the modern POS on a kds branch) is defaulted to `kds` and accepted on EVERY branch mode; on a `printer_only` branch such a **chargeable** order stays `submitted` and still gets its kitchen dispatch row from `app.submit_order`'s branch-mode gate — but a **zero-total** one completes immediately (next bullet).
> - **Accepting `direct_print` does NOT mean the order ends `served`.** On a `printer_only` branch `app.submit_order` itself creates the kitchen dispatch row AND auto-completes a **zero-total** order, because a zero balance is already settled (**D-025**). By the time `app.apply_direct_print_dispatch` runs, that order is terminal, so it correctly declines with `dispatched=false` / `not_eligible`. Final states on a `printer_only` branch:
>   - `direct_print` + **chargeable** → `served`, `dispatch_mode='direct_print'`, revision 2, `dispatched=true`; completes later on settlement.
>   - `direct_print` + **zero-total** → **`completed`, `dispatch_mode='kds'`, revision 2, `dispatched=false`** — the `submitted → served` promotion never runs; this is the `submitted → completed` exception above.
>   - absent/`'kds'` + chargeable → stays `submitted`; completes on settlement.
>   - absent/`'kds'` + zero-total → **`completed`** inside the submit transaction.
> - **Completion is always settlement-driven, never print-driven.** A served order completes ONLY through the normal settlement rule (**D-025**, `app.order_is_fully_settled`) — never as a side effect of a successful print; the zero-total case is the same rule applied to a zero balance, not a second exception. The kitchen dispatch LEDGER row (written by `app.submit_order`), `apply_direct_print_dispatch`'s `dispatched` outcome, and the POS's own local physical print are three distinct things. This lifecycle predates KITCHEN-DISPATCH-ENFORCE-001 and is unchanged by it. See [API_CONTRACT §4.41](API_CONTRACT.md).
- `served → preparing` (dine-in "back to kitchen") — **FORBIDDEN at order level**; achieved only via kitchen recall of a ticket (**§3**), which may pull the order back to `preparing` through the ticket machine.
- `ready → completed` as a **direct** transition — **FORBIDDEN for every order type** (review B3). For any order that entered a production/served path — including a **CHARGEABLE** `direct_print` order — the legal completion transition is `served → completed`, applied **after settlement**; the system's auto-completion of a served + fully-settled order (ORDER-AUTO-COMPLETION-001 above) chains that already-legal single step as a settlement side effect, is not a `ready → completed` edge and never skips `served`. **The one authorized exception to "completion is reached via `served`" is the ZERO-TOTAL `printer_only` submit** documented above: `app.submit_order` completes such an order directly `submitted → completed`, because its balance is already settled (D-025) — it never reaches `served` and never reaches the direct-print promotion. **Physical print success is not the completion trigger on either path, and no other `submitted → completed` transition is authorized by that exception.**
- `completed → voided` / `completed → cancelled` — **FORBIDDEN** (`completed` is TERMINAL, **DECISION D-024**); post-completion correction is a refund, which is **DEFERRED** (payment `refunded`, **Q-011** tips aside) — see [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md). Historical completed order records are never rewritten to simulate a refund.
- A cashier-initiated `* → voided` when the cashier carries an explicit `permissions.void_order='false'` deny — **FORBIDDEN**; and **any** `* → voided` of a **PAID** order (regardless of role) — **FORBIDDEN** (SECURITY REQUIREMENT above). A default cashier voiding an UNPAID order is **permitted** (STAFF-CASHIER-PERMISSIONS-001).
- `cancelled` after any order_item reached `preparing` — **FORBIDDEN**; once production has started the only termination is `voided`. This is the canonical **cancelled (pre-production) vs voided (post-submission/post-production)** boundary.

### 1.3 Service rounds — additional kitchen work units (PSC-001C)

**Stored states (values of the Order enumeration, §1):** `submitted → accepted → preparing → ready → served`; plus `voided`.
**Terminal:** `voided`. `served` is the round's resting end: no transition leaves it except the whole-order void cascade.
> **Doc debt closed (ORDER-EDIT-001) — strictly descriptive of the implemented server behaviour** (PSC-001C, PRINTER-ONLY-CLOSE-ALL-ROUNDS-AND-RELEASE-TABLE-008; the operations are contracted in [API_CONTRACT §4.14](API_CONTRACT.md)). `public.order_service_rounds` holds the ADDITIONAL kitchen work units of one open order. The parent stays ONE order and ONE bill, and a round carries no money (payments, discounts and totals stay on the order, **D-007**). The ORIGINAL submitted order is work unit 1 and has no round row: its stage is `orders.status` (§1.1), and its items carry `service_round_id` NULL. Each later unit is a round numbered from **2** (`round_number` = max + 1 over every round of the order, voided or deleted ones included, allocated under the parent lock and never reused); its items carry that round's `service_round_id`, and a composite FK proves the round belongs to the same order. A round is **not** one of the ten **DECISION D-018** machines and adds no state value: its `status` CHECK admits only values of the Order enumeration (`submitted`, `accepted`, `preparing`, `ready`, `served`, `voided`), and it has no `draft`, `cancelled` or `completed`. Its `ready_at` is a write-once stamp: NULL before `ready`, required on `ready`/`served`, optional on `voided`, never cleared. Rounds are written only by `SECURITY DEFINER` RPCs (RLS denies every client INSERT/UPDATE/DELETE). **No order or round transition moves `order_items.status`:** items keep their insert status (`pending`) except in the whole-order void cascade and the `printer_only` direct-print promotion (§1.2), which serves the order's `pending` items (a sent-order edit, **D-043**, additionally retires single lines, §2.1 note). A line's kitchen stage is therefore read from its work unit, never from the item. The rows tagged ORDER-EDIT-001 are decided by **D-043** and not yet implemented (to be implemented by ORDER-EDIT-001A); every other row is implemented today.

#### 1.3.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| (create) → submitted | POS device; cashier / manager / restaurant_owner / org_owner (PIN session), via `order.items_add` → `app.add_order_items` | parent order `dine_in` or `takeaway`, status `submitted`..`served`, no live `completed` payment; submit-parity pricing, sellability and modifier checks; the added items are inserted `pending` in the new round; the parent's status is **never** moved (its totals and `revision` are updated); on a `printer_only` branch one `service_round` kitchen dispatch is written in the same transaction | No | Always (`order.items_added`; refusals `order.items_add_denied`) | No-online-only (direct `sync_push` call, no outbox) | n/a (a round ends only as `served` or `voided`) |
| submitted → accepted | KDS device only; kitchen_staff / manager / restaurant_owner / org_owner, via `order.round_status` → `app.update_round_status` | parent order not `voided`/`cancelled` (`parent_order_voided`) and not `completed` (`parent_order_completed`); single step forward only | No | Always (`order.round_status_updated`; refusals `order.round_status_denied`) | No-online-only (direct KDS call; the board re-syncs on the next pull) | No (forward only) |
| accepted → preparing | as `submitted → accepted` | as `submitted → accepted` | No | Always | No-online-only | No |
| preparing → ready | as `submitted → accepted` | as `submitted → accepted`; stamps the write-once `ready_at` | No | Always | No-online-only | No |
| ready → served | KDS device (kitchen_staff / manager / restaurant_owner / org_owner) or POS device (cashier / manager / restaurant_owner / org_owner), via `order.round_status` | as `submitted → accepted`; chains the automatic completion decision (`app.try_auto_complete_order`, trigger `round_served`) under the held parent lock (§11) | No | Always | No-online-only | No |
| submitted / accepted / preparing / ready → served (printer-only closure) | server — only `app.terminalize_printer_only_rounds`, inside the completion of an order on a `printer_only` branch (manual or automatic, §11) | the order completes in the same transaction; `ready_at` is stamped only when absent; a `voided` round is never touched | No | Always (`order.rounds_closed_printer_only`, once per sweep) | Server-only | No |
| submitted / accepted / preparing / ready / served → voided (order-void cascade) | server — only as the cascade of a whole-order void (`app.void_order`, §1.1) | the parent moves to `voided` in the same transaction; the round's `void_reason` is stamped and its `ready_at` preserved | Reason REQUIRED (the order void's) | Yes(sensitive) (via `order.voided`) | No-online-only | Terminal |
| (create) → submitted *(ORDER-EDIT-001, **D-043**)* | server — only inside `app.edit_order` (sync op `order.edit`) | at most one round per edit, carrying `edit_id` and numbered like any round; it holds the edit's lines that land in a round ([ORDER_EDIT_DESIGN](ORDER_EDIT_DESIGN.md) §8.3); on the paper channel it gets no dispatch or print of its own (the change slip covers it) and is closed at completion by the printer-only closure above | No separate reason (the edit's own reason rules apply, §2.1 note) | Always (via `order.edited`) | No-online-only | n/a |
| submitted / accepted / preparing / ready → voided (edit-emptied) *(ORDER-EDIT-001, **D-043**)* | server — only inside `app.edit_order` | the edit retired every live line of the round; `voided_by_edit_id` is set (CHECK ⇒ status `voided`); unlike a cascade-voided round it does not block completion (§11) | Reason REQUIRED (the edit's `reason_code`; only removing changes can empty a round) | Always (via `order.edited`) | No-online-only | Terminal |

#### 1.3.2 Forbidden / invalid transitions

- `voided → *` — terminal; **FORBIDDEN**. `served → *` except the whole-order void cascade (`served → voided`) — **FORBIDDEN** (no backward move and no recall of a round).
- Skips, backward moves and `from = to` (e.g. `submitted → preparing`, `ready → preparing`, `served → ready`) — **FORBIDDEN**: `app.update_round_status` returns `invalid_transition`. The only moves outside this single-step ladder are the server-only rows of §1.3.1 (the printer-only closure, the order-void cascade and the ORDER-EDIT-001 edit-emptied void).
- A production step (→ `accepted` / `preparing` / `ready`) from any device but a KDS, or `ready → served` from a device that is neither KDS nor POS — **FORBIDDEN** (`invalid_device_type`); a role outside the device's set — **FORBIDDEN** (`permission_denied`).
- Any round transition on a `voided`/`cancelled` parent (`parent_order_voided`) or a `completed` parent (`parent_order_completed`) — **FORBIDDEN**.
- An independent round void — **FORBIDDEN**: no RPC exists for it; a round becomes `voided` only through the whole-order void cascade *(or, ORDER-EDIT-001 / **D-043**, when an edit empties it)*.
- Opening a round on an order that is not `dine_in`/`takeaway` (`order_not_dine_in`), not in `submitted`..`served` (`order_not_eligible`) or that carries a live `completed` payment (`order_already_settled`) — **FORBIDDEN**; so is any direct client write to `order_service_rounds` (RLS).

---

## 2. Order item

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `pending → queued → preparing → ready → served`; plus `voided`, `cancelled` (terminal).
**Terminal:** `voided`, `cancelled`. (`served` is the normal end-of-life but is non-terminal in the enumeration because an item may still be voided post-service alongside an order void; see Forbidden.)
> Note: `served` is the normal **resting end-of-life on the happy path** — parent order completion closes the line rather than moving the item to a separate "completed" status; `voided` is reserved for post-service reversal.

### 2.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| pending → queued | server / cashier / POS device | parent order in `submitted`/`accepted`; routed to a kitchen station | No | Always | Yes-provisional | No (forward) |
| queued → preparing | kitchen_staff / KDS device / server | parent order `accepted`/`preparing`; kitchen_station_item `in_preparation` | No | Always | Yes-provisional | Reversible only via kitchen recall (§4) |
| preparing → ready | kitchen_staff / KDS device | station finished item | No | Always | Yes-provisional | Reversible via recall (§4) |
| ready → served | cashier / server | dine-in delivery to guest | No | Always | Yes-provisional | No |
| pending → cancelled | cashier / manager *(ORDER-EDIT-001, **D-043** — edit-originated, through `app.edit_order`: a cashier whose `void_order` is not denied, manager, restaurant_owner or org_owner; UNPAID orders only; online only; see the note below)* | parent order pre-production; item never produced | Reason REQUIRED | Yes(sensitive) | Yes-provisional | Terminal |
| queued → cancelled | cashier / manager *(ORDER-EDIT-001, **D-043** — edit-originated, through `app.edit_order`: a cashier whose `void_order` is not denied, manager, restaurant_owner or org_owner; UNPAID orders only; online only; see the note below)* | item not yet `preparing` | Reason REQUIRED | Yes(sensitive) | Yes-provisional | Terminal |
| pending → voided | manager / restaurant_owner / org_owner *(ORDER-EDIT-001, **D-043** — edit-originated, through `app.edit_order`: also a cashier whose `void_order` is not denied; UNPAID orders only; see the note below)* | item correction post-submission | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| queued → voided | manager / restaurant_owner / org_owner *(ORDER-EDIT-001, **D-043** — edit-originated, through `app.edit_order`: also a cashier whose `void_order` is not denied; UNPAID orders only; see the note below)* | post-submission correction | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| preparing → voided | manager / restaurant_owner / org_owner *(ORDER-EDIT-001, **D-043** — edit-originated, through `app.edit_order`: also a cashier whose `void_order` is not denied; UNPAID orders only; see the note below)* | post-production correction; cancels linked kitchen_station_item | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| ready → voided | manager / restaurant_owner / org_owner *(ORDER-EDIT-001, **D-043** — edit-originated, through `app.edit_order`: also a cashier whose `void_order` is not denied; UNPAID orders only; see the note below)* | post-production correction | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| served → voided | manager / restaurant_owner / org_owner *(ORDER-EDIT-001, **D-043** — edit-originated, through `app.edit_order`: also a cashier whose `void_order` is not denied; UNPAID orders only; see the note below)* | comp/error after service; allowed only when **no `completed` payment exists** on the parent order — if the order has a `completed` payment the item void is **REJECTED in MVP** (would require the deferred refund flow, **D-024**) | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |

> **DECISION D-043 (ORDER-EDIT-001 — edit-originated item `cancelled` / `voided`):** A sent-order edit (`order.edit` → `app.edit_order`, [API_CONTRACT §4.45](API_CONTRACT.md); design record [ORDER_EDIT_DESIGN](ORDER_EDIT_DESIGN.md) §8.2–§8.3, §9.2) is the first writer of a single item's `cancelled` / `voided` on a live order. [API_CONTRACT](API_CONTRACT.md) §4.2 `update_order_item` and §4.6 `void_item` are realized for open unpaid orders by §4.45; no standalone item RPC is added. The edit applies **close-and-insert**: a removed, reduced or modified line is **retired**, and the remainder, replacement, continuation and `+N` delta rows are new `order_items` rows; a kept line's row, status and amounts are never changed. A retired line becomes `cancelled` iff the order's kitchen channel is KDS and the line's work unit (the order status for the original ticket, the round status for a round, §1.3) is still `submitted`; otherwise it becomes `voided`. Because item statuses do not advance with the kitchen (§1.3), the "pre-production" condition of the `→ cancelled` rows is judged on the line's work unit, never on the item's own status.
> - **Who.** A cashier whose `void_order` capability is not denied (`app.cashier_capability_allowed(..., 'void_order')`, default ON — owner decision 2), manager, restaurant_owner or org_owner, on **UNPAID** orders only (otherwise `order_already_settled`). A denied cashier gets `permission_denied` / `removal_not_permitted` for any remove, reduce or modify; additions and quantity increases need no extra right. With the per-branch switch `order_edit_finished_food_manager_only` ON (default OFF), on the KDS channel only manager+ may remove, reduce or modify a line in a `ready` or `served` unit (`permission_denied` / `finished_food_needs_manager`). On the paper channel every line counts as stage `printed`, so the switch has no effect there.
> - **Reason, audit, offline.** Any removing change requires `reason_code` (`other` also requires `reason_text`), else `reason_required`; the retired row's `void_reason` is `order_edit:<reason>`. Every edit is audited through the per-line `order.edited` event (refusals `order.edit_denied`), and every refusal is decided before the first write. Edit-originated retirement is **online only** (`No-online-only`), including the two `→ cancelled` rows.
> - **Provenance, not states.** The retired row records `removed_by_edit_id` and `removed_kitchen_stage` (`submitted`, `accepted`, `preparing`, `ready`, `served` or `printed`); the new rows record `edit_id`, and a row that replaces a retired line also records `replaces_order_item_id`. CHECKs tie a removal to status `voided`/`cancelled` and to a recorded stage, and the four columns are write-once (fields: [DOMAIN_MODEL.md](DOMAIN_MODEL.md) §6.2). The **D-018** item enumeration is unchanged.
> - A **standalone** item void (outside an edit) stays manager / restaurant_owner / org_owner, as the rows above specify. Not yet implemented (no code yet): to be implemented by ORDER-EDIT-001A.

### 2.2 Forbidden / invalid transitions

- `voided → *`, `cancelled → *` — terminal; **FORBIDDEN**.
- `preparing → cancelled` / `ready → cancelled` / `served → cancelled` — **FORBIDDEN**; once an item entered production the only removal is `voided` (mirrors order-level cancel-vs-void boundary).
- `served → ready`, `ready → preparing`, `preparing → queued` without a recall event — **FORBIDDEN**; backward movement is exclusively a kitchen recall (§4) that the order_item follows.
- `pending → preparing` (skipping `queued`) — **FORBIDDEN**.
- Cashier-initiated `* → voided` when the cashier carries an explicit `void_order='false'` deny, or **any** void of a PAID order — **FORBIDDEN** (SECURITY REQUIREMENT, §1). A default cashier voiding an UNPAID order is permitted (STAFF-CASHIER-PERMISSIONS-001). *(Narrowed — ORDER-EDIT-001, **D-043**, to match §2.1: for order **items**, a default cashier may move a **single** item of an UNPAID order to `voided` **only through a sent-order edit** (`app.edit_order`); a standalone cashier item void stays FORBIDDEN (manager / restaurant_owner / org_owner per §2.1). The whole-order void cascade of a cashier's permitted order void (§1.1, §11) is unchanged. An edit-originated `* → cancelled` / `* → voided` is FORBIDDEN for a cashier carrying the `void_order='false'` deny (`removal_not_permitted`), on a PAID order for every role (`order_already_settled`), and — with `order_edit_finished_food_manager_only` ON — for a cashier on a line in a `ready`/`served` unit on the KDS channel (`finished_food_needs_manager`).)*

---

## 3. Kitchen ticket

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `new → acknowledged → in_preparation → ready → bumped`; plus `recalled` (`bumped → in_preparation`, audited), `cancelled`.
**Terminal:** `bumped`, `cancelled`.
> Note on `recalled`: per D-018 a recall is the audited transition `bumped → in_preparation`. `recalled` is a **transition / audit marker**, not a persistent stored status value: it is the *named action/audit reason* for that transition, and the ticket's resting state after recall is `in_preparation`. (See ASSUMPTION below.)

### 3.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| new → acknowledged | kitchen_staff / KDS device | ticket displayed at station; corresponds to order `accepted` | No | Always | Yes-provisional | No |
| acknowledged → in_preparation | kitchen_staff / KDS device | station begins; order moves toward `preparing` | No | Always | Yes-provisional | No |
| in_preparation → ready | kitchen_staff / KDS device | all station items ready | No | Always | Yes-provisional | Reversible via recall |
| ready → bumped | kitchen_staff / KDS device | expo/bump confirms completion | No | Always | Yes-provisional | Reversible via recall (`bumped → in_preparation`) |
| bumped → in_preparation (**recalled**) | kitchen_staff / manager / KDS device | ticket bumped in error or remake needed | **Reason REQUIRED** (recall reason) | Always (audited recall, D-018) | Yes-provisional | This *is* the reverse; re-bump returns to `bumped` |
| new → cancelled | server / manager | parent order/item cancelled or voided pre/post production | Reason REQUIRED (propagated) | Yes(sensitive) | Yes-provisional | Terminal |
| acknowledged → cancelled | server / manager | parent order cancelled/voided | Reason REQUIRED | Yes(sensitive) | Yes-provisional | Terminal |
| in_preparation → cancelled | server / manager | parent order voided | Reason REQUIRED | Yes(sensitive) | No-online-only (follows order void) | Terminal |
| ready → cancelled | server / manager | parent order voided | Reason REQUIRED | Yes(sensitive) | No-online-only | Terminal |

### 3.2 Forbidden / invalid transitions

- `bumped → *` except the audited recall `bumped → in_preparation` — **FORBIDDEN**.
- `cancelled → *` — terminal; **FORBIDDEN**.
- `new → in_preparation` (skipping `acknowledged`) — **FORBIDDEN**.
- `ready → acknowledged`, `in_preparation → acknowledged`, `in_preparation → new` — **FORBIDDEN**; the only backward path is the explicit `bumped → in_preparation` recall.
- Recall without a reason — **FORBIDDEN** (recall is always audited, D-018).
- `bumped → cancelled` — **FORBIDDEN**; a bumped ticket whose order is later voided is handled by the order/payment void at the order level, not by cancelling a terminal ticket.

> **ASSUMPTION (`recalled`):** D-018 lists `recalled` as the transition `bumped → in_preparation`. We model it as a transition + audit reason, with `in_preparation` as the resting state, rather than introducing a separate persistent `recalled` resting state. This avoids an ambiguous state with no defined exits while honouring the proposed enumeration. Flagged for reviewer (Codex) confirmation rather than silently dropped.

---

## 4. Kitchen station item

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `queued → in_preparation → ready → bumped`; plus `voided`.
**Terminal:** `bumped`, `voided`.

### 4.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| queued → in_preparation | kitchen_staff / KDS device | parent kitchen_ticket `in_preparation` | No | Always | Yes-provisional | Reversible via ticket recall |
| in_preparation → ready | kitchen_staff / KDS device | item finished at station | No | Always | Yes-provisional | Reversible via ticket recall |
| ready → bumped | kitchen_staff / KDS device | item bumped | No | Always | Yes-provisional | Reversible if parent ticket recalled (`bumped → in_preparation`) |
| queued → voided | manager / restaurant_owner / org_owner | linked order_item voided | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| in_preparation → voided | manager / restaurant_owner / org_owner | linked order_item voided | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| ready → voided | manager / restaurant_owner / org_owner | linked order_item voided | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |

### 4.2 Forbidden / invalid transitions

- `bumped → *` except return via parent ticket recall (`bumped → in_preparation`) — **FORBIDDEN** as a standalone item move; recall is driven by the kitchen_ticket machine (§3).
- `voided → *` — terminal; **FORBIDDEN**.
- `queued → ready` (skipping `in_preparation`) — **FORBIDDEN**.
- `bumped → voided` — **FORBIDDEN** (terminal; handled via order/item void at higher level).
- Backward `ready → in_preparation`/`in_preparation → queued` without a recall — **FORBIDDEN**.

---

## 5. Payment

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `pending → tendered → completed`; plus `voided`, `failed`; `refunded` (**DEFERRED**).
**Terminal:** `completed`, `voided`, `failed`.
> **Independence note (D-025):** payment and order fulfillment are independent axes; **PAY-FIRST** is supported. A payment may start while the order is in `submitted`/`accepted`/`preparing`/`ready`/`served` (excludes `draft`/`cancelled`/`voided`/`completed`). Completing a payment does **not** auto-advance fulfillment.

### 5.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| pending → tendered | cashier / manager (PIN session) | order in an eligible pay-first state — `submitted`/`accepted`/`preparing`/`ready`/`served` (**D-025**); amount in integer `_minor` units (**D-007**); single currency per order (**Q-007**) | No | Always | Yes-provisional | Reversible by `tendered → voided` before completion |
| tendered → completed | server (settlement) / cashier | tender confirmed; receipt sequence reconciled to authoritative (**D-021**) | No | Always | Yes-provisional (provisional completion reconciled on sync) | **TERMINAL** — no post-completion reversal in MVP; refunds **DEFERRED** (**D-023**) |
| pending → failed | server / cashier | tender declined / aborted | Reason RECOMMENDED | Always | Yes-provisional | Terminal (a new payment row is created to retry) |
| tendered → failed | server | settlement failed (e.g. gateway) | Reason RECOMMENDED | Always | No-online-only | Terminal |
| pending → voided | manager / cashier(with permission) | payment captured in error before tender; authorized actor + reason + audit (**D-023**) | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| tendered → voided | manager / restaurant_owner / org_owner | mis-tender correction **before completion**; authorized actor + reason + audit; **must account for any cash physically received before finalization** (**D-023**) | **Reason + authorization REQUIRED** | Yes(sensitive) | No-online-only | Terminal |

> **DECISION D-023 (payment terminal + void only before completion):** `payment.completed` is **TERMINAL** in MVP. A payment void is allowed **ONLY before completion**: `pending → voided` and `tendered → voided`, each requiring an authorized actor + reason + audit (**D-013**); `tendered → voided` must additionally account for any cash physically received before finalization. `completed → voided` is **FORBIDDEN**. There is **NO post-completion payment reversal in MVP** — refunds/reversals/post-completion corrections are **DEFERRED** (no hidden refund). Plain `cashier` without permission CANNOT perform a void (canonical isolation test, [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md)).

> **Provider attempts are not Payment states (DECISION D-051 / D-052, BIZBOT-PAYMENTS-ZCREDIT-PILOT-001, 2026-10-21):** a card-present charge on a Z-Credit PIN pad is tracked as a *provider attempt* (`sent → approved | declined | unknown | released`, then `approved → recorded | approved_unrecorded`; `released` is provisional and resolves by a later status lookup to `approved` or `declined`) in a private ledger and in the POS attempt journal. The Payment machine above is unchanged: a `payments` row is created only after a verified provider approval, directly as `completed` by `record_payment` (today's non-cash path), and declined, released or unknown attempts never create a payment row. The application makes no provider void or refund call in the pilot (**D-023** / **D-024** unchanged). *(Amended 2026-10-23, **D-057** point 1: a provider identity becomes a `payments` row only through its own admissible LIVE recording leg — a TEST identity never — and `recorded` is the strict join of identity, order, method, amount, currency and the frozen shift and drawer.)*

> **Terminal binding lifecycle (DECISION D-057 point 4, BIZBOT-PAYMENTS-ZCREDIT-PILOT-001B, 2026-10-23):** an `app.payment_terminals` row ([DOMAIN_MODEL](DOMAIN_MODEL.md) §8.5) moves `configured → enabled | retired`, `enabled → draining` and `draining → enabled | retired`; `retired` is terminal. Only the operator RPC `app.set_payment_terminal` moves it ([API_CONTRACT](API_CONTRACT.md) §4.55.9, §4.55.10) — never direct DML — under the terminal / device admission lock that every start and payment admission of the device also holds, so each transition's gates are evaluated on a stable view (**D-058** point 6), and every change writes the private event `operator.payment_terminal_updated`. `enabled` admits new integrated starts; `draining` stops them while every unresolved attempt finishes; for a LIVE row every state except `retired` keeps the hand-recorded Card tender refused (`card_terminal_required`); creating a LIVE row requires no pending or in-flight `payment.create` of the device and sealed evidence that no legacy card attempt is pending on the till (the till refuses the hand-recorded Card tender from `configured` on); entering LIVE `enabled` requires the activation gates of [DEPLOYMENT](DEPLOYMENT.md) §18.1 step 9, and `→ retired` requires no unresolved provider attempt (as defined in [API_CONTRACT](API_CONTRACT.md) §4.55.9; a TEST attempt no lookup resolves is closed by the operator resolution `test_closed`), no pending legacy card attempt, an empty relevant sync backlog and sealed owner approval — except inside the single atomic same-mode replacement call of a credential rotation ([API_CONTRACT](API_CONTRACT.md) §4.55.9), which retires the `draining` row and creates the new `configured` row in one transaction without these gates or the creation gate (the new row still needs the activation gate). At most one row of the pilot organization is `enabled` or `draining`. **Inactive device (D-059 point 2, 2026-10-24, approved for the 001D local correction only):** stopping never depends on the device being active — for a device that is inactive or management-revoked the downward transitions `enabled → draining`, `configured → retired` and `draining → retired` stay available through the same RPC, gates and private event (no PIN or device session of the dead till is needed), while a creation, `configured → enabled`, `draining → enabled` and the rotation replacement need an active device; a revoke resolves no charge and frees no order, so retirement still waits for every unresolved attempt (operator resolution included), and a replacement till is enabled only after the old row is retired. This lifecycle is neither a Payment nor a Device-pairing state and never changes either.

### 5.2 Forbidden / invalid transitions

- `* → refunded` — **DEFERRED**: refunds are explicitly out of MVP scope (**D-018**, **D-023**, [MVP_SCOPE.md](MVP_SCOPE.md)); no transition into `refunded` exists in MVP. There is **NO post-completion payment reversal in MVP** — refunds are DEFERRED (no hidden refund mechanism).
- `completed → voided` — **FORBIDDEN** (`completed` is TERMINAL, **D-023**); payment voids are allowed only **before** completion (`pending → voided`, `tendered → voided`). Refunds/reversals are **DEFERRED**.
- `completed → tendered`, `completed → pending`, `completed → failed` — **FORBIDDEN** (no backward; `completed` is terminal, **D-023**).
- `voided → *`, `failed → *` — terminal; **FORBIDDEN**.
- `pending → completed` (skipping `tendered`) — **FORBIDDEN**.
- Duplicate payment creation on retry — prevented by idempotency `device_id` + `local_operation_id` (**D-022**); not a state transition but enforced at insert (see [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md)).

---

## 6. Shift

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `opening → open → closing → closed → reconciled`.
**Terminal:** `reconciled`.

### 6.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| (create) → opening | cashier / manager (PIN session) | no open shift for same device/station; org/restaurant/branch scoped | No | Always | Yes-provisional | n/a |
| opening → open | cashier / manager | cash_drawer_session `opened`/`active` bound (**§7**); opening float recorded | No | Always | Yes-provisional | No |
| open → closing | cashier / manager | end of shift initiated | No | Always | Yes-provisional in the canon (the implemented POS close, RF-113 and the card-present pilot, is online-only — §6.2) | Reversible to `open` only by manager (reopen) — see `closing → open` row |
| closing → open | manager / restaurant_owner / org_owner | shift not yet closed (reopen as audited correction) | **Reason REQUIRED** | Yes(sensitive) | No-online-only | This *is* the reverse of `open → closing` |
| closing → closed | cashier / authorized manager | **close/count step** (`close_shift`): drawer counted, counted amount recorded, `variance = counted − expected`; cash_drawer_session moves `counting → closed` (**§7**) | No | Always | Yes-provisional in the canon (the implemented POS close, RF-113 and the card-present pilot, is online-only — §6.2) | No (corrections happen in the separate reconciliation step) |
| closed → reconciled | manager / restaurant_owner / org_owner | **reconciliation step** (`reconcile_shift`, performed later): expected/counted/variance reviewed/approved; reports finalized | **Reason/note REQUIRED if variance exceeds threshold** | Yes(sensitive) | No-online-only | Terminal |

> **DECISION D-028 (shift split + accountant read-only):** close/count and reconciliation are **SEPARATE operations / separate RPCs** — proposed `close_shift` and `reconcile_shift`; **one RPC must NOT do both**. *Close/count* (`close_shift`, by **cashier or authorized manager**): shift `open → closing`, drawer `open → counting`, record counted amount, compute `variance = counted − expected`, then `→ closed`, audited. *Reconciliation* (`reconcile_shift`, **later**, by **manager / restaurant_owner / org_owner**): review expected/counted/variance, reason/note when required, shift + drawer `closed → reconciled`, sensitive audit. `accountant` is **strictly read-only** (**D-028**, **Q-017**) and performs **NO** transition anywhere — including `closed → reconciled`; it may only view.

### 6.2 Forbidden / invalid transitions

- `reconciled → *` — terminal; **FORBIDDEN**.
- `closed → open` / `closed → opening` — **FORBIDDEN**; a closed shift cannot reopen. Re-opening before close is the explicit `closing → open` allowed row (manager/restaurant_owner/org_owner only, audited), permitted only as a correction.
- `open → closed` (skipping `closing`) — **FORBIDDEN**.
- `shift.close` (`open` / `closing → closed`) while the canonical close predicate of [API_CONTRACT](API_CONTRACT.md) §4.55.3 holds for a LIVE card-present attempt frozen to that shift — a `sent`, `unknown` or `released` attempt not freed on provider evidence, any unresolved provider anomaly, or an `approved` attempt without its payment, each without a `provider_voided` / `provider_refunded` resolution — **FORBIDDEN**; server guard `card_payment_in_progress` in the `app.sync_push` `shift.close` arm (**DECISION D-055** / **D-056**, 2026-10-22, BIZBOT-PAYMENTS-ZCREDIT-PILOT-001B); declined, recorded and resolved attempts never block; TEST attempts carry no shift and never block. The pilot POS closes a shift online only (RF-113), so a refused close changes nothing and no provisional local close exists to roll back; an approval or anomaly found after its frozen shift closed is a reconciliation incident only — never a `closed → open` transition.
- `opening → closing` (skipping `open`) — **FORBIDDEN**.
- Opening a second shift on a device/station that already has a non-terminal shift — **FORBIDDEN** (one active shift per station).

> **ASSUMPTION:** `closing → open` (manager reopen) is permitted as an audited correction and is now an explicit allowed-transition row in §6.1; this does not add a state, only a reverse edge within the proposed values. If the pilot forbids reopening, remove this edge — flagged, not silently assumed.

---

## 7. Cash drawer session

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `opened(opening float) → active → counting → closed(counted+variance) → reconciled`.
**Terminal:** `reconciled`. Bound to a shift (**§6**).

### 7.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| (create) → opened | cashier / manager | bound to a shift in `opening`/`open`; opening float in `_minor` units | No | Always | Yes-provisional | n/a |
| opened → active | cashier | first cash movement / shift `open` | No | Always | Yes-provisional | No |
| active → counting | cashier / authorized manager | drawer count initiated at shift close (part of the `close_shift` close/count step, **D-028**) | No | Always | Yes-provisional | Reversible to `active` (recount) by manager |
| counting → closed | cashier / authorized manager | **close/count step** (`close_shift`, **D-028**): counted total + variance computed as `variance_minor = counted − expected` (signed minor units); arithmetic owned by [MONEY_AND_TAX_SPEC.md](MONEY_AND_TAX_SPEC.md) | **Reason REQUIRED if variance ≠ 0** | Yes(sensitive) | Yes-provisional (variance reconciled on sync) | No |
| closed → reconciled | manager / restaurant_owner / org_owner | **reconciliation step** (`reconcile_shift`, later, **D-028**): variance reviewed/approved; bound shift moving to `reconciled` | **Reason/approval REQUIRED for over-threshold variance** | Yes(sensitive) | No-online-only | Terminal |

> **DECISION D-028 (cash drawer follows the shift split):** the drawer count (`counting → closed`) is part of the close/count step (`close_shift`, cashier or authorized manager); the drawer `closed → reconciled` is part of the separate, later reconciliation step (`reconcile_shift`, manager / restaurant_owner / org_owner). One RPC must not do both. `accountant` is strictly read-only and performs no drawer transition.

### 7.2 Forbidden / invalid transitions

- `reconciled → *` — terminal; **FORBIDDEN**.
- `closed → active` / `closed → counting` — **FORBIDDEN** (no reopen after close; recount only `counting → active`).
- `opened → counting` / `opened → closed` (skipping `active`) — **FORBIDDEN**.
- A cash_drawer_session not bound to a shift — **FORBIDDEN** (must be bound, D-018).
- `active → reconciled` (skipping counting/closed) — **FORBIDDEN**.

---

## 8. Print job

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `created → queued → printing → printed`; plus `failed → retrying`, `cancelled`, `abandoned` (after max retries).
**Terminal:** `printed`, `cancelled`, `abandoned`.
> Print job behaviour and the ESC/POS adapter are owned by [PRINTERS_AND_HARDWARE_SPEC.md](PRINTERS_AND_HARDWARE_SPEC.md); this section owns only the state transitions.
> **Cash-drawer jobs (`drawer_kick` job_type — RF-58 / RF-074) are a special one-shot variant.** To keep the physical drawer **at-most-once**, the RF-074 trigger layer creates them with `max_retries = 0` — a single dispatch, and any failure goes straight to `failed → abandoned`, **never** `retrying`. They are **never reprinted**: the spool refuses `reprint()` of a `drawer_kick` job because a re-issue would open the drawer again. A crash-interrupted kick (`printing → possiblyPrinted`) is left for manual review and **never auto-replayed**.

### 8.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| (create) → created | server / POS device / KDS device | render payload prepared (localized ar/he/en, **D-014**; raster fallback **Q-015**) | No | Optional | Yes-provisional | n/a |
| created → queued | device | adapter queue accepts job | No | Optional | Yes-provisional | No |
| queued → printing | device (printer adapter) | printer reachable | No | Optional | Yes-provisional | No |
| printing → printed | device | adapter confirms success | No | Optional | Yes-provisional | Terminal |
| printing → failed | device | adapter error / printer offline | Reason auto-captured (error code) | Yes (error logged) | Yes-provisional | n/a |
| queued → failed | device | dispatch error before printing | Reason auto-captured | Yes (error logged) | Yes-provisional | n/a |
| failed → retrying | device / server | retry attempt remaining (< max retries; backoff) | No | Optional | Yes-provisional | n/a |
| retrying → printing | device | retry dispatch | No | Optional | Yes-provisional | No |
| failed → abandoned | server / device | **max retries exceeded** | Reason auto-captured (final error) | Yes | Yes-provisional | Terminal |
| created → cancelled | cashier / manager / device | job no longer needed (e.g. order voided before print) | Reason RECOMMENDED | Optional | Yes-provisional | Terminal |
| queued → cancelled | cashier / manager / device | job superseded | Reason RECOMMENDED | Optional | Yes-provisional | Terminal |

### 8.2 Forbidden / invalid transitions

- `printed → *`, `cancelled → *`, `abandoned → *` — terminal; **FORBIDDEN**.
- `printing → cancelled` — **FORBIDDEN** (cannot cancel mid-print; let it succeed or fail). Reprint is a *new* print_job, never a reverse transition.
- `failed → printed` directly (without `retrying → printing`) — **FORBIDDEN**.
- `abandoned → retrying` — **FORBIDDEN**; once abandoned, a new job must be created.
- `created → printing` (skipping `queued`) — **FORBIDDEN**.

> Print jobs carry no money state and are not financially sensitive, so most transitions are `Optional` audit; failures/abandonment ARE recorded for operational diagnostics (see [OPERATIONS_AND_RECOVERY.md](OPERATIONS_AND_RECOVERY.md)). **RISK R-001/R-006** (hardware variation, Arabic/Hebrew encoding) are mitigated by the failed/retry/abandoned path plus raster fallback.

---

## 9. Device pairing

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `code_issued → pending → paired → active → suspended → revoked`; plus `code_expired`, `rejected`.
**Terminal:** `revoked`, `code_expired`, `rejected`.
> Identity/credential semantics owned by [SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md) (device identity = distinct from human, **D-005/D-006**). This section owns the pairing lifecycle transitions.

### 9.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| (create) → code_issued | manager / restaurant_owner / org_owner | short-lived enrollment code generated, scoped to org/restaurant/branch | No | Yes(sensitive) | No-online-only | n/a |
| code_issued → pending | device | device submits code before expiry | No | Yes(sensitive) | No-online-only | No |
| code_issued → code_expired | server | enrollment code TTL elapsed | No | Yes | Server-only | Terminal |
| pending → paired | manager / restaurant_owner / org_owner | enrollment approved; device credentials issued | **Approval REQUIRED** | Yes(sensitive) | No-online-only | Reversible by revoke |
| pending → rejected | manager / restaurant_owner / org_owner | enrollment denied | Reason RECOMMENDED | Yes(sensitive) | No-online-only | Terminal |
| paired → active | manager / server | device fully provisioned; allowed to open device_session | No | Yes(sensitive) | No-online-only | Reversible via suspend/revoke |
| active → suspended | manager / restaurant_owner / org_owner | temporary disable (lost/maintenance) | Reason REQUIRED | Yes(sensitive) | No-online-only | Reversible (`suspended → active`) |
| suspended → active | manager / restaurant_owner / org_owner | re-enable | Reason RECOMMENDED | Yes(sensitive) | No-online-only | n/a |
| active → revoked | manager / restaurant_owner / org_owner; or platform administration via the separate audited grant path (**D-026**) | permanent removal | **Reason REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| suspended → revoked | manager / restaurant_owner / org_owner; or platform administration via the separate audited grant path (**D-026**) | permanent removal | **Reason REQUIRED** | Yes(sensitive) | No-online-only | Terminal |
| paired → revoked | manager / restaurant_owner / org_owner | remove before activation | Reason REQUIRED | Yes(sensitive) | No-online-only | Terminal |

> **SECURITY REQUIREMENT:** pairing-state mutations are sensitive and server-authoritative (online-only). A device transitioned to `suspended`/`revoked` MUST lose **future** access; provisional operations it created during an offline window are re-validated and **rejected** on sync if the device was revoked (**RISK R-007**, **Q-009**). This realizes the canonical test "a revoked device cannot sync new operations" ([SECURITY_AND_THREAT_MODEL.md](SECURITY_AND_THREAT_MODEL.md)). `platform_admin` actions on pairing follow the separate explicitly-audited admin path (**D-012**).

### 9.2 Forbidden / invalid transitions

- `revoked → *`, `code_expired → *`, `rejected → *` — terminal; **FORBIDDEN** (a revoked device must re-enroll from `code_issued`).
- `code_issued → paired` (skipping `pending`/approval) — **FORBIDDEN**.
- `pending → active` (skipping `paired`) — **FORBIDDEN**.
- `suspended → paired`, `active → paired`, `active → pending` — **FORBIDDEN** (no backward to enrollment).
- Any device-initiated transition to `paired`/`active`/`suspended`/`revoked` — **FORBIDDEN**; only privileged human roles (or server for expiry) drive these. A device may only move `code_issued → pending`.

> **Activation + session start (DECISION D-034, RF-112).** The `paired → active` edge is owned by the RF-112 **`activate_device`** RPC ([API_CONTRACT](API_CONTRACT.md) §4.28) — a **separate** management-authorized step, **never** folded into `approve_device` (which stops at `paired`, the `pending → paired` approval edge) and **never** performed inside session-start. **`pending → active` remains FORBIDDEN** (above) — activation can never skip approval. A **device session** (`start_device_session`, [API_CONTRACT](API_CONTRACT.md) §4.29) may be opened **only on an `active` pairing**; `paired`/`pending`/`suspended`/`revoked`/`code_expired` are rejected (fail-closed). See [DECISIONS](DECISIONS.md) D-034.

---

## 10. Sync operation

**Proposed states (D-018, approved into the frozen M0A baseline (RF-004)):** `created → pending → in_flight → applied`; plus `rejected` (permanent), `dead` (poison after max retries), `conflict → resolved`.
**Terminal:** `applied`, `rejected`, `dead`. *(`rejected` admits the single **D-054** server-only reopen noted under the forbidden transitions below.)* *(A `payment.create` of a TEST attempt identity pushed from a valid device never enters this machine: `app.sync_push` refuses it before its ledger-claim step and writes no row, **D-058** point 7; a revoked device's well-formed push is recorded `rejected` / `revoked_device` as today, a mixed card-sensitive call excepted.)*
> Mechanics (outbox/inbox, idempotency, backoff, conflict policy) owned by [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md); this section owns the operation lifecycle states.

### 10.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| (create) → created | device (local outbox) | local op enqueued with `device_id` + `local_operation_id` (**D-022**), client timestamp, revision | No | Local log | Yes-provisional (created offline by design) | n/a |
| created → pending | device | op ready to ship; ordering of dependent ops resolved | No | Local log | Yes-provisional | No |
| pending → in_flight | device / server | transmission started; server inbox receives | No | Server log | No-online-only | No |
| in_flight → applied | server | op validated, idempotency-deduped, committed to authoritative store | No | Server log + domain audit if op is sensitive | Server-only | **Terminal** (the applied domain effect may itself be reversible, e.g. void; the *sync op* is not re-run) |
| in_flight → conflict | server | server revision ≠ client base revision (multi-device conflict) | No | Server log | Server-only | Resolvable |
| conflict → resolved | server (per conflict policy, **Q-010**) / manager (manual) | conflict policy applied (LWW or domain rule) | Reason if manual override | Yes(sensitive) if manual | No-online-only | n/a (resolution then yields applied effect) |
| conflict → rejected | server / manager | conflict cannot be auto-resolved and is permanently rejected | Reason REQUIRED | Yes | No-online-only | Terminal |
| in_flight → rejected | server | permanent validation failure (e.g. revoked device/removed employee; **R-007**) | Reason auto-captured | Yes | Server-only | Terminal |
| in_flight → pending | device | transient network failure; retry with backoff (< max retries) | No | Local log | No-online-only | n/a (re-attempt) |
| pending → dead | server / device | **poison operation: max retries exceeded** (permanent-rejection / poison handling) | Reason auto-captured | Yes | Server-only / local | Terminal |
| in_flight → dead | server | repeated failures exhaust retry budget | Reason auto-captured | Yes | Server-only | Terminal |
| rejected → in_flight (**D-054** only) | server (`app.card_recording_resume_guard` inside the valid-device ledger-claim step of `app.sync_push`; the revoked-device path never reopens) | the single carve-out, ALL of: a `payment.create` row whose identity is a provider-approved `live` attempt of the same organization, device, `local_operation_id` and order; no `payments` row carrying the identity (only a strict-join row makes the attempt `recorded`, **D-057** point 1); no `order_freed_at`, no `resolution` and an active claim; the order still eligible, chargeable and unsettled by another payment; the frozen shift OPEN and the frozen drawer ACTIVE on the same device (**D-055**); amount and currency equal; the refusal reported through `status` and recorded on the attempt with the token the sync row stores; that stored token in the recoverable allowlist `precondition_failed` / `revoked_employee` / `permission_denied` (**D-056** point 2; never `revoked_device`); an explicit Resume by an actor passing the active-manager proof — a valid PIN session, an active membership covering the branch, an active employee profile, a `manager` / `restaurant_owner` / `org_owner` role and the same exact device with an active device record (**D-057** point 3; a failing proof is the typed `resume_denied` `actor_not_active` / `not_manager` / `device_not_active`, which never increments the count) — pushed as the only operation of its call; identical operation type, target, client timestamp, payload and fingerprint — compared field by field (**D-058** point 11; a target or client-timestamp difference is `operation_mismatch`, a type or payload difference the preamble's `conflict`) — only the sibling `recording_resume` key added; `recording_resume` a protected integer `0..3` equal to the stored count; fewer than 3 prior Resumes | Explicit action of an active `manager`+ on the same device (never automatic) | Yes (`card_attempt.recording_resume_requested`, sensitive; an authorized dispatch also appends one ledger history entry — at most 3; a refused request of an active manager is audited once per attempt, Resume count and denied reason and never grows the history; a session failing the active-member proof writes nothing attempt-specific — **D-057** point 3) | Server-only | n/a (one re-dispatch; the row then reaches `applied` or `rejected` again) |
| in_flight → pending (server) | server (`app.sync_push`) | the existing `dependency_not_ready` parking of any operation whose `depends_on` is not yet applied, or — **D-056** — a transient database failure — SQLSTATE class `08`, `40`, `53`, `55`, `57`, `58` or `XX` (**D-057** point 8; the dispatched RPC's own raises under the prefix allowlist `record_payment:` / `close_shift:` stay terminal `conflict`) — inside the dispatch of a card-sensitive operation (`shift.close`, a provider recording leg or its Resume); for the **D-056** cause the business subtransaction is rolled back; both causes set `last_error_class='transient'`; a **D-054**-reopened row returned to `pending` is dispatched again only under the active-manager proof — any other session's resend answers `resume_authority_required` and leaves it `pending` with nothing dispatched (**D-057** point 3) | No | Server log | Server-only | n/a (the same identity is resent and dispatched once) |

> **`dead` = poison-operation after max retries.** A `dead` op is parked for human inspection (sync status visible to cashier per **D-010**), never silently dropped. `rejected` = permanent business/authorization rejection (distinct from `dead` which is exhausted-retry). `resolved` is the successful exit of a `conflict`, after which the op proceeds to `applied`. Retry/backoff constants (**Q-018**), poison/dead operation tooling & handling (**Q-020**), reconciliation order (**Q-021**), and clock-skew handling for last-writer-wins tie-breaks (**Q-024**) are open questions owned by [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md) / [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md).

### 10.2 Forbidden / invalid transitions

- `applied → *`, `rejected → *`, `dead → *` — terminal; **FORBIDDEN**. A correction is a *new* sync operation with a new `local_operation_id`, never re-running a terminal op (idempotency, **D-022**). *(**DECISION D-054**, 2026-10-22, BIZBOT-PAYMENTS-ZCREDIT-PILOT-001B — one server-only exception: a `rejected` `payment.create` row whose identity is a provider-approved live card attempt may be reopened `rejected → in_flight` and re-dispatched once under the SAME `local_operation_id` by an explicit Resume recording of an actor passing the active-manager proof (**D-057** point 3), at most 3 times, only when its stored refusal is `precondition_failed` / `revoked_employee` / `permission_denied` (**D-056** point 2; never `revoked_device`) and only inside its frozen shift / drawer context (**D-055**); every other terminal row stays terminal — [API_CONTRACT](API_CONTRACT.md) §4.55.7. The **D-056** server-side `in_flight → pending` return of a card-sensitive operation after a transient database failure never touches a terminal row.)*
- `created → in_flight` (skipping `pending`) — **FORBIDDEN**.
- `created → applied` (client self-applying authoritatively) — **FORBIDDEN**; only the server moves an op to `applied`.
- `conflict → applied` directly (skipping `resolved`) — **FORBIDDEN**.
- Re-using a terminal op's `local_operation_id` to resurrect it — **FORBIDDEN** (would break idempotency / duplicate-prevention). *(Except the single server-only **D-054** reopen noted above, which re-dispatches the SAME row under the SAME identity and never mints or reuses an identity for a different operation.)*
- Device transitioning an op to `applied`/`rejected`/`dead`(server-side) — **FORBIDDEN**; those are server-authoritative (**D-010**).

---

## 11. Cross-machine coupling (summary of side-effects)

These are the load-bearing couplings tests must cover (full conflict/sync rules in [OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md); transition legality above):

- Order `submitted` reserves a **provisional** per-branch receipt sequence; `payment completed` / order `completed` reconciles it to the authoritative server sequence (**D-021**).
- Order `* → voided` cascades: linked `order_item → voided`, `kitchen_station_item → voided`, and non-terminal `kitchen_ticket → cancelled`. Per **D-024**, a pre-completion order void/cancel is **REJECTED in MVP** if any associated `payment` is `completed` (it would require the deferred refund flow); a completed `payment` cannot be reversed (`completed → voided` FORBIDDEN, **D-023**). The legacy "void-paid permission" path applies only where no completed payment exists; the historical completed records are never rewritten.
- Order `cancelled` is only legal while ALL items are pre-production (no item past `queued`); otherwise termination is `voided`.
- Kitchen ticket recall (`bumped → in_preparation`) can pull dependent `order_item`s back to `preparing` and the parent order back to `preparing` from `ready` (the only sanctioned backward order movement).
- Shift `closed → reconciled` requires its bound cash_drawer_session at `closed`/`reconciled`; cash variance reason/approval gates flow from §7.
- A `device_pairing` reaching `suspended`/`revoked`, or an `employee_profile` set inactive, causes the server to **reject** that actor's in-flight/queued `sync_operation`s on validation (`in_flight → rejected`), enforcing **R-007** and the canonical revocation tests.
- **Completion waits for service rounds** (PSC-001C; implemented — doc debt closed under ORDER-EDIT-001, descriptive). On a `kds` branch both completion paths — the manual `served → completed` gate (refusal `rounds_not_served`) and the automatic `app.try_auto_complete_order` (fail-soft reason `rounds_active`) — additionally require `app.order_rounds_all_served`: no live (non-deleted) round of the order (§1.3) has a status other than `served`. Zero rounds passes trivially, and a `voided` round blocks it (a cascade-voided round exists only on a voided parent, which is terminal anyway). A round's `ready → served` re-runs the automatic decision under the held parent lock (trigger `round_served`). On a `printer_only` branch the rounds gate is skipped (no KDS writer exists for a round), and the completing transaction first closes every live, non-voided round to `served` (`app.terminalize_printer_only_rounds`, §1.3).
  - *(ORDER-EDIT-001, **D-043**)* `app.order_rounds_all_served` ignores **only** rounds with `voided_by_edit_id`, superseding the PSC-001C "`served` only" lock for this case only: a round an edit emptied (§1.3) no longer blocks completion, while a round voided by the whole-order cascade still does. `app.edit_order` runs `app.try_auto_complete_order` under the held lock at the end of every edit. Not yet implemented (no code yet): to be implemented by ORDER-EDIT-001A.
- **Order `* → voided` — kitchen acknowledgement** (PSC-001D; implemented — doc debt closed under ORDER-EDIT-001, descriptive). `app.void_order` stamps write-once provenance on the order (`voided_at`, `voided_from_status`) and sets `kitchen_ack_required` TRUE iff the source status was `submitted`/`accepted`/`preparing`/`ready` (FALSE for a `served`-source void); the same transaction sweeps every non-voided round of the order to `voided` (§1.3). While `kitchen_ack_required` is TRUE and `kitchen_ack_at` is NULL the KDS keeps a red cancellation card. `order.void_ack` → `app.kitchen_ack_void` (a KDS-class device only — a POS device is refused whatever the role — with role kitchen_staff / manager / restaurant_owner / org_owner; a direct online call, no outbox) stamps the write-once branch-wide triple `kitchen_ack_at` / `kitchen_ack_by_employee_profile_id` / `kitchen_ack_device_id`, bumps `orders.revision` and writes `order.void_acknowledged`; refusals (`invalid_device_type`, `permission_denied`, `order_not_voided`, `acknowledgement_not_required`) are audited `order.void_ack_denied`, and a repeat replays success (`already_acknowledged`) with no second write. This is a stamp on the terminal `voided` order, not a status transition. Contract: [API_CONTRACT §4.14](API_CONTRACT.md).
  - *(ORDER-EDIT-001, **D-044**)* `app.void_order` is to be re-emitted with one change: `kitchen_ack_required`, and the matching `order.voided` audit scalar, are also TRUE when any live, non-deleted service round of the order is `submitted`..`ready`, or an `order_edits` row of the order has `kitchen_ack_required` TRUE and no acknowledgement. This covers a parent left at `served` while kitchen work is still live — by an edit that closed its original unit (§1.1 edit rows) or by an Add-items round opened after `served` — so its live rounds never vanish from the board without a red card. The printer-only VOID dispatch predicate and every other behaviour are unchanged. A whole-order void **supersedes** every pending edit confirmation: `order.edit_ack` → `app.kitchen_ack_order_edit` on a voided order returns `order_voided` (audited `order.edit_ack_denied`) and stamps nothing; readers treat such an edit as not pending (`kitchen_edit_ack_pending` FALSE, no change card); only `kitchen_ack_void` clears the red card, which excludes lines with `removed_by_edit_id`. Not yet implemented (no code yet): to be implemented by ORDER-EDIT-001A (server) and ORDER-EDIT-001D (KDS).
- **Sent-order edit** *(ORDER-EDIT-001, **D-043** / **D-044**)*. `order.edit` → `app.edit_order` (online only, unpaid orders only, branch switch `order_edit_enabled` ON; [API_CONTRACT §4.45](API_CONTRACT.md)) couples three machines in one transaction under the `orders` row lock: retired lines move to `cancelled`/`voided` with edit provenance (§2.1 note); at most one new round is opened (§1.3); emptied units are closed — a round to `voided` with `voided_by_edit_id` (§1.3), the original unit to `served` without a `ready_at` stamp (§1.1 note); `orders.revision` and `orders.edit_count` each go up by one. Every refusal is decided before the first write. `order.edit_ack` → `app.kitchen_ack_order_edit` ([API_CONTRACT §4.46](API_CONTRACT.md)) only stamps the write-once acknowledgement on the order's pending required edits up to the given number: no write to `orders`, no revision bump, and it never blocks payment or status progress. Not yet implemented (no code yet): to be implemented by ORDER-EDIT-001A.

## 12. Open questions affecting transitions

- **Q-009** offline authorization validity window — bounds how long PIN/device authority is honoured for provisional transitions before server rejection. Until frozen, privileged voids are kept online-only (ASSUMPTION, §1).
- **Q-010** per-entity conflict-resolution policy — governs `sync_operation` `conflict → resolved` vs `conflict → rejected` (§10); clock-skew handling for last-writer-wins tie-breaks is tracked as **Q-024** ([OFFLINE_SYNC_SPEC.md](OFFLINE_SYNC_SPEC.md)).
- **Q-008** MFA scope — affects which privileged transitions (voids, reconciliation, pairing approval) demand step-up auth.
- **Q-015** Arabic/Hebrew print encoding & connectivity — affects print_job `failed/retrying/abandoned` frequency (§8).
- **Q-017** accountant role in MVP — if shipped, remains read-only and performs no transition in any machine.
- **Q-007** currency model — single currency per order is assumed for payment transitions (§5).
- **Q-032** / **Q-033** / **Q-036** storefront media — object removal, the registration-scoped storage policies, and the canonical recipe enforced outside the database bound what the derived `storefront_media` lifecycle (§13) can guarantee about the objects behind its rows.

---

## 13. Storefront media (derived lifecycle — STOREFRONT-PUBLISH-001, PROPOSED DECISION D-040)

**Derived states:** `STAGED → LIVE → RETRACTED`, with `RETRACTED → LIVE` allowed; `STAGED` rows can also be deleted (cancelled).
**Terminal:** none is terminal as a state; a cancelled row no longer exists.
> This is **not** one of the ten **DECISION D-018** machines and stores **no status value**: the state of a `public.storefront_media` row is derived from its two timestamps — `STAGED` = `published_at is null`; `LIVE` = `published_at` set and `unpublished_at` null; `RETRACTED` = `unpublished_at` set. It therefore adds no state value to any D-018 enumeration. Fields, the LIVE-only live-source index and the content-addressed object key are owned by [DOMAIN_MODEL.md](DOMAIN_MODEL.md) §4.8; the RPCs that perform each transition by [API_CONTRACT.md](API_CONTRACT.md) §4.43 (driven by the Edge Function of §4.44 and by the Dashboard). The columns follow §0; every transition is server-authoritative and online-only (not a POS/KDS entity, never in the outbox), and runs through an `app.*` `SECURITY DEFINER` RPC that authorizes the actor and writes the audit row, hence `Yes(sensitive)`. `cancel` deletes a STAGED row outright: the §0 tombstone rule (**DECISION D-020**) covers sync-relevant rows, and `storefront_media` never syncs.

### 13.1 Allowed transitions

| From → To | Actor | Conditions | Reason/Approval | Audit | Offline | Reversible |
| --- | --- | --- | --- | --- | --- | --- |
| (create) → STAGED | manager / restaurant_owner / org_owner (rank ≥ 2) via `stage_storefront_media` — in practice the Edge Function acting as the signed-in user | the private original exists under this organization + restaurant; exact source bucket / variant (never `(menu-images, w480)`); no row yet at the content address `<prefix>/<sha256>.webp` (identical bytes return the existing row instead) | No | Yes(sensitive) (`settings.storefront.media.staged`) | No-online-only | Yes: cancel |
| STAGED → LIVE | rank ≥ 2 via `finalize_storefront_media` (the Edge Function) | an object **row** exists in `storefront-media` under the registered key with declared type `image/webp` and exactly the staged size (a point-in-time check of declared metadata, not of the bytes — **OPEN QUESTION Q-036**); another LIVE row of the same (source, variant) is retracted first in the same transaction, and every profile slot using it moves to this row (profile `version + 1`) | No | Yes(sensitive) (`settings.storefront.media.published`; `…retracted` and `settings.storefront.updated` with reason `media_replaced` for a replacement) | No-online-only | Yes: retract |
| STAGED → (row deleted) | rank ≥ 2 via `cancel_storefront_media` (the Dashboard's discard) | the row is STAGED; the uploaded object, if any, is kept but becomes unregistered (**OPEN QUESTION Q-032**) | No | Yes(sensitive) (`settings.storefront.media.cancelled`) | No-online-only | No (a later stage of the same bytes registers a new row) |
| LIVE → RETRACTED | rank ≥ 2 via `retract_storefront_media` (the Dashboard); or the server inside `finalize` for a same-source replacement | via `retract`: no profile slot uses the row (otherwise `media_in_use`); via `finalize`: every profile slot using it moves to the new LIVE row in the same transaction (profile `version + 1`), so a slot never points at nothing; `unpublished_at = greatest(now(), published_at)`; the object is kept | Reason `media_replaced` when done by `finalize` | Yes(sensitive) (`settings.storefront.media.retracted`) | No-online-only | Yes: finalize again |
| RETRACTED → LIVE | rank ≥ 2 via `finalize_storefront_media` with a **new** request id (the Edge Function) | the same object check as STAGED → LIVE; reported as `republished` — required because re-deriving the same bytes lands on the same content address, which cannot be registered twice | No | Yes(sensitive) (`settings.storefront.media.published`) | No-online-only | Yes: retract |

> **Replays never move a state backwards and never report a stale state:** a replayed `stage` of a row cancelled since, a replayed `finalize` of a row retracted or deleted since, and a replayed `retract` of a row LIVE again or deleted since each answer `stale_request` and change nothing ([API_CONTRACT.md](API_CONTRACT.md) §4.43.0). Only a LIVE row can be referenced by a profile slot (the profile writer accepts only LIVE rows of the same restaurant) or served by `public.storefront_menu`.

### 13.2 Forbidden / invalid transitions

- `LIVE → (row deleted)`, `RETRACTED → (row deleted)` — **FORBIDDEN**: `cancel` answers `media_published`; a published row's history is kept.
- `STAGED → RETRACTED` — **FORBIDDEN**: `retract` answers `media_not_published` (cancel it instead).
- `LIVE → STAGED`, `RETRACTED → STAGED` — **FORBIDDEN**: `published_at` is never cleared.
- Two LIVE rows of one (restaurant, source bucket, source key, variant) — **FORBIDDEN** by the LIVE-only unique index; several STAGED rows of one source may coexist with the LIVE row they would replace.
- `LIVE → RETRACTED` through `retract` while a profile slot uses the row — **FORBIDDEN** (`media_in_use`); clear or replace the slot first (a same-source replacement inside `finalize` retracts it only while moving the slot to the new row in the same transaction).
- Any transition by `anon`, by a rank-1 member (audited `permission_denied`), by a caller without a covering membership, or across tenants (`42501`) — **FORBIDDEN**.
- Deleting a `storefront-media` object — no transition does it (**OPEN QUESTION Q-032**). The registration-scoped storage policies still let a manager of the restaurant overwrite or delete a registered object through the raw Storage API, outside this machine and unaudited (**OPEN QUESTION Q-033**).

---

*End of STATE_MACHINES.md. State values are PROPOSED by D-018 (approved into the frozen M0A baseline (RF-004), not frozen); transitions defined here are the M0A candidate frozen as the M0A architecture baseline at RF-004 for RF-001 and are subject to ChatGPT and independent Codex review per D-016 before any freeze.*

## Website handoff · BIZBOT-WEB-FULFILLMENT-002

After acceptance, pickup follows `preparing → ready → picked_up`. A kitchen transition to ready also records readiness. Printing, accepting a payment or closing the balance alone does not mark pickup ready. Cancellation or void overrides collection. The new POS delivery flow follows `preparing → ready → out_for_delivery`. The orange reminder expires after five minutes with no change to the dispatch phase. Older delivered and failed states remain readable. See [branch behavior](BIZBOT_WEB_DELIVERY_001.md#accepted-orders-and-handoff).
