import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_domain/restoflow_domain.dart';
import 'package:restoflow_pos/src/data/demo_order_snapshots.dart';
import 'package:restoflow_pos/src/data/order_center_view.dart';
import 'package:restoflow_pos/src/data/order_snapshot.dart';
import 'package:restoflow_pos/src/data/order_snapshot_repository.dart';
import 'package:restoflow_pos/src/data/recent_order.dart';
import 'package:restoflow_pos/src/data/recent_orders_store.dart';
import 'package:restoflow_pos/src/data/sync_cursor_store.dart';
import 'package:restoflow_pos/src/state/order_sync_controller.dart';
import 'package:restoflow_pos/src/state/pos_sync_scope_provider.dart';
import 'package:restoflow_pos/src/state/recent_orders_controller.dart';
import 'package:restoflow_pos/src/state/submitted_order_view.dart';

final _today = DateTime.utc(2026, 12, 9, 12);
final _old = _today.subtract(const Duration(days: 5));

PosOrderSnapshot _snapshot(
  String id,
  DateTime createdAt, {
  String status = 'submitted',
  DateTime? updatedAt,
  int revision = 1,
}) => PosOrderSnapshot(
  orderId: id,
  orderCode: '#$id',
  revision: revision,
  status: status,
  settlement: status == 'completed' ? PosSettlement.paid : PosSettlement.unpaid,
  subtotalMinor: 100,
  discountTotalMinor: 0,
  taxTotalMinor: 0,
  grandTotalMinor: 100,
  createdAt: createdAt,
  updatedAt: updatedAt ?? createdAt,
  syncAt: updatedAt ?? createdAt,
  orderType: 'dine_in',
  tableLabel: id == 'table' ? '7' : null,
);

PosSyncScope _scope(String device) => PosSyncScope(
  organizationId: 'org',
  restaurantId: 'restaurant',
  branchId: 'branch',
  deviceId: device,
);

