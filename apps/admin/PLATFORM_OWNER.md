# Restaurant settings from the platform console

BIZBOT-PLATFORM-OWNER-001 builds on the same-tab support visit and restaurant list fix. Ordinary support still requires a reason and remains read-only.

## Access and rollout

- Migration `20261216233000_bizbot_platform_owner_001.sql` installs an empty, private singleton binding. It confers no access by itself. Keep `owner_console` out of exposed API schemas.
- Confirm the selected existing administrator with the account holder. Match the active grant, active application identity and confirmed Auth identity. Check a verified MFA factor and a live AAL2 login. Reject an ambiguous match or a pre-existing binding.
- With explicit production authorization, provision only that tuple of immutable IDs in `owner_console.binding` using the database operator. Record the action in the platform audit log. Never use an email, JWT hint, the first admin, a restaurant membership or a service key in a client to grant access.
- Deploy the associated `storefront-media-publish` build separately for uploads. Preserve the JWT and storage checks. Test in a protected admin preview before promoting any app.
- On the selected login, open a restaurant. Verify the automatic reason, the initially locked settings and the return control. Test writes only on disposable data or with the restaurant's approval. A second administrator must see the ordinary support dialog.
- Inspect the platform audit for the visit, edit mode, successful save, branch, target and exit. The platform log omits settings payloads. Other dashboard actions and payments remain outside the edit permission.

## Lifetime and revocation

Foreground interaction renews the support window. Inactive tabs cannot extend the window. Re-enter after expiry. Return to admin ends the visit, and changing branch or leaving settings locks the editor. Revalidation occurs before resuming a hidden visit.

For immediate withdrawal, remove the exact binding with the database operator, record the withdrawal and close the corresponding support visit. Removing that binding cuts off new owner requests even if a browser still has a draft. Previously issued receipt-logo preview links can remain valid for up to 60 seconds. Keep the audit trail. Restore the previous web and Edge builds separately if needed.

## Maintaining settings

The migration compiles a fixed list of validated settings routines into the private schema. A changed dependency can block operations with SQLSTATE 55000. Review the new validation and scope checks before refreshing the private routines and their fingerprints in a follow-up migration. Never disable the check to unblock a save.

Run `platform_owner_settings_001_test.sql` and `platform_owner_media_001_test.sql` on a disposable database, the media publisher tests, and the admin and dashboard support tests after a dependency change.
