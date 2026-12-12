import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart'
    show runtimeConfigProvider;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/discount.dart';
import '../data/discount_repository.dart';
import '../data/staff_capabilities.dart';
import '../format/cash_input.dart';
import '../format/delivery_copy.dart';
import '../format/money_format.dart';
import '../format/order_action_reason.dart';
import '../format/tax_math.dart';
import '../state/cart_controller.dart';
import '../state/discount_controller.dart';
import '../state/order_sync_controller.dart';
import '../state/pos_offline_state.dart' show blockPosActionWhileOffline;

/// Modal order-level discount entry (RF-117 part C): a FIXED ₪ amount OR a
/// PERCENTAGE, plus an optional reason. On apply it pushes the SERVER-AUTHORITATIVE
/// `order.discount` op (real mode) or applies locally (demo mode) via
/// [DiscountRepository], then updates the confirmed order's total from the
/// RESULT — never a fake local total in real mode. A cashier without the
/// `apply_discount` permission sees an HONEST "ask a manager" message.
///
/// Client-side validation (before any backend call): a positive value,
/// a fixed amount that does not exceed the subtotal, and a
/// percentage of at most 100%. Money is integer minor units throughout — the
/// value is parsed via [parseCashToMinor] (₪ minor units for fixed; basis points
/// for percentage, where "17.5" → 1750 bp). No float.
class DiscountSheet extends ConsumerStatefulWidget {
  const DiscountSheet({
    required this.orderId,
    required this.subtotalMinor,
    required this.taxTotalMinor,
    required this.currencyCode,
    this.expectedRevision,
    this.deliveryFeeMinor,
    super.key,
  });

  /// The submitted order id a real `order.discount` references (empty in demo).
  final String orderId;
  final int subtotalMinor;
  final int taxTotalMinor;
  final int? deliveryFeeMinor;
  final String currencyCode;

  /// The order revision for optimistic concurrency, or null when the client
  /// does not track it (this build does not — see the known-limitation note).
  final int? expectedRevision;

  static Future<void> show(
    BuildContext context, {
    required String orderId,
    required int subtotalMinor,
    required int taxTotalMinor,
    int? deliveryFeeMinor,
    required String currencyCode,
    int? expectedRevision,
  }) {
    // [POS-OFFLINE-OPERATIONS-002] C11 — the discount is a server-authoritative
    // `order.discount` mutation; offline the ONE entry point refuses with the
    // localized reason instead of opening a sheet whose Apply can only fail.
    if (blockPosActionWhileOffline(context)) return Future.value();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DiscountSheet(
        orderId: orderId,
        subtotalMinor: subtotalMinor,
        taxTotalMinor: taxTotalMinor,
        deliveryFeeMinor: deliveryFeeMinor,
        currencyCode: currencyCode,
        expectedRevision: expectedRevision,
      ),
    );
  }

  @override
  ConsumerState<DiscountSheet> createState() => _DiscountSheetState();
}

class _DiscountSheetState extends ConsumerState<DiscountSheet> {
  final TextEditingController _valueController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  DiscountType _type = DiscountType.fixed;
  bool _submitting = false;

  /// The last apply failure message to show inline (permission_denied / failed),
  /// or null when there is none.
  String? _applyError;

  /// POS-OPERATIONS-SYNC-001 (second review correction) — THIS SHEET IS NOW STALE.
  ///
  /// A conflict means the server has told us that the order we are looking at is not
  /// the order it holds. Everything this sheet was built from is therefore wrong: its
  /// `expectedRevision`, its subtotal, its tax. They are `widget` fields — immutable for
  /// the life of the sheet — so a second Apply would send THE SAME STALE REVISION again,
  /// and conflict again, forever. The cashier would tap a button that cannot ever work.
  ///
  /// So on a conflict the sheet retires itself: the authoritative state is fetched, the
  /// conflict is explained, and Apply is REPLACED by Close. A new attempt must be made
  /// from the refreshed order, which reopens this sheet with the new revision and the
  /// new totals. Never an auto-retry: a discount is the cashier's decision, and the
  /// state it was decided against just changed underneath them.
  bool _staleAfterConflict = false;

