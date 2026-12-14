import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/online_order_inbox.dart';
import '../format/delivery_copy.dart';
import '../format/fulfillment_copy.dart';
import '../format/money_format.dart';
import '../state/fulfillment_feed.dart';
import 'delivery_panel.dart';
import 'pos_contact.dart';

/// Keep selection local to the tab. Counts and actions share a single
/// authenticated read with the inbox header and the order preview.
class FulfillmentQueue extends ConsumerStatefulWidget {
  const FulfillmentQueue({super.key, required this.repository});
  final FulfillmentRepository repository;
  @override
  ConsumerState<FulfillmentQueue> createState() => _QueueState();
}

class _QueueState extends ConsumerState<FulfillmentQueue> {
  String? _expanded;
  (String, String)? _confirm;

  Future<void> _contact(FulfillmentFeed feed, FulfillmentOrder order) async {
    if (!feed.active ||
        feed.busy ||
        feed.uncertainId == order.orderId ||
        ModalRoute.of(context)?.isCurrent != true ||
        !identical(
          feed,
          ref.read(fulfillmentFeedProvider(widget.repository)),
        ) ||
        !ref.read(posWhatsAppEnabledProvider))
      return;
    final current = feed.rows
        ?.where(
          (row) =>
              row.orderId == order.orderId &&
              row.delivery == order.delivery &&
              row.phase == (order.delivery ? 'out_for_delivery' : 'ready'),
        )
        .firstOrNull;
    if (current == null) return;
    await showPosContact(
      context,
      ref,
      orderId: current.orderId,
      orderCode: current.orderNumber,
      notice: current.delivery ? ContactNotice.dispatched : ContactNotice.ready,
    );
  }

  Future<void> _advance(
    FulfillmentFeed feed,
    FulfillmentOrder row, {
    bool notify = false,
  }) async {
    if (_confirm != (row.orderId, row.phase) || !feed.active || feed.busy)
      return;
    setState(() {
      _confirm = null;
      _expanded = null;
    });
    final confirmed = await feed.advance(row);
    if (notify && confirmed && mounted) await _contact(feed, row);
  }

