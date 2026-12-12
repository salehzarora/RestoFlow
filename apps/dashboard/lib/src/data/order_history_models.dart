/// Models for the Dashboard order-history feature (ORDERS-HISTORY-001).
///
/// All money is integer MINOR units (D-007), read STRAIGHT from the stored
/// order/payment/item snapshots the backend returns (D-008) — nothing here
/// recomputes a total from live menu prices. These are plain immutable value
/// objects so the demo and real (RPC) repositories map into the SAME shape and
/// the UI never branches on the source.
library;

import '../analytics/analytics_window.dart' show CustomAnalyticsWindow;

/// The Orders screen's page size, and the default for [OrderHistoryQuery.limit].
///
/// The Overview's Recent Orders card overrides it with [kOverviewRecentOrdersLimit].
const int kOrderHistoryPageSize = 25;

/// How many rows the Overview's Recent Orders card shows.
const int kOverviewRecentOrdersLimit = 8;

/// Which Orders sub-view is showing: the live operations centre or the
/// historical list.
///
/// F0.3 moved this here from orders_screen.dart. It was a UI-file enum, which
/// meant the state layer could not name it without importing a screen (and
/// orders_screen.dart already imports the providers, so that would have been a
/// cycle). It is a plain data choice, so the models layer is where it belongs.
enum OrdersTab { active, history }

/// The date window for the history list — mirrors the backend `p_range` and the
/// reports' ranges (today / yesterday / last7 / last30 / last60 / last90).
///
/// A CUSTOM window is deliberately NOT a case here. It has no fixed length, so
/// it cannot answer `days`, and it would have to be a value with mutable dates
/// inside an enum. It lives in [AnalyticsWindow] instead, and reaches this
/// surface through [OrderHistoryQuery.startDay] / [OrderHistoryQuery.endDay].
enum OrderHistoryRange {
  today('today'),
  yesterday('yesterday'),
  last7('last7'),
  last30('last30'),
  last60('last60'),
  last90('last90');

  const OrderHistoryRange(this.wire);

  /// The exact token the RPC expects for `p_range`.
  final String wire;

  static OrderHistoryRange fromWire(String wire) => OrderHistoryRange.values
      .firstWhere((r) => r.wire == wire, orElse: () => OrderHistoryRange.today);
}

/// Order-type filter. `all` sends null (no filter); the others map to the
/// backend `order_type` values.
enum OrderTypeFilter {
  all(null),
  dineIn('dine_in'),
  takeaway('takeaway'),
  delivery('delivery');

  const OrderTypeFilter(this.wire);
  final String? wire;
}

/// Payment filter. `all` sends null; the others map to the backend `p_payment`
/// values (paid / unpaid / cash).
enum PaymentFilter {
  all(null),
  paid('paid'),
  unpaid('unpaid'),
  cash('cash'),
  // CLIENT-C: the tender methods SERVER-B widened `owner_order_history` to
  // accept. The tokens are the wire values the RPC validates, so a typo here
  // would be a 22023 rather than a silently empty list.
  card('card'),
  bit('bit'),
  external('external');

  const PaymentFilter(this.wire);
  final String? wire;

  /// True for the filters that name a recorded TENDER METHOD rather than a
  /// settlement STATE.
  ///
  /// The distinction matters because the two are answered by different server
  /// logic — `paid`/`unpaid` evaluate settlement now, while a method filter
  /// matches the order's single COMPLETED payment — and because only the method
  /// filters depend on the SERVER-B widening being deployed.
  bool get isMethod =>
      this == cash || this == card || this == bit || this == external;
}

/// Status filter — a curated subset of the order-status set plus `all` (null).
enum OrderStatusFilter {
  all(null),
  submitted('submitted'),
  preparing('preparing'),
  ready('ready'),
  completed('completed'),
  voided('voided'),
  cancelled('cancelled');

  const OrderStatusFilter(this.wire);
  final String? wire;
}

