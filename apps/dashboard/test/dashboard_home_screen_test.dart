import 'package:restoflow_dashboard/src/data/owner_overview_breakdown.dart';
import 'package:restoflow_dashboard/src/analytics/dashboard_analytics_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/data/demo_report.dart';
import 'package:restoflow_dashboard/src/data/owner_reports_repository.dart';
import 'package:restoflow_dashboard/src/data/currency_breakdown_repository.dart';
import 'package:restoflow_dashboard/src/dashboard_home_screen.dart';
import 'package:restoflow_dashboard/src/overview/overview_alert_strip.dart';
import 'package:restoflow_dashboard/src/state/dashboard_providers.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_dashboard/src/analytics/analytics_window.dart';
import 'package:restoflow_dashboard/src/widgets/recent_order_tile.dart';

/// A live-LIMITED report like the sales_summary fallback produces (LIVE-UX-001):
/// KPIs + a safe "vs yesterday" comparison, but NO hourly / branch / top-item /
/// recent-order data (nothing fabricated).
class _LimitedRepo implements OwnerReportsRepository {
  const _LimitedRepo();
  @override
  Future<DashboardReport> loadReport({
    ReportRange range = ReportRange.today,
    DashboardAnalyticsScope? analyticsScope,
    CustomAnalyticsWindow? customWindow,
  }) async => const DashboardReport(
    currencyCode: 'ILS',
    businessDateLabel: '2026-07-05',
    grossSalesMinor: 12000,
    netSalesMinor: 12000,
    discountTotalMinor: 0,
    collectedMinor: 12000,
    cashSalesMinor: 12000,
    lastCashPaymentMinor: 0,
    orderCount: 5,
    completedOrderCount: 3,
    openOrderCount: 2,
    unpaidOrderCount: 2,
    voidCount: 0,
    voidTotalMinor: 0,
    openingFloatMinor: 0,
    expectedCashMinor: 0,
    countedCashMinor: 0,
    shiftStatus: 'none',
    branches: [],
    topItems: [],
    recentOrders: [],
    paymentMethods: [],
    comparison: ReportComparison(
      grossSalesMinor: 8000,
      netSalesMinor: 8000,
      orderCount: 4,
      cashSalesMinor: 8000,
    ),
  );
}

Widget _wrapLimited() => ProviderScope(
  overrides: [
    runtimeConfigProvider.overrideWithValue(
      RuntimeConfig.test(isDemoMode: false),
    ),
    // OPS-043 Phase 2B: this suite is not about currency. Declare the
    // single-currency world explicitly so the money gate lets the real figures
    // render (an unknown currency count deliberately hides money).
    dashboardCurrencyGuardProvider.overrideWith(
      (ref) async => const ReportCurrencyGuard.single('ILS'),
    ),
    ownerReportsRepositoryProvider.overrideWithValue(const _LimitedRepo()),
  ],
  child: const MaterialApp(
    locale: Locale('en'),
    localizationsDelegates: restoflowLocalizationsDelegates,
    supportedLocales: kSupportedLocales,
    home: DashboardHomeScreen(),
  ),
);

/// A real report carrying RF-REPORT-002 sales-by-hour data (LIVE-OPS-001).
class _HourlyRepo implements OwnerReportsRepository {
  const _HourlyRepo();
  @override
  Future<DashboardReport> loadReport({
    ReportRange range = ReportRange.today,
    DashboardAnalyticsScope? analyticsScope,
    CustomAnalyticsWindow? customWindow,
  }) async => const DashboardReport(
    currencyCode: 'ILS',
    businessDateLabel: '2026-07-05',
    grossSalesMinor: 1518700,
    netSalesMinor: 1518700,
    discountTotalMinor: 0,
    collectedMinor: 1518700,
    cashSalesMinor: 1518700,
    lastCashPaymentMinor: 0,
    orderCount: 1234,
    completedOrderCount: 1232,
    openOrderCount: 2,
    unpaidOrderCount: 2,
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
        count: 1232,
        totalMinor: 1518700,
        currencyCode: 'ILS',
      ),
    ],
    comparison: ReportComparison(
      grossSalesMinor: 1545600,
      netSalesMinor: 1545600,
      orderCount: 1281,
      cashSalesMinor: 1545600,
    ),
    hourlyNetSales: [
      HourlyNetSales(hourLabel: '09:00', netSalesMinor: 500000),
      HourlyNetSales(hourLabel: '14:00', netSalesMinor: 1018700),
    ],
  );
}

