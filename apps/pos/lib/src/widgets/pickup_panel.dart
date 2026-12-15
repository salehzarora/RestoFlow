import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/online_order_inbox.dart';
import '../format/delivery_copy.dart';
import '../format/fulfillment_copy.dart';
import '../state/fulfillment_feed.dart';
import '../state/online_order_inbox_controller.dart';
import 'pos_contact.dart';

/// The kitchen and cashier can both mark a web pickup ready. The same live
/// feed drives the inbox and this preview, independently of the balance.
class PickupPanel extends ConsumerWidget {
  const PickupPanel({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(onlineOrderInboxIdentityProvider) == null) {
      return const SizedBox.shrink();
    }
    final repo = ref.watch(onlineOrderInboxRepositoryProvider);
    if (repo is! FulfillmentRepository) return const SizedBox.shrink();
    final feed = ref.watch(
      fulfillmentFeedProvider(repo as FulfillmentRepository),
    );
    final row = feed.pickupFor(orderId);
    if (!feed.active) return const SizedBox.shrink();
    if (row == null) {
      // A local takeaway has no web status. Offer a read-only retry only
      // when a confirmed update for this order lost its reply.
      if (feed.uncertainId == orderId && feed.readFailed) {
        final l = AppLocalizations.of(context);
        return TextButton.icon(
          onPressed: feed.refresh,
          icon: const Icon(Icons.refresh),
          label: Text(l.acceptedError),
        );
      }
      return const SizedBox.shrink();
    }
    return _PickupAction(
      // The action stays mounted across its own successful phase change.
      // Changing order or cashier always discards it.
      key: ValueKey((feed, orderId)),
      feed: feed,
      row: row,
    );
  }
}

class _PickupAction extends ConsumerStatefulWidget {
  const _PickupAction({super.key, required this.feed, required this.row});
  final FulfillmentFeed feed;
  final FulfillmentOrder row;

  @override
  ConsumerState<_PickupAction> createState() => _PickupActionState();
}

class _PickupActionState extends ConsumerState<_PickupAction> {
  bool _confirm = false;

  @override
  void didUpdateWidget(_PickupAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.row.phase != widget.row.phase) _confirm = false;
  }

  Future<void> _contact() async {
    final feed = widget.feed;
    final row = feed.pickupFor(widget.row.orderId);
    if (row == null ||
        row.phase != 'ready' ||
        !feed.active ||
        feed.busy ||
        feed.uncertainId == row.orderId ||
        ModalRoute.of(context)?.isCurrent != true ||
        !ref.read(posWhatsAppEnabledProvider))
      return;
    await showPosContact(
      context,
      ref,
      orderId: row.orderId,
      orderCode: row.orderNumber,
      notice: ContactNotice.ready,
    );
  }

  Future<void> _advance({bool notify = false}) async {
    final feed = widget.feed;
    if (!_confirm || !feed.active || feed.busy) return;
    setState(() => _confirm = false);
    final confirmed = await feed.advance(widget.row);
    if (notify && confirmed && mounted) await _contact();
  }

  @override
  Widget build(BuildContext context) {
    final feed = widget.feed;
    final row = widget.row;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ready = row.phase == 'ready';
    final canContact =
        contactWhatsAppAvailable(ref) && feed.uncertainId != row.orderId;
    final status = ready ? l.readyForPickup : l.deliveryPhase(row.phase);
    final next = ready ? l.pickedUp : l.readyForPickup;
    return Card(
      key: const Key('preview-web-pickup'),
      margin: const EdgeInsets.only(bottom: 12),
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.storefront_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l.storePickup} · $status',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: l.posOnlineInboxRefresh,
                  icon: const Icon(Icons.refresh),
                  onPressed: feed.busy ? null : feed.refresh,
                ),
              ],
            ),
            if (feed.uncertainId == row.orderId)
              Text(
                l.recheckPhase,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            if (_confirm) Text(l.fulfillmentConfirmation(next)),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.icon(
                  key: Key(
                    _confirm
                        ? 'preview-pickup-confirm'
                        : 'preview-pickup-advance',
                  ),
                  icon: Icon(
                    _confirm
                        ? Icons.check
                        : ready
                        ? Icons.shopping_bag_outlined
                        : Icons.task_alt,
                  ),
                  label: Text(_confirm ? l.confirmStatus : next),
                  onPressed: feed.busy
                      ? null
                      : _confirm
                      ? _advance
                      : () => setState(() => _confirm = true),
                ),
                if (canContact && (ready ? !_confirm : _confirm))
                  OutlinedButton.icon(
                    key: Key(
                      ready
                          ? 'preview-pickup-whatsapp'
                          : 'preview-pickup-confirm-whatsapp',
                    ),
                    onPressed: feed.busy
                        ? null
                        : ready
                        ? _contact
                        : () => _advance(notify: true),
                    icon: const Icon(Icons.chat_outlined),
                    label: Text(contactWhatsAppLabel(context, confirm: !ready)),
                  ),
                if (_confirm)
                  TextButton(
                    key: const Key('preview-pickup-cancel'),
                    onPressed: () => setState(() => _confirm = false),
                    child: Text(
                      MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
