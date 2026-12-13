import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';

import '../state/pos_session.dart';
import '../state/pos_device_context.dart';
import '../state/pos_sync_scope_provider.dart';

/// Memory-only pickup intent. Never write these objects to an operational store.
enum OnlineOrderStatus { pending, accepted, rejected, expired }

enum OnlineOrderDecision { accept, reject }

enum OnlineInboxFailure {
  unavailable,
  transport,
  malformed,
  invalidSession,
  permissionDenied,
  notFound,
  requestExpired,
  decisionConflict,
  quoteChanged,
  itemUnavailable,
  modifierSelectionInvalid,
  orderingUnavailable,
  shiftRequired,
  orderRejected,
  invalidRequest,
}

class OnlineInboxException implements Exception {
  const OnlineInboxException(this.failure);
  final OnlineInboxFailure failure;
  // Deliberately excludes RPC diagnostics, customer data and credentials.
  @override
  String toString() => 'OnlineInboxException(${failure.name})';
}

Never _malformed() =>
    throw const OnlineInboxException(OnlineInboxFailure.malformed);

final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);
String _id(Object? value) =>
    value is String && _uuid.hasMatch(value) ? value : _malformed();
String _text(Object? value) => value is String ? value : _malformed();
String? _optionalText(Object? value) => value == null ? null : _text(value);
String? _itemNotes(Object? value) {
  final notes = _optionalText(value);
  if (notes != null &&
      (notes.runes.length > 140 ||
          notes.runes.any(
            (c) =>
                (c < 32 && c != 10) ||
                (c >= 127 && c <= 159) ||
                (c >= 0xd800 && c <= 0xdfff),
          ))) {
    _malformed();
  }
  return notes;
}

int _integer(Object? value, {int minimum = 0}) =>
    value is int && value >= minimum ? value : _malformed();
DateTime _time(Object? value) => value is String
    ? DateTime.tryParse(value)?.toUtc() ?? _malformed()
    : _malformed();
Map _object(Object? value) => value is Map ? value : _malformed();
List _array(Object? value) => value is List ? value : _malformed();

class OnlineOrderModifier {
  const OnlineOrderModifier({
    required this.name,
    required this.quantity,
    required this.priceMinor,
  });
  final String name;
  final int quantity;
  final int priceMinor;

  factory OnlineOrderModifier.fromJson(Object? raw) {
    final json = _object(raw);
    _id(json['modifier_option_id']);
    _id(json['modifier_id']);
    return OnlineOrderModifier(
      name: _text(json['option_name_snapshot']),
      quantity: _integer(json['quantity'], minimum: 1),
      priceMinor: _integer(json['price_minor_snapshot']),
    );
  }
}

class OnlineOrderItem {
  const OnlineOrderItem({
    required this.menuItemId,
    required this.name,
    required this.quantity,
    required this.unitPriceMinor,
    required this.lineTotalMinor,
    required this.modifiers,
    this.notes,
  });

  /// Trusted snapshot identity; used only to match authenticated menu photos.
  final String menuItemId;
  final String name;
  final int quantity;
  final int unitPriceMinor;
  final int lineTotalMinor;
  final List<OnlineOrderModifier> modifiers;
  final String? notes;

  factory OnlineOrderItem.fromJson(Object? raw) {
    final json = _object(raw);
    final item = OnlineOrderItem(
      menuItemId: _id(json['menu_item_id']),
      name: _text(json['item_name_snapshot']),
      quantity: _integer(json['quantity'], minimum: 1),
      unitPriceMinor: _integer(json['unit_price_minor_snapshot']),
      lineTotalMinor: _integer(json['line_total_minor']),
      modifiers: List.unmodifiable(
        _array(json['modifiers']).map(OnlineOrderModifier.fromJson),
      ),
      notes: _itemNotes(json['notes']),
    );
    final options = item.modifiers.fold<int>(
      0,
      (sum, option) => sum + option.quantity * option.priceMinor,
    );
    if (item.lineTotalMinor !=
        item.quantity * (item.unitPriceMinor + options)) {
      _malformed();
    }
    return item;
  }
}