/// The full set of list controls (range + optional filters + search text). The
/// repository turns this into RPC params; the UI turns it into chips/dropdowns.
class OrderHistoryQuery {
  const OrderHistoryQuery({
    this.range = OrderHistoryRange.today,
    this.search = '',
    this.status = OrderStatusFilter.all,
    this.orderType = OrderTypeFilter.all,
    this.payment = PaymentFilter.all,
    this.customWindow,
    this.limit = kOrderHistoryPageSize,
  });

  final OrderHistoryRange range;
  final String search;
  final OrderStatusFilter status;
  final OrderTypeFilter orderType;
  final PaymentFilter payment;

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1 — a committed CUSTOM window, or null when
  /// [range] is the selection.
  ///
  /// When set it WINS over [range], mirroring the RPC: supplying both dates
  /// selects custom and `p_range` is not read at all. [range] is deliberately
  /// left at whatever it was rather than being blanked, so returning to a preset
  /// restores the previous one instead of silently resetting to today.
  final CustomAnalyticsWindow? customWindow;

  /// F3 — how many rows this request asks for.
  ///
  /// ON THE QUERY rather than on the repository, because it is on the WIRE
  /// (`p_limit`) and therefore part of what makes two requests different: the
  /// Overview's eight-row Recent Orders card and the Orders screen's 25-row page
  /// are not the same request and must not share a cached answer.
  final int limit;

  /// True when this query is a custom From/To window.
  bool get isCustomWindow => customWindow != null;

  OrderHistoryQuery copyWith({
    OrderHistoryRange? range,
    String? search,
    OrderStatusFilter? status,
    OrderTypeFilter? orderType,
    PaymentFilter? payment,
    CustomAnalyticsWindow? customWindow,
    bool clearCustomWindow = false,
    int? limit,
  }) => OrderHistoryQuery(
    limit: limit ?? this.limit,
    range: range ?? this.range,
    search: search ?? this.search,
    status: status ?? this.status,
    orderType: orderType ?? this.orderType,
    payment: payment ?? this.payment,
    // An explicit flag, because `customWindow: null` is indistinguishable from
    // "not passed" in a named-optional copyWith — the classic way a field
    // silently refuses to be cleared.
    customWindow: clearCustomWindow
        ? null
        : (customWindow ?? this.customWindow),
  );

  /// The trimmed search, or null when blank (so the RPC skips the filter).
  String? get searchOrNull {
    final s = search.trim();
    return s.isEmpty ? null : s;
  }
}

/// Does an order still owe money? The client mirror of the ONE server predicate
/// `app.order_is_fully_settled` (MONEY-SETTLEMENT-CONSISTENCY-001), and the ONLY
/// paid/unpaid vocabulary the Dashboard uses.
///
/// Three states, because two would force a lie:
///   * [paid]          — a completed payment COVERS the current total.
///   * [unpaid]        — money is still outstanding. An UNDER-COVERED order (a real
///                       completed payment that no longer covers a re-based total)
///                       lands here, where a payment-row MARKER would have said "paid".
///   * [notChargeable] — a ZERO-TOTAL (comped / 100%-discounted) order. It owes nothing
///                       and carries NO payment row. Calling it "paid" would assert a
///                       payment that never happened; calling it "unpaid" would imply
///                       money is owed when none is. The server says `not_chargeable`
///                       on the wire and in the audit trail, and so do we.
enum SettlementState {
  paid,
  unpaid,
  notChargeable;

  /// The server's `payment_status` token. Unknown/absent tokens FAIL CLOSED to
  /// [unpaid]: never claim an order is settled on the strength of a value we do not
  /// understand.
  static SettlementState fromWire(Object? wire) => switch ('$wire') {
    'paid' => SettlementState.paid,
    'not_chargeable' => SettlementState.notChargeable,
    _ => SettlementState.unpaid,
  };

  /// Nothing is outstanding — either it was paid, or there was nothing to pay.
  /// This is the operational question ("does this still need money?"), and it is what
  /// the unpaid counters and the paid/unpaid filter ask.
  bool get isSettled => this != SettlementState.unpaid;
}

