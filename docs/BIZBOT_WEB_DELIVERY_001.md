# Website delivery for one branch

Work ID BIZBOT-WEB-DELIVERY-001 · 2026-12-12 · D-078 · Q-026

## Operation

A signed-in owner opens **Settings → Website delivery** for the branch already mapped to the published restaurant website. Pickup remains the existing storefront switch. The main website ordering switch and the storefront pause apply to both services. An optional daily interval narrows the normal hours in branch time, including across midnight. A manager can pause delivery for 30, 60 or 120 minutes, until local midnight or until resumed. Disabling a service does not cancel existing requests.

An owner must confirm device compatibility before first activation or reactivation. This is a manual acknowledgement. Older tills cannot process delivery. The server exposes no active delivery zones until configured. The client shows the reason for a closed service and requires a reload after an uncertain write or revision conflict.

Configure one zone for a flat rate or up to 60 zones. Each has a unique name, price, minimum food subtotal, optional free-delivery threshold, active switch and travel time of 1–240 minutes. The server replaces zone IDs on rename and travel-time changes. Price changes preserve the identity and the customer must consent to the new quote. Branch data and historical delivery charges remain independent.

## Pricing and handling

- Food and delivery are quoted in integer ILS minor units. For delivery, all prices include tax. The tax field represents the amount to add and stays zero. A 100.00 food order with a 10.00 fee has one 110.00 total. No separate tax breakdown is calculated here. Existing pickup pricing is unchanged.
- The minimum and free-delivery threshold use food only. An explicit zero fee remains visible. After admission, the delivery terms are frozen. Cashier edits and discounts affect food, preserving the agreed fee. A changed client-supplied total cannot change the charged price.
- The Dashboard groups delivery independently in the order-type report and exposes the total food sales, fees and order totals in the selected period. Food net sales exclude the fee. Collections use actual payments. A delivered or failed handoff by itself never writes a payment, refund, discount or cancellation.
- Cash payment is recorded at handoff through the normal POS workflow. The updated cashier flow ends at dispatch and keeps a five-minute reminder. Older clients may still report delivered or failed. See [accepted-order handling](#accepted-orders-and-handoff). The customer sees travel plus preparation estimates where available. No card provider, driver assignment, map, geolocation or automatic settlement is part of this change.

## Contracts and privacy

- Dashboard RPCs `get_web_delivery_settings` and `set_web_delivery_settings` use the current organization, restaurant and branch. A revision is required for updates. A pause sends no configuration. Activating service requires an enabled zone and the explicit device confirmation. Direct writes to the table are denied.
- Anonymous `storefront_menu_v13` extends v12 with public zones only when available. Legacy readers remain pickup-only. Existing menu publication requirements still apply, including ILS and the pre-existing branch tax configuration gate. Setting the legacy database tax mode to inclusive does not make a previously unsupported storefront available.
- `web-order-submit` accepts the existing takeaway envelope with a nested delivery object containing zone ID, address and optional directions (empty string when omitted by the customer). A reviewed quote includes the fee. Admission uses the platform-enabled path and the existing request identity. The status response version 2 client opts in with `include_delivery` for v3 status lookup. The public projection never returns the address, directions or phone.
- `pos_web_order_inbox_v2` and `pos-web-order-decision` with the delivery marker and preparation minutes use the authenticated device session and employee context. The cashier opens a protected address panel through `get_pos_delivery` and advances a specific observed phase via `advance_pos_delivery`. New delivery kitchen tickets carry the delivery label and customer display name. The delivery phone, address and directions remain outside the ticket. The driver slip is manual. Paid receipts and reprints use stored amounts.
- Address and instructions are separate from synchronized snapshots and kitchen print queues. They are cleared on rejection, explicit expiry, cancellation, void, success or failure. Dispatch hides the address and directions at the five-minute deadline. For a pending request expiring while idle, access stops on expiry. A branch poll, status read or new admission sweeps expired records in batches of up to 100. With no activity physical cleanup can be delayed. The commercial record remains.

## Rollout and recovery

1. Recheck the branch base and the separate ring changes in PR #437. Verify the exact migration hashes and Supabase project before any authorized production action. Apply the three delivery migrations in timestamp order, settings, lifecycle and reporting. Verify access, compatibility and price assertions on synthetic data first.
2. Publish the two reviewed Edge functions separately under the existing authorization and environment configuration. Keep the service off. Confirm both new and legacy status and acceptance paths.
3. Verify compatible POS and KDS builds on all paired devices. Check one pickup, one paid delivery, one free delivery, two registers racing to accept, loss of the response, a declined order, receipt and reprint, a kitchen ticket and an explicit driver slip. Check that a paid order never asks for collection twice.
4. Release the reviewed Dashboard and Storefront separately. Check Vercel domains and automatic deployments before merging. The owner may then open one zone. Pausing delivery is the immediate rollback. Keep clients and the status endpoints available to finish outstanding orders. Do not revert historical fee data.

Focused local checks include the three web_delivery pgTAP suites, Dashboard web_delivery_settings and order_reprint_preview, POS web_delivery, Storefront sf-delivery, the mobile checkout harness, Edge handler tests and Cinematic migration identities. Use synthetic data throughout. Field release and physical testing require a separate rollout.

## Accepted orders and handoff

BIZBOT-WEB-FULFILLMENT-002 · 2026-12-12

The online inbox opens on requests awaiting approval. **Accepted** lists active website orders in the current branch and tracking window (24 hours), oldest first. The current device and employee must still be authorized. Closing the balance leaves the order on this list. No action in this tab creates a payment, closes an unpaid balance, sends another order or automatically prints a ticket.

| Service | Cashier action | Customer view | When the row disappears |
| --- | --- | --- | --- |
| Pickup | Ready for pickup, then Collected by customer | Ready replaces the estimate. Collection ends the active order. | On confirmed collection |
| Delivery | Ready for delivery, then Sent with courier | The order is on the way. The customer can start another order explicitly. | Five minutes after dispatch |

The courier row is orange and has no second completion action. Its time limit comes from the server. The cashier can reopen the protected driver details during that interval. At expiry, the address and directions are withheld on reads and the next branch sweep removes them. Payment records, the customer receipt and the historical order are retained. Expiry of the reminder never represents proof of delivery.

**Order note** in POS order setup accepts an optional printable instruction of up to 500 Unicode code points. It travels with the draft, offline submission and per-order detail. It appears on the kitchen ticket and customer receipt, including reprints. Existing line notes stay on their own lines. Driver directions belong in their separate protected field. Existing queued print snapshots keep their original format. Recognized Israeli international numbers appear in local form on customer and driver receipts. Stored numbers stay unchanged.

### Deployment and checks for this revision

1. Apply the three reviewed migrations in order, 20261212210500, 20261212210525 and 20261212210630. Keep existing grants and branch sessions. Deploy the compatible web-order-submit handler before publishing the new Storefront. Older clients can continue to use their original status contract.
2. Update POS and KDS together. Confirm the same paid pickup on two tills, mark it ready once, check the phone and confirm collection. For delivery, verify the driver slip, dispatch on one till and check both tills after five minutes. The customer should still see dispatch. Test on synthetic orders or with the owner's approval.
3. Verify a long general note and a separate item note on physical kitchen and paid receipts. Check a reprint from the second till, including a local 05 number and a single delivery fee. Keep delivery address, phone and amounts off delivery kitchen paper.
4. To roll back the interface, restore the previous Storefront deployment and compatible clients first. Keep the additive database changes and served status shapes available for orders in flight. Preserve print history and existing payment records.

### POS pickup shortcut and counts

BIZBOT-POS-ACCEPTED-003 · 2026-12-13

The **Accepted** count includes preparing and ready website orders, including paid orders. An orange courier badge counts the five-minute reminders separately. The badges stay visible on the pending tab. A failed read shows an unavailable indicator until the next successful read.

Open a website pickup from the home strip or the Orders list. Confirm **Ready for pickup**, then confirm collection when the customer arrives. Both entry points use the same order ID and branch queue as **Accepted**. The pickup phase takes precedence over a printer-only kitchen status while the order is in that queue. Payment and order-list membership follow their existing rules.

This shortcut uses the v93 services. To check it on two tills, mark a pickup ready in the first till's preview and verify the status on the second till and the customer page. Confirm collection on the second till and check that the first till's count falls once. An unpaid order should still be available for payment.