/// Held only in the signed-in cashier's live view. No serialization to the
/// recent order store, kitchen spool, receipts, or diagnostics.
class OnlineDelivery {
  const OnlineDelivery({
    required this.zoneName,
    required this.address,
    required this.instructions,
    required this.transitMinutes,
    required this.phase,
  });
  final String zoneName;
  final String address;
  final String? instructions;
  final int transitMinutes;
  final String phase;

  List<String> get nextPhases => switch (phase) {
    'preparing' => const ['ready'],
    'ready' => const ['out_for_delivery', 'failed'],
    // Dispatch ends the restaurant's part. Payment remains independent.
    _ => const [],
  };

  factory OnlineDelivery.fromJson(
    Object? raw, {
    bool active = true,
    bool allowDispatchedAddress = false,
  }) {
    final delivery = _object(raw);
    final phase = _text(delivery['phase']);
    if (!const {
      'pending',
      'preparing',
      'ready',
      'out_for_delivery',
      'delivered',
      'failed',
    }.contains(phase))
      _malformed();
    // Terminal lookups are used for decision reconciliation only. Discard
    // private fields even if an older backend still returns them.
    final visible =
        active &&
        phase != 'delivered' &&
        phase != 'failed' &&
        (phase != 'out_for_delivery' || allowDispatchedAddress);
    final instructions = visible
        ? _optionalText(delivery['instructions'])
        : null;
    final transit = _integer(delivery['transit_minutes'], minimum: 1);
    if (transit > 240) _malformed();
    return OnlineDelivery(
      zoneName: _deliveryText(delivery['zone_name']),
      address: visible ? _deliveryText(delivery['address']) : '',
      instructions: instructions == null || instructions.trim().isEmpty
          ? null
          : _deliveryText(instructions),
      transitMinutes: transit,
      phase: phase,
    );
  }
}

String _deliveryText(Object? value) {
  // Untrusted customer copy must not reorder labels or printer commands.
  final raw = _text(value).trim();
  if (raw.isEmpty || raw.runes.length > 1000) _malformed();
  final text = raw
      .replaceAll(
        RegExp(r'[\x00-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]'),
        ' ',
      )
      .trim();
  if (text.isEmpty) _malformed();
  return text;
}

class PosDeliveryDetail {
  const PosDeliveryDetail({
    required this.orderId,
    required this.delivery,
    required this.feeMinor,
    required this.grandTotalMinor,
    required this.paymentStatus,
    required this.customerName,
    required this.customerPhone,
    this.reminderRemaining,
  });
  final Duration? reminderRemaining;
  final String orderId;
  final OnlineDelivery delivery;
  final int feeMinor;
  final int grandTotalMinor;
  final String paymentStatus;
  final String customerName;
  final String customerPhone;

  bool get canHandoff =>
      (paymentStatus != 'not_chargeable' || grandTotalMinor == 0) &&
      delivery.address.isNotEmpty &&
      (delivery.phase == 'ready' || delivery.phase == 'out_for_delivery');

  factory PosDeliveryDetail.fromJson(Object? raw, String expectedId) {
    final json = _success(raw);
    if (_id(json['order_id']) != expectedId) _malformed();
    final remaining = _remaining(json['reminder_until'], json['server_now']);
    final result = PosDeliveryDetail(
      orderId: expectedId,
      delivery: OnlineDelivery.fromJson(
        json['delivery'],
        allowDispatchedAddress:
            remaining != null &&
            remaining > Duration.zero &&
            _object(json['delivery'])['address'] != null,
      ),
      reminderRemaining: remaining,
      feeMinor: _integer(json['delivery_fee_minor']),
      grandTotalMinor: _integer(json['grand_total_minor']),
      paymentStatus: _text(json['payment_status']),
      customerName: _deliveryText(json['customer_name']),
      customerPhone: _deliveryText(json['customer_phone']),
    );
    if (!const {
          'paid',
          'unpaid',
          'not_chargeable',
        }.contains(result.paymentStatus) ||
        result.delivery.phase == 'pending' ||
        result.feeMinor > result.grandTotalMinor)
      _malformed();
    return result;
  }
}