Widget _wrapHourly([Locale locale = const Locale('en')]) => ProviderScope(
  overrides: [
    runtimeConfigProvider.overrideWithValue(
      RuntimeConfig.test(isDemoMode: false),
    ),
    // OPS-043 Phase 2B: this suite is not about currency. Declare the
    // single-currency world explicitly so the money gate lets the real figures
    // render (an unknown currency count deliberately hides money).
    dashboardCurrencyGuardProvider.overrideWith(
      (ref) async => const ReportCurrencyGuard.single('ILS'),
    ),
    ownerOverviewBreakdownProvider.overrideWith(
      (ref, key) async => OwnerOverviewBreakdown.fromPayload({
        'closed_shift_currency': 'ILS',
        'current_currencies': ['ILS'],
        'prior_currencies': ['ILS'],
        'channels': [],
        'order_types': [],
        'branches': [],
      }),
    ),
    ownerReportsRepositoryProvider.overrideWithValue(const _HourlyRepo()),
  ],
  child: MaterialApp(
    locale: locale,
    localizationsDelegates: restoflowLocalizationsDelegates,
    supportedLocales: kSupportedLocales,
    home: const DashboardHomeScreen(),
  ),
);

/// A real report carrying an RF-REPORT-003 shift/cash block (null => the card
/// hides, as in the sales_summary fallback).
class _ShiftRepo implements OwnerReportsRepository {
  const _ShiftRepo(this.shiftCash, {this.zeroSales = false});
  final ShiftCash? shiftCash;

  /// RF-REPORT-003 blocker: a real day with ZERO orders/sales but a closed shift
  /// — must NOT collapse to the generic empty state.
  final bool zeroSales;

  @override
  Future<DashboardReport> loadReport({
    ReportRange range = ReportRange.today,
    DashboardAnalyticsScope? analyticsScope,
    CustomAnalyticsWindow? customWindow,
  }) async => DashboardReport(
    currencyCode: 'ILS',
    businessDateLabel: '2026-07-06',
    grossSalesMinor: zeroSales ? 0 : 12000,
    netSalesMinor: zeroSales ? 0 : 12000,
    discountTotalMinor: 0,
    collectedMinor: zeroSales ? 0 : 12000,
    cashSalesMinor: zeroSales ? 0 : 12000,
    lastCashPaymentMinor: 0,
    orderCount: zeroSales ? 0 : 5,
    completedOrderCount: zeroSales ? 0 : 3,
    openOrderCount: zeroSales ? 0 : 2,
    unpaidOrderCount: zeroSales ? 0 : 2,
    voidCount: 0,
    voidTotalMinor: 0,
    openingFloatMinor: 0,
    expectedCashMinor: 0,
    countedCashMinor: 0,
    shiftStatus: 'none',
    branches: const [],
    topItems: const [],
    recentOrders: const [],
    paymentMethods: const [],
    shiftCash: shiftCash,
  );
}