/// One summary row in the history list (no line items — those load lazily via
/// [OrderDetail]).
class OrderHistoryRow {
  const OrderHistoryRow({
    required this.orderId,
    required this.orderCode,
    required this.status,
    required this.orderType,
    required this.createdAtLabel,
    required this.itemCount,
    required this.grandTotalMinor,
    this.deliveryFeeMinor,
    required this.currencyCode,
    required this.settlement,
    this.receiptNumber,
    this.customerName,
    this.customerPhone,
    this.tableLabel,
    this.staffName,
    this.paymentMethod,
    this.paidAmountMinor,
    this.createdAtUtc,
    this.branchName,
    this.shiftStatus,
    this.kitchenWorkOpen,
    this.editCount = 0,
    this.hasActiveRound,
  });

  final String orderId;

  /// The shared human display code (`#XXXXXX`), the SAME one POS/KDS/receipt show.
  final String orderCode;
  final String status;
  final String orderType;

  /// The BRANCH-LOCAL display string the backend already formatted (the order's
  /// own branch timezone, not the viewer's device zone).
  final String createdAtLabel;
  final int itemCount;
  final int grandTotalMinor;
  final int? deliveryFeeMinor;
  final String currencyCode;

  /// Does this order still owe money? THE canonical settlement state — never a
  /// payment-row marker (see [SettlementState]).
  final SettlementState settlement;
  final String? receiptNumber;
  final String? customerName;
  final String? customerPhone;
  final String? tableLabel;
  final String? staffName;
  final String? paymentMethod;
  final int? paidAmountMinor;

  /// The ABSOLUTE instant the order was created (server insert time, UTC) —
  /// the only sound input for an elapsed "open for N minutes" age, and the
  /// authoritative age timestamp (`orders.created_at`; there is no
  /// submitted_at/ready_at column, and `updated_at` bumps on every status push).
  ///
  /// ONLY the active-orders board (ACTIVE-ORDERS-001) receives it; the history
  /// list leaves it null, and a null age is NEVER rendered as a fabricated 0.
  final DateTime? createdAtUtc;

  /// The order's branch, for the all-branches board. Null on the history list.
  final String? branchName;

  /// STALE-TABLE-ORDER-RECOVERY-001 (display-only operational facts from
  /// `owner_active_orders`): the originating shift's state (`open` | `closed`,
  /// null = no shift / not projected) and whether the kitchen still holds the
  /// order (null = not projected). The Dashboard only FLAGS with these; it
  /// never mutates an order from them.
  final String? shiftStatus;
  final bool? kitchenWorkOpen;

  /// ORDER-EDIT-001G (API_CONTRACT §4.47a): how many times the order was
  /// changed after it was sent (`orders.edit_count`); 0 for an unedited order
  /// and for a server that does not send the key yet.
  final int editCount;

  /// ORDER-EDIT-001G: a service round of the order is still in the kitchen
  /// (`has_active_round`). Null when the server does not send it, which reads
  /// exactly as before (the persisted status alone).
  final bool? hasActiveRound;
}

/// One page of history rows + the keyset continuation.
class OrderHistoryPage {
  const OrderHistoryPage({
    required this.rows,
    this.hasMore = false,
    this.nextCursor,
  });

  const OrderHistoryPage.empty()
    : rows = const [],
      hasMore = false,
      nextCursor = null;

  final List<OrderHistoryRow> rows;
  final bool hasMore;
  final String? nextCursor;

  bool get isEmpty => rows.isEmpty;
}

/// A single non-money prep/kitchen component captured on an item at order time.
class OrderPrepComponent {
  const OrderPrepComponent({
    required this.name,
    required this.quantity,
    this.unit,
  });

  final String name;
  final num quantity;
  final String? unit;
}

/// A captured modifier snapshot on a line item. `meatUnit`/`meatQuantity` carry
/// the optional non-money kitchen-count snapshot (KITCHEN-MEAT/COUNT-001).
class OrderDetailModifier {
  const OrderDetailModifier({
    required this.optionName,
    this.modifierName,
    this.quantity = 1,
    this.priceMinor = 0,
    this.meatQuantity,
    this.meatUnit,
  });

