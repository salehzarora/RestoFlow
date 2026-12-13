import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_domain/restoflow_domain.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart'
    show runtimeConfigProvider;

import '../state/pos_session.dart';
import '../state/submitted_order_view.dart';
import 'order_edit_read_model.dart';
import 'payment.dart';

/// PSC-001C — the AUTHORITATIVE POS order detail (`public.pos_order_detail`).
///
/// The single server source for opening an existing order, entering Add items,
/// the post-addition refresh, payment review, and the COMBINED itemized
/// receipt — on ANY authorized POS device of the branch, not just the one that
/// placed the order. Header totals are integer minor units (D-007); items are
/// the order-time snapshots (D-008) with their service-round membership; the
/// at-most-one completed payment rides along for faithful reprints.
///
/// FAIL-CLOSED parse: a malformed envelope throws — pending LOCAL additions
/// must never merge into an "authoritative" view built from a guess.
class PosOrderDetail {
  const PosOrderDetail({
    required this.orderId,
    required this.orderCode,
    required this.orderType,
    required this.status,
    required this.revision,
    required this.currencyCode,
    required this.subtotalMinor,
    required this.discountTotalMinor,
    required this.taxTotalMinor,
    this.deliveryFeeMinor,
    required this.grandTotalMinor,
    required this.items,
    required this.rounds,
    this.tableLabel,
    this.customerName,
    this.customerPhone,
    this.orderNote,
    this.receiptNumber,
    this.payment,
    this.createdAt,
    this.dispatchMode,
    this.kitchenChannel,
    this.editCount = 0,
    this.hasActiveRound = false,
    this.edits,
    this.branchFeatures,
  });

  final String orderId;
  final String orderCode;
  final String? orderType;
  final String status;
  final int revision;
  final String currencyCode;
  final int subtotalMinor;
  final int discountTotalMinor;
  final int taxTotalMinor;
  final int? deliveryFeeMinor;
  final int grandTotalMinor;
  final String? tableLabel;
  final String? customerName;
  final String? customerPhone;
  final String? orderNote;
  final String? receiptNumber;
  final List<PosOrderDetailItem> items;
  final List<PosOrderDetailRound> rounds;
  final PosOrderDetailPayment? payment;

  /// KIOSK-PRINT-114B.6: the server's `order.created_at` (the ORDER CREATION
  /// instant) for the canonical kitchen ticket header; tolerant — null when
  /// absent/unparseable (an RPC predating the key). Non-money.
  final DateTime? createdAt;

  /// ORDER-EDIT-001B (§4.45.10) — the order's sent-order-edit surface. Every
  /// field is a TOLERANT, money-free pluck: an older server (no keys) or a
  /// malformed value degrades to the documented default and NEVER fails this
  /// money-strict detail.
  ///
  /// `orders.dispatch_mode`, verbatim (null when absent).
  final String? dispatchMode;

  /// How the kitchen hears about an edit of THIS order (`kds` / `paper`), or
  /// null when the server reports it unresolvable — `app.edit_order` refuses
  /// such an order `kitchen_mode_changed`.
  final PosKitchenChannel? kitchenChannel;

  /// `orders.edit_count`: how many edits have been applied (0 when absent or
  /// malformed).
  final int editCount;

  /// Any service round of the order in `submitted..ready` — the flag behind
  /// the STATE_MACHINES §1 label rule (false when absent or malformed).
  final bool hasActiveRound;

  /// The applied edits, oldest first; NULL when the key is absent or any
  /// element is unreadable (unknown — never a partial history), `[]` when the
  /// order has none.
  final List<PosOrderDetailEdit>? edits;

  /// The session branch's two edit switches, as this read saw them — fresher
  /// than the session's capability probe. Null when absent or malformed.
  final PosBranchFeatures? branchFeatures;

  /// The stage of the order's ACTIVE rounds (`submitted..ready`), for the
  /// status label of a `served` order whose kitchen work is still live
  /// (STATE_MACHINES §1): every active round Ready gives [PosRoundStage.ready],
  /// any earlier one gives [PosRoundStage.inKitchen]. With no active round in
  /// [rounds] it trusts the server's [hasActiveRound] alone ("In kitchen" —
  /// never a "Ready" it cannot see), and null means nothing is active.
  PosRoundStage? get activeRoundStage {
    final live = [
      for (final r in rounds)
        if (_activeRoundStatuses.contains(r.status)) r,
    ];
    if (live.isEmpty) return hasActiveRound ? PosRoundStage.inKitchen : null;
    return live.every((r) => r.status == 'ready')
        ? PosRoundStage.ready
        : PosRoundStage.inKitchen;
  }

