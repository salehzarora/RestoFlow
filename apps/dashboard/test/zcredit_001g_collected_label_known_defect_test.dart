import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_dashboard/src/analytics/analytics_window.dart'
    show CustomAnalyticsWindow;
import 'package:restoflow_dashboard/src/analytics/dashboard_analytics_scope.dart';
import 'package:restoflow_dashboard/src/dashboard_home_screen.dart';
import 'package:restoflow_dashboard/src/data/currency_breakdown_repository.dart';
import 'package:restoflow_dashboard/src/data/demo_report.dart';
import 'package:restoflow_dashboard/src/data/owner_reports_repository.dart';
import 'package:restoflow_dashboard/src/data/real_owner_reports_repository.dart';
import 'package:restoflow_dashboard/src/overview/overview_visuals.dart';
import 'package:restoflow_dashboard/src/state/dashboard_providers.dart';
import 'package:restoflow_dashboard/src/widgets/section_card.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart'
    show RuntimeConfig, runtimeConfigProvider;
import 'package:restoflow_l10n/restoflow_l10n.dart';

/// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001G-DASHBOARD-VERIFICATION — the defect
/// DASHBOARD-COLLECTED-LABEL-001, recorded by 001G and fixed by that Work ID.
///
/// Two pre-existing defects sat beside the card surfaces 001G verifies:
///   * the all-tender collected total was labelled "Cash collected" (the
///     Overview Daily summary row and each mixed-currency split card), so a
///     card, Bit or external amount read under a cash label. Both rows now
///     carry the tender-neutral `dashboardShiftCollected`, the wording the
///     Shift & cash card uses for the same figure (K1, K2);
///   * the latent `sales_summary` fallback of `RealOwnerReportsRepository`
///     reported the all-tender gross as cash sales (today and "vs yesterday").
///     The fallback is refused: with `owner_report_range` and
///     `owner_daily_report` both missing the repository throws its declared
///     failure, never calls `sales_summary`, and the Overview shows its error
///     state (K3 and K4 pin that refusal).
///
/// Every test below states the CORRECT behaviour and runs by default (the
/// former `ZCREDIT_001G_KNOWN_DEFECTS` gate is removed). The LIVE gate of
/// DEPLOYMENT §18.1 step 9 (D-057 point 8, D-058 point 4) is met once this
/// Work ID is deployed.

const _locales = ['en', 'ar', 'he'];

/// The wording the defect ships today, pinned as literals so these tests keep
/// compiling if the fix renames or removes the l10n key.
const _defectiveLabel = {
  'en': 'Cash collected',
  'ar': 'النقد المُحصَّل',
  'he': 'מזומן שנאסף',
};

/// A cash-specific stem per locale. A tender-neutral label ("Total collected"
/// or its equivalent) carries none of them.
const _cashStem = {'en': 'cash', 'ar': 'نقد', 'he': 'מזומן'};

void _expectTenderNeutral(String code, String label) {
  expect(
    label,
    isNot(_defectiveLabel[code]),
    reason: 'an all-tender total must not carry the cash-only label',
  );
  expect(
    label.toLowerCase().contains(_cashStem[code]!),
    isFalse,
    reason:
        '"$label" names cash for a total that includes card, Bit and external',
  );
}

class _FixedRepository implements OwnerReportsRepository {
  _FixedRepository(this.report);

  final DashboardReport report;

  @override
  Future<DashboardReport> loadReport({
    ReportRange range = ReportRange.today,
    DashboardAnalyticsScope? analyticsScope,
    CustomAnalyticsWindow? customWindow,
  }) async => report;
}

/// A window with cash 12000 and card 8000: collected (all tenders) 20000, cash
/// sales 12000. Net deliberately differs from collected so the collected value
/// is unique inside the Daily summary card.
DashboardReport _cardAndCashReport() => const DashboardReport(
  currencyCode: 'ILS',
  businessDateLabel: '2026-10-31',
  grossSalesMinor: 24000,
  netSalesMinor: 22500,
  discountTotalMinor: 1500,
  collectedMinor: 20000,
  cashSalesMinor: 12000,
  lastCashPaymentMinor: 3000,
  orderCount: 6,
  completedOrderCount: 5,
  openOrderCount: 1,
  unpaidOrderCount: 1,
  voidCount: 0,
  voidTotalMinor: 0,
  openingFloatMinor: 0,
  expectedCashMinor: 0,
  countedCashMinor: 0,
  shiftStatus: 'none',
  branches: [],
  topItems: [],
  recentOrders: [],
  paymentMethods: [
    PaymentMethodLine(
      method: 'cash',
      count: 3,
      totalMinor: 12000,
      currencyCode: 'ILS',
    ),
    PaymentMethodLine(
      method: 'card',
      count: 2,
      totalMinor: 8000,
      currencyCode: 'ILS',
    ),
  ],
);

