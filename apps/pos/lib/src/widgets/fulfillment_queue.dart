import 'dart:async';
import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import '../data/online_order_inbox.dart';
import '../format/delivery_copy.dart';
import '../format/fulfillment_copy.dart';
import '../format/money_format.dart';
import 'delivery_panel.dart';

/// Mounted only on the accepted tab. No order, phone or address is cached here
/// outside the current authenticated session. A failed mutation is read back,
/// never retried automatically.
class FulfillmentQueue extends StatefulWidget {
  const FulfillmentQueue({
    super.key,
    required this.repository,
    required this.refresh,
  });
  final FulfillmentRepository repository;
  final int refresh;
  @override
  State<FulfillmentQueue> createState() => _QueueState();
}

class _QueueState extends State<FulfillmentQueue> with WidgetsBindingObserver {
  List<FulfillmentOrder>? _rows;
  bool _active = true, _busy = false, _readFailed = false, _uncertain = false;
  String? _expanded;
  (String, String)? _confirm;
  int _epoch = 0;
  Timer? _refresh, _expiry;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _active =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    unawaited(_load());
  }

  @override
  void didUpdateWidget(FulfillmentQueue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _clear();
      unawaited(_load());
    } else if (oldWidget.refresh != widget.refresh) {
      unawaited(_load());
    }
  }

  void _clear() {
    _epoch++;
    _expiry?.cancel();
    _refresh?.cancel();
    _rows = null;
    _confirm = null;
    _expanded = null;
    _busy = false;
    _readFailed = false;
    _uncertain = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    setState(() {
      _active = state == AppLifecycleState.resumed;
      _clear();
    });
    if (_active) unawaited(_load());
  }

  @override
  void dispose() {
    _clear();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Deadlines are relative to database time. Slow network responses must not
  // renew a reminder or extend how long driver details can be opened.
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
    setState(() {
      _rows = visible;
      if (!visible.any((o) => o.orderId == _expanded)) _expanded = null;
      if (!visible.any((o) => (o.orderId, o.phase) == _confirm))
        _confirm = null;
    });
    if (nearest != null) {
      final cutoff = age + nearest;
      _expiry = Timer(nearest, () {
        if (mounted && _active) _show(visible, elapsed, cutoff);
      });
    }
  }

  Future<void> _load([FulfillmentOrder? change]) async {
    if (_busy || !_active) return;
    _refresh?.cancel();
    final token = ++_epoch;
    bool current() => mounted && _active && token == _epoch;
    setState(() {
      _busy = true;
      _readFailed = false;
      if (change != null) {
        _confirm = null;
        _uncertain = false;
        _expanded = null;
      }
    });
    final repo = widget.repository;
    try {
      if (change != null) {
        try {
          await repo
              .advanceAccepted(change)
              .timeout(const Duration(seconds: 15));
        } catch (_) {
          if (!current()) return;
          _uncertain = true;
        }
        if (!current()) return;
      }
      final elapsed = Stopwatch()..start();
      final fetched = await repo.acceptedOrders().timeout(
        const Duration(seconds: 12),
      );
      if (current()) _show(fetched, elapsed);
    } catch (_) {
      if (!current()) return;
      _expiry?.cancel();
      _rows = null;
      _readFailed = true;
      _confirm = null;
      _expanded = null;
    } finally {
      if (current()) {
        setState(() => _busy = false);
        _refresh = Timer(const Duration(seconds: 12), () {
          if (current()) unawaited(_load());
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_active) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final rows = _rows;
    if (_readFailed || rows == null || rows.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_busy && rows == null)
                const CircularProgressIndicator()
              else ...[
                Icon(
                  _readFailed
                      ? Icons.cloud_off_outlined
                      : Icons.task_alt_outlined,
                  size: 38,
                ),
                if (_uncertain)
                  Text(l.recheckPhase, textAlign: TextAlign.center),
                Text(
                  _readFailed ? l.acceptedError : l.noAccepted,
                  textAlign: TextAlign.center,
                ),
                TextButton.icon(
                  onPressed: _busy ? null : () => _load(),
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
          child: _busy ? const LinearProgressIndicator() : null,
        ),
        if (_uncertain)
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
                          child: Text('$next · ${l.independentPayment}'),
                        ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (!reminder) ...[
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
                              onPressed: _busy
                                  ? null
                                  : () {
                                      if (confirm) {
                                        unawaited(_load(row));
                                      } else {
                                        setState(
                                          () => _confirm = (id, row.phase),
                                        );
                                      }
                                    },
                            ),
                            if (confirm)
                              TextButton(
                                onPressed: () =>
                                    setState(() => _confirm = null),
                                child: Text(
                                  MaterialLocalizations.of(
                                    context,
                                  ).cancelButtonLabel,
                                ),
                              ),
                          ],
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