Widget _wrapShift(ShiftCash? shiftCash, {bool zeroSales = false}) =>
    ProviderScope(
      overrides: [
        runtimeConfigProvider.overrideWithValue(
          RuntimeConfig.test(isDemoMode: false),
        ),
        // OPS-043 Phase 2B: this suite is about shift reconciliation, not
        // currency. Declare the single-currency world so the money gate lets
        // the real figures render.
        dashboardCurrencyGuardProvider.overrideWith(
          (ref) async => const ReportCurrencyGuard.single('ILS'),
        ),
        ownerOverviewBreakdownProvider.overrideWith(
          (ref, key) async => OwnerOverviewBreakdown.fromPayload({
            'closed_shift_currency': 'ILS',
            'current_currencies': ['ILS'],
            'prior_currencies': ['ILS'],
            'channels': [],
            'order_types': [],
            'branches': [],
          }),
        ),
        ownerReportsRepositoryProvider.overrideWithValue(
          _ShiftRepo(shiftCash, zeroSales: zeroSales),
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        home: DashboardHomeScreen(),
      ),
    );

Widget _wrap() => const ProviderScope(
  child: MaterialApp(
    locale: Locale('en'),
    localizationsDelegates: restoflowLocalizationsDelegates,
    supportedLocales: kSupportedLocales,
    home: DashboardHomeScreen(),
  ),
);

/// RF-REPORT-004 — a repo that reports the selected range as UNAVAILABLE (as the
/// real repo does when owner_report_range isn't deployed and the range isn't
/// today), so the honest "not available yet" panel is exercised.
class _UnavailableRepo implements OwnerReportsRepository {
  const _UnavailableRepo();
  @override
  Future<DashboardReport> loadReport({
    ReportRange range = ReportRange.today,
    DashboardAnalyticsScope? analyticsScope,
    CustomAnalyticsWindow? customWindow,
  }) async => DashboardReport.rangeUnavailable(range: range, currencyCode: '');
}

Widget _wrapUnavailable() => ProviderScope(
  overrides: [
    runtimeConfigProvider.overrideWithValue(
      RuntimeConfig.test(isDemoMode: false),
    ),
    // OPS-043 Phase 2B: this suite is not about currency. Declare the
    // single-currency world explicitly so the money gate lets the real figures
    // render (an unknown currency count deliberately hides money).
    dashboardCurrencyGuardProvider.overrideWith(
      (ref) async => const ReportCurrencyGuard.single('ILS'),
    ),
    ownerReportsRepositoryProvider.overrideWithValue(const _UnavailableRepo()),
  ],
  child: const MaterialApp(
    locale: Locale('en'),
    localizationsDelegates: restoflowLocalizationsDelegates,
    supportedLocales: kSupportedLocales,
    home: DashboardHomeScreen(),
  ),
);

/// Wraps the screen forcing REAL mode. The demo repository still supplies the
/// data, so what is under test is the mode-aware banner/pill (driven by
/// [runtimeConfigProvider]) — not the repository (RF-140).
Widget _wrapRealMode() => ProviderScope(
  overrides: [
    runtimeConfigProvider.overrideWithValue(
      RuntimeConfig.test(isDemoMode: false),
    ),
    // OPS-043 Phase 2B: this suite is not about currency. Declare the
    // single-currency world explicitly so the money gate lets the real figures
    // render (an unknown currency count deliberately hides money).
    dashboardCurrencyGuardProvider.overrideWith(
      (ref) async => const ReportCurrencyGuard.single('ILS'),
    ),
    ownerReportsRepositoryProvider.overrideWithValue(
      const DemoOwnerReportsRepository(),
    ),
  ],
  child: const MaterialApp(
    locale: Locale('en'),
    localizationsDelegates: restoflowLocalizationsDelegates,
    supportedLocales: kSupportedLocales,
    home: DashboardHomeScreen(),
  ),
);

void _useWideSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1400, 2200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

String _kpi(WidgetTester tester, String key) =>
    tester.widget<RestoflowMetricCard>(find.byKey(Key(key))).value;

void main() {
  testWidgets(
    'V002 analytics remeasure after asynchronous range content changes',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const Key('overview-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      for (final range in ['last7', 'last30', 'today']) {
        scroll.position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('range-chip-$range')));
        await tester.pumpAndSettle();
        final isToday = range == 'today';
        final byTime = find.byKey(const Key('overview-by-time'));
        if (isToday) {
          await tester.ensureVisible(byTime);
          await tester.tap(byTime);
          await tester.pumpAndSettle();
        } else {
          // The range fixture has daily totals but no per-branch rows.
          expect(byTime, findsNothing);
        }
        final sales = find.byKey(
          Key(isToday ? 'sales-by-hour-card' : 'sales-by-day-card'),
        );
        final plot = tester.getRect(sales);
        final distribution = isToday
            ? tester.getRect(
                find.byKey(const Key('overview-sales-distribution')),
              )
            : plot;
        expect(plot.top, greaterThanOrEqualTo(distribution.top));
        expect(plot.bottom, lessThanOrEqualTo(distribution.bottom));
        for (final key in ['payment-mix-card', 'overview-sales-gauge']) {
          final bounds = tester.getRect(find.byKey(Key(key)));
          expect(bounds.top, closeTo(distribution.top, 1));
          expect(bounds.bottom, closeTo(distribution.bottom, 1));
        }
        expect(tester.takeException(), isNull);
      }
    },
  );
  testWidgets('V002 alerts keep complete messages and actions when enlarged', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var actions = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: restoflowLightBrandTheme(),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: OverviewAlertStrip(
              title: 'Setup warning',
              body:
                  'The original message and pairing explanation remain complete.',
              tone: RestoflowTone.warning,
              action: OutlinedButton(
                onPressed: () => actions++,
                child: const Text('Open devices'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final body = tester.widget<Text>(
      find.text(
        'The original message and pairing explanation remain complete.',
      ),
    );
    expect(body.maxLines, isNull);
    expect(body.overflow, isNot(TextOverflow.ellipsis));
    final button = find.byType(OutlinedButton);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
    expect(tester.getRect(button).right, lessThanOrEqualTo(390));
    await tester.tap(button);
    expect(actions, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('renders the reports area: banner, day context, refresh', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    _useWideSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    // Honest demo-data banner + reports heading + day context.
    expect(find.byKey(const Key('reports-demo-banner')), findsOneWidget);
    expect(
      find.text(
        'Demo reports — calculated locally from sample orders, not synced '
        'to a backend.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('reports-heading')), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Overview')).flagsCollection.isHeader,
      isTrue,
    );
    expect(find.text('Report day: 2026-06-28'), findsOneWidget);
    // RF-127: the duplicate header mode pill was removed; the demo/live data
    // source stays honest via the report banner + the shell's persistent pill.
    expect(find.byKey(const Key('reports-refresh-button')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('real mode explains the order-date and payment-date basis', (
    tester,
  ) async {
    _useWideSurface(tester);
    await tester.pumpWidget(_wrapRealMode());
    await tester.pumpAndSettle();

    // The caution real-mode banner replaces the demo banner, and the header pill
    // flips from "Demo day" to "Live · limited" (RF-140 honesty).
    expect(find.byKey(const Key('reports-realmode-banner')), findsOneWidget);
    expect(find.byKey(const Key('reports-demo-banner')), findsNothing);
    expect(
      find.text(
        'Sales follow the order creation date. Collections follow the payment date.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('KPI cards show the values computed from the demo dataset', (
    tester,
  ) async {
    _useWideSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(_kpi(tester, 'kpi-gross-sales'), '₪626.00');
    expect(_kpi(tester, 'kpi-net-sales'), '₪620.00');
    expect(_kpi(tester, 'kpi-orders'), '7');
    expect(_kpi(tester, 'kpi-avg-ticket'), '₪88.57'); // 62000 ~/ 7 integer math
    expect(_kpi(tester, 'kpi-cash-sales'), '₪474.00');
    expect(_kpi(tester, 'kpi-completed'), '5');
    expect(_kpi(tester, 'kpi-unpaid'), '2');
  });

  testWidgets('RF-REPORT-003: drawer reconciliation moved to the Shift & cash '
      'card; the payment card keeps only collection figures', (tester) async {
    _useWideSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    // The dedicated Shift & cash card now OWNS the drawer reconciliation math.
    final card = find.byKey(const Key('shift-cash-card'));
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('₪974.00')),
      findsOneWidget,
    ); // expected (50000 + 47400)
    expect(
      find.descendant(of: card, matching: find.text('₪972.50')),
      findsOneWidget,
    ); // counted
    expect(
      find.descendant(of: card, matching: find.text('-₪1.50')),
      findsWidgets,
    ); // variance (aggregate + last-closed)

    // The payment card keeps collection figures but NO drawer rows (so it can
    // never contradict the Shift & cash card with a stale ₪0.00 in real mode).
    // "Expected in drawer" is a payment-card-only label; the shift card uses
    // "Expected cash", so its absence proves the payment drawer rows are gone.
    final paymentCard = find.byKey(const Key('payment-summary-card'));
    expect(paymentCard, findsOneWidget);
    expect(find.text('Payment & cash summary'), findsOneWidget);
    expect(find.text('Expected in drawer'), findsNothing);
    expect(
      find.descendant(of: paymentCard, matching: find.text('Counted cash')),
      findsNothing, // "Counted cash" only lives in the shift card now
    );
    expect(find.text('5 · ₪474.00'), findsOneWidget); // cash method still here
  });

  testWidgets('daily summary shows discounts and voids', (tester) async {
    _useWideSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(find.text('Daily summary'), findsOneWidget);
    expect(find.text('₪6.00'), findsWidgets); // discounts (62600 - 62000)
    expect(find.text('1 · ₪42.00'), findsOneWidget); // void count · void total
  });

  testWidgets('branch, top-item and recent-order sections render', (
    tester,
  ) async {
    _useWideSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    // Branches render, in order, scoped to the sales-by-branch card.
    final branchCard = find.byKey(const Key('sales-by-branch-card'));
    final distribution = find.byKey(const Key('overview-sales-distribution'));
    expect(
      find.descendant(
        of: distribution,
        matching: find.text('Sales distribution'),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('overview-by-branch')))
          .selected,
      isTrue,
    );
    for (final name in const ['Downtown', 'Seaside', 'Airport']) {
      expect(
        find.descendant(of: branchCard, matching: find.text(name)),
        findsOneWidget,
      );
    }

    // Top items: "1c" ranked rows (numbered badge + name + `×qty · amount`).
    expect(find.text('Top items'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is RestoflowRankRow),
      findsWidgets,
    );
    expect(find.text('Margherita Pizza'), findsOneWidget);
    expect(find.text('Classic Burger'), findsOneWidget);
    expect(find.textContaining('×4'), findsWidgets); // both top sellers sold ×4

    // Recent orders: numbers, statuses and a dine-in table label.
    //
    // F3 — this card now reads the ORDER-HISTORY repository for the committed
    // window instead of the owner-report dataset, so in demo the Overview and
    // the Orders tab finally show the same orders. The old O-100x numbers came
    // from the report fixture, which no longer feeds this card.
    expect(
      find.descendant(
        of: find.byKey(const Key('recent-orders-card')),
        matching: find.text('Orders and payments'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('recent-orders-list')), findsOneWidget);
    expect(find.byType(RecentOrderTile), findsWidgets);
    // F0.5: the recent-order pill no longer prints the raw wire token. It shows
    // the SAME localized label the Orders surface uses, so the same order does
    // not read as 'submitted' here and 'Submitted' one tab away.
    //
    // F3 — the statuses asserted are the ones the ORDER-HISTORY fixture
    // actually puts in this window, not the report fixture's. Every wire token
    // the fixture can produce is checked for absence, so the rule is enforced
    // across the whole card rather than for one lucky row.
    for (final token in const [
      'completed',
      'preparing',
      'submitted',
      'accepted',
      'ready',
      'served',
      'voided',
      'cancelled',
    ]) {
      expect(find.text(token), findsNothing, reason: 'raw token "$token"');
    }
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    expect(find.text(en.ordersStatusCompleted), findsWidgets);
    expect(find.text(en.ordersStatusPreparing), findsWidgets);
    expect(find.textContaining('Table T5'), findsWidgets); // dine-in table
  });

  testWidgets('refresh reloads the report (still renders after invalidate)', (
    tester,
  ) async {
    _useWideSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('reports-refresh-button')));
    await tester.pumpAndSettle();

    expect(_kpi(tester, 'kpi-net-sales'), '₪620.00');
  });

  testWidgets(
    'LIVE-UX-001: a live-LIMITED report reads as intentional — a pending-'
    'analytics note, honest KPI deltas, NO empty section cards, NO fake chart',
    (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(_wrapLimited());
      await tester.pumpAndSettle();

      // The titled live banner + the calm "more analytics coming" note.
      expect(find.byKey(const Key('reports-realmode-banner')), findsOneWidget);
      expect(find.text('Live reports'), findsWidgets); // banner title
      expect(
        find.byKey(const Key('reports-limited-analytics')),
        findsOneWidget,
      );

      // Sections with NO source at all stay hidden, and no fabricated
      // sales-by-hour chart is drawn.
      expect(find.byKey(const Key('sales-by-branch-card')), findsNothing);
      expect(find.byKey(const Key('sales-by-hour-card')), findsNothing);

      // F3 — top items and recent orders now have their OWN sources, so they
      // are present and answer for themselves. Being absent used to be the only
      // honest option; now "this window sold nothing" is a real answer the card
      // can give, and hiding it would make an empty window indistinguishable
      // from a card that never loaded.
      expect(find.byKey(const Key('top-items-card')), findsOneWidget);
      expect(find.byKey(const Key('recent-orders-card')), findsOneWidget);

      // The safe prior-day comparison lights up honest, integer-% KPI deltas
      // (today 12000 vs yesterday 8000 = +50%), so live no longer looks bare.
      //
      // CLIENT-B: the wording is now "vs ALL of yesterday". The server compares
      // a partial today against a COMPLETE yesterday, and the old phrasing let
      // an owner read it as an elapsed-time match that no backend computes.
      expect(
        find.textContaining('50% vs all of yesterday'),
        findsNothing,
        reason: 'Prior currency was not verified',
      );
      expect(
        find.textContaining('25% vs all of yesterday'),
        findsWidgets,
        reason: 'Order counts are currency-independent',
      );
      expect(
        find.textContaining('50% vs yesterday'),
        findsNothing,
        reason: 'the ambiguous wording must be gone, not merely supplemented',
      );
      // Still real data only — the KPI values are the live figures, not demo.
      expect(_kpi(tester, 'kpi-net-sales'), '₪120.00');
      // With NO hourly data the sales-by-hour chart stays hidden (fallback).
      expect(find.byKey(const Key('sales-by-hour-card')), findsNothing);
    },
  );

  testWidgets(
    'RF-REPORT-002: the sales-by-hour chart RENDERS in real mode when hourly '
    'data exists, and the "more analytics" note is SUPPRESSED for it (the chart '
    'is real, not coming-soon)',
    (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(_wrapHourly());
      await tester.pumpAndSettle();

      // Real hourly data -> the data-gated chart card + the RF-127 area chart.
      expect(find.byKey(const Key('sales-by-hour-card')), findsOneWidget);
      expect(find.byType(RestoflowAreaChart), findsOneWidget);
      // Guard the showLimitedNote gate: with a real chart present the "more
      // analytics coming" note must NOT render (it would contradict the chart).
      // A refactor dropping the hourly term from the gate would fail HERE.
      expect(find.byKey(const Key('reports-limited-analytics')), findsNothing);
    },
  );

  for (final locale in kSupportedLocales) {
    testWidgets('grouped KPIs and chart values in $locale', (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(_wrapHourly(locale));
      await tester.pumpAndSettle();
      expect(_kpi(tester, 'kpi-net-sales'), '₪15,187.00');
      expect(_kpi(tester, 'kpi-orders'), '1,234');
      expect(_kpi(tester, 'kpi-completed'), '1,232');
      expect(
        find.descendant(
          of: find.byKey(const Key('overview-gauge-previous')),
          matching: find.text('₪15,456.00'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<RestoflowDonutChart>(find.byType(RestoflowDonutChart))
            .centerLabel,
        '₪15,187.00',
      );
      expect(
        find.textContaining('1,232', findRichText: true),
        findsAtLeastNWidgets(2),
      );
      final chart = tester.widget<RestoflowAreaChart>(
        find.byKey(const Key('sales-by-hour-chart')),
      );
      expect(chart.peakValueLabel, '₪10,187.00');
      expect(chart.yAxisLabelBuilder!(200000), '₪2,000.00');
      expect(chart.tooltipBuilder!(chart.points.last), '14:00\n₪10,187.00');
      expect(chart.semanticsLabel, contains('₪10,187.00'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'RF-REPORT-003: renders the Shift & cash card with real reconciliation data '
    '(expected/counted, a SIGNED negative variance, and the last closed shift)',
    (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(
        _wrapShift(
          const ShiftCash(
            closedShiftCount: 2,
            openShiftCount: 1,
            expectedCashMinor: 3500,
            countedCashMinor: 3490,
            varianceMinor: -10, // shortage
            lastClosedShift: ClosedShiftSummary(
              shiftId: 's2',
              branchName: 'Main',
              closedAtLabel: '2026-07-06 18:00',
              closedByName: 'Amira K.',
              expectedCashMinor: 2000,
              countedCashMinor: 2050,
              varianceMinor: 50,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shift-cash-card')), findsOneWidget);
      expect(find.text('Shift & cash'), findsOneWidget);
      // Counts + amounts render; the negative variance carries a sign.
      expect(find.text('2 closed today'), findsOneWidget);
      expect(find.text('1 open now'), findsOneWidget);
      expect(find.text('-₪0.10'), findsWidgets); // -10 minor = -₪0.10
      // The last closed shift block (who + its own variance).
      expect(find.byKey(const Key('shift-cash-last')), findsOneWidget);
      expect(find.textContaining('Amira K.'), findsOneWidget);
      expect(find.byKey(const Key('shift-cash-empty')), findsNothing);
      // Contradiction guard (the review's scenario): the legacy payment/summary
      // drawer-reconciliation rows are HIDDEN when the real Shift & cash card is
      // present — no stale ₪0.00 "Expected in drawer" / "Shift: none" beside it.
      expect(find.text('Expected in drawer'), findsNothing);
      expect(find.text('none'), findsNothing);
    },
  );

  testWidgets(
    'RF-REPORT-003: shows a calm empty state when no shift closed today',
    (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(
        _wrapShift(
          const ShiftCash(
            closedShiftCount: 0,
            openShiftCount: 1,
            expectedCashMinor: 0,
            countedCashMinor: 0,
            varianceMinor: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shift-cash-card')), findsOneWidget);
      expect(find.byKey(const Key('shift-cash-empty')), findsOneWidget);
      expect(find.text('No closed shifts yet today.'), findsOneWidget);
      // No amount rows in the empty state.
      expect(find.byKey(const Key('shift-cash-variance')), findsNothing);
      expect(find.byKey(const Key('shift-cash-last')), findsNothing);
    },
  );

  testWidgets(
    'RF-REPORT-003: the Shift & cash card is HIDDEN in the fallback (shiftCash '
    'null) — never fabricated',
    (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(_wrapShift(null));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shift-cash-card')), findsNothing);
    },
  );

  testWidgets(
    'RF-REPORT-003 blocker: a ZERO-orders/ZERO-sales day with a closed shift '
    'still renders the Shift & cash card and NOT the generic empty state',
    (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(
        _wrapShift(
          const ShiftCash(
            closedShiftCount: 1,
            openShiftCount: 0,
            expectedCashMinor: 37000,
            countedCashMinor: 37000,
            varianceMinor: 0,
            lastClosedShift: ClosedShiftSummary(
              shiftId: 's1',
              branchName: 'Main',
              closedAtLabel: '2026-07-06 22:00',
              closedByName: 'Amira K.',
              expectedCashMinor: 37000,
              countedCashMinor: 37000,
              varianceMinor: 0,
            ),
          ),
          zeroSales: true,
        ),
      );
      await tester.pumpAndSettle();

      // The card renders even though orders/sales are ALL zero...
      expect(find.byKey(const Key('shift-cash-card')), findsOneWidget);
      expect(find.text('₪370.00'), findsWidgets); // 37000 minor = ₪370.00
      // ...and the generic "No report data" empty state is NOT shown.
      expect(find.byKey(const Key('reports-empty')), findsNothing);
    },
  );

  // --- RF-REPORT-004: range filter + deeper shift card -------------------------

  testWidgets(
    'RF-REPORT-004: the range filter is always shown; switching to Last 7 days '
    'hides the single-day sales-by-hour chart and relabels the header',
    (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      // All four range chips render; today (default) shows the hourly chart.
      expect(find.byKey(const Key('reports-range-filter')), findsOneWidget);
      for (final w in const ['today', 'yesterday', 'last7', 'last30']) {
        expect(find.byKey(Key('range-chip-$w')), findsOneWidget);
      }
      final byTime = find.byKey(const Key('overview-by-time'));
      await tester.ensureVisible(byTime);
      await tester.tap(byTime);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sales-by-hour-card')), findsOneWidget);

      // Scroll back to the range selector; only visible slivers stay mounted.
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const Key('overview-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      scroll.position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('range-chip-last7')));
      await tester.pumpAndSettle();
      expect(byTime, findsNothing);
      expect(find.byKey(const Key('sales-by-day-card')), findsOneWidget);
      expect(find.byKey(const Key('sales-by-hour-card')), findsNothing);
      // The header subtitle reads the range (not "Report day: …").
      expect(find.text('Last 7 days'), findsWidgets);
    },
  );

  testWidgets(
    'RF-REPORT-004: a range shift card shows the deeper per-shift detail '
    '(opening float, duration, orders) and a recent-shifts list',
    (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('range-chip-last7')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shift-cash-card')), findsOneWidget);
      // Range-neutral "closed" pill (not "closed today") for a non-today range.
      expect(find.text('7 closed'), findsOneWidget);
      // The per-shift detail chips (opening float ₪500.00) render...
      expect(find.textContaining('Opening float'), findsWidgets);
      // ...and the remaining closed shifts sit in a collapsible list.
      expect(find.byKey(const Key('shift-cash-recent')), findsOneWidget);
    },
  );

  testWidgets(
    'RF-REPORT-004: a range the backend cannot serve shows an honest "not '
    'available" note — no fabricated KPIs / chart, chips stay visible',
    (tester) async {
      _useWideSurface(tester);
      await tester.pumpWidget(_wrapUnavailable());
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('reports-range-unavailable')),
        findsOneWidget,
      );
      // Nothing fabricated in the unavailable state.
      expect(find.byKey(const Key('kpi-net-sales')), findsNothing);
      expect(find.byKey(const Key('sales-by-hour-card')), findsNothing);
      expect(find.byKey(const Key('shift-cash-card')), findsNothing);
      // The range chips stay visible so the owner can switch back to Today.
      expect(find.byKey(const Key('reports-range-filter')), findsOneWidget);
    },
  );
}
