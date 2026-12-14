import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_domain/restoflow_domain.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_printing/restoflow_printing.dart'
    show formatReceiptCustomerPhone;

import 'package:restoflow_feature_auth/restoflow_feature_auth.dart'
    show runtimeConfigProvider;

import '../format/delivery_copy.dart';
import '../data/payment.dart';
import '../format/money_format.dart';
import '../format/order_note_copy.dart';
import '../format/payment_method_label.dart';
import '../format/pos_numbers.dart';
import '../print/print_document.dart';
import '../print/print_service.dart';
import '../print/receipt_logo_asset.dart';
import '../state/pos_printer_assignments.dart' show posRestaurantNameProvider;
import '../state/pos_receipt_logo.dart' show posReceiptLogoAssetProvider;
import '../state/submitted_order_view.dart';

/// A browser-style RECEIPT print preview (RF-118): a narrow "paper" receipt over
/// the paid order ([SubmittedOrderView] + [CashPayment]), shown in a dialog with
/// Close + Print (browser) actions. This is a print PREVIEW — the Print button
/// triggers the browser's print on web (no-op elsewhere). Not a hardware printer.
class ReceiptPrintPreview extends ConsumerWidget {
  const ReceiptPrintPreview({
    required this.order,
    required this.payment,
    super.key,
  });

  final SubmittedOrderView order;
  final CashPayment payment;