  final String optionName;
  final String? modifierName;
  final int quantity;
  final int priceMinor;
  final num? meatQuantity;
  final String? meatUnit;
}

/// A line item on the order detail (with its captured modifier + prep snapshots).
class OrderDetailItem {
  const OrderDetailItem({
    required this.name,
    required this.quantity,
    this.unitPriceMinor = 0,
    this.lineDiscountMinor = 0,
    this.lineTotalMinor = 0,
    this.notes,
    this.modifiers = const [],
    this.prepComponents = const [],
  });

  final String name;
  final int quantity;
  final int unitPriceMinor;
  final int lineDiscountMinor;
  final int lineTotalMinor;
  final String? notes;
  final List<OrderDetailModifier> modifiers;
  final List<OrderPrepComponent> prepComponents;
}

/// A recorded payment against the order (stored values; never recomputed).
class OrderPayment {
  const OrderPayment({
    required this.method,
    required this.status,
    required this.amountMinor,
    this.tenderedMinor = 0,
    this.changeMinor = 0,
    this.receiptNumber,
    this.createdAtLabel,
  });

  final String method;
  final String status;
  final int amountMinor;
  final int tenderedMinor;
  final int changeMinor;
  final String? receiptNumber;
  final String? createdAtLabel;

  bool get isCompleted => status == 'completed';
}

/// The full order detail: header + items + payments. Money is integer minor,
/// read from stored snapshots.
class OrderDetail {
  const OrderDetail({
    required this.orderId,
    required this.orderCode,
    required this.status,
    required this.orderType,
    required this.currencyCode,
    required this.subtotalMinor,
    required this.discountTotalMinor,
    required this.taxTotalMinor,
    required this.grandTotalMinor,
    this.deliveryFeeMinor,
    this.createdAtLabel,
    this.customerName,
    this.customerPhone,
    this.tableLabel,
    this.branchName,
    this.staffName,
    this.receiptNumber,
    this.notes,
    this.items = const [],
    this.payments = const [],
    this.editCount = 0,
    this.hasActiveRound,
    this.activeRoundsReady,
    this.edits,
  });

  final String orderId;
  final String orderCode;
  final String status;
  final String orderType;
  final String currencyCode;
  final int subtotalMinor;
  final int discountTotalMinor;
  final int taxTotalMinor;
  final int grandTotalMinor;
  final int? deliveryFeeMinor;
  final String? createdAtLabel;
  final String? customerName;
  final String? customerPhone;
  final String? tableLabel;
  final String? branchName;
  final String? staffName;
  final String? receiptNumber;
  final String? notes;
  final List<OrderDetailItem> items;
  final List<OrderPayment> payments;

  /// ORDER-EDIT-001G (API_CONTRACT §4.47a): `orders.edit_count`, 0 when unedited
  /// or not sent.
  final int editCount;

  /// A service round of the order is still in the kitchen. Null = not sent.
  final bool? hasActiveRound;

  /// Every active round is `ready`, so the drawer can say "Ready" where the
  /// lists say "In kitchen". Null = not sent.
  final bool? activeRoundsReady;

  /// The order's edits, oldest first. Null when unknown — an older server, or
  /// a malformed list, which is never shown half-parsed — and the timeline is
  /// then hidden; an empty list is a known "no edits".
  final List<OrderEditTimelineEntry>? edits;

  /// The single completed payment, if any (at most one per order; D-024/D-025).
  OrderPayment? get completedPayment {
    for (final p in payments) {
      if (p.isCompleted) return p;
    }
    return null;
  }

