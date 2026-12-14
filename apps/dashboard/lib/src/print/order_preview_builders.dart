/// Builds the reprint-center preview documents from a stored [OrderDetail]
/// (ORDERS-HISTORY-001).
///
///  * [buildOrderReceiptPreview] — a customer receipt built ONLY from stored
///    order/payment values (D-008): it never recomputes a total from live menu
///    prices, never records a payment, never mutates the order/shift/cash.
///  * [buildOrderKitchenTicketPreview] — a MONEY-FREE kitchen ticket: order
///    code, type/table/customer, the aggregated whole-order kitchen count
///    (KITCHEN-COUNT-001), items / modifiers / prep / notes — and NO price,
///    total, tax or payment anywhere.
library;

import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../analytics/analytics_labels.dart';
import '../data/order_history_models.dart';
import '../orders/delivery_labels.dart';
import '../format/money_format.dart';
import 'print_document.dart';

/// The localized order-type label (dine-in / takeaway), or the raw value.
String _orderTypeLabel(AppLocalizations l10n, String type) => switch (type) {
  'dine_in' => l10n.posOrderTypeDineIn,
  'takeaway' => l10n.posOrderTypeTakeaway,
  'delivery' => deliveryLabel(l10n),
  _ => type,
};

/// The localized payment-method label, or the raw value.
///
/// F0.5: the mapping itself now lives once, in
/// analytics/analytics_labels.dart; this stays as a local alias so the
/// print builders below read unchanged.
String _paymentMethodLabel(AppLocalizations l10n, String method) =>
    paymentMethodLabel(l10n, method);

/// A compact "×N" suffix for a repeated modifier/item (N>1 only).
String _timesSuffix(int quantity) =>
    quantity > 1 ? ' ×${dashboardCount(quantity)}' : '';

/// MONEY-VOID-001: a voided/cancelled order's stored total is NOT a live bill.
/// A reprinted preview of such an order is stamped with a prominent banner so it
/// can never be mistaken for a valid receipt/ticket. Text only (no money — the
/// kitchen ticket stays money-free, T-003).
bool _isCancelled(OrderDetail detail) =>
    detail.status == 'voided' || detail.status == 'cancelled';

/// Builds a customer-receipt [PrintDocument] from [detail]'s STORED values.
/// Money is formatted (never recomputed) with the order's own currency.
PrintDocument buildOrderReceiptPreview(
  AppLocalizations l10n,
  OrderDetail detail, {
  String? logoUrl,
}) {
  String money(int minor) =>
      MoneyFormatter.formatMinor(minor, detail.currencyCode);
  final lines = <PrintLine>[
    if (_isCancelled(detail))
      PrintLine.title(l10n.ordersReprintCancelledBanner),
    // PRINT-BRANDING-LOGO-001: the CURRENT restaurant logo above the header —
    // only when a (transient, non-persisted) URL is supplied. Absent => the
    // line list is byte-identical to the pre-branding preview.
    if (logoUrl != null && logoUrl.isNotEmpty) PrintLine.headerImage(logoUrl),
    // BIZBOT-REBRAND: a merchant receipt never falls back to the PLATFORM
    // brand.
    // Prefer the real branch/restaurant name; otherwise the neutral generic
    // "Restaurant" label — never "BIZBOT".
    PrintLine.title(detail.branchName ?? l10n.printRestaurantNameFallback),
    PrintLine.center(detail.orderCode),
    if (detail.createdAtLabel != null && detail.createdAtLabel!.isNotEmpty)
      PrintLine.note(detail.createdAtLabel!),
    PrintLine.rule(),
    PrintLine.kv(
      l10n.posOrderTypeLabel,
      _orderTypeLabel(l10n, detail.orderType),
    ),
    if (detail.tableLabel != null && detail.tableLabel!.isNotEmpty)
      PrintLine.kv(l10n.posTableLabel, detail.tableLabel!),
    if (detail.customerName != null && detail.customerName!.isNotEmpty)
      PrintLine.kv(l10n.ordersCustomerLabel, detail.customerName!),
    if (detail.customerPhone != null && detail.customerPhone!.isNotEmpty)
      PrintLine.kv(l10n.customerPhoneReceiptLabel, detail.customerPhone!),
    // POS-ORDERS-AND-PAYMENT-001: the customer receipt omits the cashier/staff
    // name (owner/internal only) — staffName is NOT printed here.
    PrintLine.rule(),
  ];

  for (final item in detail.items) {
    lines.add(
      PrintLine.item(
        '${dashboardCount(item.quantity)} × ${item.name}',
        money(item.lineTotalMinor),
      ),
    );
    for (final mod in item.modifiers) {
      lines.add(
        PrintLine.sub('+ ${mod.optionName}${_timesSuffix(mod.quantity)}'),
      );
    }
    final note = item.notes;
    if (note != null && note.isNotEmpty) {
      lines.add(PrintLine.sub('» $note'));
    }
  }

  lines
    ..add(PrintLine.rule())
    ..add(PrintLine.kv(l10n.ordersSubtotalLabel, money(detail.subtotalMinor)));
  if (detail.discountTotalMinor > 0) {
    lines.add(
      PrintLine.kv(
        l10n.ordersDiscountLabel,
        '-${money(detail.discountTotalMinor)}',
      ),
    );
  }
  if (detail.deliveryFeeMinor case final fee?)
    lines.add(PrintLine.kv(deliveryFeeLabel(l10n), money(fee)));
  if (detail.taxTotalMinor > 0) {
    lines.add(PrintLine.kv(l10n.ordersTaxLabel, money(detail.taxTotalMinor)));
  }
  // POS-ORDERS-AND-PAYMENT-001: a single customer-friendly "Order total".
  lines
    ..add(
      PrintLine.kv(
        l10n.posReceiptOrderTotal,
        money(detail.grandTotalMinor),
        emphasised: true,
      ),
    )
    ..add(PrintLine.rule());

  final pay = detail.completedPayment;
  if (pay != null) {
    if (pay.method == 'cash') {
      // Cash: show "Paid" (tendered) + "Change". The internal receipt number is
      // NOT printed on the customer receipt (stays in stored data).
      final tendered = pay.tenderedMinor > 0
          ? pay.tenderedMinor
          : pay.amountMinor;
      lines.add(PrintLine.kv(l10n.posReceiptPaid, money(tendered)));
      if (pay.changeMinor > 0) {
        lines.add(PrintLine.kv(l10n.posReceiptChange, money(pay.changeMinor)));
      }
    } else {
      lines.add(
        PrintLine.kv(
          _paymentMethodLabel(l10n, pay.method),
          money(pay.amountMinor),
        ),
      );
    }
  } else {
    lines.add(PrintLine.center(l10n.dashboardUnpaid));
  }

  lines
    ..add(PrintLine.rule())
    ..add(PrintLine.note(l10n.posReceiptThankYou));

  return PrintDocument(title: l10n.receiptPreviewTitle, lines: lines);
}