  @override
  void didUpdateWidget(FulfillmentQueue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _expanded = null;
      _confirm = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = fulfillmentFeedProvider(widget.repository);
    final feed = ref.watch(provider);
    final hasWhatsApp = contactWhatsAppAvailable(ref);
    ref.listen(provider, (_, value) {
      final rows = value.rows;
      if (rows == null || !rows.any((o) => o.orderId == _expanded)) {
        _expanded = null;
      }
      if (rows == null || !rows.any((o) => (o.orderId, o.phase) == _confirm)) {
        _confirm = null;
      }
    });
    if (!feed.active) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final rows = feed.rows;
    if (feed.readFailed || rows == null || rows.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (feed.busy && rows == null)
                const CircularProgressIndicator()
              else ...[
                Icon(
                  feed.readFailed
                      ? Icons.cloud_off_outlined
                      : Icons.task_alt_outlined,
                  size: 38,
                ),
                if (feed.uncertainId != null)
                  Text(l.recheckPhase, textAlign: TextAlign.center),
                Text(
                  feed.readFailed ? l.acceptedError : l.noAccepted,
                  textAlign: TextAlign.center,
                ),
                TextButton.icon(
                  onPressed: feed.busy ? null : feed.refresh,
                  icon: const Icon(Icons.refresh),
                  label: Text(l.posOnlineInboxRefresh),
                ),
              ],
            ],
          ),
        ),
      );
    }
    final repo = widget.repository;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 4,
          child: feed.busy ? const LinearProgressIndicator() : null,
        ),
        if (feed.uncertainId != null)
          Text(
            l.recheckPhase,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final row = rows[index];
              final id = row.orderId;
              final reminder = row.phase == 'out_for_delivery';
              final ready = row.phase == 'ready';
              final phase = reminder
                  ? l.dispatched
                  : ready && !row.delivery
                  ? l.readyForPickup
                  : l.deliveryPhase(row.phase);
              final next = ready
                  ? (row.delivery ? l.dispatched : l.pickedUp)
                  : (row.delivery
                        ? l.deliveryPhase('ready')
                        : l.readyForPickup);
              final confirm = _confirm == (id, row.phase);
              final offerNotice = confirm
                  ? (row.delivery
                        ? row.next == 'out_for_delivery'
                        : row.next == 'ready')
                  : (row.delivery ? reminder : ready);
              final theme = Theme.of(context);
              final colors = theme.colorScheme;
              final accent = reminder
                  ? (theme.brightness == Brightness.dark
                        ? Colors.orange.shade200
                        : Colors.orange.shade900)
                  : colors.primary;
              final time = TimeOfDay.fromDateTime(
                row.acceptedAt.toLocal(),
              ).format(context);
              final payment = row.grandTotalMinor == 0
                  ? l.posTableOrderNotChargeable
                  : row.paymentStatus == 'paid'
                  ? l.posPaidChip
                  : l.posUnpaidChip;
              final money = MoneyFormatter.formatMinor(
                row.grandTotalMinor,
                'ILS',
              );
              return Card(
                key: ValueKey('accepted-$id'),
                color: reminder
                    ? Color.alphaBlend(
                        Colors.orange.withValues(alpha: .16),
                        colors.surface,
                      )
                    : colors.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: reminder ? Colors.orange : colors.outlineVariant,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            row.delivery
                                ? Icons.delivery_dining
                                : Icons.storefront_outlined,
                            color: accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              row.customerName,
                              style: theme.textTheme.titleLarge,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            row.orderNumber,
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(row.delivery ? l.deliveryLabel : l.storePickup),
                          Text(time),
                          Text(
                            phase,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: accent,
                            ),
                          ),
                          Text(
                            '$payment · $money',
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                      if (reminder)
                        Text(
                          l.departureNotice,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: accent,
                          ),
                        ),
                      if (confirm)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(l.fulfillmentConfirmation(next)),
                        ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (!reminder)
                            FilledButton.icon(
                              key: ValueKey('advance-$id'),
                              icon: Icon(
                                confirm
                                    ? Icons.check
                                    : ready && row.delivery
                                    ? Icons.delivery_dining
                                    : Icons.task_alt,
                              ),
                              label: Text(confirm ? l.confirmStatus : next),
                              onPressed: feed.busy
                                  ? null
                                  : confirm
                                  ? () => _advance(feed, row)
                                  : () => setState(
                                      () => _confirm = (id, row.phase),
                                    ),
                            ),
                          if (hasWhatsApp &&
                              offerNotice &&
                              feed.uncertainId != id)
                            OutlinedButton.icon(
                              key: ValueKey(
                                confirm
                                    ? 'confirm-whatsapp-$id'
                                    : 'whatsapp-$id',
                              ),
                              onPressed: feed.busy
                                  ? null
                                  : confirm
                                  ? () => _advance(feed, row, notify: true)
                                  : () => _contact(feed, row),
                              icon: const Icon(Icons.chat_outlined),
                              label: Text(
                                contactWhatsAppLabel(context, confirm: confirm),
                              ),
                            ),
                          if (confirm)
                            TextButton(
                              onPressed: () => setState(() => _confirm = null),
                              child: Text(
                                MaterialLocalizations.of(
                                  context,
                                ).cancelButtonLabel,
                              ),
                            ),
                          if (row.delivery && repo is PosDeliveryRepository)
                            TextButton.icon(
                              icon: Icon(
                                _expanded == id
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                              ),
                              label: Text(l.deliveryAddress),
                              onPressed: () => setState(
                                () => _expanded = _expanded == id ? null : id,
                              ),
                            ),
                        ],
                      ),
                      if (_expanded == id &&
                          row.delivery &&
                          repo is PosDeliveryRepository)
                        DeliveryPanel(
                          key: ValueKey((id, row.phase)),
                          repository: repo as PosDeliveryRepository,
                          orderId: id,
                          orderCode: row.orderNumber,
                          currency: 'ILS',
                          managePhase: false,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