abstract interface class PosDeliveryRepository {
  Future<PosDeliveryDetail> getDelivery(String orderId);
  Future<PosDeliveryDetail> advanceDelivery(
    PosDeliveryDetail current,
    String phase,
  );
}

class OnlineOrderRequest {
  const OnlineOrderRequest({
    required this.id,
    required this.status,
    required this.customerName,
    required this.customerPhone,
    required this.notes,
    required this.createdAt,
    required this.expiresAt,
    required this.currencyCode,
    required this.subtotalMinor,
    required this.taxTotalMinor,
    required this.grandTotalMinor,
    required this.items,
    this.canonicalOrderId,
    this.delivery,
    this.deliveryFeeMinor,
  });
  final String id;
  final OnlineOrderStatus status;
  final String customerName;
  final String customerPhone;
  final String? notes;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String currencyCode;
  final int subtotalMinor;
  final int taxTotalMinor;
  final int grandTotalMinor;
  final List<OnlineOrderItem> items;
  final OnlineDelivery? delivery;
  final int? deliveryFeeMinor;
  final String? canonicalOrderId;

  bool expiredAt(DateTime now) => !expiresAt.isAfter(now);

  factory OnlineOrderRequest.fromJson(Object? raw) {
    final json = _object(raw);
    final customer = _object(json['customer']);
    final totals = _object(json['totals']);
    final status = OnlineOrderStatus.values
        .where((s) => s.name == json['status'])
        .firstOrNull;
    if (status == null) _malformed();
    final currency = _text(totals['currency_code']);
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) _malformed();
    final delivery = json['fulfillment'] == 'delivery';
    if (!delivery &&
        (totals['delivery_fee_minor'] != null || json['delivery'] != null))
      _malformed();
    final request = OnlineOrderRequest(
      delivery: delivery
          ? OnlineDelivery.fromJson(
              json['delivery'],
              active: status == OnlineOrderStatus.pending,
            )
          : null,
      deliveryFeeMinor: delivery
          ? _integer(totals['delivery_fee_minor'])
          : null,
      id: _id(json['request_id']),
      status: status,
      customerName: _text(customer['name']),
      customerPhone: _text(customer['phone']),
      notes: _optionalText(json['notes']),
      createdAt: _time(json['created_at']),
      expiresAt: _time(json['expires_at']),
      currencyCode: currency,
      subtotalMinor: _integer(totals['subtotal_minor']),
      taxTotalMinor: _integer(totals['tax_total_minor']),
      grandTotalMinor: _integer(totals['grand_total_minor']),
      items: List.unmodifiable(
        _array(json['items']).map(OnlineOrderItem.fromJson),
      ),
      canonicalOrderId: json['canonical_order_id'] == null
          ? null
          : _id(json['canonical_order_id']),
    );
    if (request.items.isEmpty ||
        request.subtotalMinor !=
            request.items.fold<int>(
              0,
              (sum, item) => sum + item.lineTotalMinor,
            ) ||
        request.grandTotalMinor !=
            request.subtotalMinor +
                request.taxTotalMinor +
                (request.deliveryFeeMinor ?? 0) ||
        (delivery && request.taxTotalMinor != 0) ||
        !request.expiresAt.isAfter(request.createdAt) ||
        (status == OnlineOrderStatus.accepted) !=
            (request.canonicalOrderId != null)) {
      _malformed();
    }
    return request;
  }
}

class OnlineInboxCursor {
  const OnlineInboxCursor(this.createdAt, this.id);
  final DateTime createdAt;
  final String id;
  factory OnlineInboxCursor.fromJson(Object? raw) {
    final json = _object(raw);
    return OnlineInboxCursor(_time(json['created_at']), _id(json['id']));
  }
}

/// Optional discovery fields. Old servers and malformed flags still return
/// pending orders normally; neither can attest to current branch readiness.
enum OnlineInboxBranchStatus {
  unknown,
  closed,
  alertsDisabled,
  open;

