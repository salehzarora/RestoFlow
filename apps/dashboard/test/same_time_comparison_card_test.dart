import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/data/owner_overview_breakdown.dart';
import 'package:restoflow_dashboard/src/overview/same_time_comparison_card.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

Future<void> render(
  WidgetTester tester, {
  String? currency = 'ILS',
  bool canInspect = true,
}) {
  final breakdown = OwnerOverviewBreakdown.fromPayload({
    'branches': [],
    'channels': [],
    'order_types': [],
    'current_currencies': [],
    'prior_currencies': [],
    'same_time': {
      'as_of': '2026-12-09T12:10:00.000000Z',
      'today_orders': 7,
      'yesterday_orders': 3,
      'currency_code': currency,
      'today_net_minor': currency == null ? null : 2125,
      'yesterday_net_minor': currency == null ? null : 1275,
    },
  });
  return tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      home: Scaffold(
        body: SameTimeComparisonCard(
          comparison: breakdown.sameTime!,
          canInspect: canInspect,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'lists the two day parts and their exact before-tax sales and counts',
    (tester) async {
      await render(tester);
      await tester.pumpAndSettle();
      expect(find.text('Today and yesterday so far'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Orders · 7'), findsOneWidget);
      expect(find.textContaining('₪21.25'), findsOneWidget);
      expect(find.textContaining('₪12.75'), findsOneWidget);
      expect(
        tester
            .widget<ListTile>(find.byKey(const ValueKey('yesterday_so_far')))
            .onTap,
        isNotNull,
      );
    },
  );

  testWidgets(
    'keeps counts available in mixed currencies and disables individual rows for support',
    (tester) async {
      await render(tester, currency: null, canInspect: false);
      await tester.pumpAndSettle();
      expect(find.text('Orders · 3'), findsOneWidget);
      expect(find.text('More than one currency in this range'), findsOneWidget);
      expect(find.textContaining('Net sales'), findsNothing);
      expect(
        tester
            .widget<ListTile>(find.byKey(const ValueKey('today_so_far')))
            .onTap,
        isNull,
      );
    },
  );
}
