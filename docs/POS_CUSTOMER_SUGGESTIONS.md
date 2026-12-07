# POS customer suggestions and directory

The customer name and phone in the cart are optional. On a connected till,
typing one name character or four leading phone digits searches the restaurant
directory after a 300 ms pause. The till shows up to five suggestions and only
the last four digits of each phone. Selecting a name-only customer clears
any previously entered phone on the draft. Cashiers can enter an order manually
when offline. An offline order appears on other tills after it synchronizes.

The **Customers** button beside the order-type label opens the directory, even
with an empty cart. The default order is highest order count first, then most
recent purchase. Selecting a customer shows the permitted order history,
newest first, with the recorded items, quantities, modifiers and notes.
Cashiers can correct a customer's name or phone here. An edit changes the
directory and future suggestions. Old order and receipt snapshots keep their
original values.

## Which customers appear

The source is the restaurant's existing named orders, including orders created
before the directory feature was installed. Contacts already saved by older
tills remain available. Cancelling or voiding a visit preserves the contact
and excludes that visit from the purchase count and history. Draft, deleted
and unnamed orders do not contribute purchases. A submitted and synchronized
unpaid order can already appear. Search and history pages are fetched as needed.

The directory groups equivalent spellings by case and whitespace, and accepts
Arabic, Persian and ASCII digits in phone searches. Repeated orders with just
the same normalized name share one profile. An identical name with a different
phone has a separate profile. A name alone cannot identify which numbered
namesake placed an order. Editing a profile retains its linked order history
and rejects collisions with existing identities.

## Server and device access

The new POS calls `pos_customer_directory`, `pos_customer_history` and
`pos_customer_update`. Each resolves the restaurant from an active employee
PIN and a paired POS bound to the authenticated device session. Devices in
the same restaurant share customer contacts. Counts, dates and order contents
follow the employee's authorized branch scope. Corrections use a revision to
detect overlapping edits on two tills. A session change discards displayed
customer data. The APK stores no local customer directory.

Two deferred triggers capture the final identity from a named order in
private tables. If the capture fails, searches can recover the identity
directly from the committed order. An edit keeps aliases for earlier spellings
and records the customer ID and revision in the audit log. Amounts and order
snapshots remain under their original order contracts.

Install `20261207144230_pos_customer_directory_001.sql` before using this POS
release. Earlier APKs retain their `pos_customer_suggestions` contract from
`20261126170723_bizbot_pos_branch_customer_suggestions_001.sql`. That
directory only captured new cashier orders with both a name and a phone in
the current branch.