  /// Does this order still owe money? The client mirror of the ONE server predicate
  /// `app.order_is_fully_settled` (ORDER-AUTO-COMPLETION-001). The two must agree,
  /// so this is the ONLY place the client decides "settled" — there is no second
  /// zero-total exception in the completion action or the demo store.
  ///
  ///   * `grandTotalMinor == 0` → SETTLED. A zero-total order is **non-chargeable**:
  ///     it owes nothing, settles with **no payment row**, and none is ever created
  ///     for it. (This is the schema's definition of D-025's "chargeable order".)
  ///   * `grandTotalMinor > 0`  → settled only when a completed payment **covers**
  ///     the CURRENT total, in integer minor units (D-007). D-025 is not weakened.
  ///     A SETTLEMENT test, not a marker test: a bare "has a completed payment" check
  ///     is not time-invariant, because a discount applied after the payment re-bases
  ///     the total and the marker would then call a part-settled order paid.
  ///   * `grandTotalMinor < 0`  → FAIL CLOSED. Unreachable (the DB CHECK forbids it),
  ///     but a negative total is a money defect and must never close an order.
  ///
  /// The server is the authority either way — this only decides what the UI dares to
  /// offer, and it must never offer what the server would refuse.
  bool get isFullySettled {
    if (grandTotalMinor < 0) return false;
    if (grandTotalMinor == 0) return true;
    final payment = completedPayment;
    if (payment == null) return false;
    return payment.amountMinor >= grandTotalMinor;
  }

  /// The SAME question as [isFullySettled], but three-valued for display — so a
  /// non-chargeable order is never rendered as "Paid" (no payment was taken) nor as
  /// "Unpaid" (nothing is owed). This is the ONE place the demo derives what the
  /// server sends as `payment_status`, so demo and real can never disagree.
  SettlementState get settlement {
    if (grandTotalMinor == 0) return SettlementState.notChargeable;
    return isFullySettled ? SettlementState.paid : SettlementState.unpaid;
  }
}

/// ORDER-EDIT-001G — one entry of the order drawer's "Changes" timeline
/// (`owner_order_detail.order.edits[]`, API_CONTRACT §4.47a). Money-free, and
/// carries no staff, device or session identifier.
class OrderEditTimelineEntry {
  const OrderEditTimelineEntry({
    required this.editNumber,
    required this.createdAtLabel,
    required this.kitchenChannel,
    required this.kitchenAckRequired,
    required this.kitchenAckPending,
    this.reasonCode,
    this.reasonText,
    this.kitchenAckAtLabel,
  });

  final int editNumber;

  /// The edit's time, already formatted branch-local by the server.
  final String createdAtLabel;

  /// Null for an edit that only added items (no reason needed).
  final String? reasonCode;

  /// The free text of an `other` reason.
  final String? reasonText;

  /// `kds` or `paper`.
  final String kitchenChannel;
  final bool kitchenAckRequired;

  /// When the kitchen confirmed the change, formatted branch-local.
  final String? kitchenAckAtLabel;

  /// Required, not yet given, and false on a voided order (ORDER-EDIT-001B).
  final bool kitchenAckPending;

  bool get printedForKitchen => kitchenChannel == 'paper';
}

/// One aggregated whole-order kitchen count line (e.g. "9 patties").
class KitchenCountLine {
  const KitchenCountLine({required this.quantity, required this.unit});

  final num quantity;
  final String unit;
}

/// Aggregates the whole-order kitchen count total from the detail's modifier
/// `meat_snapshot`s, using the SAME rule as the KDS (KITCHEN-MEAT/COUNT-001):
/// `meat.quantity × modifier.quantity × item.quantity`, grouped by unit,
/// preserving first-seen order. Money-free (never touches prices).
List<KitchenCountLine> aggregateKitchenCounts(OrderDetail detail) {
  final order = <String>[];
  final totals = <String, num>{};
  for (final item in detail.items) {
    for (final mod in item.modifiers) {
      final unit = mod.meatUnit;
      final qty = mod.meatQuantity;
      if (unit == null || qty == null) continue;
      final contribution = qty * mod.quantity * item.quantity;
      if (!totals.containsKey(unit)) {
        order.add(unit);
        totals[unit] = 0;
      }
      totals[unit] = totals[unit]! + contribution;
    }
  }
  return [
    for (final unit in order)
      KitchenCountLine(quantity: totals[unit]!, unit: unit),
  ];
}

/// Formats a kitchen-count quantity: an integer value prints without a decimal
/// point (9, not 9.0); a fractional value keeps up to 2 places.
String formatCountQuantity(num value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value
      .toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}
