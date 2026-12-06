# DASHBOARD-COLLECTED-LABEL-001 — execution record: the tender-neutral "Collected" label and the refused `sales_summary` fallback

Work ID: `DASHBOARD-COLLECTED-LABEL-001` (approved 2026-10-21, **D-053** point 10, as amended by **D-058** point 4;
backlog row in [IMPLEMENTATION_CHECKLIST](IMPLEMENTATION_CHECKLIST.md)). The defect it fixes is recorded in
[BIZBOT_PAYMENTS_ZCREDIT_PILOT_001G_DASHBOARD_VERIFICATION_EXECUTION](BIZBOT_PAYMENTS_ZCREDIT_PILOT_001G_DASHBOARD_VERIFICATION_EXECUTION.md)
§4; that record stays as written (it describes 001G).

## 1. Authorization and boundary

- Command-room decision "LIVE-ENGINEERING-EXECUTION-036" of 2026-12-05 (relayed by the owner; a local record outside
  Git), §4: approve the tender-neutral Collected label; resolve the misleading cash fallback through the smallest safe
  change — refuse that fallback or accurately represent unavailable cash information; never present all-tender gross as
  cash. Narrow scope; verify the affected Dashboard tests. Publication and deployment need the owner's approvals.
- §7: no hosted mutation or deployment is authorized by that decision. The merge of this Work ID deploys the Dashboard
  to production through Vercel, so the merge itself is an owner approval.
- Not in scope: SQL, RPCs, the l10n package, the POS, any other Dashboard surface.

## 2. The change

1. **Label.** The Overview Daily summary row and each per-currency card of the mixed-currency split show the all-tender
   `collectedMinor` under `dashboardShiftCollected` — en "Collected", ar "المحصّل", he "נאסף" — the tender-neutral label
   the Shift & cash card already uses for the same figure. `dashboardCashCollected` is no longer used by any app; the
   key stays in the l10n package (a shared package, unchanged here; an unused key is harmless).
2. **Fallback refused.** `RealOwnerReportsRepository`: when `owner_report_range` and then `owner_daily_report` are both
   missing (a non-auth PGRST202 / 404 / "could not find the function"), the repository throws `OwnerReportsException`
   instead of building a report from `sales_summary`, so the Reports screen shows its existing error state. The
   `sales_summary` mapping (`_loadFromSalesSummary`) and its "vs yesterday" companion (`_priorDayComparison`), which set
   cash sales, net sales and collected to the all-tender gross, are deleted. No report is ever built from `sales_summary`
   now; `sales_summary` itself is untouched.

| File | Change |
|---|---|
| `apps/dashboard/lib/src/dashboard_home_screen.dart` | the two labels |
| `apps/dashboard/lib/src/data/real_owner_reports_repository.dart` | the refusal; the fallback mapping removed; its documentation |
| `apps/dashboard/test/real_owner_reports_repository_test.dart` | a refusal test (the fallback is never called); the three tests that asserted the mirrored fallback figures removed |
| `apps/dashboard/test/zcredit_001g_collected_label_known_defect_test.dart` | the `ZCREDIT_001G_KNOWN_DEFECTS` skip gate removed: K1–K4 run by default; K3a pins the refusal, K3b no comparison, K4 the error state |
| `apps/dashboard/test/zcredit_001g_test_isolation_test.dart` | comment text only |

## 3. Results (local)

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed` (the changed files) | 5 files, 0 changed |
| `git diff --check` | clean |
| `dart analyze apps/dashboard` | no issues |
| focused: the K file, the isolation file, the repository test | 66 passed |
| whole Dashboard suite (`flutter test apps/dashboard`, from the repository root) | 3,249 passed, 16 skipped (the 16 pre-existing opt-in tests; the nine known-defect checks no longer skip) |
| RED: the same three test files over an export of `main` `8fbbe970` (the lib files of `main`) | exactly 10 fail — K1 and K2 in en / ar / he, K3a, K3b, K4 and the refusal test |
| `dart run tools/check_l10n.dart`, `check_no_hardcoded_strings.sh`, `check_no_float_money.sh`, `check_secrets.sh` | OK |

## 4. NOT VALIDATED here

- The hosted Dashboard after a deployment; CI on GitHub (it runs on the pull request).
- A real owner report: every report in the tests is a fixture.

## 5. Remaining gates (none is approved by this record)

The owner's explicit approvals, each on its own: the push and the pull request; the merge after CI, which deploys the
Dashboard to production.