  /// The `app.void_order` live-round predicate, the same set
  /// `has_active_round` is computed from.
  static const Set<String> _activeRoundStatuses = {
    'submitted',
    'accepted',
    'preparing',
    'ready',
  };

  static PosOrderDetail? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final order = raw['order'];
    if (order is! Map) return null;
    final orderId = order['order_id'];
    final orderCode = order['order_code'];
    final status = order['status'];
    final currency = order['currency_code'];
    final note = order['order_note'];
    if (note != null && note is! String) return null;
    if (orderId is! String ||
        orderCode is! String ||
        status is! String ||
        currency is! String) {
      return null;
    }
    final items = <PosOrderDetailItem>[];
    final itemsRaw = raw['items'];
    if (itemsRaw is! List) return null;
    for (final e in itemsRaw) {
      final item = PosOrderDetailItem.fromJson(e);
      if (item == null) return null; // atomic — never a half-parsed order
      items.add(item);
    }
    final rounds = <PosOrderDetailRound>[];
    final roundsRaw = raw['rounds'];
    if (roundsRaw is! List) return null;
    for (final e in roundsRaw) {
      final round = PosOrderDetailRound.fromJson(e);
      if (round == null) return null;
      rounds.add(round);
    }
    // FAIL CLOSED (PSC-001C correction, Finding 5): the financial header is
    // REQUIRED — every money field and the revision must be present, exactly
    // integer-typed (D-007) and in valid range. A missing or mistyped value
    // is NEVER defaulted to zero: rendering a zero-valued "authoritative"
    // order would be a financial lie.
    final revision = _int(order['revision']);
    final subtotal = _int(order['subtotal_minor']);
    final discount = _int(order['discount_total_minor']);
    final tax = _int(order['tax_total_minor']);
    final grand = _int(order['grand_total_minor']);
    if (revision == null ||
        revision < 1 ||
        subtotal == null ||
        subtotal < 0 ||
        discount == null ||
        discount < 0 ||
        tax == null ||
        tax < 0 ||
        grand == null ||
        grand < 0) {
      return null;
    }
    final fee = _int(order['delivery_fee_minor']);
    if (order['fulfillment'] == 'delivery') {
      if (order['order_type'] != 'takeaway' ||
          fee == null ||
          fee < 0 ||
          tax != 0 ||
          discount > subtotal ||
          subtotal - discount + fee != grand)
        return null;
    } else if (order['delivery_fee_minor'] != null) {
      return null;
    }
    // A COMPLETED payment that arrives malformed fails the WHOLE detail —
    // absent is legal (unpaid order); broken is not (Finding 4/5: a reprint
    // must never guess payment facts).
    final paymentRaw = raw['payment'];
    PosOrderDetailPayment? payment;
    if (paymentRaw != null) {
      payment = PosOrderDetailPayment.fromJson(paymentRaw);
      if (payment == null) return null;
    }
    return PosOrderDetail(
      orderId: orderId,
      orderCode: orderCode,
      orderType: order['order_type'] is String
          ? order['order_type'] as String
          : null,
      status: status,
      revision: revision,
      currencyCode: currency,
      subtotalMinor: subtotal,
      discountTotalMinor: discount,
      taxTotalMinor: tax,
      deliveryFeeMinor: fee,
      grandTotalMinor: grand,
      tableLabel: order['table_label'] is String
          ? order['table_label'] as String
          : null,
      customerName: order['customer_name'] is String
          ? order['customer_name'] as String
          : null,
      customerPhone: order['customer_phone'] is String
          ? order['customer_phone'] as String
          : null,
      orderNote: note as String?,
      receiptNumber: order['receipt_number'] is String
          ? order['receipt_number'] as String
          : null,
      items: items,
      rounds: rounds,
      payment: payment,
      createdAt: order['created_at'] is String
          ? DateTime.tryParse(order['created_at'] as String)
          : null,
      // ORDER-EDIT-001B: tolerant, money-free plucks — read only after every
      // strict check above, and none of them can fail the detail.
      dispatchMode: _nonEmptyString(order['dispatch_mode']),
      kitchenChannel: PosKitchenChannel.fromWire(order['kitchen_channel']),
      editCount: switch (order['edit_count']) {
        final int n when n >= 0 => n,
        _ => 0,
      },
      hasActiveRound: order['has_active_round'] == true,
      edits: PosOrderDetailEdit.listFromJson(raw['edits']),
      branchFeatures: PosBranchFeatures.tryParse(raw['branch_features']),
    );
  }
}

