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
    implements PosOpenOrderIndexRepository {
  _Branch({super.seed});

  @override
  Future<PosOpenOrderIdPage> fetchOpenOrderIds({
    String? afterId,
    int limit = 100,
  }) async {
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
    final ids =
        all
            .where(
              (s) =>
                  kPosOpenStatuses.contains(s.status) &&
                  (afterId == null || s.orderId.compareTo(afterId) > 0),
            )
            .map((s) => s.orderId)
            .toList()
          ..sort();
    final page = ids.take(limit).toList();
    return PosOpenOrderIdPage(
      orderIds: page,
      hasMore: page.length < ids.length,
    );
  }
}

class _InterruptedBranch extends _Branch {
  _InterruptedBranch({required super.seed});
  bool failLaterIndex = false;
  bool failLaterSnapshot = false;
  bool hideConfirmed = false;

  @override
  Future<PosOpenOrderIdPage> fetchOpenOrderIds({
    String? afterId,
    int limit = 100,
  }) async {
    if (failLaterIndex && afterId != null) {
      throw const PosSnapshotException(PosSnapshotFailure.transport);
    }
    final page = await super.fetchOpenOrderIds(afterId: afterId, limit: limit);
    if (!hideConfirmed) return page;
    return PosOpenOrderIdPage(
      orderIds: page.orderIds.where((id) => id != 'known').toList(),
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
        hasLength(200 + active.length + 1),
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
