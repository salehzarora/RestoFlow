import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_domain/restoflow_domain.dart' show OrderType;

import '../data/online_order_inbox.dart';
import '../data/order_snapshot.dart' show PosOrderOrigin;
import '../data/recent_order.dart';
import 'online_order_inbox_controller.dart';

/// One snapshot per cashier repository, shared by the tabs and order preview.
/// Observed only while a relevant view is mounted. Never persist these rows.
final fulfillmentFeedProvider = ChangeNotifierProvider.autoDispose
    .family<FulfillmentFeed, FulfillmentRepository>((ref, repository) {
      ref.watch(onlineOrderInboxIdentityProvider);
      return FulfillmentFeed(repository);
    });

/// Projection only. A printer-only branch can set a takeaway to served as
/// soon as it prints, before the customer has actually collected the order.
final acceptedPickupPhaseProvider = Provider.autoDispose
    .family<String?, String>((ref, orderId) {
      if (ref.watch(onlineOrderInboxIdentityProvider) == null) return null;
      final repo = ref.watch(onlineOrderInboxRepositoryProvider);
      if (repo is! FulfillmentRepository) return null;
      return ref.watch(
        fulfillmentFeedProvider(
          repo as FulfillmentRepository,
        ).select((feed) => feed.pickupFor(orderId)?.phase),
      );
    });

/// Web acceptances enter the orders board through branch discovery. A
/// device-owned order never needs a second read to draw its status chip.
/// This projection must not influence membership, payment or eligibility.
String? visibleOrderStatus(
  WidgetRef ref,
  PosRecentOrder order, {
  required bool cancelling,
}) {
  final status = order.serverStatus;
  final id = order.orderId;
  if (id == null ||
      status == null ||
      order.origin != PosOrderOrigin.branchDiscovered ||
      order.orderType != OrderType.takeaway ||
      order.deliveryFeeMinor != null ||
      order.isVoided ||
      cancelling ||
      status == 'voided' ||
      status == 'cancelled') {
    return status;
  }
  return ref.watch(acceptedPickupPhaseProvider(id)) ?? status;
}

class FulfillmentFeed extends ChangeNotifier with WidgetsBindingObserver {
  FulfillmentFeed(this._repository) {
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _active = state == null || state == AppLifecycleState.resumed;
    if (_active) unawaited(_load());
  }

  final FulfillmentRepository _repository;
  bool _active = false, _busy = false, _readFailed = false;
  bool _refreshAgain = false;
  String? _uncertainId;
  List<FulfillmentOrder>? _rows;
  Timer? _refresh, _expiry;
  int _epoch = 0;
  bool get active => _active;
  bool get busy => _busy;
  bool get readFailed => _readFailed;
  String? get uncertainId => _uncertainId;
  List<FulfillmentOrder>? get rows => _rows;

  FulfillmentOrder? pickupFor(String orderId) => _rows
      ?.where((o) => o.orderId == orderId && !o.delivery && o.next != null)
      .firstOrNull;

  // A courier reminder is still visible, but requires no action.
  int? get actionableCount => _rows?.where((o) => o.next != null).length;
  int get reminderCount => _rows?.where((o) => o.next == null).length ?? 0;

  void _clear() {
    _epoch++;
    _active = false;
    _expiry?.cancel();
    _refresh?.cancel();
    _rows = null;
    _busy = _refreshAgain = _readFailed = false;
    _uncertainId = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.resumed) == _active) return;
    _clear();
    if (state == AppLifecycleState.resumed) {
      _active = true;
      unawaited(_load());
    } else {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clear();
    super.dispose();
  }

  // Never extend a courier's five-minute window on a slow refresh. Use the
  // server deadline and monotonic elapsed time, not the tablet's wall clock.
  void _show(
    List<FulfillmentOrder> rows,
    Stopwatch elapsed, [
    Duration floor = Duration.zero,
  ]) {
    final measured = elapsed.elapsed;
    final age = measured > floor ? measured : floor;
    _expiry?.cancel();
    Duration? nearest;
    final visible = <FulfillmentOrder>[];
    for (final row in rows) {
      if (row.reminderRemaining case final ttl?) {
        final left = ttl - age;
        if (left <= Duration.zero) continue;
        if (nearest == null || left < nearest) nearest = left;
      }
      visible.add(row);
    }
    _rows = List.unmodifiable(visible);
    if (nearest != null) {
      final cutoff = age + nearest;
      _expiry = Timer(nearest, () {
        if (!_active) return;
        _show(visible, elapsed, cutoff);
        notifyListeners();
      });
    }
  }

  /// Coalesce any refreshes during a read. A completed acceptance can race
  /// a poll that started before the cashier confirmed the request.
  Future<void> refresh() async {
    if (!_active) return;
    if (_busy) {
      _refreshAgain = true;
      return;
    }
    await _load();
  }

  /// True only for an acknowledged write followed by the matching live row.
  /// A poll, lost reply, stale cashier or expired reminder cannot confirm
  /// a follow-up action requested by the operator.
  Future<bool> advance(FulfillmentOrder order) async {
    if (!_active || _busy || order.next == null) return false;
    final current = _rows?.where((o) => o.orderId == order.orderId).firstOrNull;
    if (current == null ||
        current.phase != order.phase ||
        current.delivery != order.delivery)
      return false;
    return _load(current);
  }

  Future<bool> _load([FulfillmentOrder? change]) async {
    if (!_active || _busy) return false;
    _refresh?.cancel();
    final token = ++_epoch;
    bool current() => _active && token == _epoch;
    _busy = true;
    _readFailed = false;
    if (change != null) _uncertainId = null;
    notifyListeners();
    try {
      if (change != null) {
        try {
          await _repository
              .advanceAccepted(change)
              .timeout(const Duration(seconds: 15));
        } catch (_) {
          if (!current()) return false;
          _uncertainId = change.orderId;
        }
        if (!current()) return false;
      }
      final elapsed = Stopwatch()..start();
      final fetched = await _repository.acceptedOrders().timeout(
        const Duration(seconds: 12),
      );
      if (current()) {
        _show(fetched, elapsed);
        // An independent successful re-read resolves the warning. It never
        // opens a contact sheet or repeats the original mutation.
        if (change == null) _uncertainId = null;
      }
    } catch (_) {
      if (!current()) return false;
      _expiry?.cancel();
      _rows = null;
      _readFailed = true;
    } finally {
      if (current()) {
        _busy = false;
        if (_refreshAgain) {
          _refreshAgain = false;
          unawaited(_load());
        } else {
          _refresh = Timer(const Duration(seconds: 12), () {
            if (current()) unawaited(_load());
          });
          notifyListeners();
        }
      }
    }
    return change != null &&
        current() &&
        _uncertainId == null &&
        _rows?.any(
              (row) =>
                  row.orderId == change.orderId &&
                  row.delivery == change.delivery &&
                  row.phase == change.next,
            ) ==
            true;
  }
}