/// One active customer-visible item of the order (original OR added).
class PosOrderDetailItem {
  const PosOrderDetailItem({
    required this.name,
    required this.quantity,
    required this.unitPriceMinor,
    required this.lineDiscountMinor,
    required this.lineTotalMinor,
    required this.modifiers,
    this.notes,
    this.serviceRoundId,
    this.roundNumber,
    this.categoryDisplayOrder = 0,
    this.itemDisplayOrder = 0,
    this.linePosition = 0,
    this.prepComponents = const <KitchenPrepComponent>[],
    this.orderItemId,
    this.menuItemId,
    this.status,
    this.unitStatus,
    this.legacy,
    this.editId,
  });

  final String name;
  final int quantity;
  final int unitPriceMinor;
  final int lineDiscountMinor;
  final int lineTotalMinor;
  final List<PosOrderDetailModifier> modifiers;
  final String? notes;

  /// MENU-ORDER-001: the item's immutable submit-time menu-order snapshots
  /// (category rank, item-within-category rank) + the line_position tie-breaker,
  /// as emitted by pos_order_detail. Used to reprint the server-backed receipt in
  /// the SAME Dashboard-configured order as the live receipt. 0 = an order
  /// predating the columns (falls back to the RPC's returned order). Non-money.
  final int categoryDisplayOrder;
  final int itemDisplayOrder;
  final int linePosition;

  /// Null for the ORIGINAL submission; the owning round otherwise.
  final String? serviceRoundId;
  final int? roundNumber;

  /// KIOSK-PRINT-114B.5B: the item's ORDER-TIME PER-UNIT prep snapshot as the
  /// detail now exposes it (`items[].prep_snapshot`, already allowlisted by
  /// app.kitchen_prep_projection). Decoded through the SAME tolerant domain
  /// parser the KDS mapper uses; JSON null / absent / malformed => empty —
  /// nothing is ever re-derived from the live menu (D-008). Never multiplied
  /// here: the canonical aggregator applies the line quantity exactly once.
  final List<KitchenPrepComponent> prepComponents;

  /// POS-ORDER-DETAIL-IDS-001 (ORDER-EDIT slice 2): the line's server identity
  /// (`order_items.id`), its non-FK menu reference and its stored item status,
  /// exactly as pos_order_detail emits them. Kept so a sent line can later be
  /// edited against the right row. Tolerant: absent / non-string => null, and a
  /// null never fails the (money-strict) detail. Non-money.
  final String? orderItemId;
  final String? menuItemId;
  final String? status;

  /// ORDER-EDIT-001B (§4.45.10): the RAW status of the line's work unit — the
  /// order's for the original ticket, the round's for a round line (a D-018
  /// token, never a pseudo-state; see [posLineStageFor]). Tolerant: null when
  /// absent or not a non-empty string. Non-money.
  final String? unitStatus;

  /// ORDER-EDIT-001B: the server-computed M1a legacy-price flag
  /// (`app.order_item_is_legacy_priced`). NULL when absent or malformed, and
  /// a consumer MUST treat null as legacy (remove-only): an unknown price
  /// history is never editable as if it were current. Non-money.
  final bool? legacy;

  /// ORDER-EDIT-001B: the edit that wrote this line, or null. Order-scoped
  /// identifier; tolerant. Non-money.
  final String? editId;

  static PosOrderDetailItem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['menu_item_name_snapshot'];
    final quantity = _int(raw['quantity']);
    final unit = _int(raw['unit_price_minor_snapshot']);
    // Finding 5: the line's money fields are REQUIRED integers — the server
    // always emits them; a zero default would misprice the combined receipt.
    final lineDiscount = _int(raw['line_discount_minor']);
    final lineTotal = _int(raw['line_total_minor']);
    if (name is! String ||
        quantity == null ||
        quantity < 1 ||
        unit == null ||
        unit < 0 ||
        lineDiscount == null ||
        lineDiscount < 0 ||
        lineTotal == null ||
        lineTotal < 0) {
      return null;
    }
    final mods = <PosOrderDetailModifier>[];
    final modsRaw = raw['modifiers'];
    if (modsRaw is List) {
      for (final m in modsRaw) {
        final mod = PosOrderDetailModifier.fromJson(m);
        if (mod == null) return null;
        mods.add(mod);
      }
    }
    return PosOrderDetailItem(
      name: name,
      quantity: quantity,
      unitPriceMinor: unit,
      lineDiscountMinor: lineDiscount,
      lineTotalMinor: lineTotal,
      modifiers: mods,
      notes: raw['notes'] is String ? raw['notes'] as String : null,
      serviceRoundId: raw['service_round_id'] is String
          ? raw['service_round_id'] as String
          : null,
      roundNumber: _int(raw['round_number']),
      // MENU-ORDER-001: tolerant int-or-0 plucks (an order / an RPC predating the
      // columns yields 0 -> keep the RPC's returned order). Money stays strict.
      categoryDisplayOrder: menuPrintOrderInt(
        raw['category_display_order_snapshot'],
      ),
      itemDisplayOrder: menuPrintOrderInt(raw['item_display_order_snapshot']),
      linePosition: menuPrintOrderInt(raw['line_position']),
      // 114B.5B: tolerant, per unit, never fails the (money-strict) detail.
      prepComponents: parseKitchenPrepComponents(raw['prep_snapshot']),
      // POS-ORDER-DETAIL-IDS-001: tolerant identity plucks.
      orderItemId: _nonEmptyString(raw['order_item_id']),
      menuItemId: _nonEmptyString(raw['menu_item_id']),
      status: _nonEmptyString(raw['status']),
      // ORDER-EDIT-001B: tolerant, money-free plucks.
      unitStatus: _nonEmptyString(raw['unit_status']),
      legacy: raw['legacy'] is bool ? raw['legacy'] as bool : null,
      editId: _nonEmptyString(raw['edit_id']),
    );
  }
}

