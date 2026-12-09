import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/data/active_orders_models.dart';
import 'package:restoflow_dashboard/src/data/active_orders_repository.dart';
import 'package:restoflow_dashboard/src/data/audit_log_models.dart';
import 'package:restoflow_dashboard/src/data/order_history_models.dart';
import 'package:restoflow_dashboard/src/overview/operational_open_orders.dart';
import 'package:restoflow_dashboard/src/state/active_orders_providers.dart';
import 'package:restoflow_dashboard/src/state/analytics_branch_providers.dart';
import 'package:restoflow_dashboard/src/state/dashboard_providers.dart';
import 'package:restoflow_dashboard/src/state/order_history_providers.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

const branchB = AuditBranchOption(
  organizationId: 'org',
  restaurantId: 'r2',
  branchId: 'b',
  label: 'B',
);

class _Reads implements ActiveOrdersRepository {
  final queries = <ActiveOrdersQuery>[];
  bool fail = false;
  @override
  Future<ActiveOrdersSnapshot> loadActive(
    ActiveOrdersQuery query, {
    String? cursor,
  }) async {
    queries.add(query);
    if (fail) throw const ActiveOrdersException('unavailable');
    if (query.branch != null) return const ActiveOrdersSnapshot();
    return ActiveOrdersSnapshot(
      summary: const ActiveOrdersSummary(total: 137),
      matching: 137,
      rows: [
        OrderHistoryRow(
          orderId: 'old',
          orderCode: '001',
          status: 'served',
          orderType: 'dine_in',
          createdAtLabel: '10:00',
          createdAtUtc: DateTime.utc(2026, 12, 8, 10),
          itemCount: 1,
          grandTotalMinor: 100,
          currencyCode: 'ILS',
          settlement: SettlementState.paid,
        ),
      ],
    );
  }
}

void main() {
  testWidgets(
    'all active orders across days with scoped drill-down, refresh and lifecycle',
    (tester) async {
      final reads = _Reads();
      final container = ProviderContainer(
        overrides: [
          activeOrdersRepositoryProvider.overrideWithValue(reads),
          activeOrdersClockProvider.overrideWithValue(
            () => DateTime.utc(2026, 12, 9, 12, 15),
          ),
          activeOrdersPollIntervalProvider.overrideWithValue(
            const Duration(seconds: 30),
          ),
          resolvedLiveAnalyticsBranchProvider.overrideWith(
            (ref) => ref.watch(selectedAnalyticsBranchProvider),
          ),
        ],
      );
      addTearDown(container.dispose);
      var opened = false;
      Widget overview({bool compact = false}) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: restoflowLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          home: Scaffold(
            body: OperationalOpenOrdersCard(
              compact: compact,
              onOpen: () => opened = true,
            ),
          ),
        ),
      );
      await tester.pumpWidget(overview());
      await tester.pumpAndSettle();
      expect(reads.queries.single.queue, ActiveOrderQueue.allActive);
      expect(reads.queries.single.sort, ActiveOrdersSort.oldest);
      expect(find.text('137'), findsOneWidget);
      expect(find.textContaining('26 h 15 min'), findsOneWidget);
      expect(find.textContaining('Updated'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(const Duration(minutes: 2));
      expect(reads.queries, hasLength(1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(reads.queries, hasLength(2));
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(reads.queries, hasLength(3));

      container.read(selectedAnalyticsBranchProvider.notifier).state = branchB;
      await tester.pumpAndSettle();
      expect(reads.queries.last.branch, branchB);
      expect(find.text('0'), findsOneWidget);
      expect(find.textContaining('26 h'), findsNothing);
      reads.fail = true;
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);
      expect(find.textContaining('out of date'), findsOneWidget);
      expect(find.textContaining('Updated'), findsOneWidget);

      container
          .read(activeOrdersQueryProvider.notifier)
          .state = const ActiveOrdersQuery(
        queue: ActiveOrderQueue.awaitingClose,
        search: 'previous query',
      );
      container.read(ordersInitialTabProvider.notifier).state =
          OrdersTab.history;
      await tester.pumpWidget(overview(compact: true));
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('overview-open-now'));
      final labels = AppLocalizations.of(tester.element(button));
      expect(
        find.text(labels.overviewLabelCount(labels.overviewOpenNow, 0)),
        findsOneWidget,
      );
      expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
      expect(find.byTooltip(RegExp('out of date')), findsOneWidget);
      await tester.tap(button);
      await tester.pump();
      expect(opened, isTrue);
      expect(container.read(ordersInitialTabProvider), OrdersTab.active);
      expect(
        container.read(activeOrdersQueryProvider),
        const ActiveOrdersQuery(
          queue: ActiveOrderQueue.allActive,
          sort: ActiveOrdersSort.oldest,
          branch: branchB,
        ),
      );
      await tester.pumpWidget(const SizedBox());
      final lastCount = reads.queries.length;
      await tester.pump(const Duration(minutes: 1));
      expect(reads.queries, hasLength(lastCount));
    },
  );
}
