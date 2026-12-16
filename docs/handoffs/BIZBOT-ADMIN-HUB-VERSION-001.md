# BIZBOT-ADMIN-HUB-VERSION-001

The platform device inventory needs a build number for POS, KDS and Kiosk.
This independent change supplies one optional, app-reported diagnostic.
An older device or one without a report for its current session has unknown
version. A build number conveys no authority and does not verify a signature.

## Scope and acceptance

- Keep the pairing, heartbeat, payment and order protocols unchanged.
- Only after a successful foreground heartbeat matching the active session,
  submit a configured Android build code in a separate best-effort call.
  Skip missing or invalid codes. Permit at most three attempts per session
  during one app run. Report failure cannot invalidate a working session.
- The authenticated-only RPC `public.report_device_build(p_device_id uuid,
  p_device_session_id uuid, p_session_token text, p_build_number integer)` returns a boolean.
  Validate the existing device proof, principal binding, pairing, live
  tenant hierarchy and expiry without minting, rebinding or extending a session.
  Store one diagnostic per device in the private table
  `app.device_build_reports` with full scope and proven session ID.
  Never store the proof, use caller-supplied tenant fields or expose raw rows.
  The separate audited admin read checks the current session before display.
- Verify all three device types, wrong principal, cross-tenant proof, expiry,
  revocation, suspended scope, denied direct access, no renewal, retry limits,
  pairing changes and non-blocking error handling using synthetic data.

## Build and rollout

The official pair script supplies `BIZBOT_DEVICE_BUILD` from the version
ledger. For a separate Kiosk release, pass the Kiosk version code as both
`--build-number=<code>` and `--dart-define=BIZBOT_DEVICE_BUILD=<code>`.
Use the same rule for a standalone POS or KDS release. Omit this define for a
demo build. Do not infer installed versions from the release ledger.

The additive database change precedes the admin inventory read migration.
Applying it to production, signing new APKs and merging each require the
owner's release decision.