/// Per-currency totals whose collected figure includes a card amount: ILS
/// collected 800 of which cash 300, USD collected 500 of which cash 0.
const _ils = CurrencyTotals(
  currencyCode: 'ILS',
  orderCount: 2,
  grossMinor: 1000,
  discountMinor: 0,
  netMinor: 1000,
  collectedMinor: 800,
  cashMinor: 300,
);
const _usd = CurrencyTotals(
  currencyCode: 'USD',
  orderCount: 1,
  grossMinor: 700,
  discountMinor: 0,
  netMinor: 700,
  collectedMinor: 500,
  cashMinor: 0,
);

/// owner_report_range and owner_daily_report both missing (PGRST202), so the
/// repository takes the `sales_summary` fallback. The summary's gross is the
/// sum of completed payments of EVERY method — here it includes card.
class _FallbackTransport implements SyncRpcTransport {
  /// Every RPC the repository asked for, in order.
  final calls = <String>[];

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add(function);
    if (function == 'owner_report_range' || function == 'owner_daily_report') {
      throw SyncTransportException(
        SyncTransportErrorKind.server,
        code: 'PGRST202',
        message: 'Could not find the function public.$function',
      );
    }
    if (function == 'sales_summary') {
      return <String, dynamic>{
        'ok': true,
        'entity': 'sales_summary',
        'currency_code': 'ILS',
        'today': <String, dynamic>{
          'orders_count': 0,
          'payments_count': 0,
          'gross_minor': 12000,
        },
        'last_7_days': <Map<String, dynamic>>[
          {'day': '2026-10-30', 'orders_count': 4, 'gross_minor': 8000},
          {'day': '2026-10-31', 'orders_count': 0, 'gross_minor': 12000},
        ],
      };
    }
    throw StateError('unexpected RPC $function');
  }
}

RealOwnerReportsRepository _fallbackRepository([
  _FallbackTransport? transport,
]) => RealOwnerReportsRepository(
  null,
  scope: const MembershipContext(
    id: 'm1',
    organizationId: 'org-1',
    organizationName: 'Org 1',
    restaurantId: 'rest-1',
    restaurantName: 'Rest 1',
    branchId: 'branch-1',
    branchName: 'Branch 1',
    role: MembershipRole.orgOwner,
    status: 'active',
  ),
  transport: transport ?? _FallbackTransport(),
);

/// The fallback's report, or null when the repository refuses the fallback
/// with its declared failure type: a refusal states nothing about cash, which
/// is also correct. Any other error (the fake's StateError on an unexpected
/// RPC, an unwired repository) still fails the test.
Future<DashboardReport?> _loadFallbackOrRefusal() async {
  try {
    return await _fallbackRepository().loadReport();
  } on OwnerReportsException {
    return null;
  }
}