class PosOrderDetailModifier {
  const PosOrderDetailModifier({
    required this.optionName,
    required this.priceMinor,
    required this.quantity,
    this.modifierName,
    this.meat,
    this.modifierOptionId,
    this.groupDisplayOrder = 0,
    this.optionDisplayOrder = 0,
  });

  final String optionName;
  final int priceMinor;
  final int quantity;
  final String? modifierName;

  /// KIOSK-PRINT-114B.5B: the option's ORDER-TIME meat contribution PER ONE
  /// MODIFIER UNIT as the detail now exposes it (`modifiers[].meat_snapshot`,
  /// already allowlisted by app.kitchen_modifier_prep_projection, carrying the
  /// order-time classifier answer). Decoded through the SAME domain parser the
  /// KDS mapper uses; JSON null / absent / malformed => null. Not multiplied
  /// here — see [submittedOrderViewFromDetail].
  final KitchenMeat? meat;

  /// POS-ORDER-DETAIL-IDS-001 (ORDER-EDIT slice 2): the option's non-FK
  /// reference id (`order_item_modifiers.modifier_option_id`) and its
  /// order-time MENU-ORDER-001 ranks (group, then option), exactly as
  /// pos_order_detail emits them — the detail already sorts by these ranks.
  /// Tolerant: an absent id is null; an absent / malformed rank is 0 (a server
  /// predating the keys). A STORED rank of 0 means no rank was captured: the
  /// option / group was missing at submit, the row predates MENU-ORDER-001, or
  /// it was never reordered (default display_order 0). The ranks are a sort key
  /// only, never a liveness signal — use [modifierOptionId] against the menu
  /// for that. Non-money; never fails the detail.
  final String? modifierOptionId;
  final int groupDisplayOrder;
  final int optionDisplayOrder;

  static PosOrderDetailModifier? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final option = raw['option_name_snapshot'];
    // Finding 5: the modifier's price delta and quantity are REQUIRED — a
    // silently-zeroed delta misprices the line it belongs to. The price obeys
    // the stored invariant (order_item_modifiers CHECK price_minor_snapshot
    // >= 0): a negative delta cannot be authoritative and fails the detail.
    final price = _int(raw['price_minor_snapshot']);
    final quantity = _int(raw['quantity']);
    if (option is! String ||
        price == null ||
        price < 0 ||
        quantity == null ||
        quantity < 1) {
      return null;
    }
    return PosOrderDetailModifier(
      optionName: option,
      priceMinor: price,
      quantity: quantity,
      modifierName: raw['modifier_name_snapshot'] is String
          ? raw['modifier_name_snapshot'] as String
          : null,
      // 114B.5B: tolerant, per modifier unit, never fails the detail.
      meat: KitchenMeat.tryFromJson(raw['meat_snapshot']),
      // POS-ORDER-DETAIL-IDS-001: tolerant id + rank plucks.
      modifierOptionId: _nonEmptyString(raw['modifier_option_id']),
      groupDisplayOrder: menuPrintOrderInt(
        raw['modifier_group_display_order_snapshot'],
      ),
      optionDisplayOrder: menuPrintOrderInt(
        raw['modifier_option_display_order_snapshot'],
      ),
    );
  }
}

/// One service round of the order (voided rounds included — status says so).
class PosOrderDetailRound {
  const PosOrderDetailRound({
    required this.roundId,
    required this.roundNumber,
    required this.status,
  });

  final String roundId;
  final int roundNumber;
  final String status;

