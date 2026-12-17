# Restaurant management from the platform console

BIZBOT-PLATFORM-OWNER-001 builds on the same-tab support visit and restaurant list fix. Ordinary support still requires a reason and remains read-only.

## Access and rollout

- Migration `20261216233000_bizbot_platform_owner_001.sql` installs an empty, private singleton binding. It confers no access by itself. Keep `owner_console` out of exposed API schemas.
- Confirm the selected existing administrator with the account holder. Match the active grant, active application identity and confirmed Auth identity. Check a verified MFA factor and a live AAL2 login. Reject an ambiguous match or a pre-existing binding.
- With explicit production authorization, provision only that tuple of immutable IDs in `owner_console.binding` using the database operator. Record the action in the platform audit log. Never use an email, JWT hint, the first admin, a restaurant membership or a service key in a client to grant access.
- Deploy the associated `storefront-media-publish` build separately for uploads. Preserve the JWT and storage checks. Test in a protected admin preview before promoting any app.
- On the selected login, open a restaurant. Verify the automatic reason, the initially locked editor and the return control. Test writes only on disposable data or with the restaurant's approval. A second administrator must see the ordinary support dialog.
- Inspect the platform audit for the visit, edit mode, successful save, branch, target and exit. The platform log omits settings and management payloads. Reports and orders remain read-only.

## Management access

Migration `20261217001000_bizbot_platform_owner_management_002.sql` reuses the existing owner binding. It does not create restaurant memberships or add another platform owner. Apply it after the settings migration. Update `storefront-media-publish` separately for menu photos. The Admin web build uses the Dashboard's pinned product image processor.

Apply `20261217003600_bizbot_platform_owner_rpc_boundary_003.sql` after both owner migrations. It moves the six privileged routines to the internal `app` schema and exposes authenticated-only invoker functions with the same parameter names and results. It keeps the existing binding and does not change the media publisher. Keep both `app` and `owner_console` out of exposed API schemas.

Open the restaurant, select the active branch, choose a management section and enable editing in its toolbar. The management gateway validates the visit, edit state, active branch and operation on every call. The selected branch controls menu and price changes, options, devices, printers, floor plans, tables and branch staff. A restaurant-wide item without a branch may be visible in a menu read. Branch management cannot change that shared record.

The restaurant controls dashboard identities. Payments, refunds, order changes, shift transactions and provider configuration have no management dispatch path. Ordinary support sessions cannot call this owner gateway.

Check price changes with a disposable item. Open the saved item again, confirm its price, modifiers, photo and sizes, then verify the scope and edit lock after switching branches. A preview connected to the live database writes to the live restaurant. Do not use it to run synthetic tests.

## Lifetime and revocation

Foreground interaction renews the support window. Inactive tabs cannot extend the window. Re-enter after expiry. Return to admin ends the visit, and changing branch or leaving a management section locks the editor. Revalidation occurs before resuming a hidden visit.

For immediate withdrawal, remove the exact binding with the database operator, record the withdrawal and close the corresponding support visit. Removing that binding cuts off new owner requests even if a browser still has a draft. Previously issued receipt-logo preview links can remain valid for up to 60 seconds. Keep the audit trail. Restore the previous web and Edge builds separately if needed.

## Branch roster (BIZBOT-ADMIN-ROSTER-001)

Apply `20261217121120_bizbot_admin_roster_001.sql` before releasing both web apps. The bound platform owner can provision all three operator roles and configure the same seven cashier permissions as the restaurant owner, including financial permissions. New cashiers start with the restaurant’s usual defaults. Existing branch managers keep their current permissions. In an unlocked visit the bound platform owner can rotate the PIN of a branch's PIN-only manager, cashier or kitchen operator. Knowledge of the new PIN allows sign-in with that operator's existing rights. Financial overrides are never edited by the PIN action. Web identities and owner accounts stay outside this path.

The restaurant or organization owner and the platform owner can remove branch staff. This ends server PIN sessions, clears the PIN, revokes the exact membership and retains the staff record for history. An offline terminal may retain a cached session until it reconnects or the local session expires. Only the platform owner can remove a revoked POS, KDS or kiosk from the device list. Removal preserves transaction, pairing and audit history.

With `20261217161043_bizbot_admin_roster_002.sql`, a branch that disables manual cash counts can remove an operator while the POS has an automatic open shift. A branch that requires counts must still close the operator’s shift first. The platform owner may archive an inactive device after full revocation even if an open shift predates revocation. Neither action closes or transfers a shift. Both require an intact matching active drawer for each open shift and block while opening, counting or closing. Offline devices with a valid pairing stay in the roster.

## Temporary exclusion (BIZBOT-ADMIN-ROSTER-003)

Apply `20261217162912_bizbot_admin_roster_003.sql` before deploying either web app. Restaurant and organization owners and the bound platform owner in an unlocked visit can temporarily suspend or reactivate a branch PIN operator. Managers and ordinary support visits cannot. A removed account or revoked membership cannot be restored this way.

Suspension hides the operator from the next device roster read, blocks new PIN sign-ins and ends existing server PIN sessions. The dashboard keeps a separate list for reactivation. Reactivation preserves the original PIN and permissions and requires a fresh sign-in. Neither action changes shift, drawer, order or payment records. Re-enable any web order alerts that were authorized by the suspended operator with another active operator.

Older POS and KDS builds reload the list when the PIN screen reopens. Updated builds also refresh the picker while visible and when resuming. Kiosk staff settings load on entry. An offline terminal can retain a cached session until it reconnects or the local session expires.

## Maintaining the gateways

The migrations compile fixed lists of reviewed routines into the private schema. A changed dependency can block operations with SQLSTATE 55000. Review the new validation and scope checks before refreshing the private routines and their fingerprints in a follow-up migration. Never disable the check to unblock a save.

Run `platform_owner_settings_001_test.sql`, `platform_owner_media_001_test.sql`, `platform_owner_management_002_test.sql`, `platform_owner_rpc_boundary_003_test.sql` and `public_surface_acl_remediation_001_test.sql` on a disposable database, the media publisher tests, and the admin and dashboard support tests after a dependency change.