  static OnlineInboxBranchStatus fromJson(Map json) {
    final ordering = json['ordering_open'];
    if (ordering == false) return closed;
    if (ordering != true) return unknown;
    return switch (json['branch_alerts_enabled']) {
      true => open,
      false => alertsDisabled,
      _ => unknown,
    };
  }
}

class OnlineInboxPage {
  const OnlineInboxPage({
    required this.serverTime,
    required this.requests,
    this.hasMore = false,
    this.nextCursor,
    this.branchStatus = OnlineInboxBranchStatus.unknown,
  });
  final OnlineInboxBranchStatus branchStatus;
  final DateTime serverTime;
  final List<OnlineOrderRequest> requests;
  final bool hasMore;
  final OnlineInboxCursor? nextCursor;

  factory OnlineInboxPage.fromJson(Object? raw) {
    final json = _success(raw);
    if (json['has_more'] is! bool) _malformed();
    final page = OnlineInboxPage(
      serverTime: _time(json['server_time']),
      branchStatus: OnlineInboxBranchStatus.fromJson(json),
      requests: List.unmodifiable(
        _array(json['requests']).map(OnlineOrderRequest.fromJson),
      ),
      hasMore: json['has_more'] as bool,
      nextCursor: json['next_cursor'] == null
          ? null
          : OnlineInboxCursor.fromJson(json['next_cursor']),
    );
    if (page.hasMore && page.nextCursor == null) _malformed();
    if (page.requests.map((r) => r.id).toSet().length != page.requests.length) {
      _malformed();
    }
    return page;
  }
}

class OnlineInboxDecisionResult {
  const OnlineInboxDecisionResult({
    required this.requestId,
    required this.status,
    required this.canonicalOrderId,
    required this.decisionId,
    required this.replayed,
  });
  final String requestId;
  final OnlineOrderStatus status;
  final String? canonicalOrderId;
  final String decisionId;
  final bool replayed;

  factory OnlineInboxDecisionResult.fromJson(Object? raw) {
    final json = _success(raw);
    final status = switch (json['status']) {
      'accepted' => OnlineOrderStatus.accepted,
      'rejected' => OnlineOrderStatus.rejected,
      _ => _malformed(),
    };
    final canonicalId = json['canonical_order_id'] == null
        ? null
        : _id(json['canonical_order_id']);
    if ((status == OnlineOrderStatus.accepted) != (canonicalId != null) ||
        json['replayed'] is! bool) {
      _malformed();
    }
    return OnlineInboxDecisionResult(
      requestId: _id(json['request_id']),
      status: status,
      canonicalOrderId: canonicalId,
      decisionId: _id(json['decision_id']),
      replayed: json['replayed'] as bool,
    );
  }
}

Map _success(Object? raw) {
  final json = _object(raw);
  if (json['ok'] == true) return json;
  if (json['ok'] != false) _malformed();
  throw OnlineInboxException(switch (json['error']) {
    'invalid_session' => OnlineInboxFailure.invalidSession,
    'permission_denied' => OnlineInboxFailure.permissionDenied,
    'not_found' => OnlineInboxFailure.notFound,
    'request_expired' => OnlineInboxFailure.requestExpired,
    'decision_conflict' => OnlineInboxFailure.decisionConflict,
    'quote_changed' => OnlineInboxFailure.quoteChanged,
    'item_unavailable' => OnlineInboxFailure.itemUnavailable,
    'modifier_selection_invalid' => OnlineInboxFailure.modifierSelectionInvalid,
    'ordering_unavailable' => OnlineInboxFailure.orderingUnavailable,
    'shift_required' => OnlineInboxFailure.shiftRequired,
    'order_rejected' => OnlineInboxFailure.orderRejected,
    'invalid_request' => OnlineInboxFailure.invalidRequest,
    _ => OnlineInboxFailure.malformed,
  });
}

Duration? _remaining(Object? until, Object? serverNow) {
  if (until == null) return null;
  final delta = _time(until).difference(_time(serverNow));
  if (delta > const Duration(minutes: 5)) _malformed();
  return delta.isNegative ? Duration.zero : delta;
}

