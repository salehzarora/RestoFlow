import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_dashboard/src/analytics/analytics_window.dart';
import 'package:restoflow_dashboard/src/analytics/dashboard_analytics_scope.dart';
import 'package:restoflow_dashboard/src/overview/overview_contributors.dart';
import 'package:restoflow_dashboard/src/overview/overview_shift_records.dart';
import 'package:restoflow_dashboard/src/data/demo_report.dart' show ShiftCash;
import 'package:restoflow_dashboard/src/state/dashboard_providers.dart';
import 'package:restoflow_dashboard/src/support/support_mode_scope.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

class _Payments implements SyncRpcTransport {
  final requests = <Map<String, dynamic>>[];
  bool failNext = true;

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    requests.add(params);
    if (function == 'owner_overview_shifts') {
      final next = params['p_cursor'] != null;
      return {
        'ok': true,
        'rows': [
          {
            'shift_id': next ? 's2' : 's1',
            'branch_name': 'West',
            'opened_at': '2026-12-08 23:50',
            if (params['p_mode'] == 'closed') 'closed_at': '2026-12-09 00:55',
            'expected_cash_minor': 1050,
            'counted_cash_minor': 1000,
            'cash_variance_minor': -50,
            'currency_code': next ? null : 'USD',
          },
        ],
        'next_cursor': next ? null : 'shift-key',
      };
    }
    expect(function, 'owner_overview_contributors');
    if (params['p_metric'] == 'edit_activity') {
      return {
        'ok': true,
        'rows': [
          {
            'order_id': 'previous-day-order',
            'order_code': '#OLD001',
            'occurred_at': '2026-12-09 00:02',
            'branch_name': 'West',
            'amount_minor': 0,
            'currency_code': 'USD',
            'edit_number': 2,
          },
        ],
        'next_cursor': null,
      };
    }
    final next = params['p_cursor'] != null;
    if (next && failNext) {
      failNext = false;
      throw StateError('Transient read failure');
    }
    return {
      'ok': true,
      'rows': [
        {
          'order_id': 'shared-order',
          'order_code': '#A5BE12',
          'payment_id': next ? 'payment-000002' : 'payment-000001',
          'occurred_at': next ? '2026-12-09 00:01' : '2026-12-09 00:04',
          'branch_name': 'West',
          'amount_minor': next ? 850 : 150,
          'currency_code': 'USD',
          'method': 'cash',
        },
      ],
      'next_cursor': next ? null : 'opaque-position',
    };
  }
}

Future<void> _open(
  WidgetTester tester,
  _Payments transport, {
  bool support = false,
  String metric = 'tender',
  bool? openShifts,
}) async {
  const scope = DashboardAnalyticsScope(
    organizationId: 'org',
    restaurantId: 'restaurant',
    branchId: 'west',
    branchLabel: 'West',
    kind: DashboardAnalyticsScopeKind.singleBranch,
  );
  final membership = MembershipContext(
    id: 'reader',
    organizationId: 'org',
    organizationName: 'Org',
    restaurantId: 'restaurant',
    restaurantName: 'Restaurant',
    branchId: 'west',
    branchName: 'West',
    role: MembershipRole.orgOwner,
    status: 'active',
  );
  final day = DateTime.utc(2026, 12, 9);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        runtimeConfigProvider.overrideWithValue(
          RuntimeConfig.test(isDemoMode: false),
        ),
        dashboardMembershipProvider.overrideWithValue(membership),
        dashboardAnalyticsScopeProvider.overrideWithValue(scope),
        dashboardAuthTransportProvider.overrideWithValue(transport),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        home: SupportModeScope(
          active: support,
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                child: const Text('Inspect'),
                onPressed: openShifts != null
                    ? () => showOverviewShiftRecords(
                        context,
                        open: openShifts,
                        demoCurrency: null,
                        shiftCash: const ShiftCash(
                          closedShiftCount: 2,
                          openShiftCount: 1,
                          expectedCashMinor: 0,
                          countedCashMinor: 0,
                          varianceMinor: 0,
                        ),
                      )
                    : () => showOverviewContributors(
                        context,
                        metric: metric,
                        title: metric == 'tender' ? 'Cash' : 'Order edits',
                        filter: metric == 'tender' ? 'cash' : null,
                        windowOverride: AnalyticsWindow.custom(day, day),
                        currencyCode: 'USD',
                      ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Inspect'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'closed shifts page in branch scope with real record amounts and hide unknown currencies',
    (tester) async {
      final transport = _Payments();
      await _open(tester, transport, openShifts: false);
      expect(find.byKey(const Key('overview-shifts')), findsOneWidget);
      expect(find.textContaining(r'$10.50'), findsOneWidget);
      expect(find.textContaining(r'$10.00'), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(find.textContaining('could not be verified'), findsOneWidget);
      expect(find.textContaining(r'$10.50'), findsOneWidget);
      expect(transport.requests.last, containsPair('p_mode', 'closed'));
      expect(transport.requests.last, containsPair('p_branch_id', 'west'));
      expect(transport.requests.last, containsPair('p_cursor', 'shift-key'));
    },
  );
  testWidgets(
    'open shifts show the opening time, never uncounted drawer totals',
    (tester) async {
      final transport = _Payments();
      await _open(tester, transport, openShifts: true);
      expect(find.textContaining('23:50'), findsOneWidget);
      expect(find.textContaining(r'$10.50'), findsNothing);
      expect(transport.requests.single, containsPair('p_mode', 'open'));
    },
  );
  testWidgets(
    'split payments retain exact scope and business date across a retry; the amount reconciles after the last page',
    (tester) async {
      final transport = _Payments();
      await _open(tester, transport);
      final sheet = find.byKey(const Key('overview-contributors'));
      final tiles = find.descendant(of: sheet, matching: find.byType(ListTile));
      expect(tiles, findsOneWidget);
      expect(find.textContaining('West\nBy payment date'), findsOneWidget);
      expect(
        find.byKey(const Key('contributor-reconciled-value')),
        findsNothing,
      );
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(tiles, findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(tiles, findsNWidgets(2));
      expect(find.text('#A5BE12'), findsNWidgets(2));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('contributor-reconciled-value')))
            .data,
        r'$10.00',
      );
      expect(transport.requests.map((r) => r['p_cursor']), [
        null,
        'opaque-position',
        'opaque-position',
      ]);
      for (final params in transport.requests) {
        expect(params, {
          'p_organization_id': 'org',
          'p_restaurant_id': 'restaurant',
          'p_branch_id': 'west',
          'p_start': '2026-12-09',
          'p_end': '2026-12-09',
          'p_metric': 'tender',
          'p_filter': 'cash',
          'p_limit': 25,
          'p_cursor': params['p_cursor'],
          'p_currency_code': 'USD',
        });
      }
    },
  );
  testWidgets('support cannot open or request contributor records', (
    tester,
  ) async {
    final transport = _Payments();
    await _open(tester, transport, support: true);
    expect(find.byKey(const Key('overview-contributors')), findsNothing);
    expect(transport.requests, isEmpty);
  });
  testWidgets(
    'execution-date edits show the edit and count without a fictitious amount',
    (tester) async {
      final transport = _Payments();
      await _open(tester, transport, metric: 'edit_activity');
      expect(find.textContaining('West\nBy edit date'), findsOneWidget);
      expect(find.text('#OLD001'), findsOneWidget);
      expect(tester.widget<ListTile>(find.byType(ListTile)).trailing, isNull);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('contributor-reconciled-value')))
            .data,
        '1',
      );
    },
  );
}