  static PosOrderDetailRound? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['round_id'];
    final number = _int(raw['round_number']);
    final status = raw['status'];
    if (id is! String || number == null || status is! String) return null;
    return PosOrderDetailRound(
      roundId: id,
      roundNumber: number,
      status: status,
    );
  }
}

/// The at-most-one completed payment (enough for a faithful reprint).
class PosOrderDetailPayment {
  const PosOrderDetailPayment({
    required this.paymentId,
    required this.status,
    required this.method,
    required this.amountMinor,
    required this.tenderedMinor,
    required this.changeMinor,
    required this.paidAt,
    this.receiptNumber,
  });

  /// The AUTHORITATIVE payment identity (`payments.id`) — Finding 3: the
  /// client never fabricates a payment identity; a receipt names the real row.
  final String paymentId;

  /// The STORED `payments.status`. The detail RPC only emits completed
  /// payments, and the parse refuses anything else — completed is verified,
  /// never assumed.
  final PaymentStatus status;
  final PaymentMethod method;
  final int amountMinor;
  final int tenderedMinor;
  final int changeMinor;

  /// The AUTHORITATIVE server payment timestamp (payments.created_at) —
  /// Finding 4: a reprint must show WHEN the money was taken, never the time
  /// of viewing. Required + parseable when a completed payment exists.
  final DateTime paidAt;
  final String? receiptNumber;

  /// Canonical UUID shape of `payments.id` — anything else is not a real row.
  static final RegExp _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}'
    r'-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static PosOrderDetailPayment? fromJson(Object? raw) {
    if (raw is! Map) return null;
    // Findings 3+5: a COMPLETED payment's facts are ALL required — the real
    // payments.id (a valid UUID), the STORED status (exactly 'completed' —
    // the RPC emits nothing else, so anything else is a lie), a supported
    // method (an unknown one must FAIL, never default to cash), exact
    // integer amounts, and a parseable timestamp. Nothing is synthesized.
    final id = raw['payment_id'];
    final status = raw['payment_status'];
    final method = PaymentMethod.fromWire(raw['method']);
    final amount = _int(raw['amount_minor']);
    final tendered = _int(raw['tendered_minor']);
    final change = _int(raw['change_minor']);
    final createdAtRaw = raw['created_at'];
    final paidAt = createdAtRaw is String
        ? DateTime.tryParse(createdAtRaw)
        : null;
    if (id is! String ||
        !_uuid.hasMatch(id) ||
        status != PaymentStatus.completed.wire ||
        method == null ||
        amount == null ||
        amount < 0 ||
        tendered == null ||
        tendered < 0 ||
        change == null ||
        change < 0 ||
        paidAt == null) {
      return null;
    }
    return PosOrderDetailPayment(
      paymentId: id,
      status: PaymentStatus.completed,
      method: method,
      amountMinor: amount,
      tenderedMinor: tendered,
      changeMinor: change,
      paidAt: paidAt,
      receiptNumber: raw['receipt_number'] is String
          ? raw['receipt_number'] as String
          : null,
    );
  }
}

/// STRICT integer parse (D-007): ints only — a double or string is refused.
int? _int(Object? v) => v is int ? v : null;

/// Tolerant identity pluck (POS-ORDER-DETAIL-IDS-001): a non-empty string, or
/// null for anything else. Never fails the detail.
String? _nonEmptyString(Object? v) => v is String && v.isNotEmpty ? v : null;

/// Why a detail read failed — mirrors the snapshot repository's taxonomy.
enum PosOrderDetailFailure { session, transport, notFound, malformed }

class PosOrderDetailException implements Exception {
  const PosOrderDetailException(this.failure, [this.detail]);
  final PosOrderDetailFailure failure;
  final String? detail;
  @override
  String toString() => 'PosOrderDetailException(${failure.name}, $detail)';
}

abstract class OrderDetailRepository {
  Future<PosOrderDetail> fetch(String orderId);
}

/// The real read over `public.pos_order_detail` (SECURITY INVOKER wrapper of
/// the SECURITY DEFINER app fn; anon key + PIN/device session, D-011).
class RealOrderDetailRepository implements OrderDetailRepository {
  const RealOrderDetailRepository(this._transport, this._session);

  final SyncRpcTransport? _transport;
  final SyncSession? _session;

