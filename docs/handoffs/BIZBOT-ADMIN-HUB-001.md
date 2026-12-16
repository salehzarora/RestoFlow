# Platform console preview · BIZBOT-ADMIN-HUB-001

Saleh approved phases 1 and 2 for preview on an isolated branch before merge.
Base `09796d86`. Local work spans the Admin Flutter app and tests, the
optional Admin build targets and the two separately scoped contracts
[BIZBOT-ADMIN-HUB-VERSION-001](BIZBOT-ADMIN-HUB-VERSION-001.md) and
[BIZBOT-ADMIN-HUB-DB-001](BIZBOT-ADMIN-HUB-DB-001.md).

## What to try

- Choose today, 7 or 30 days. Tap an order bar for the count or switch
  to six months of new restaurants. Sales are net, per currency, by branch
  business day. Amounts include eligible open orders. They are distinct from
  cash collected and from platform subscription income.
- Open Restaurants, then Restaurants & branches. Search by restaurant or
  branch, switch periods and open a restaurant. The total in a profile is
  for the entire restaurant even when the device list is scoped to a branch.
  Only published public menu slugs on the fixed menu host are linked.
  The separate Today & owners view uses the existing <=200 report.
  The operations directory uses bounded server pages beyond that size.
- On Devices select a product and filter activity. Recent means a contact
  in the last two hours. Silent means at least 24 hours without contact.
  Session renewal is sampled. Missing activity, build and unpaired states are
  distinguished. Ring registration only reports server eligibility.
- From Alert center, open a delayed order or a missing registration.
  Unexpired web requests waiting at least ten minutes are flagged.
  Renewal alerts cover the next seven days, deduplicated by organization
  in the restaurant roster. No external notification is sent.
- Each snapshot is taken on read or refresh. Manual refresh rebuilds the
  selected view. Suspended or deleted scopes do not generate device alerts.
  A roster change mid-pagination fails the snapshot and requires a refresh.
  The dashboard support flow still requires a reason and MFA in live mode.
  Sign-out closes overlays and invalidates cached reads and filter values.

## Verification and deployment boundary

Run `flutter test --no-pub` and `dart analyze lib test` in apps/admin.
Run the feature_auth and local synthetic pgTAP suites and migration checks
specified in the contract notes. Preview uses a release web build with
`RESTOFLOW_DEMO_MODE=true`, no Supabase defines, no live support launch,
a separate protected Vercel preview project and no production aliases.
It is safe to remove the preview without affecting any tenant.

For a separately approved production rollout, apply the version migration
then the operations migration. Use a separate protected Admin project with
root apps/admin and the existing real-mode build script. Set optional numeric
`BIZBOT_POS_TARGET`, `BIZBOT_KDS_TARGET`, `BIZBOT_KIOSK_TARGET` to verified
supported builds per product. Omission disables update warnings for that
product. Older installed releases cannot send an APK build code. No changes
to financial logic, orders, restaurant settings, pairing or payment files.
Plan writes, suspension actions, production hosting, domain changes, remote
push and merge are outside this preview.