/// Accepted web orders are kept only in memory while a paired cashier views
/// this sheet. The balance never determines whether the kitchen has finished.
class FulfillmentOrder {
  const FulfillmentOrder._(
    this.orderId,
    this.orderNumber,
    this.customerName,
    this.acceptedAt,
    this.delivery,
    this.phase,
    this.paymentStatus,
    this.grandTotalMinor,
    this.reminderRemaining,
  );
  final String orderId, orderNumber, customerName, phase, paymentStatus;
  final DateTime acceptedAt;
  final bool delivery;
  final int grandTotalMinor;
  final Duration? reminderRemaining;

  String? get next => switch (phase) {
    'preparing' => 'ready',
    'ready' => delivery ? 'out_for_delivery' : 'picked_up',
    _ => null,
  };

  static List<FulfillmentOrder> decodeQueue(Object? raw) {
    final json = _success(raw);
    final now = _time(json['server_now']);
    final ids = <String>{};
    final orders = <FulfillmentOrder>[];
    for (final row in _array(json['orders'])) {
      final item = _object(row);
      final id = _id(item['order_id']);
      final status = _text(item['payment_status']);
      final total = _integer(item['grand_total_minor']);
      final phase = _text(item['phase']);
      final delivery = item['fulfillment'] == 'delivery';
      final remaining = _remaining(item['reminder_until'], json['server_now']);
      final accepted = _time(item['accepted_at']);
      if (!ids.add(id) ||
          accepted.isAfter(now) ||
          (!delivery && item['fulfillment'] != 'pickup') ||
          (status != 'paid' &&
              status != 'unpaid' &&
              !(status == 'not_chargeable' && total == 0)) ||
          (phase != 'preparing' &&
              phase != 'ready' &&
              !(phase == 'out_for_delivery' && delivery)) ||
          (remaining != null) != (phase == 'out_for_delivery'))
        _malformed();
      if (remaining == Duration.zero) continue;
      orders.add(
        FulfillmentOrder._(
          id,
          _deliveryText(item['order_number']),
          _deliveryText(item['customer_name']),
          accepted,
          delivery,
          phase,
          status,
          total,
          remaining,
        ),
      );
    }
    return List.unmodifiable(orders);
  }
}

abstract interface class FulfillmentRepository {
  Future<List<FulfillmentOrder>> acceptedOrders();
  Future<void> advanceAccepted(FulfillmentOrder order);
}

abstract class OnlineOrderInboxRepository {
  Future<OnlineInboxPage> fetch({String? requestId, OnlineInboxCursor? cursor});
  Future<OnlineInboxDecisionResult> decide({
    required String requestId,
    required String decisionId,
    required OnlineOrderDecision decision,
    String? reason,
    int? preparationMinutes,
    bool delivery = false,
  });
}