  @override
  Future<PosOrderDetail> fetch(String orderId) async {
    final transport = _transport;
    final session = _session;
    if (transport == null || session == null) {
      throw const PosOrderDetailException(
        PosOrderDetailFailure.session,
        'no authenticated PIN session on a paired device',
      );
    }
    final Object? raw;
    try {
      raw = await transport.invoke('pos_order_detail', <String, dynamic>{
        'p_pin_session_id': session.pinSessionId,
        'p_device_id': session.deviceId,
        'p_order_id': orderId,
      });
    } on SyncTransportException catch (e) {
      throw PosOrderDetailException(
        PosOrderDetailFailure.transport,
        e.code ?? e.kind.name,
      );
    }
    if (raw is! Map) {
      throw const PosOrderDetailException(PosOrderDetailFailure.malformed);
    }
    if (raw['ok'] != true) {
      final error = raw['error'];
      throw PosOrderDetailException(
        error == 'order_not_found'
            ? PosOrderDetailFailure.notFound
            : PosOrderDetailFailure.session,
        error is String ? error : null,
      );
    }
    final detail = PosOrderDetail.fromJson(raw);
    if (detail == null) {
      throw const PosOrderDetailException(PosOrderDetailFailure.malformed);
    }
    return detail;
  }
}

/// Demo mode has no server orders to detail; the flow simply isn't offered
/// (the demo board never surfaces an Add-items action on a server order).
class UnavailableOrderDetailRepository implements OrderDetailRepository {
  const UnavailableOrderDetailRepository();
  @override
  Future<PosOrderDetail> fetch(String orderId) async =>
      throw const PosOrderDetailException(
        PosOrderDetailFailure.session,
        'order detail is unavailable in demo mode',
      );
}

final orderDetailRepositoryProvider = Provider<OrderDetailRepository>((ref) {
  final cfg = ref.watch(runtimeConfigProvider);
  if (cfg.isDemoMode) return const UnavailableOrderDetailRepository();
  return RealOrderDetailRepository(
    ref.watch(posAuthTransportProvider),
    ref.watch(posSyncSessionProvider),
  );
});

/// Builds the COMBINED receipt/order view from the AUTHORITATIVE server
/// detail — original AND added items as ONE list (locked: the customer
/// receipt never shows round sections). This is what lets a DIFFERENT POS
/// device of the branch review/reprint the complete order.
SubmittedOrderView submittedOrderViewFromDetail(PosOrderDetail d) {
  // MENU-ORDER-001: order items by the shared canonical print order (category ->
  // item display order -> line_position snapshots) so the SERVER-BACKED reprint
  // matches the live receipt + KDS. pos_order_detail already ORDERs by these;
  // sorting here makes the client authoritative + robust to any change.
  final sortedItems = sortByMenuPrintOrder(
    d.items,
    (i) => [i.categoryDisplayOrder, i.itemDisplayOrder, i.linePosition],
  );
  return SubmittedOrderView(
    orderNumber: d.orderCode,
    orderType: d.orderType == 'takeaway'
        ? OrderType.takeaway
        : OrderType.dineIn,
    currencyCode: d.currencyCode,
    subtotalMinor: d.subtotalMinor,
    discountTotalMinor: d.discountTotalMinor,
    taxTotalMinor: d.taxTotalMinor,
    deliveryFeeMinor: d.deliveryFeeMinor,
    tableLabel: d.tableLabel,
    customerName: d.customerName,
    customerPhone: d.customerPhone,
    orderNote: d.orderNote,
    orderId: d.orderId,
    // KIOSK-PRINT-114B.6: the server creation instant, local time for the header.
    createdAt: d.createdAt?.toLocal(),
    lines: [
      for (final i in sortedItems)
        SubmittedLineView(
          name: i.name,
          quantity: i.quantity,
          lineTotalMinor: i.lineTotalMinor,
          currencyCode: d.currencyCode,
          modifiers: [
            for (final m in i.modifiers)
              m.quantity > 1 ? '${m.optionName} ×${m.quantity}' : m.optionName,
          ],
          note: i.notes,
          categoryDisplayOrder: i.categoryDisplayOrder,
          itemDisplayOrder: i.itemDisplayOrder,
          linePosition: i.linePosition,
          // KIOSK-PRINT-114B.5B: the order-time kitchen snapshots, on the SAME
          // contract the device-owned view carries — prep PER UNIT, each meat
          // ALREADY × its modifier's units (exactly `kitchenMeatSnapshots` on
          // the cart path); the canonical aggregator then applies the line
          // quantity exactly once => 2 × Classic 240g = 4 meat / 2 bun.
          prepComponents: i.prepComponents,
          kitchenMeats: [
            for (final m in i.modifiers)
              if (m.meat case final meat?)
                if (m.quantity > 0) meat.scaledBy(m.quantity),
          ],
        ),
    ],
  );
}