  static Future<void> show(
    BuildContext context, {
    required SubmittedOrderView order,
    required CashPayment payment,
  }) => showDialog<void>(
    context: context,
    builder: (_) => ReceiptPrintPreview(order: order, payment: payment),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final currency = payment.currencyCode;
    final dineIn = order.orderType == OrderType.dineIn;
    // Mode-honest: the demo restaurant name / demo + provisional notes belong
    // to demo mode only — a REAL receipt shows the true server receipt number.
    final isDemo = ref.watch(runtimeConfigProvider).isDemoMode;
    // PRINT-LAYOUT-001B: the on-screen brand mirrors the printed hero — the demo
    // name in demo mode, else the real device restaurant name, else a localized
    // generic word (never a hardcoded placeholder).
    final realName = ref.watch(posRestaurantNameProvider)?.trim();
    final brandName = isDemo
        ? l10n.receiptDemoRestaurantName
        : (realName != null && realName.isNotEmpty
              ? realName
              : l10n.printRestaurantNameFallback);
    // PRINT-BRANDING-LOGO-001: the resolved logo asset (null => text-only). A
    // decode failure in the on-screen preview falls back to nothing (never a
    // crash) via the Image errorBuilder below.
    final logoAsset = ref.watch(posReceiptLogoAssetProvider);
    final typeLabel = dineIn
        ? l10n.posOrderTypeDineIn
        : order.deliveryFeeMinor != null
        ? l10n.deliveryLabel
        : l10n.posOrderTypeTakeaway;

    return Dialog(
      key: const Key('receipt-print-preview'),
      insetPadding: const EdgeInsets.all(RestoflowSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PreviewHeader(title: l10n.receiptPreviewTitle),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(RestoflowSpacing.lg),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Container(
                      padding: const EdgeInsets.all(RestoflowSpacing.lg),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(RestoflowRadii.sm),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // PRINT-BRANDING-LOGO-001: the centered logo above the
                          // brand. A decode failure renders nothing (text-only).
                          if (logoAsset != null) ...[
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 96,
                                ),
                                child: Image.memory(
                                  logoAsset.sourceBytes,
                                  key: const Key('receipt-preview-logo'),
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                            const SizedBox(height: RestoflowSpacing.sm),
                          ],
                          // No letterSpacing: tracking breaks Arabic glyph
                          // joining under the ar default locale (D-014).
                          Center(
                            child: Text(
                              brandName,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: RestoflowSpacing.xs),
                          Center(
                            child: RestoflowStatusPill(
                              label: l10n.posPaidChip,
                              tone: RestoflowTone.success,
                              icon: Icons.check_circle,
                            ),
                          ),
                          const SizedBox(height: RestoflowSpacing.sm),
                          const _Rule(),
                          // PRINT-LAYOUT-001: the big, customer-facing ORDER
                          // NUMBER is the hero; the internal receipt number is
                          // no longer shown to the customer.
                          Center(
                            child: Text(
                              l10n.posReceiptOrderHeading(order.orderNumber),
                              key: const Key('preview-order-heading'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const _Rule(),
                          // Grouped service details, centered.
                          _Centered(text: typeLabel),
                          if (dineIn && order.tableLabel != null)
                            _Centered(
                              text: '${l10n.posTableLabel} ${order.tableLabel}',
                            ),
                          // ORDER-CUSTOMER-001: the optional customer name.
                          if (order.customerName case final customer?)
                            _Centered(
                              text:
                                  '${l10n.customerNameReceiptLabel}: $customer',
                            ),
                          // POS-CUSTOMER-PHONE-DINEIN-CLOSE-001 (Finding 5): the
                          // optional phone, directly BELOW the name and BEFORE the
                          // time — the SAME order the printed receipt uses. Absent
                          // => no line and no empty label/gap. The trimmed display
                          // form is shown verbatim; `_Centered` (no letterSpacing,
                          // locale-directional Text) renders the +/digits/spaces/
                          // hyphens/parens correctly under ar/he RTL, exactly like
                          // the customer-name line above.
                          if (order.customerPhone case final phone?)
                            _Centered(
                              text:
                                  '${l10n.customerPhoneReceiptLabel}: ${formatReceiptCustomerPhone(phone)}',
                            ),
                          _Centered(
                            text: _formatReceiptTimestamp(payment.paidAt),
                          ),
                          const _Rule(),
                          for (final line in order.printOrderedLines) ...[
                            _ItemLine(
                              label: '${posCount(line.quantity)}× ${line.name}',
                              value: MoneyFormatter.formatMinor(
                                line.lineTotalMinor,
                                line.currencyCode,
                              ),
                            ),
                            // Snapshots arrive pre-formatted ('name ×N').
                            for (final modifier in line.modifiers)
                              _ItemLine(label: '  + $modifier', value: ''),
                            if (line.note != null)
                              _ItemLine(
                                label:
                                    '  ${l10n.posItemNoteLabel}: ${line.note}',
                                value: '',
                              ),
                          ],
                          if (order.orderNote?.trim() case final note?
                              when note.isNotEmpty) ...[
                            const _Rule(),
                            _Centered(text: l10n.receiptOrderNote(note)),
                          ],
                          const _Rule(),
                          // RF-117: subtotal/discount/tax breakout when present.
                          if (order.deliveryFeeMinor != null ||
                              order.discountTotalMinor > 0 ||
                              order.taxTotalMinor > 0) ...[
                            _Line(
                              label: l10n.posCartSubtotal,
                              value: MoneyFormatter.formatMinor(
                                order.subtotalMinor,
                                currency,
                              ),
                            ),
                            if (order.discountTotalMinor > 0)
                              _Line(
                                label: l10n.posDiscountLabel,
                                value: MoneyFormatter.formatSignedDeltaMinor(
                                  -order.discountTotalMinor,
                                  currency,
                                ),
                              ),
                            if (order.deliveryFeeMinor case final fee?)
                              _Line(
                                label: l10n.deliveryFee,
                                value: MoneyFormatter.formatMinor(
                                  fee,
                                  currency,
                                ),
                                valueKey: const Key('preview-delivery-fee'),
                              ),
                            if (order.deliveryFeeMinor != null)
                              Text(l10n.deliveryTaxInclusive),
                            if (order.taxTotalMinor > 0)
                              _Line(
                                label: taxLineLabel(l10n, order.taxRateBp),
                                value: MoneyFormatter.formatMinor(
                                  order.taxTotalMinor,
                                  currency,
                                ),
                              ),
                          ],
                          _Line(
                            label: l10n.posReceiptOrderTotal,
                            value: MoneyFormatter.formatMinor(
                              order.grandTotalMinor,
                              currency,
                            ),
                            emphasised: true,
                            valueKey: const Key('preview-total'),
                          ),
                          if (payment.method.isCash) ...[
                            _Line(
                              label: l10n.posReceiptPaid,
                              value: MoneyFormatter.formatMinor(
                                payment.tenderedMinor,
                                currency,
                              ),
                              valueKey: const Key('preview-cash'),
                            ),
                            _Line(
                              label: l10n.posReceiptChange,
                              value: MoneyFormatter.formatMinor(
                                payment.changeMinor,
                                currency,
                              ),
                              valueKey: const Key('preview-change'),
                            ),
                          ],
                          const _Rule(),
                          _Line(
                            label: l10n.posPaymentMethodLabel,
                            value: paymentMethodLabel(l10n, payment.method),
                          ),
                          const SizedBox(height: RestoflowSpacing.sm),
                          // PRINT-LAYOUT-001: a short thank-you footer.
                          Center(
                            child: Text(
                              l10n.posReceiptThankYou,
                              key: const Key('preview-thank-you'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            l10n.posReceiptPoweredBy,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: RestoflowSpacing.sm),
                          // TABLET-UX-001 (E): only demo mode carries its
                          // provisional/demo caveats. A real receipt no longer
                          // shows a stale "printer not connected" note here —
                          // the honest print result lives on the receipt card's
                          // status line, not in this browser-print preview.
                          if (isDemo) ...[
                            Center(
                              child: Text(
                                l10n.posReceiptProvisionalNote,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Center(
                              child: Text(
                                l10n.posReceiptDemoNote,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            _PreviewActions(
              l10n: l10n,
              onPrint: () => ref
                  .read(printServiceProvider)
                  .printDocument(
                    buildReceiptDocument(
                      l10n,
                      order,
                      payment,
                      isDemo: isDemo,
                      restaurantName: ref.read(posRestaurantNameProvider),
                      branding: ref.read(posReceiptLogoAssetProvider),
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Builds the ISOLATED print document for a paid receipt (RF-118). The printed
/// page contains ONLY these lines — never the POS menu/app behind the modal.
/// DEFERRED-PAYMENT-RECEIPTS-001: which customer document is being produced.
///
/// Both kinds share ONE builder body — branding, restaurant details, order
/// number, service details, customer, items, modifiers, quantities, item prices,
/// discount/tax and the money formatting are identical. Only the payment-only
/// rows differ, and they are suppressed by [ReceiptDocumentKind.unpaidBill].
enum ReceiptDocumentKind {
  /// The normal PAID receipt. Unchanged output.
  paidReceipt,

  /// A customer-facing bill for an order that has NOT been paid yet.
  unpaidBill,
}

/// The PAID customer receipt. Signature and output unchanged — every existing
/// caller keeps working and the printed bytes are the same.
PrintDocument buildReceiptDocument(
  AppLocalizations l10n,
  SubmittedOrderView order,
  CashPayment payment, {
  bool isDemo = true,
  String? restaurantName,
  ReceiptLogoAsset? branding,
}) => _buildCustomerDocument(
  l10n,
  order,
  payment,
  kind: ReceiptDocumentKind.paidReceipt,
  isDemo: isDemo,
  restaurantName: restaurantName,
  branding: branding,
);

/// The UNPAID customer bill — the same document WITHOUT any payment content.
///
/// There is deliberately no [CashPayment] parameter: an unpaid order has no
/// payment, and inventing one to satisfy the paid builder would print a document
/// claiming money had been taken. Every payment-only row is suppressed rather
/// than filled with a placeholder.
/// [POS-OFFLINE-RECONNECT-PAYMENT-PREBILL-001 Pass C] [isLocalReference] marks a
/// bill rendered from THIS DEVICE's stored snapshot rather than the
/// authoritative server detail (the offline case). It adds a note under the
/// order number saying the code is a local reference and the order has not synced
/// yet — so the printed paper never lets a customer or an owner mistake a local
/// code for a server order number. It is the ONLY new parameter, it is
/// bill-only, and it defaults to false, so [buildReceiptDocument] and every paid
/// receipt are byte-identical to before.
PrintDocument buildBillDocument(
  AppLocalizations l10n,
  SubmittedOrderView order, {
  bool isDemo = true,
  String? restaurantName,
  ReceiptLogoAsset? branding,
  bool isLocalReference = false,
}) => _buildCustomerDocument(
  l10n,
  order,
  null,
  kind: ReceiptDocumentKind.unpaidBill,
  isDemo: isDemo,
  restaurantName: restaurantName,
  branding: branding,
  isLocalReference: isLocalReference,
);

PrintDocument _buildCustomerDocument(
  AppLocalizations l10n,
  SubmittedOrderView order,
  CashPayment? payment, {
  required ReceiptDocumentKind kind,
  bool isDemo = true,
  String? restaurantName,
  ReceiptLogoAsset? branding,
  bool isLocalReference = false,
}) {
  final paid = kind == ReceiptDocumentKind.paidReceipt && payment != null;
  // Pass C: only an UNPAID bill can be a local reference. A paid receipt exists
  // because a payment was recorded, so there is nothing local about it — and
  // this guard makes the paid output structurally unreachable from the new flag.
  final localReference = isLocalReference && !paid;
  // An unpaid bill has no payment to take the currency from; the order snapshot
  // carries the same currency the payment would have.
  final currency = payment?.currencyCode ?? order.currencyCode;
  final dineIn = order.orderType == OrderType.dineIn;
  // PRINT-LAYOUT-001B: the brand HERO is the restaurant name — the demo name in
  // demo mode, else the real name threaded from the paired-device context (DATA,
  // offline-safe). When it is absent (an unconfigured device) a localized
  // generic brand word stands in, never a hardcoded placeholder.
  final realName = isDemo
      ? l10n.receiptDemoRestaurantName
      : restaurantName?.trim();
  final brandName = (realName != null && realName.isNotEmpty)
      ? realName
      : l10n.printRestaurantNameFallback;
  // MENU-ORDER-001: items in the canonical menu-configured print order (the
  // shared getter), so the cashier receipt matches the POS kitchen ticket + KDS.
  final items = order.printOrderedLines;
  // Built into a local (not an inline `title:` literal) so the RF-020
  // no-hardcoded-strings guard isn't tripped by this l10n-interpolated value.
  final docTitle = '${l10n.receiptPreviewTitle} ${order.orderNumber}';
  return PrintDocument(
    title: docTitle,
    lines: <PrintLine>[
      // PRINT-BRANDING-LOGO-001: the centered restaurant logo ABOVE the brand
      // title — inserted ONLY when a resolved asset is supplied. When absent,
      // the line list below is byte-for-byte identical to the pre-branding
      // receipt (no placeholder, no spacing change).
      if (branding != null) PrintLine.headerImage(branding),
      // Header — restaurant-name brand HERO, a secondary "Receipt" label, then
      // a PAID chip.
      PrintLine.title(brandName),
      // A BILL is never titled "Receipt" and never carries the Paid chip — those
      // two lines are the whole difference in the header.
      if (paid) ...[
        PrintLine.center(l10n.posReceiptTitle),
        PrintLine.center(l10n.posPaidChip),
      ] else
        PrintLine.center(l10n.receiptUnpaidBillLabel),
      PrintLine.rule(),
      // The customer-facing ORDER NUMBER — a prominent secondary identifier
      // below the brand (not the hero). PRINT-LAYOUT-001: the INTERNAL receipt
      // number (payment.receiptNumber) is intentionally NOT printed on the
      // customer receipt; it stays in the data for reporting/support, unchanged.
      PrintLine.subtitle(l10n.posReceiptOrderHeading(order.orderNumber)),
      // Pass C: an OFFLINE pre-bill prints the LOCAL code — the only code that
      // exists for an order the server has never numbered — and says so, rather
      // than fabricating a server order number or silently passing a local one
      // off as authoritative.
      if (localReference) ...[
        PrintLine.note(l10n.receiptLocalReferenceNote),
        PrintLine.note(l10n.receiptOrderNotSyncedNote),
      ],
      PrintLine.rule(),
      // Service details grouped + centered: type, table, customer, date/time.
      PrintLine.center(
        dineIn
            ? l10n.posOrderTypeDineIn
            : order.deliveryFeeMinor != null
            ? l10n.deliveryLabel
            : l10n.posOrderTypeTakeaway,
      ),
      if (dineIn && order.tableLabel != null)
        PrintLine.center('${l10n.posTableLabel} ${order.tableLabel}'),
      // ORDER-CUSTOMER-001: the OPTIONAL customer name, clear near the top.
      if (order.customerName case final customer?)
        PrintLine.center('${l10n.customerNameReceiptLabel}: $customer'),
      // POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: the OPTIONAL phone, directly BELOW the
      // name. Absent => nothing printed (byte-identical receipt). Money-free header
      // text; the whole document is rasterized for ar/he downstream so the digits +
      // leading `+` render correctly.
      if (order.customerPhone case final phone?)
        PrintLine.center(
          '${l10n.customerPhoneReceiptLabel}: ${formatReceiptCustomerPhone(phone)}',
        ),
      // The paid timestamp MEANS payment completion, so a bill omits it rather
      // than substituting some other time that could be read as a payment.
      if (paid) PrintLine.center(_formatReceiptTimestamp(payment.paidAt)),
      PrintLine.rule(),
      // Items — quantity + name at the larger item size, line total on the
      // right; modifiers and the note indented underneath. A blank spacer before
      // each item after the first so items don't run together.
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) PrintLine.spacer(),
        PrintLine.item(
          '${posCount(items[i].quantity)} × ${items[i].name}',
          MoneyFormatter.formatMinor(
            items[i].lineTotalMinor,
            items[i].currencyCode,
          ),
        ),
        // Modifier snapshots arrive pre-formatted ('name ×N' for quantities).
        for (final modifier in items[i].modifiers) PrintLine.sub('+ $modifier'),
        if (items[i].note != null)
          PrintLine.sub('${l10n.posItemNoteLabel}: ${items[i].note}'),
      ],
      if (order.orderNote?.trim() case final note? when note.isNotEmpty) ...[
        PrintLine.rule(),
        PrintLine.note(l10n.receiptOrderNote(note)),
      ],
      PrintLine.rule(),
      // Totals — money/tax formatting is UNCHANGED (MoneyFormatter); the TOTAL
      // is emphasised so it reads stronger than the other money rows.
      // RF-117: subtotal/discount/tax breakout only when there's a discount or
      // tax; otherwise the single Total line keeps the plain receipt unchanged.
      if (order.deliveryFeeMinor != null ||
          order.discountTotalMinor > 0 ||
          order.taxTotalMinor > 0) ...[
        PrintLine.kv(
          l10n.posCartSubtotal,
          MoneyFormatter.formatMinor(order.subtotalMinor, currency),
        ),
        if (order.discountTotalMinor > 0)
          PrintLine.kv(
            l10n.posDiscountLabel,
            MoneyFormatter.formatSignedDeltaMinor(
              -order.discountTotalMinor,
              currency,
            ),
          ),
        if (order.deliveryFeeMinor case final fee?) ...[
          PrintLine.kv(
            l10n.deliveryFee,
            MoneyFormatter.formatMinor(fee, currency),
          ),
          PrintLine.note(l10n.deliveryTaxInclusive),
        ],
        if (order.taxTotalMinor > 0)
          PrintLine.kv(
            taxLineLabel(l10n, order.taxRateBp),
            MoneyFormatter.formatMinor(order.taxTotalMinor, currency),
          ),
      ],
      // POS-ORDERS-AND-PAYMENT-001: customer-friendly money summary — a single
      // "Order total" (no confusing subtotal/total duplication when they match),
      // then "Paid" (cash tendered) and "Change" for cash. The subtotal/discount/
      // tax breakout above still appears only when a discount or tax is present.
      PrintLine.kv(
        paid ? l10n.posReceiptOrderTotal : l10n.receiptAmountDueLabel,
        MoneyFormatter.formatMinor(order.grandTotalMinor, currency),
        emphasised: true,
      ),
      // PAYMENT-ONLY ROWS. A bill omits tender, change and the payment method
      // outright — never a zero, a dash or a fabricated tender.
      if (paid) ...[
        if (payment.method.isCash) ...[
          PrintLine.kv(
            l10n.posReceiptPaid,
            MoneyFormatter.formatMinor(payment.tenderedMinor, currency),
          ),
          PrintLine.kv(
            l10n.posReceiptChange,
            MoneyFormatter.formatMinor(payment.changeMinor, currency),
          ),
        ],
        PrintLine.rule(),
        PrintLine.kv(
          l10n.posPaymentMethodLabel,
          paymentMethodLabel(l10n, payment.method),
        ),
      ],
      // Footer — a short thank-you, then (demo only) the mode notes.
      PrintLine.center(l10n.posReceiptThankYou),
      PrintLine.center(l10n.posReceiptPoweredBy),
      // TABLET-UX-001 (E): a printer-status message must NEVER be baked into the
      // printed receipt — it would print "printing not connected" ON the paper
      // even when the print succeeded. Printer status is UI-only feedback now.
      if (isDemo) ...[
        PrintLine.note(l10n.posReceiptProvisionalNote),
        PrintLine.note(l10n.posReceiptDemoNote),
      ],
    ],
  );
}

/// 015: LOCAL exactly once. This ONE formatter feeds both the on-screen print
/// preview and the printed receipt line, so leaving it on UTC while fixing the
/// receipt preview would have made the two disagree by the same offset.
String _formatReceiptTimestamp(DateTime dt) {
  final local = dt.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}

/// Shared preview header (title + close icon).
class _PreviewHeader extends StatelessWidget {
  const _PreviewHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        RestoflowSpacing.lg,
        RestoflowSpacing.sm,
        RestoflowSpacing.sm,
        RestoflowSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(Icons.print_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: RestoflowSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            key: const Key('preview-close-icon'),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            tooltip: MaterialLocalizations.of(context).closeButtonLabel,
          ),
        ],
      ),
    );
  }
}

/// Shared preview footer: an honest browser-print hint + Close / Print actions.
class _PreviewActions extends StatelessWidget {
  const _PreviewActions({required this.l10n, required this.onPrint});

  final AppLocalizations l10n;
  final VoidCallback onPrint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(RestoflowSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.printPreviewHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: RestoflowSpacing.sm),
          TextButton(
            key: const Key('preview-close-button'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.printPreviewClose),
          ),
          const SizedBox(width: RestoflowSpacing.xs),
          FilledButton.icon(
            key: const Key('preview-print-button'),
            onPressed: onPrint,
            icon: const Icon(Icons.print, size: 18),
            label: Text(l10n.printPreviewPrint),
          ),
        ],
      ),
    );
  }
}

/// PRINT-LAYOUT-001: a centered, grouped service-detail line (type / table /
/// customer / date-time) for the receipt header.
class _Centered extends StatelessWidget {
  const _Centered({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium,
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    this.emphasised = false,
    this.valueKey,
  });

  final String label;
  final String value;
  final bool emphasised;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasised
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)
        : theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: RestoflowSpacing.sm),
          Text(value, key: valueKey, style: style),
        ],
      ),
    );
  }
}

class _ItemLine extends StatelessWidget {
  const _ItemLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: RestoflowSpacing.sm),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: RestoflowSpacing.sm),
      child: DottedRule(),
    );
  }
}

/// A simple dotted horizontal rule for the receipt "paper".
class DottedRule extends StatelessWidget {
  const DottedRule({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.outlineVariant;
    return LayoutBuilder(
      builder: (context, constraints) {
        const dash = 3.0;
        const gap = 3.0;
        final count = (constraints.maxWidth / (dash + gap)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List<Widget>.generate(
            count < 1 ? 1 : count,
            (_) => SizedBox(
              width: dash,
              height: 1,
              child: ColoredBox(color: color),
            ),
          ),
        );
      },
    );
  }
}