ProviderContainer _till(
  String device,
  _Branch repo, {
  PosRecentOrdersStore? store,
  PosSyncCursorStore? cursors,
}) {
  final container = ProviderContainer(
    overrides: [
      posSyncScopeProvider.overrideWithValue(_scope(device)),
      orderSnapshotRepositoryProvider.overrideWithValue(repo),
      posRecentOrdersStoreProvider.overrideWithValue(
        store ?? InMemoryRecentOrdersStore(),
      ),
      posSyncCursorStoreProvider.overrideWithValue(
        cursors ?? InMemorySyncCursorStore(),
      ),
      posSyncClockProvider.overrideWithValue(() => repo.clock),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Set<String?> _open(ProviderContainer till) => {
  for (final order in till.read(posRecentOrdersControllerProvider))
    if (sectionContains(PosOrderSection.open, order)) order.orderId,
};

Future<void> _sync(ProviderContainer till) => till
    .read(posOrderSyncControllerProvider.notifier)
    .syncNow(pushFirst: false);

class _Branch extends DemoOrderSnapshotRepository
    implements PosOrderBoardRepository {
  _Branch({super.seed});
  final closedAt = <String, DateTime>{};
  final customerNames = <String, String>{};

  @override
  Future<PosOrderBoardPage> fetchBoardPage(
    PosOrderBoardSection section, {
    PosSyncCursor? before,
    int limit = 100,
  }) async {
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    final open = section == PosOrderBoardSection.open;
    final rows = <PosOrderBoardRow>[];
    for (final s in all) {
      if (open != kPosOpenStatuses.contains(s.status)) continue;
      final stamp = open ? s.createdAt : (closedAt[s.orderId] ?? s.updatedAt);
      if (!open && stamp.isBefore(clock.subtract(posClosedOrderRetention)))
        continue;
      if (before != null &&
          (stamp.isAfter(before.at) ||
              (stamp == before.at && s.orderId.compareTo(before.id) >= 0)))
        continue;
      rows.add(
        PosOrderBoardRow(
          PosSyncCursor(at: stamp, id: s.orderId),
          s.revision,
          customerName: open ? customerNames[s.orderId] : null,
        ),
      );
    }
    rows.sort((a, b) {
      final byTime = b.cursor.at.compareTo(a.cursor.at);
      return byTime == 0 ? b.cursor.id.compareTo(a.cursor.id) : byTime;
    });
    return PosOrderBoardPage(
      rows.take(limit).toList(),
      hasMore: rows.length > limit,
    );
  }
}

class _InterruptedBranch extends _Branch {
  _InterruptedBranch({required super.seed});
  bool failLaterIndex = false;
  bool failClosedIndex = false;
  bool failLaterSnapshot = false;
  bool hideConfirmed = false;

  @override
  Future<PosOrderBoardPage> fetchBoardPage(
    PosOrderBoardSection section, {
    PosSyncCursor? before,
    int limit = 100,
  }) async {
    if ((failLaterIndex && before != null) ||
        (failClosedIndex && section == PosOrderBoardSection.closed)) {
      throw const PosSnapshotException(PosSnapshotFailure.transport);
    }
    final page = await super.fetchBoardPage(
      section,
      before: before,
      limit: limit,
    );
    if (!hideConfirmed) return page;
    return PosOrderBoardPage(
      page.rows.where((row) => row.cursor.id != 'known').toList(),
      hasMore: page.hasMore,
    );
  }

  @override
  Future<PosSnapshotPage> fetchOrders(List<String> orderIds) async {
    if (failLaterSnapshot && orderIds.contains('known')) {
      throw const PosSnapshotException(PosSnapshotFailure.transport);
    }
    return super.fetchOrders([
      for (final id in orderIds)
        if (!hideConfirmed || id != 'known') id,
    ]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'fresh and returning tills converge beyond both history limits, including a late close',
    () async {
      final server = _Branch(seed: [_snapshot('table', _old)])..clock = _today;
      final first = _till('A', server);
      await _sync(first);
      expect(_open(first), {'table'});
      final active = {for (var i = 0; i < 217; i++) 'open-$i'};
      for (final id in active) {
        server.upsert(_snapshot(id, _old));
      }
      for (var i = 0; i < 240; i++) {
        server.upsert(
          _snapshot(
            'closed-$i',
            _today.subtract(Duration(seconds: i)),
            status: 'completed',
          ),
        );
      }
      final second = _till('B', server);
      await _sync(first);
      await _sync(second);
      expect(_open(first), {...active, 'table'});
      expect(_open(second), _open(first));
      final coordinator = second.read(posOrderSyncControllerProvider.notifier);
      while (second.read(posOrderSyncControllerProvider).hasMoreHistory) {
        await coordinator.loadMore();
      }
      expect(
        second.read(posRecentOrdersControllerProvider),
        hasLength(240 + active.length + 1),
      );

      server.clock = _today.add(const Duration(days: 3));
      server.upsert(
        _snapshot(
          'table',
          _old,
          status: 'completed',
          revision: 2,
          updatedAt: server.clock,
        ),
      );
      await first.read(posOrderSyncControllerProvider.notifier).refreshOrders([
        'table',
      ]);
      expect(_open(first), active);
      expect(_open(second), contains('table'));
      await coordinator.onResume();
      expect(_open(second), active);
      expect(second.read(posOrderSyncControllerProvider).error, isNull);
    },
  );

  test(
    'closed history uses terminal time for five days, survives offline and expires by age',
    () async {
      final opened = _today.subtract(const Duration(days: 45));
      final atBoundary = _today.subtract(posClosedOrderRetention);
      final server = _Branch(
        seed: [
          _snapshot('boundary', opened, status: 'completed', updatedAt: _today),
          _snapshot('too-old', opened, status: 'voided', updatedAt: _today),
          _snapshot(
            'late-close',
            opened,
            status: 'cancelled',
            updatedAt: _today,
          ),
          _snapshot('active', opened),
        ],
      )..clock = _today;
      server.closedAt.addAll({
        'boundary': atBoundary,
        'too-old': atBoundary.subtract(const Duration(microseconds: 1)),
        'late-close': _today.subtract(const Duration(hours: 1)),
      });
      server.customerNames['active'] = 'QA customer';
      final disk = InMemoryRecentOrdersStore();
      // An older client knew only the update stamp; a later adjustment to an
      // old terminal must not make that order a fresh closure again.
      await disk.persist(_scope('A').key, [
        PosRecentOrder.discovered(
          server.all.singleWhere((s) => s.orderId == 'too-old'),
        ),
      ]);
      final first = _till('A', server, store: disk);
      await _sync(first);
      List<String?> completed(ProviderContainer till) => viewOrders(
        till.read(posRecentOrdersControllerProvider),
        section: PosOrderSection.completedRecently,
        now: server.clock,
      ).map((o) => o.orderId).toList();
      expect(completed(first), ['late-close', 'boundary']);
      expect(first.read(posOpenOrderCustomerNamesProvider), {
        'active': 'QA customer',
      });
      final saved = await disk.load(_scope('A').key);
      expect(
        saved.map((o) => o.toJson().toString()).join(),
        isNot(contains('QA customer')),
      );
      expect(
        PosRecentOrder.fromJson(
          saved.singleWhere((o) => o.orderId == 'boundary').toJson(),
        ).closedAt,
        atBoundary,
      );
      server.clock = _today.add(const Duration(microseconds: 1));
      server.nextFailure = const PosSnapshotException(
        PosSnapshotFailure.transport,
      );
      final offline = _till('A', server, store: disk);
      await _sync(offline);
      expect(completed(offline), ['late-close']);
      expect(_open(offline), {'active'});
      expect(offline.read(posOpenOrderCustomerNamesProvider), isEmpty);
    },
  );

  test(
    'an interrupted history backfill leaves newly discovered open work ready',
    () async {
      final server = _InterruptedBranch(seed: [_snapshot('table', _old)])
        ..clock = _today;
      server.customerNames['table'] = 'QA name';
      server.failClosedIndex = true;
      final till = _till('B', server);
      await _sync(till);
      expect(_open(till), {'table'});
      expect(till.read(posOpenOrderCustomerNamesProvider), {
        'table': 'QA name',
      });
      expect(
        till.read(posOrderSyncControllerProvider).error,
        PosSyncError.offline,
      );
      expect(till.read(posOrderSyncControllerProvider).hasEverSynced, isFalse);
    },
  );

  testWidgets(
    'an idle offline cashier expires a closed row without a network pull',
    (tester) async {
      var now = _today;
      final closed = _today
          .subtract(posClosedOrderRetention)
          .add(const Duration(seconds: 1));
      final disk = InMemoryRecentOrdersStore();
      await disk.persist(_scope('A').key, [
        PosRecentOrder.discovered(
          _snapshot('closed', _old, status: 'completed'),
        ).copyWith(boardClosedAt: closed),
        PosRecentOrder.discovered(_snapshot('open', _old)),
      ]);
      final till = ProviderContainer(
        overrides: [
          posSyncScopeProvider.overrideWithValue(_scope('A')),
          posSyncClockProvider.overrideWithValue(() => now),
          posSyncPollIntervalProvider.overrideWithValue(
            const Duration(seconds: 30),
          ),
          posRecentOrdersStoreProvider.overrideWithValue(disk),
        ],
      );
      try {
        await till
            .read(posRecentOrdersControllerProvider.notifier)
            .recoveryComplete;
        expect(till.read(posRecentOrdersControllerProvider), hasLength(2));
        now = now.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(
          till.read(posRecentOrdersControllerProvider).single.orderId,
          'open',
        );
      } finally {
        till.dispose();
      }
    },
  );

  test(
    'restart offline retains an old confirmed order and this till’s unacknowledged submit',
    () async {
      final server = _Branch(seed: [_snapshot('table', _old)])..clock = _today;
      final disk = InMemoryRecentOrdersStore();
      final cursors = InMemorySyncCursorStore();
      final local = PosRecentOrder(
        order: const SubmittedOrderView(
          orderId: 'local',
          orderNumber: '#LOCAL',
          orderType: OrderType.dineIn,
          currencyCode: 'ILS',
          subtotalMinor: 100,
          lines: [],
          outboxEntryId: 'entry',
        ),
        submittedAt: _old,
        syncState: PosOrderSyncState.pendingSubmit,
      );
      await disk.persist(_scope('A').key, [local]);
      final first = _till('A', server, store: disk, cursors: cursors);
      await _sync(first);
      expect(_open(first), {'local', 'table'});
      server.clock = _today.add(const Duration(days: 5));
      server.nextFailure = const PosSnapshotException(
        PosSnapshotFailure.transport,
      );
      final rebooted = _till('A', server, store: disk, cursors: cursors);
      await _sync(rebooted);
      expect(
        rebooted.read(posOrderSyncControllerProvider).error,
        PosSyncError.offline,
      );
      expect(_open(rebooted), {'local', 'table'});
      await _sync(rebooted);
      final other = _till('B', server);
      await _sync(other);
      expect(_open(rebooted), {'local', 'table'});
      expect(_open(other), {'table'});
    },
  );

  test(
    'interrupted index or snapshot batch cannot remove prior rows or report success',
    () async {
      final server = _InterruptedBranch(seed: [_snapshot('known', _old)])
        ..clock = _today;
      for (var i = 0; i < 60; i++) {
        server.upsert(_snapshot('closed-$i', _today, status: 'completed'));
      }
      final first = _till('A', server);
      await _sync(first);
      final lastSuccess = first
          .read(posOrderSyncControllerProvider)
          .lastSyncedAt;
      for (var i = 0; i < 121; i++) {
        server.upsert(_snapshot('a-$i', _old));
      }
      server.clock = _today.add(const Duration(hours: 1));
      server.failLaterIndex = true;
      await _sync(first);
      expect(_open(first), {'known'});
      expect(
        first.read(posOrderSyncControllerProvider).lastSyncedAt,
        lastSuccess,
      );
      expect(
        first.read(posOrderSyncControllerProvider).error,
        PosSyncError.offline,
      );

      final coordinator = first.read(posOrderSyncControllerProvider.notifier);
      await coordinator.refreshOrders(['known']);
      expect(first.read(posOrderSyncControllerProvider).hasMoreHistory, isTrue);
      await coordinator.loadMore();
      final afterPartialReads = first.read(posOrderSyncControllerProvider);
      expect(afterPartialReads.hasMoreHistory, isFalse);
      expect(afterPartialReads.error, PosSyncError.offline);
      expect(afterPartialReads.lastSyncedAt, lastSuccess);

      server.failLaterIndex = false;
      server.hideConfirmed = true;
      server.failLaterSnapshot = true;
      await _sync(first);
      expect(_open(first), {'known'});
      expect(
        first.read(posOrderSyncControllerProvider).lastSyncedAt,
        lastSuccess,
      );
      expect(
        first.read(posOrderSyncControllerProvider).error,
        PosSyncError.offline,
      );
      server.failLaterSnapshot = false;
      await _sync(first);
      expect(_open(first), {for (var i = 0; i < 121; i++) 'a-$i'});
      expect(
        first.read(posOrderSyncControllerProvider).lastSyncedAt,
        server.clock,
      );
      expect(first.read(posOrderSyncControllerProvider).error, isNull);
    },
  );
}
