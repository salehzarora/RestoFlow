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
- Cash payment is recorded at handoff through the normal POS workflow. Delivery progress runs from preparing to ready, out for delivery and delivered. Failed handoff is available from ready or out for delivery. The customer sees travel plus preparation estimates where available. No card provider, driver assignment, map, geolocation or automatic settlement is part of this change.

## Contracts and privacy

- Dashboard RPCs `get_web_delivery_settings` and `set_web_delivery_settings` use the current organization, restaurant and branch. A revision is required for updates. A pause sends no configuration. Activating service requires an enabled zone and the explicit device confirmation. Direct writes to the table are denied.
- Anonymous `storefront_menu_v13` extends v12 with public zones only when available. Legacy readers remain pickup-only. Existing menu publication requirements still apply, including ILS and the pre-existing branch tax configuration gate. Setting the legacy database tax mode to inclusive does not make a previously unsupported storefront available.
- `web-order-submit` accepts the existing takeaway envelope with a nested delivery object containing zone ID, address and optional directions (empty string when omitted by the customer). A reviewed quote includes the fee. Admission uses the platform-enabled path and the existing request identity. The status response version 2 client opts in with `include_delivery` for v3 status lookup. The public projection never returns the address, directions or phone.
- `pos_web_order_inbox_v2` and `pos-web-order-decision` with the delivery marker and preparation minutes use the authenticated device session and employee context. The cashier opens a protected address panel through `get_pos_delivery` and advances a specific observed phase via `advance_pos_delivery`. Kitchen tickets carry the delivery label without the address or customer identity. The driver slip is manual. Paid receipts and reprints use stored amounts.
- Address and instructions are separate from synchronized snapshots and kitchen print queues. They are cleared on rejection, explicit expiry, cancellation, void, success or failure. For a pending request expiring while idle, access stops on expiry. A branch poll, status read or new admission sweeps expired records in batches of up to 100. With no activity physical cleanup can be delayed. The commercial record remains.

## Rollout and recovery

1. Recheck the branch base and the separate ring changes in PR #437. Verify the exact migration hashes and Supabase project before any authorized production action. Apply the three delivery migrations in timestamp order, settings, lifecycle and reporting. Verify access, compatibility and price assertions on synthetic data first.
2. Publish the two reviewed Edge functions separately under the existing authorization and environment configuration. Keep the service off. Confirm both new and legacy status and acceptance paths.
3. Verify compatible POS and KDS builds on all paired devices. Check one pickup, one paid delivery, one free delivery, two registers racing to accept, loss of the response, a declined order, receipt and reprint, a kitchen ticket and an explicit driver slip. Check that a paid order never asks for collection twice.
4. Release the reviewed Dashboard and Storefront separately. Check Vercel domains and automatic deployments before merging. The owner may then open one zone. Pausing delivery is the immediate rollback. Keep clients and the status endpoints available to finish outstanding orders. Do not revert historical fee data.

Focused local checks include the three web_delivery pgTAP suites, Dashboard web_delivery_settings and order_reprint_preview, POS web_delivery, Storefront sf-delivery, the mobile checkout harness, Edge handler tests and Cinematic migration identities. Use synthetic data throughout. Field release and physical testing require a separate rollout.
