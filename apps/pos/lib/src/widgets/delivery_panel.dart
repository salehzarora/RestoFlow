import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_printing/restoflow_printing.dart'
    show BridgeSubmitOutcome, formatReceiptCustomerPhone;

import '../data/online_order_inbox.dart';
import '../format/delivery_copy.dart';
import '../format/money_format.dart';
import '../print/native_print_bridges.dart';
import '../print/print_document.dart';
import '../state/receipt_print_controller.dart' show ReceiptReadiness;
import 'pos_contact.dart';

/// This document is only built on explicit request to the receipt printer.
/// Never attach the address to kitchen dispatch, print history or order cache.
PrintDocument buildDriverHandoff(
  AppLocalizations l10n,
  PosDeliveryDetail detail,
  String orderCode,
  String currency,
) {
  if (!detail.canHandoff) throw StateError('Delivery unavailable');
  final delivery = detail.delivery;
  return PrintDocument(
    title: l10n.deliveryDriver,
    lines: [
      PrintLine.title(l10n.deliveryDriver),
      PrintLine.subtitle(l10n.posReceiptOrderHeading(orderCode)),
      PrintLine.center(detail.customerName),
      PrintLine.center(formatReceiptCustomerPhone(detail.customerPhone)),
      PrintLine.rule(),
      PrintLine.center(delivery.zoneName),
      PrintLine.note(delivery.address),
      if (delivery.instructions case final instructions?) ...[
        PrintLine.center(l10n.deliveryNotes),
        PrintLine.note(instructions),
      ],
      PrintLine.rule(),
      PrintLine.kv(
        l10n.deliveryFee,
        MoneyFormatter.formatMinor(detail.feeMinor, currency),
      ),
      PrintLine.note(l10n.deliveryTaxInclusive),
      PrintLine.kv(
        l10n.posGrandTotal,
        MoneyFormatter.formatMinor(detail.grandTotalMinor, currency),
      ),
      if (detail.paymentStatus == 'paid')
        PrintLine.center(l10n.posPaidChip)
      else
        PrintLine.kv(
          l10n.deliveryCollect,
          MoneyFormatter.formatMinor(detail.grandTotalMinor, currency),
          emphasised: true,
        ),
    ],
  );
}

/// Receives a new key on every device/PIN scope change. The protected record
/// lives only in this visible panel and is discarded on backgrounding.
class DeliveryPanel extends ConsumerStatefulWidget {
  const DeliveryPanel({
    super.key,
    required this.repository,
    required this.orderId,
    required this.orderCode,
    required this.currency,
    this.managePhase = true,
  });
  final PosDeliveryRepository repository;
  final String orderId;
  final String orderCode;
  final String currency;
  final bool managePhase;

  @override
  ConsumerState<DeliveryPanel> createState() => _DeliveryPanelState();
}

enum _Confirmation { update, updateAndContact }