/// The completed payment as the receipt's [CashPayment], or null when the
/// order is unpaid. Finding 3: the payment identity, method, status and time
/// are the PARSED authoritative values — never fabricated, never defaulted.
/// Only the recording device/operation (which the server detail deliberately
/// does not expose) keep an explicit 'authoritative' placeholder; the printed
/// receipt never renders them.
CashPayment? cashPaymentFromDetail(PosOrderDetail d) {
  final p = d.payment;
  if (p == null) return null;
  return CashPayment(
    paymentId: p.paymentId,
    orderNumber: d.orderCode,
    deviceId: 'authoritative',
    localOperationId: 'authoritative',
    method: p.method,
    status: p.status,
    amountMinor: p.amountMinor,
    tenderedMinor: p.tenderedMinor,
    changeMinor: p.changeMinor,
    currencyCode: d.currencyCode,
    receiptNumber: p.receiptNumber ?? d.receiptNumber ?? '',
    // Finding 4: the AUTHORITATIVE payment time (payments.created_at) — the
    // reprint shows when the money was taken, never the time of viewing.
    paidAt: p.paidAt,
    orderId: d.orderId,
    orderStatus: d.status,
  );
}

/// PSC-001C correction — the ONE receipt-source policy for the recent-orders
/// view/reprint surfaces.
///
/// A SERVER-BACKED order's receipt comes from the authoritative combined
/// detail: the local order-time lines can miss another till's additions, so a
/// failed load or parse returns NULL (an honest "couldn't load — retry", shown
/// by the caller) and is NEVER silently substituted with a partial local
/// receipt.
///
/// MONEY-CODEX-FINAL-CLOSURE-005 (F6/F9): this used to say "the one legitimate
/// stand-in is this till's OWN recorded payment when the detail has no
/// completed payment yet". THERE IS NO SUCH STAND-IN, and there never should
/// have been. A queued local payment is this till's intention, not the server's
/// record: it may be unsent in the outbox, it may have been rejected, and the
/// order may have been settled elsewhere or not at all. When the authoritative
/// detail names no completed payment, the server is telling us nothing has been
/// paid, and this returns NULL.
///
/// Demo mode keeps its self-contained local receipt: there is no server to
/// ask. The just-submitted confirmation-screen print is a DIFFERENT flow and
/// keeps its intentional local rendering; it does not pass through here.
/// DEFERRED-PAYMENT-RECEIPTS-001: the authoritative order snapshot for an UNPAID
/// order, with no payment involved.
///
/// [authoritativeReceiptSource] cannot serve this: it REQUIRES a payment and
/// returns null without one, because a paid receipt without a payment would be a
/// lie. A bill has no payment by definition, so this returns the itemized view
/// alone — and never fabricates a [CashPayment] to get past that check.
///
/// Same authority rule as the receipt: a server-backed order comes from
/// `pos_order_detail` (a failed load/parse is an honest null the caller reports,
/// never a partial local document), and demo keeps its self-contained local
/// record.
Future<SubmittedOrderView?> authoritativeUnpaidOrderSource({
  required bool isDemoMode,
  required String? orderId,
  required SubmittedOrderView? localView,
  required OrderDetailRepository repository,
}) async {
  if (isDemoMode) return localView;
  if (orderId != null) {
    try {
      return submittedOrderViewFromDetail(await repository.fetch(orderId));
    } on PosOrderDetailException {
      return null;
    }
  }
  // No server identity at all — the local record or nothing.
  return localView;
}

/// [POS-OFFLINE-RECONNECT-PAYMENT-PREBILL-001 Pass C] The order view behind the
/// printable UNPAID PRE-BILL, and whether it came from the server or from this
/// device.
///
/// THE DEFECT it fixes. The Print-bill action resolved its data through
/// [authoritativeUnpaidOrderSource], which for a server-backed order calls
/// `pos_order_detail` and returns NULL on any failure. Offline that call always
/// fails, so the action showed "couldn't load — retry" and printed nothing —
/// while the complete order sat in memory (and on disk) as
/// `PosRecentOrder.order`. A restaurant could not hand a customer a bill because
/// the internet was down, which is not a rule anyone chose.
///
/// WHY PREFERRING THE FETCH IS STILL RIGHT, AND WHY FALLING BACK IS TOO. Online,
/// the authoritative detail can include a round ANOTHER till added, which this
/// device's snapshot would miss — so it is asked first and wins whenever it
/// answers. Offline, that risk does not exist for this device's view: nobody can
/// have added anything through a backend nobody can reach. The local snapshot is
/// then not a degraded guess, it is the honest best answer available — and it is
/// flagged as such so the printed document can say so out loud.
///
/// FAIL CLOSED ON ABSENCE. No fetch result AND no local view returns null and
/// the caller prints nothing. A PARTIAL document is never assembled, and — like
/// [authoritativeUnpaidOrderSource] — no [CashPayment] is ever fabricated to get
/// one out (there is no payment parameter here at all).
///
/// Demo keeps its self-contained local record and is NOT flagged local: there is
/// no server for it to be out of step with, and the demo document already
/// carries its own provisional/demo notes.
Future<({SubmittedOrderView view, bool isLocalSnapshot})?>
printableUnpaidOrderSource({
  required bool isDemoMode,
  required String? orderId,
  required SubmittedOrderView? localView,
  required OrderDetailRepository repository,
}) async {
  if (isDemoMode) {
    return localView == null ? null : (view: localView, isLocalSnapshot: false);
  }
  if (orderId != null) {
    try {
      final detail = await repository.fetch(orderId);
      return (
        view: submittedOrderViewFromDetail(detail),
        isLocalSnapshot: false,
      );
    } on PosOrderDetailException {
      // Offline, no PIN session, a transport fault, a malformed answer — every
      // one of them means the server did not tell us anything, not that the
      // order is gone. What this device recorded at order time is what we have.
      if (localView != null) {
        return (view: localView, isLocalSnapshot: true);
      }
      return null; // nothing to print — never a partial document
    }
  }
  // No server identity at all (an order created while offline): the local record
  // is by definition the only record, and it is not yet synced.
  return localView == null ? null : (view: localView, isLocalSnapshot: true);
}

