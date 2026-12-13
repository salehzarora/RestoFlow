import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_domain/restoflow_domain.dart' show OrderType;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../format/delivery_copy.dart';
import '../data/order_actions.dart' show PosPendingKind;
import '../data/order_actions_assembly.dart';
import '../data/order_center_view.dart';
import '../data/recent_order.dart';
import '../state/fulfillment_feed.dart';
import '../state/order_sync_controller.dart';
import '../state/recent_orders_controller.dart';
import 'order_detail_preview.dart';
import 'order_status_pills.dart';

/// POS-OPEN-ORDERS-STRIP-011 — the horizontal OPEN-ORDERS strip on the POS
/// main screen: every currently-open order as a compact tappable card between
/// the category deck and the product grid.
///
/// A PRESENTATION layer only, over the one authoritative collection:
///  * membership = `sectionContains(PosOrderSection.open, o)` over
///    `posRecentOrdersControllerProvider` — the exact Orders-center "Open"
///    predicate. The strip never adds, removes or re-sorts rows itself; the
///    controller update + predicate own membership, so a terminal snapshot
///    drops the card on the same rebuild that updates the sheet.
///  * actions = the SAME [PosOrderActionsAssembly] verdicts the Orders sheet
///    renders; tapping a card opens the exact existing
///    [OrderDetailPreview.show] surface with them.
///  * freshness = local writes repaint instantly (provider state); REMOTE
///    changes arrive event-driven through the branch-hint bridge
///    (pos_orders_realtime_bridge.dart: RF-058 private broadcast hint →
///    targeted authoritative refresh — never raw rows), which feeds the same
///    collection this strip watches. While the menu is in the foreground,
///    the periodic pull also discovers the first order after a missed hint.
///
/// The strip hides completely when no order is open.
class OpenOrdersStrip extends ConsumerStatefulWidget {
  const OpenOrdersStrip({super.key, this.compact = false});

  /// Denser band for the tightest supported viewports (compactLandscape):
  /// the strip must not make 1024x600 unusable.
  final bool compact;

  @override
  ConsumerState<OpenOrdersStrip> createState() => _OpenOrdersStripState();
}

/// How often the ELAPSED text re-renders. Text-only: the tick never touches
/// the network or the orders provider. Null (the default, and every test)
/// disables the timer — `main.dart` sets one minute for the real app, the
/// same injection pattern as `posSyncPollIntervalProvider`, so
/// `pumpAndSettle` can never hang on it.
final posOpenOrdersElapsedTickProvider = Provider<Duration?>((ref) => null);