Future<void> _pumpOverview(
  WidgetTester tester, {
  required OwnerReportsRepository repository,
  required ReportCurrencyGuard guard,
  required String code,
}) async {
  tester.view.physicalSize = const Size(1400, 3400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        runtimeConfigProvider.overrideWithValue(
          RuntimeConfig.test(isDemoMode: false),
        ),
        ownerReportsRepositoryProvider.overrideWithValue(repository),
        dashboardCurrencyGuardProvider.overrideWith((ref) async => guard),
      ],
      child: MaterialApp(
        locale: Locale(code),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        theme: restoflowBaseTheme(),
        home: const DashboardHomeScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('K. DASHBOARD-COLLECTED-LABEL-001 — the correct behaviour (fixed; '
      'runs by default)', () {
    for (final code in _locales) {
      testWidgets('K1 $code: the Daily summary does not label the all-tender '
          'collected total as cash', (tester) async {
        await _pumpOverview(
          tester,
          repository: _FixedRepository(_cardAndCashReport()),
          guard: const ReportCurrencyGuard.single('ILS'),
          code: code,
        );
        // ₪200.00 is cash 12000 + card 8000: the only all-tender figure there.
        final value = find.descendant(
          of: find.byKey(const Key('daily-summary-card')),
          matching: find.text('₪200.00'),
        );
        expect(value, findsOneWidget);
        final row = tester.widget<OverviewValueRow>(
          find.ancestor(of: value, matching: find.byType(OverviewValueRow)),
        );
        _expectTenderNeutral(code, (row.label as Text).data!);
      });

      testWidgets('K2 $code: a mixed-currency split card does not label its '
          'all-tender collected total as cash', (tester) async {
        await _pumpOverview(
          tester,
          repository: _FixedRepository(_cardAndCashReport()),
          guard: const ReportCurrencyGuard.mixed([_ils, _usd]),
          code: code,
        );
        for (final ccy in const ['ILS', 'USD']) {
          final row = find.byKey(Key('currency-split-collected-$ccy'));
          expect(row, findsOneWidget);
          _expectTenderNeutral(code, tester.widget<SectionRow>(row).label);
        }
      });
    }

    test(
      'K3a: the sales_summary fallback is refused, so the all-tender gross is '
      'never reported as today\'s cash sales',
      () async {
        final transport = _FallbackTransport();
        await expectLater(
          _fallbackRepository(transport).loadReport(),
          throwsA(isA<OwnerReportsException>()),
        );
        expect(transport.calls, [
          'owner_report_range',
          'owner_daily_report',
        ], reason: 'sales_summary is never called');
      },
    );

    test('K3b: the sales_summary fallback does not report yesterday\'s '
        'all-tender gross as "vs yesterday" cash sales', () async {
      // A null comparison states no prior cash figure, which is correct too;
      // a comparison that is present must not carry yesterday's gross.
      // DASHBOARD-COLLECTED-LABEL-001 refuses the fallback: no report, so no
      // comparison and no prior cash figure at all.
      expect(
        await _loadFallbackOrRefusal(),
        isNull,
        reason: 'the sales_summary fallback is refused',
      );
    });

    testWidgets('K4: on the fallback the Cash sales KPI does not show the '
        'all-tender gross', (tester) async {
      await _pumpOverview(
        tester,
        repository: _fallbackRepository(),
        guard: const ReportCurrencyGuard.single('ILS'),
        code: 'en',
      );
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      // DASHBOARD-COLLECTED-LABEL-001 refuses the fallback: the error state.
      expect(find.byKey(const Key('reports-error')), findsOneWidget);
      final kpi = find.byKey(const Key('kpi-cash-sales'));
      if (kpi.evaluate().isNotEmpty) {
        expect(tester.widget<RestoflowMetricCard>(kpi).value, isNot('₪120.00'));
      } else {
        // Hiding the KPI or refusing the fallback (an error state) is
        // acceptable; an unexplained absence is not.
        expect(
          find.byKey(const Key('kpi-gross-sales')).evaluate().isNotEmpty ||
              find.byKey(const Key('reports-error')).evaluate().isNotEmpty,
          isTrue,
          reason: 'the Cash sales KPI is absent for an unexplained reason',
        );
      }
      // Key-independent: a renamed KPI cannot pass silently.
      for (final card in tester.widgetList<RestoflowMetricCard>(
        find.byType(RestoflowMetricCard),
      )) {
        if (card.label.toLowerCase().contains(_cashStem['en']!)) {
          expect(card.value, isNot('₪120.00'), reason: card.label);
        }
      }
      // The payment summary's "Cash sales" row reads the same figure.
      final cashRow = find.descendant(
        of: find.byKey(const Key('payment-summary-card')),
        matching: find.text(l10n.dashboardCashSales),
      );
      for (final row in tester.widgetList<OverviewValueRow>(
        find.ancestor(of: cashRow, matching: find.byType(OverviewValueRow)),
      )) {
        expect((row.value as Text).data, isNot('₪120.00'));
      }
    });
  });
}