class _DeliveryPanelState extends ConsumerState<DeliveryPanel>
    with WidgetsBindingObserver {
  PosDeliveryDetail? _detail;
  String? _printStatus;
  int _generation = 0;
  bool _busy = false;
  bool _active = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_read());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _active = true;
      unawaited(_read());
    } else {
      _refreshTimer?.cancel();
      _generation++;
      setState(() {
        _active = false;
        _detail = null;
        _printStatus = null;
        _busy = false;
      });
    }
  }

  bool _current(int token) =>
      mounted &&
      _active &&
      token == _generation &&
      identical(
        widget.repository,
        ref.read(onlineOrderInboxRepositoryProvider),
      );

  bool _canContact(PosDeliveryDetail detail) =>
      detail.orderId == widget.orderId &&
      detail.delivery.address.isNotEmpty &&
      (detail.paymentStatus != 'not_chargeable' ||
          detail.grandTotalMinor == 0) &&
      (detail.delivery.nextPhases.isNotEmpty ||
          (detail.delivery.phase == 'out_for_delivery' &&
              (detail.reminderRemaining ?? Duration.zero) > Duration.zero));

  Future<void> _contact(
    PosDeliveryDetail detail, {
    bool dispatched = false,
  }) async {
    if (_busy ||
        !_current(_generation) ||
        !identical(detail, _detail) ||
        !_canContact(detail) ||
        ModalRoute.of(context)?.isCurrent != true)
      return;
    if (dispatched &&
        (detail.delivery.phase != 'out_for_delivery' ||
            !ref.read(posWhatsAppEnabledProvider)))
      return;
    await showPosContact(
      context,
      ref,
      orderId: widget.orderId,
      orderCode: widget.orderCode,
      notice: dispatched ? ContactNotice.dispatched : ContactNotice.general,
    );
  }

  Future<void> _read({String? next, bool handoff = false}) async {
    if (_busy || !_active) return;
    _refreshTimer?.cancel();
    final token = ++_generation;
    var notify = false;
    setState(() {
      _busy = true;
      _printStatus = null;
      // Never leave a dispatched address on screen while its refresh or a
      // second handoff print waits on the network.
      if (_detail?.delivery.phase == 'out_for_delivery') _detail = null;
    });
    try {
      if (next != null) {
        final l10n = AppLocalizations.of(context);
        void finish(BuildContext dialog, [_Confirmation? result]) {
          if (ModalRoute.of(dialog)?.isCurrent == true) {
            Navigator.pop(dialog, result);
          }
        }

        final confirmed = await showDialog<_Confirmation>(
          context: context,
          builder: (context) => Consumer(
            builder: (context, ref, _) => AlertDialog(
              title: Text(l10n.deliveryLabel),
              content: Text(l10n.deliveryConfirm(next)),
              actions: [
                TextButton(
                  onPressed: () => finish(context),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
                FilledButton(
                  onPressed: () => finish(context, _Confirmation.update),
                  child: Text(MaterialLocalizations.of(context).okButtonLabel),
                ),
                if (next == 'out_for_delivery' && contactWhatsAppAvailable(ref))
                  OutlinedButton.icon(
                    key: const Key('delivery-confirm-whatsapp'),
                    icon: const Icon(Icons.chat_outlined),
                    label: Text(contactWhatsAppLabel(context, confirm: true)),
                    onPressed: () =>
                        finish(context, _Confirmation.updateAndContact),
                  ),
              ],
            ),
          ),
        );
        if (confirmed == null || !_current(token)) return;
        notify = confirmed == _Confirmation.updateAndContact;
      }
      final requestAge = Stopwatch()..start();
      final detail = next == null
          ? await widget.repository.getDelivery(widget.orderId)
          : await widget.repository.advanceDelivery(_detail!, next);
      if (!_current(token)) return;
      if (detail.delivery.phase == 'out_for_delivery' &&
          detail.reminderRemaining != null &&
          detail.delivery.address.isNotEmpty) {
        final left = detail.reminderRemaining! - requestAge.elapsed;
        if (left <= Duration.zero) {
          _detail = null;
          return;
        }
        _refreshTimer = Timer(left, () {
          if (!_current(token)) return;
          setState(() => _detail = null);
          if (!_busy) unawaited(_read());
        });
      }
      _detail = detail;
      if (handoff && detail.canHandoff) {
        if (!mounted) return;
        final message = await _print(
          AppLocalizations.of(context),
          detail,
          token,
        );
        if (_current(token)) _printStatus = message;
      }
    } catch (_) {
      // A competing cashier, an expired session or an interrupted response all
      // require a fresh authorized read. Never replay a transition or print.
      if (_current(token)) _detail = null;
    } finally {
      if (_current(token)) {
        setState(() => _busy = false);
        // Only while this panel is visible, learn about kitchen readiness or
        // a handoff on the other till. A terminal read clears private fields.
        if (_detail?.delivery.nextPhases.isNotEmpty == true) {
          _refreshTimer = Timer(const Duration(seconds: 15), () {
            if (_current(token)) unawaited(_read());
          });
        }
      }
    }
    // Keep draft failures independent of the already committed transition.
    if (notify && _current(token) && _detail != null) {
      await _contact(_detail!, dispatched: true);
    }
  }

  Future<String> _print(
    AppLocalizations l10n,
    PosDeliveryDetail detail,
    int token,
  ) async {
    try {
      final readiness = await ref.read(posReceiptReadinessResolverProvider)();
      if (!_current(token) || readiness == ReceiptReadiness.loadFailed)
        return l10n.printStatusFailed;
      if (readiness != ReceiptReadiness.configured)
        return l10n.printStatusNotConfigured;
      final bridge = await ref.read(posActivePrintBridgeReadyProvider.future);
      if (!_current(token) || !identical(_detail, detail) || bridge == null)
        return l10n.printStatusNotConfigured;
      final result = await bridge.submit(
        buildDriverHandoff(l10n, detail, widget.orderCode, widget.currency),
      );
      return switch (result.outcome) {
        BridgeSubmitOutcome.sentToPrinter => l10n.printStatusSentToPrinter,
        BridgeSubmitOutcome.accepted => l10n.printStatusPrepared,
        BridgeSubmitOutcome.failed => l10n.printStatusFailed,
      };
    } catch (_) {
      return l10n.printStatusFailed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final detail = _detail;
    final hasWhatsApp = contactWhatsAppAvailable(ref);
    final canContact = !_busy && detail != null && _canContact(detail);
    if (!_active) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.delivery_dining),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    detail == null
                        ? l10n.deliveryLabel
                        : l10n.deliveryPhase(detail.delivery.phase),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: l10n.deliveryRefresh,
                  onPressed: _busy ? null : _read,
                ),
              ],
            ),
            if (_busy && detail == null) const LinearProgressIndicator(),
            if (detail != null) ...[
              Text(detail.customerName),
              SelectableText(
                formatReceiptCustomerPhone(detail.customerPhone),
                key: const Key('delivery-contact-phone'),
                textDirection: TextDirection.ltr,
                onTap: canContact ? () => _contact(detail) : null,
                style: canContact
                    ? TextStyle(
                        color: theme.colorScheme.primary,
                        decoration: TextDecoration.underline,
                      )
                    : null,
              ),
              const Divider(),
              Text(detail.delivery.zoneName, style: theme.textTheme.titleSmall),
              if (detail.delivery.address.isNotEmpty)
                SelectableText(detail.delivery.address),
              if (detail.delivery.instructions case final instructions?) ...[
                const SizedBox(height: 6),
                Text(l10n.deliveryNotes, style: theme.textTheme.titleSmall),
                Text(instructions),
              ],
              if (detail.paymentStatus != 'not_chargeable' ||
                  detail.grandTotalMinor == 0)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (widget.managePhase)
                      for (final phase in detail.delivery.nextPhases)
                        if (phase != 'failed')
                          FilledButton(
                            onPressed: _busy ? null : () => _read(next: phase),
                            child: Text(l10n.deliveryPhase(phase)),
                          )
                        else
                          TextButton(
                            onPressed: _busy ? null : () => _read(next: phase),
                            child: Text(
                              l10n.deliveryPhase(phase),
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                    if (detail.canHandoff)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.print),
                        label: Text(l10n.deliveryDriver),
                        onPressed: _busy ? null : () => _read(handoff: true),
                      ),
                    if (widget.managePhase &&
                        hasWhatsApp &&
                        canContact &&
                        detail.delivery.phase == 'out_for_delivery')
                      OutlinedButton.icon(
                        key: const Key('delivery-whatsapp'),
                        icon: const Icon(Icons.chat_outlined),
                        label: Text(contactWhatsAppLabel(context)),
                        onPressed: () => _contact(detail, dispatched: true),
                      ),
                  ],
                ),
              if (_printStatus case final status?) Text(status),
            ] else if (!_busy)
              Text(l10n.deliveryLoadingError),
          ],
        ),
      ),
    );
  }
}