class RealOnlineOrderInboxRepository
    implements
        OnlineOrderInboxRepository,
        PosDeliveryRepository,
        FulfillmentRepository {
  const RealOnlineOrderInboxRepository({
    required SyncRpcTransport transport,
    required SyncSession session,
    required DeviceSessionSecretStore secretStore,
    this.isCurrent,
  }) : _transport = transport,
       _session = session,
       _secretStore = secretStore;
  final SyncRpcTransport _transport;
  final SyncSession _session;
  final DeviceSessionSecretStore _secretStore;
  final bool Function()? isCurrent;

  Future<Object?> _invoke(
    String rpc,
    Map<String, dynamic> params, {
    bool decision = false,
  }) async {
    final credential = await _secretStore.read();
    if (credential == null ||
        credential.deviceId != _session.deviceId ||
        credential.sessionToken.isEmpty ||
        isCurrent?.call() == false) {
      throw const OnlineInboxException(OnlineInboxFailure.invalidSession);
    }
    try {
      if (decision) {
        final transport = _transport;
        if (transport is! AuthenticatedWebOrderDecisionTransport) {
          throw const OnlineInboxException(OnlineInboxFailure.unavailable);
        }
        return await (transport as AuthenticatedWebOrderDecisionTransport)
            .decideWebOrder({
              ...params,
              'device_id': _session.deviceId,
              'pin_session_id': _session.pinSessionId,
              'device_session_token': credential.sessionToken,
            });
      }
      return await _transport.invoke(rpc, {
        ...params,
        'p_device_id': _session.deviceId,
        'p_pin_session_id': _session.pinSessionId,
        'p_device_session_token': credential.sessionToken,
      });
    } on OnlineInboxException {
      rethrow;
    } on SyncTransportException catch (error) {
      throw OnlineInboxException(
        error.code == 'PGRST202' || error.code == '42883'
            ? OnlineInboxFailure.unavailable
            : error.kind == SyncTransportErrorKind.auth
            ? OnlineInboxFailure.invalidSession
            : OnlineInboxFailure.transport,
      );
    } catch (_) {
      throw const OnlineInboxException(OnlineInboxFailure.transport);
    }
  }

  @override
  Future<OnlineInboxPage> fetch({
    String? requestId,
    OnlineInboxCursor? cursor,
  }) async {
    final params = <String, dynamic>{
      'p_request_id': requestId,
      'p_before_created_at': cursor?.createdAt.toIso8601String(),
      'p_before_id': cursor?.id,
      'p_limit': 50,
    };
    try {
      return OnlineInboxPage.fromJson(
        await _invoke('pos_web_order_inbox_v2', params),
      );
    } on OnlineInboxException catch (error) {
      if (error.failure != OnlineInboxFailure.unavailable) rethrow;
      // During a staggered rollout a backend without v2 can serve pickup only.
      return OnlineInboxPage.fromJson(
        await _invoke('pos_web_order_inbox', params),
      );
    }
  }

  @override
  Future<List<FulfillmentOrder>> acceptedOrders() async {
    final raw = await _invoke('pos_web_fulfillment_queue', {});
    if (isCurrent?.call() == false) {
      throw const OnlineInboxException(OnlineInboxFailure.invalidSession);
    }
    return FulfillmentOrder.decodeQueue(raw);
  }

  @override
  Future<void> advanceAccepted(FulfillmentOrder order) async {
    final next = order.next;
    if (next == null)
      throw const OnlineInboxException(OnlineInboxFailure.invalidRequest);
    final raw = await _invoke(
      order.delivery ? 'advance_pos_delivery' : 'advance_pos_pickup',
      {
        'p_order_id': order.orderId,
        'p_expected_status': order.phase,
        'p_status': next,
      },
    );
    if (isCurrent?.call() == false) {
      throw const OnlineInboxException(OnlineInboxFailure.invalidSession);
    }
    final json = _success(raw);
    if (_id(json['order_id']) != order.orderId ||
        (order.delivery ? _object(json['delivery'])['phase'] : json['phase']) !=
            next)
      _malformed();
  }

  @override
  Future<PosDeliveryDetail> getDelivery(String orderId) async {
    final raw = await _invoke('get_pos_delivery', {'p_order_id': _id(orderId)});
    if (isCurrent?.call() == false)
      throw const OnlineInboxException(OnlineInboxFailure.invalidSession);
    return PosDeliveryDetail.fromJson(raw, orderId);
  }

  @override
  Future<PosDeliveryDetail> advanceDelivery(
    PosDeliveryDetail current,
    String phase,
  ) async {
    if (!current.delivery.nextPhases.contains(phase))
      throw const OnlineInboxException(OnlineInboxFailure.invalidRequest);
    final raw = await _invoke('advance_pos_delivery', {
      'p_order_id': _id(current.orderId),
      'p_expected_status': current.delivery.phase,
      'p_status': phase,
    });
    if (isCurrent?.call() == false)
      throw const OnlineInboxException(OnlineInboxFailure.invalidSession);
    final result = PosDeliveryDetail.fromJson(raw, current.orderId);
    if (result.delivery.phase != phase) _malformed();
    return result;
  }

  @override
  Future<OnlineInboxDecisionResult> decide({
    required String requestId,
    required String decisionId,
    required OnlineOrderDecision decision,
    String? reason,
    int? preparationMinutes,
    bool delivery = false,
  }) async {
    if (delivery &&
        decision == OnlineOrderDecision.accept &&
        preparationMinutes == null) {
      throw const OnlineInboxException(OnlineInboxFailure.invalidRequest);
    }
    if (preparationMinutes != null &&
        (decision != OnlineOrderDecision.accept ||
            preparationMinutes < 1 ||
            preparationMinutes > 240)) {
      throw const OnlineInboxException(OnlineInboxFailure.invalidRequest);
    }
    if (decision == OnlineOrderDecision.reject &&
        (reason == null ||
            reason.trim().isEmpty ||
            reason.trim().runes.length > 240 ||
            RegExp(r'[\x00-\x1F\x7F]').hasMatch(reason))) {
      throw const OnlineInboxException(OnlineInboxFailure.invalidRequest);
    }
    return OnlineInboxDecisionResult.fromJson(
      await _invoke('pos-web-order-decision', {
        'action': decision.name,
        if (delivery && decision == OnlineOrderDecision.accept)
          'fulfillment': 'delivery',
        'request_id': requestId,
        'decision_id': decisionId,
        if (preparationMinutes != null)
          'preparation_minutes': preparationMinutes,
        if (decision == OnlineOrderDecision.reject) 'reason': reason!.trim(),
      }, decision: true),
    );
  }
}