class _OpenOrdersStripState extends ConsumerState<OpenOrdersStrip>
    with WidgetsBindingObserver {
  Timer? _elapsedTick;

  /// Holds one registration for the foreground menu, even with zero orders.
  PosOrderSyncController? _sync;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      _setForeground(
        lifecycle == null || lifecycle == AppLifecycleState.resumed,
      );
    });
    final tick = ref.read(posOpenOrdersElapsedTickProvider);
    if (tick != null) {
      _elapsedTick = Timer.periodic(tick, (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _setForeground(state == AppLifecycleState.resumed);
  }

  void _setForeground(bool foreground) {
    if (foreground == (_sync != null)) return;
    if (foreground) {
      // The lifecycle owner does the immediate pull on startup and resume.
      final sync = ref.read(posOrderSyncControllerProvider.notifier);
      sync.addVisibleConsumer(syncImmediately: false);
      _sync = sync;
    } else {
      _sync?.removeVisibleConsumer();
      _sync = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _elapsedTick?.cancel();
    _sync?.removeVisibleConsumer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final orders = ref.watch(posRecentOrdersControllerProvider);
    // The canonical Open predicate over the ALREADY newest-first collection —
    // membership and order both belong to the controller, never to the strip.
    final open = [
      for (final o in orders)
        if (sectionContains(PosOrderSection.open, o)) o,
    ];
    if (open.isEmpty) return const SizedBox.shrink();

    final names = ref.watch(posOpenOrderCustomerNamesProvider);
    final assembly = PosOrderActionsAssembly.watch(ref, orders);
    final now = ref.watch(posSyncClockProvider)();
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final height = (widget.compact ? 74.0 : 90.0) * textScale.clamp(1.0, 2.5);

    return SizedBox(
      key: const Key('open-orders-strip'),
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsetsDirectional.fromSTEB(
          RestoflowSpacing.lg,
          widget.compact ? 6 : RestoflowSpacing.sm,
          RestoflowSpacing.lg,
          0,
        ),
        itemCount: open.length,
        separatorBuilder: (_, _) => const SizedBox(width: RestoflowSpacing.sm),
        itemBuilder: (context, i) {
          final order = open[i];
          return _OpenOrderCard(
            order: order,
            cancelling:
                assembly.pendingFor(order) == PosPendingKind.cancellation,
            customerName: (names[order.orderId] ?? order.order?.customerName)
                ?.trim(),
            l10n: l10n,
            now: now,
            compact: widget.compact,
            onTap: () => OrderDetailPreview.show(
              context,
              order: order,
              actions: assembly.resolveFor(order),
            ),
          );
        },
      ),
    );
  }
}

/// The strip's soft URGENCY tint — deliberately strip-local and DISTINCT from
/// the canonical [orderStatusTone] pill mapping (which other surfaces pin):
/// here red means "the kitchen has not accepted yet", yellow "being prepared",
/// green "ready/collected". Soft semantic CONTAINERS only — never the
/// saturated accents, and never color alone (the card always carries the
/// status text + icon).
///
/// ORDER-EDIT-001E: a `served` order whose round is still active is not
/// collected — the kitchen is working on it again, so it tints like
/// "being prepared" (its label reads "In kitchen", STATE_MACHINES §1).
RestoflowTone posOpenOrderStripTone(
  String? status, {
  bool hasActiveRound = false,
}) => switch (status) {
  'served' when hasActiveRound => RestoflowTone.warning,
  'submitted' => RestoflowTone.danger,
  'accepted' || 'preparing' => RestoflowTone.warning,
  'ready' || 'served' => RestoflowTone.success,
  // Null (offline-submitted, not yet confirmed) and unknown tokens stay
  // NEUTRAL: nothing was refused, nothing is known — the pending affordance
  // says so in words.
  _ => RestoflowTone.neutral,
};

/// Compact localized elapsed-open label. Clock skew (a snapshot stamped ahead
/// of this device's clock) clamps to "now" rather than counting negative.
String posOpenOrderElapsedLabel(
  AppLocalizations l10n,
  DateTime now,
  DateTime openedAt,
) {
  final elapsed = now.difference(openedAt);
  if (elapsed.inMinutes < 1) return l10n.posOpenOrdersElapsedNow;
  if (elapsed.inMinutes < 60) {
    return l10n.posOpenOrdersElapsedMinutes(elapsed.inMinutes);
  }
  return l10n.posOpenOrdersElapsedHoursMinutes(
    elapsed.inHours,
    elapsed.inMinutes % 60,
  );
}

class _OpenOrderCard extends ConsumerWidget {
  const _OpenOrderCard({
    required this.order,
    required this.customerName,
    required this.cancelling,
    required this.l10n,
    required this.now,
    required this.compact,
    required this.onTap,
  });

  final PosRecentOrder order;
  final String? customerName;
  final bool cancelling;
  final AppLocalizations l10n;
  final DateTime now;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final status = visibleOrderStatus(ref, order, cancelling: cancelling);
    // ORDER-EDIT-001E: the snapshot's live-round flag (STATE_MACHINES §1).
    final activeRound = order.hasActiveRound;
    final tone = posOpenOrderStripTone(
      status,
      hasActiveRound: activeRound,
    ).styleOf(theme);
    final statusLabel = status == null
        ? l10n.posOfflineAwaitingSync
        : orderStatusLabelFor(
            l10n,
            status,
            order.orderType,
            delivery: order.deliveryFeeMinor != null,
            hasActiveRound: activeRound,
          );
    final statusIcon = status == null
        ? Icons.sync
        : orderStatusIcon(status, hasActiveRound: activeRound);
    final elapsed = posOpenOrderElapsedLabel(l10n, now, order.sortAt);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final tableLabel = order.tableLabel?.trim();
    final table = order.deliveryFeeMinor != null
        ? l10n.deliveryLabel
        : tableLabel == null || tableLabel.isEmpty
        ? null
        : '${l10n.posTableLabel} $tableLabel';
    final hasName = customerName?.isNotEmpty == true;
    final primary = hasName
        ? customerName!
        : table ??
              switch (order.orderType) {
                OrderType.dineIn => l10n.posOrderTypeDineIn,
                OrderType.takeaway => l10n.posOrderTypeTakeaway,
                null => '',
              };
    final metaStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: compact ? 12 : 13,
      color: kRestoflowInk2,
    );

    return Semantics(
      button: true,
      label: [
        order.orderNumber,
        if (primary.isNotEmpty) primary,
        if (hasName && table != null) table,
        statusLabel,
        elapsed,
      ].join(', '),
      child: Material(
        color: tone.container,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: Key('open-strip-order-${order.orderNumber}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: (compact ? 164.0 : 184.0) * textScale.clamp(1.0, 1.5),
            padding: EdgeInsetsDirectional.fromSTEB(
              RestoflowSpacing.md,
              compact ? 6 : 8,
              RestoflowSpacing.md,
              compact ? 6 : 8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tone.accent.withValues(alpha: 0.22)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        order.orderNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: compact ? 12.5 : 13.5,
                          color: kRestoflowInk,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // The elapsed label yields rather than overflowing: long
                    // localized hour forms (he) scale down inside a bounded
                    // box, the number always keeps its space.
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 84),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          elapsed,
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: compact ? 10 : 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (primary.isNotEmpty)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          primary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: hasName
                              ? metaStyle?.copyWith(fontWeight: FontWeight.w600)
                              : metaStyle,
                        ),
                      ),
                      if (hasName && table != null) ...[
                        const SizedBox(width: 4),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth:
                                (compact ? 60.0 : 72.0) *
                                textScale.clamp(1.0, 1.5),
                          ),
                          child: Text(
                            table,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: metaStyle,
                          ),
                        ),
                      ],
                    ],
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      statusIcon,
                      size: compact ? 12 : 14,
                      color: tone.accent,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        statusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: compact ? 10.5 : 11.5,
                          fontWeight: FontWeight.w700,
                          color: tone.onContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