/// Builds a MONEY-FREE kitchen-ticket [PrintDocument] from [detail]. Carries the
/// order code, type/table/customer, the aggregated whole-order kitchen count,
/// and items / modifiers / prep / notes — and NO price, total, tax or payment.
PrintDocument buildOrderKitchenTicketPreview(
  AppLocalizations l10n,
  OrderDetail detail,
) {
  // TABLE-FLOOR-LAYOUT-021 (owner decision 6): the dashboard kitchen preview
  // mirrors the shared composer's dine-in marker — a full-width star band
  // opening and closing a DINE-IN ticket. The cancelled banner (when present)
  // stays the topmost line: a void marker must never be pushed off the top.
  final showCustomer =
      detail.orderType != 'delivery' && detail.deliveryFeeMinor == null;
  final dineIn = detail.orderType == 'dine_in';
  final lines = <PrintLine>[
    if (_isCancelled(detail))
      PrintLine.title(l10n.ordersReprintCancelledBanner),
    if (dineIn) PrintLine.banner(),
    PrintLine.title(detail.orderCode),
    PrintLine.kv(
      l10n.posOrderTypeLabel,
      _orderTypeLabel(l10n, detail.orderType),
    ),
    if (detail.tableLabel != null && detail.tableLabel!.isNotEmpty)
      PrintLine.kv(l10n.posTableLabel, detail.tableLabel!),
    if (showCustomer &&
        detail.customerName != null &&
        detail.customerName!.isNotEmpty)
      PrintLine.kv(l10n.ordersCustomerLabel, detail.customerName!),
    if (showCustomer &&
        detail.customerPhone != null &&
        detail.customerPhone!.isNotEmpty)
      PrintLine.kv(l10n.customerPhoneReceiptLabel, detail.customerPhone!),
  ];

  // The whole-order kitchen count total (KITCHEN-COUNT-001), money-free.
  final counts = aggregateKitchenCounts(detail);
  if (counts.isNotEmpty) {
    lines.add(PrintLine.rule());
    for (final c in counts) {
      lines.add(
        PrintLine.title(
          l10n.kdsMeatTotalLabel(
            dashboardDecimal(formatCountQuantity(c.quantity)),
            c.unit,
          ),
        ),
      );
    }
  }

  lines.add(PrintLine.rule());
  for (final item in detail.items) {
    lines.add(
      PrintLine.item('${dashboardCount(item.quantity)} × ${item.name}', ''),
    );
    for (final mod in item.modifiers) {
      lines.add(
        PrintLine.sub('+ ${mod.optionName}${_timesSuffix(mod.quantity)}'),
      );
    }
    for (final prep in item.prepComponents) {
      final unit = prep.unit;
      final qty = dashboardDecimal(formatCountQuantity(prep.quantity));
      lines.add(
        PrintLine.sub(
          '· ${prep.name} $qty${unit != null && unit.isNotEmpty ? ' $unit' : ''}',
        ),
      );
    }
    final note = item.notes;
    if (note != null && note.isNotEmpty) {
      lines.add(PrintLine.sub('» $note'));
    }
  }

  // TABLE-FLOOR-LAYOUT-021: the closing dine-in star band (last content line).
  if (dineIn) lines.add(PrintLine.banner());

  return PrintDocument(title: l10n.kdsTicketPreviewTitle, lines: lines);
}