/// KIOSK-PRINT-114B.5A — the KITCHEN sibling of [authoritativeReceiptSource].
///
/// The manual "Kitchen ticket" reprint used to read ONLY this device's
/// order-time snapshot (`PosRecentOrder.order`), which is null by construction
/// for every BRANCH-DISCOVERED order (a kiosk order, or one taken on another
/// till) — so the tile refused and nothing printed. This resolves the printable
/// [SubmittedOrderView] the way the receipt already does:
///
///  * a DEVICE-OWNED order keeps its local order-time snapshot (unchanged —
///    it carries the order-time meat/prep snapshots);
///  * demo mode never leaves the device (local or nothing);
///  * a branch-discovered order with a server identity is fetched from the
///    AUTHORITATIVE `pos_order_detail` and mapped through the existing detail
///    mapper — items, quantities, modifiers and notes print; the whole-order
///    prep/meat counts are ABSENT until 114B.5B exposes the snapshots on the
///    detail (the caller surfaces that honestly; nothing is re-derived from the
///    live menu — D-008);
///  * a fetch failure returns null (the caller shows an honest failure).
///
/// Read-only: never claims/acks a dispatch, never creates or mutates an order.
Future<SubmittedOrderView?> authoritativeKitchenSource({
  required bool isDemoMode,
  required String? orderId,
  required SubmittedOrderView? localView,
  required OrderDetailRepository repository,
}) async {
  if (localView != null) return localView;
  if (isDemoMode || orderId == null) return null;
  try {
    return submittedOrderViewFromDetail(await repository.fetch(orderId));
  } on PosOrderDetailException {
    return null;
  }
}

Future<(SubmittedOrderView, CashPayment)?> authoritativeReceiptSource({
  required bool isDemoMode,
  required String? orderId,
  required SubmittedOrderView? localView,
  required CashPayment? localPayment,
  required OrderDetailRepository repository,
}) async {
  if (isDemoMode) {
    if (localView != null && localPayment != null) {
      return (localView, localPayment);
    }
    return null;
  }
  if (orderId != null) {
    final PosOrderDetail detail;
    try {
      detail = await repository.fetch(orderId);
    } on PosOrderDetailException {
      return null;
    }
    // MONEY-CODEX-FINAL-CLOSURE-005 (F6): NO LOCAL FALLBACK.
    //
    // This read `cashPaymentFromDetail(detail) ?? localPayment`. When the
    // authoritative detail carried no completed payment — the server reporting
    // the order as UNPAID — it silently fell back to this device's local record
    // and produced a paid receipt anyway. The entire point of the authoritative
    // path is that the SERVER decides whether money was taken; substituting the
    // local guess is the same fabricated receipt the strict decoders exist to
    // prevent, arriving through the front door.
    //
    // (A pending, failed or malformed payment was already refused, because
    // `PosOrderDetailPayment.fromJson` returns null and that fails the whole
    // detail. Only the ABSENT case reached this fallback — which is precisely
    // the case where the server is telling us nothing has been paid.)
    final payment = cashPaymentFromDetail(detail);
    if (payment == null) return null;
    return (submittedOrderViewFromDetail(detail), payment);
  }
  // No server identity at all — the COMPLETE local record or nothing.
  if (localView != null && localPayment != null) {
    return (localView, localPayment);
  }
  return null;
}
