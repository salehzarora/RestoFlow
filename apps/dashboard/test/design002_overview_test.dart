import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/dashboard_home_screen.dart';
import 'package:restoflow_dashboard/src/data/owner_report_source.dart';
import 'package:restoflow_dashboard/src/data/owner_reports_repository.dart';
import 'package:restoflow_dashboard/src/state/dashboard_providers.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

/// DESIGN-002 Overview v2:
///  * KPI cards carry a trend delta vs the prior period (demo data);
///  * a sales-by-hour chart card renders from the demo hourly series;
///  * both are DATA-GATED: a report with no prior-period / hourly data (the
///    real-data shape) shows neither, so real mode never fabricates them;
///  * the header is the consolidated RestoflowPageHeader (keys/strings intact).
Widget _wrap({List<Override> overrides = const []}) => ProviderScope(
  overrides: overrides,
  child: const MaterialApp(
    locale: Locale('en'),
    localizationsDelegates: restoflowLocalizationsDelegates,
    supportedLocales: kSupportedLocales,
    home: DashboardHomeScreen(),
  ),
);

void _wide(WidgetTester tester) {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// A report shaped like REAL data: real orders, but no demo hourly series and
/// no prior-period comparison — so the chart + deltas must not render.
OwnerReportDataset _noExtrasDataset() => const OwnerReportDataset(
  currencyCode: 'ILS',
  businessDateLabel: '2026-06-29',
  shift: ReportShift(openingFloatMinor: 0, countedCashMinor: 0, status: 'open'),
  orders: [
    ReportOrder(
      orderNumber: 'X-1',
      branchName: 'Branch',
      isDineIn: true,
      status: ReportOrderStatus.completed,
      placedAtLabel: '10:00',
      lines: [
        ReportOrderLine(itemName: 'Item', quantity: 1, unitPriceMinor: 1000),
      ],
      payment: ReportPayment(
        amountMinor: 1000,
        tenderedMinor: 1000,
        paidAtLabel: '10:00',
      ),
    ),
  ],
);

void main() {
  testWidgets('demo Overview shows KPI deltas and the sales-by-hour chart', (
    tester,
  ) async {
    _wide(tester);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    // RF-127: the calm page-header carries the pinned key + the Overview title.
    expect(find.byKey(const Key('reports-heading')), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.byKey(const Key('reports-refresh-button')), findsOneWidget);

    // The distribution opens on branches. Choosing time reveals the hourly series.
    expect(find.byKey(const Key('overview-by-branch')), findsOneWidget);
    await tester.tap(find.byKey(const Key('overview-by-time')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sales-by-hour-card')), findsOneWidget);
    expect(find.byType(RestoflowAreaChart), findsOneWidget);

    // Trend deltas: the four money/count KPIs (gross, net, orders, cash) are up
    // in the demo data. (RF-127 removed the gradient hero and its delta.)
    expect(find.byIcon(Icons.arrow_upward), findsNWidgets(4));
    // CLIENT-B: average order value now carries a delta too, and in the demo
    // data it went DOWN — 62000/7 = ₪88.57 today against 56800/6 = ₪94.66
    // yesterday. More orders, each a little smaller. A suite that insisted
    // every arrow points up would be asserting the demo flatters itself.
    expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
    expect(find.textContaining('vs all of yesterday'), findsWidgets);
  });

  testWidgets('a report with no hourly/prior data hides the chart and deltas '
      '(real-data shape stays honest)', (tester) async {
    _wide(tester);
    await tester.pumpWidget(
      _wrap(
        overrides: [
          ownerReportsRepositoryProvider.overrideWithValue(
            DemoOwnerReportsRepository(dataset: _noExtrasDataset()),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // Real orders render (not the empty state) ...
    expect(find.byKey(const Key('reports-heading')), findsOneWidget);
    // ... but nothing is fabricated: no chart, no deltas.
    expect(find.byKey(const Key('sales-by-hour-card')), findsNothing);
    expect(find.byType(RestoflowAreaChart), findsNothing);
    expect(find.byIcon(Icons.arrow_upward), findsNothing);
    expect(find.byIcon(Icons.arrow_downward), findsNothing);
  });
}