class UnavailableOnlineOrderInboxRepository
    implements OnlineOrderInboxRepository {
  const UnavailableOnlineOrderInboxRepository();
  @override
  Future<OnlineInboxPage> fetch({
    String? requestId,
    OnlineInboxCursor? cursor,
  }) => throw const OnlineInboxException(OnlineInboxFailure.unavailable);
  @override
  Future<OnlineInboxDecisionResult> decide({
    required String requestId,
    required String decisionId,
    required OnlineOrderDecision decision,
    String? reason,
    int? preparationMinutes,
    bool delivery = false,
  }) => throw const OnlineInboxException(OnlineInboxFailure.unavailable);
}

/// Uses the boot coordinator's EXISTING platform-backed credential store.
final onlineOrderInboxSecretStoreProvider = Provider<DeviceSessionSecretStore?>(
  (ref) => null,
);

final onlineOrderInboxRepositoryProvider = Provider<OnlineOrderInboxRepository>(
  (ref) {
    final transport = ref.watch(posAuthTransportProvider);
    final session = ref.watch(posSyncSessionProvider);
    final store = ref.watch(onlineOrderInboxSecretStoreProvider);
    final context = ref.watch(posDeviceContextProvider);
    final scope = ref.watch(posSyncScopeProvider);
    if (transport == null ||
        session == null ||
        store == null ||
        scope == null ||
        context == null ||
        context.deviceType != 'pos' ||
        context.deviceId != session.deviceId ||
        context.deviceSessionId == null ||
        context.deviceSessionId!.isEmpty) {
      return const UnavailableOnlineOrderInboxRepository();
    }
    // Eager cancellation flags avoid reading an outdated Riverpod ref after
    // the asynchronous credential read. Dependency changes invalidate this
    // repository before its replacement necessarily gets built.
    var current = true;
    ref.listen(posSyncSessionProvider, (_, next) {
      if (next != session) current = false;
    });
    ref.listen(posSyncScopeProvider, (_, next) {
      if (next != scope) current = false;
    });
    ref.listen(posDeviceContextProvider, (_, next) {
      if (next?.deviceSessionId != context.deviceSessionId ||
          next?.deviceId != context.deviceId ||
          next?.organizationId != context.organizationId ||
          next?.restaurantId != context.restaurantId ||
          next?.branchId != context.branchId ||
          next?.deviceType != 'pos') {
        current = false;
      }
    });
    ref.onDispose(() => current = false);
    return RealOnlineOrderInboxRepository(
      transport: transport,
      session: session,
      secretStore: store,
      isCurrent: () => current,
    );
  },
);