  @override
  void dispose() {
    _valueController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  /// The parsed value in the op's unit: MINOR UNITS for a fixed amount, BASIS
  /// POINTS for a percentage. Null on empty/malformed input.
  ///
  /// OPS-043 Phase 2 split what used to be one 2-decimal parse:
  ///   * fixed is MONEY, so its decimals come from the currency — at a JPY
  ///     till "5" is 5 minor units, and at a KWD till "5" is 5000;
  ///   * a percentage is NOT money. "17.5" is 1750 basis points in every
  ///     currency on earth, so it keeps an explicit two decimals and must
  ///     never be re-pointed at the currency exponent.
  int? get _parsedValue => _type == DiscountType.percentage
      ? parseCashToMinor(_valueController.text, fractionDigits: 2)
      : parseCashToMinor(
          _valueController.text,
          currencyCode: widget.currencyCode,
        );

  /// The order total this entry WOULD leave, in integer minor units — the same
  /// arithmetic the server performs (`subtotal - discount + tax`, with the discount
  /// clamped to the subtotal). Used only to PREDICT a refusal, never to write:
  /// the applied total is always read back from the server's result.
  int _prospectiveGrandMinor(int value) {
    final raw = _type == DiscountType.fixed
        ? value
        : percentMinor(widget.subtotalMinor, value);
    final discount = raw > widget.subtotalMinor ? widget.subtotalMinor : raw;
    return widget.subtotalMinor - discount + widget.taxTotalMinor;
  }

  /// The client-side validation error key, or null when the entry is valid.
  ///
  /// [caps] are the operator's EFFECTIVE capabilities, or null when UNKNOWN. The
  /// full-comp pre-check fires ONLY when we positively know the right is absent —
  /// unknown capabilities fall through and let the SERVER decide, because blocking
  /// on a failed probe could wrongly stop a manager.
  String? _validate(AppLocalizations l10n, PosStaffCapabilities? caps) {
    final value = _parsedValue;
    if (value == null || value <= 0) return l10n.posDiscountValueInvalid;
    if (_type == DiscountType.percentage && value > 10000) {
      return l10n.posDiscountValueInvalid;
    }
    if (_type == DiscountType.fixed && value > widget.subtotalMinor) {
      return l10n.posDiscountExceedsSubtotal;
    }
    // FULL-COMP-PERMISSION-001 — predict the server's rule rather than guessing at
    // it. The refusal depends on the RESULTING TOTAL, so this checks the computed
    // total and NOT whether a "100%" preset was chosen: a FIXED amount that happens
    // to cover the order is caught by exactly the same test, which is why a
    // percentage-only client gate would have been a hole.
    if (caps != null &&
        !caps.applyFullComp &&
        _prospectiveGrandMinor(value) <= 0) {
      return l10n.posDiscountFullCompDenied;
    }
    return null;
  }

  Future<void> _apply(AppLocalizations l10n, PosStaffCapabilities? caps) async {
    // BELT AND BRACES. The button is already gone once the sheet is stale; this makes
    // it impossible to re-send the rejected revision even by another route.
    if (_submitting || _staleAfterConflict) return;
    final error = _validate(l10n, caps);
    if (error != null) {
      setState(() => _applyError = error);
      return;
    }
    final value = _parsedValue!;
    setState(() {
      _submitting = true;
      _applyError = null;
    });
    final navigator = Navigator.of(context);
    // MONEY-DISCOUNT-TARGET-INTEGRITY-002E: captured BEFORE the await, the same
    // way the navigator above already is. If the sheet is dismissed while the
    // RPC is in flight, `ref` is dead and reading it would throw before the
    // identity guard could run — so the money decision would never be made at
    // all. Holding the notifier lets the guard evaluate and, for a stale
    // response, safely decline. (The refresh below still reads `ref` after the
    // await; that pre-existing disposal hazard is recorded as a residual risk
    // and is not money.)
    final cartController = ref.read(cartControllerProvider.notifier);
    // MONEY-LOCAL-ATOMICITY-003A (Part F): the order-sync controller is captured
    // here too. Both post-await reads used to go through `ref`, and if the
    // cashier dismissed the sheet while the RPC was in flight the widget was
    // disposed — so `ref` threw "Cannot use ref after the widget was disposed"
    // and the refresh never ran. Notifiers outlive this widget; holding them is
    // the same pattern the navigator above already uses.
    final orderSync = ref.read(posOrderSyncControllerProvider.notifier);
    try {
      final result = await ref
          .read(discountRepositoryProvider)
          .applyOrderDiscount(
            orderId: widget.orderId,
            type: _type,
            value: value,
            reason: orderActionReason(_reasonController.text, l10n),
            subtotalMinor: widget.subtotalMinor,
            taxTotalMinor: widget.taxTotalMinor,
            expectedRevision: widget.expectedRevision,
          );
      // SERVER-AUTHORITATIVE (real) / demo-local: reflect the result's discount.
      //
      // MONEY-DISCOUNT-TARGET-INTEGRITY-002E: name the SAME order locally that
      // was just named on the wire. This sheet is opened per RECENT ORDER, so
      // the order it discounts is routinely NOT the one on the confirmation;
      // the local write used to carry no identity at all and landed on whatever
      // was held. The controller now applies it only on an exact match and is
      // a safe no-op otherwise — including when this response arrives after the
      // cashier has moved on to a different confirmation.
      cartController.applyOrderDiscount(
        orderId: widget.orderId,
        discountTotalMinor: result.discountTotalMinor,
      );

      // POS-OPERATIONS-SYNC-001 — THE "STALE 40" FIX.
      //
      // The discount used to update the CART and stop there, so the RECENT-ORDERS
      // entry kept its submit-time total forever: a comped order still read "40",
      // still counted as unpaid, and still offered Take payment. The apply_discount
      // envelope carries the new discount/grand/revision but NOT the status, tax or
      // settlement, so we take the authoritative snapshot rather than assembling a
      // half-truth from the parts we happen to have.
      await orderSync.refreshOrders(<String>[widget.orderId]);
      // The route is only popped while this sheet is still mounted. A dismissed
      // sheet has already gone; popping again would take the screen beneath it.
      if (mounted) navigator.pop();
    } on DiscountException catch (e) {
      // POS-OPERATIONS-SYNC-001 (review correction): a CONFLICT means our picture of
      // this order is stale, so the totals this sheet was computed from are wrong.
      // Fetch the truth BEFORE explaining anything -- a conflict message on top of a
      // stale total explains nothing. It is NEVER auto-retried: the cashier must act
      // again deliberately, against the refreshed state.
      if (e.conflict) {
        await orderSync.refreshOrders(<String>[widget.orderId]);
      }
      if (!mounted) return;
      setState(() {
        _submitting = false;
        // A CONFLICT RETIRES THE SHEET. Apply disappears; it cannot be pressed again
        // with the revision the server has just rejected.
        if (e.conflict) _staleAfterConflict = true;
        // TYPED dispatch on the server's contract — checked most-specific first,
        // because a full-comp refusal is ALSO a permission_denied and would
        // otherwise be flattened into the generic "ask a manager" message, hiding
        // the fact that ordinary discounts are still allowed.
        _applyError = switch (e) {
          DiscountException(fullCompRequired: true) =>
            l10n.posDiscountFullCompDenied,
          DiscountException(exceedsOrderTotal: true) =>
            l10n.posDiscountExceedsOrderTotal,
          DiscountException(conflict: true) => l10n.posOrdersConflictRefreshed,
          DiscountException(permissionDenied: true) =>
            l10n.posDiscountPermissionDenied,
          _ => l10n.posDiscountFailed,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDemo = ref.watch(runtimeConfigProvider).isDemoMode;
    // FULL-COMP-PERMISSION-001: null while loading/unknown. The discount controls
    // stay fully usable in that case — the server remains authoritative.
    final caps = ref.watch(staffCapabilitiesProvider).value;

    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          RestoflowSpacing.lg,
          0,
          RestoflowSpacing.lg,
          RestoflowSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.percent, color: theme.colorScheme.primary),
                const SizedBox(width: RestoflowSpacing.sm),
                Text(
                  l10n.posApplyDiscount,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: RestoflowSpacing.md),
            if (widget.deliveryFeeMinor case final fee?)
              Text(
                l10n.deliveryFixedFee(
                  MoneyFormatter.formatMinor(fee, widget.currencyCode),
                ),
              ),
            // Fixed ₪ amount vs. percentage.
            Wrap(
              spacing: RestoflowSpacing.sm,
              children: [
                ChoiceChip(
                  key: const Key('discount-type-fixed'),
                  label: Text(l10n.posDiscountFixedLabel),
                  selected: _type == DiscountType.fixed,
                  onSelected: _submitting
                      ? null
                      : (_) => setState(() {
                          _type = DiscountType.fixed;
                          _applyError = null;
                        }),
                ),
                ChoiceChip(
                  key: const Key('discount-type-percentage'),
                  label: Text(l10n.posDiscountPercentLabel),
                  selected: _type == DiscountType.percentage,
                  onSelected: _submitting
                      ? null
                      : (_) => setState(() {
                          _type = DiscountType.percentage;
                          _applyError = null;
                        }),
                ),
              ],
            ),
            const SizedBox(height: RestoflowSpacing.md),
            TextField(
              key: const Key('discount-value-field'),
              controller: _valueController,
              enabled: !_submitting && !_staleAfterConflict,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              onChanged: (_) => setState(() => _applyError = null),
              decoration: InputDecoration(
                labelText: l10n.posDiscountValueLabel,
                suffixText: _type == DiscountType.percentage ? '%' : null,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: RestoflowSpacing.sm),
            TextField(
              key: const Key('discount-reason-field'),
              controller: _reasonController,
              enabled: !_submitting && !_staleAfterConflict,
              onChanged: (_) => setState(() => _applyError = null),
              decoration: InputDecoration(
                labelText: l10n.posDiscountReasonLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_applyError != null) ...[
              const SizedBox(height: RestoflowSpacing.sm),
              Row(
                key: const Key('discount-error'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: RestoflowIconSizes.sm,
                    color: RestoflowTone.danger.styleOf(theme).accent,
                  ),
                  const SizedBox(width: RestoflowSpacing.xs),
                  Expanded(
                    child: Text(
                      _applyError!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: RestoflowTone.danger.styleOf(theme).accent,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (isDemo) ...[
              const SizedBox(height: RestoflowSpacing.sm),
              RestoflowNoticeBanner(
                body: l10n.posDiscountDemoNote,
                tone: RestoflowTone.info,
              ),
            ],
            const SizedBox(height: RestoflowSpacing.md),
            SizedBox(
              width: double.infinity,
              child: _staleAfterConflict
                  // STALE. The order moved; this sheet's revision and totals are the
                  // old ones. There is no Apply here to press — the cashier
                  // acknowledges and reopens the discount against the refreshed order,
                  // which is the only entry that can actually succeed.
                  ? FilledButton.icon(
                      key: const Key('discount-conflict-close-button'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.posOrdersConflictClose),
                      style: RestoflowButtonStyles.big(context),
                    )
                  : FilledButton.icon(
                      key: const Key('discount-apply-button'),
                      // NOT disabled when full-comp is denied: the cashier may still
                      // apply ORDINARY discounts, and hiding the action entirely would
                      // punish them for a right they never needed. The entry is judged
                      // on its RESULT, at apply time.
                      onPressed: _submitting ? null : () => _apply(l10n, caps),
                      icon: const Icon(Icons.check),
                      label: Text(l10n.posDiscountApplyAction),
                      style: RestoflowButtonStyles.big(context),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
