import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/analytics/dashboard_destination.dart';
import 'package:restoflow_dashboard/src/dashboard_home_screen.dart';
import 'package:restoflow_dashboard/src/data/order_history_models.dart'
    show OrdersTab;
import 'package:restoflow_dashboard/src/state/order_history_providers.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

/// DASHBOARD-OWNER-ANALYTICS-F0.4 — KPI drill-down wiring.
///
/// The seam and its filter semantics were proven in F0.3/F0.7. What is new here
/// is that a real KPI on the real Overview actually invokes it: an owner taps
/// "Unpaid" and lands on the unpaid list, not on whatever Orders last showed.
///
/// These tests mount the REAL DashboardHomeScreen in demo mode, so the KPI
/// values come from the app's own demo report rather than a fixture invented
/// here.
Future<void> pumpOverview(
  WidgetTester tester, {
  void Function(DashboardDestination)? onNavigate,
}) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        theme: restoflowBaseTheme(),
        home: DashboardHomeScreen(onNavigate: onNavigate),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('unpaid opens precisely the two unpaid demo orders', (
    tester,
  ) async {
    await pumpOverview(tester, onNavigate: (_) {});
    await tester.tap(find.byKey(const Key('kpi-unpaid')));
    await tester.pumpAndSettle();
    final sheet = find.byKey(const Key('overview-contributors'));
    expect(
      find.descendant(of: sheet, matching: find.byType(ListTile)),
      findsNWidgets(2),
    );
    final order = find
        .descendant(of: sheet, matching: find.byType(ListTile))
        .first;
    await tester.tap(order);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('order-detail-sheet')), findsOneWidget);
  });

  testWidgets(
    'cash opens the five completed demo payments and their date basis',
    (tester) async {
      await pumpOverview(tester, onNavigate: (_) {});
      await tester.tap(find.byKey(const Key('kpi-cash-sales')));
      await tester.pumpAndSettle();
      final sheet = find.byKey(const Key('overview-contributors'));
      expect(
        find.descendant(of: sheet, matching: find.byType(ListTile)),
        findsNWidgets(5),
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.textContaining('By payment date'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('WITHOUT a navigation seam every KPI stays display-only — no '
      'dead affordance is offered', (tester) async {
    await pumpOverview(tester);

    for (final key in ['kpi-unpaid', 'kpi-cash-sales']) {
      final card = find.byKey(Key(key));
      expect(card, findsOneWidget);
      expect(
        tester.widget<RestoflowMetricCard>(card).onTap,
        isNull,
        reason: '$key must not look tappable when there is nowhere to go',
      );
    }
  });

  testWidgets('every financial and order KPI offers its contributors', (
    tester,
  ) async {
    await pumpOverview(tester, onNavigate: (_) {});
    for (final key in [
      'gross-sales',
      'net-sales',
      'avg-ticket',
      'orders',
      'completed',
      'open',
      'unpaid',
      'cash-sales',
    ]) {
      expect(
        tester.widget<RestoflowMetricCard>(find.byKey(Key('kpi-$key'))).onTap,
        isNotNull,
      );
    }
  });

  testWidgets('headline amounts and their subvalues open the named ledger', (
    tester,
  ) async {
    await pumpOverview(tester, onNavigate: (_) {});
    final l10n = AppLocalizations.of(
      tester.element(find.byType(DashboardHomeScreen)),
    );
    final sheet = find.byKey(const Key('overview-contributors'));
    final cases = {
      'kpi-net-sales': l10n.dashboardNetSales,
      'kpi-gross-sales': l10n.dashboardGrossSales,
      'kpi-collected': l10n.dashboardShiftCollected,
      'kpi-cash-sales': l10n.dashboardCashSales,
      'kpi-orders': l10n.dashboardOrders,
      'kpi-avg-ticket': l10n.dashboardAvgOrderValue,
    };
    for (final entry in cases.entries) {
      final card = find.byKey(Key(entry.key));
      // The gross/average subvalue is independently actionable inside its
      // parent. Tapping the displayed value removes any geometric ambiguity.
      final value = tester.widget<RestoflowMetricCard>(card).value;
      await tester.tap(
        find.descendant(of: card, matching: find.text(value)).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: sheet, matching: find.text(entry.value)),
        findsWidgets,
      );
      expect(
        find.descendant(of: sheet, matching: find.byType(ListTile)),
        findsWidgets,
      );
      await tester.tap(
        find.descendant(of: sheet, matching: find.byIcon(Icons.close)),
      );
      await tester.pumpAndSettle();
    }
  });

  testWidgets('tapping a KPI does not disturb the OTHER surface providers', (
    tester,
  ) async {
    await pumpOverview(tester, onNavigate: (_) {});
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DashboardHomeScreen)),
    );
    final tabBefore = container.read(ordersInitialTabProvider);
    expect(tabBefore, OrdersTab.active);

    await tester.tap(find.byKey(const Key('kpi-unpaid')));
    await tester.pumpAndSettle();

    expect(container.read(ordersInitialTabProvider), tabBefore);
  });
}
