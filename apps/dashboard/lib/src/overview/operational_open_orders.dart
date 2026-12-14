import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/active_orders_models.dart';
import '../data/order_history_models.dart';
import '../data/real_active_orders_repository.dart';
import '../orders/active_orders_screen.dart' show activeAgeText;
import '../state/active_orders_providers.dart';
import '../state/analytics_branch_providers.dart';
import '../state/order_history_providers.dart';
import '../state/dashboard_providers.dart'
    show dashboardRefreshControllerProvider;
import 'operational_connection_stub.dart'
    if (dart.library.js_interop) 'operational_connection_web.dart';

final operationalOpenQueryProvider = Provider<ActiveOrdersQuery>(
  (ref) => ActiveOrdersQuery(
    queue: ActiveOrderQueue.allActive,
    sort: ActiveOrdersSort.oldest,
    branch: ref.watch(resolvedLiveAnalyticsBranchProvider),
  ),
  dependencies: [resolvedLiveAnalyticsBranchProvider],
);

final operationalOpenOrdersProvider =
    StateNotifierProvider.autoDispose<
      ActiveOrdersController,
      ActiveOrdersState
    >(
      (ref) {
        final repository = ref.watch(activeOrdersRepositoryProvider);
        return ActiveOrdersController(
          repository is RealActiveOrdersRepository
              ? repository.summaryOnly
              : repository,
          ref.watch(operationalOpenQueryProvider),
          ref.watch(activeOrdersClockProvider),
          null,
          loadInitially: operationalOnline,
        );
      },
      dependencies: [
        activeOrdersRepositoryProvider,
        operationalOpenQueryProvider,
      ],
    );

class OperationalOpenOrdersCard extends ConsumerStatefulWidget {
  const OperationalOpenOrdersCard({
    required this.onOpen,
    this.compact = false,
    super.key,
  });
  final bool compact;
  final VoidCallback onOpen;

  @override
  ConsumerState<OperationalOpenOrdersCard> createState() =>
      _OperationalOpenOrdersState();
}

class _OperationalOpenOrdersState
    extends ConsumerState<OperationalOpenOrdersCard>
    with WidgetsBindingObserver {
  Timer? _timer;
  late final void Function() _stopNetwork;
  bool _online = operationalOnline;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    _visible =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    _stopNetwork = listenOperationalConnection((value) {
      if (!mounted || _online == value) return;
      setState(() => _online = value);
      _schedule(refresh: value);
    });
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed == _visible) return;
    _visible = resumed;
    _schedule(refresh: resumed);
  }

  void _schedule({bool refresh = false}) {
    _timer?.cancel();
    if (!_visible || !_online) return;
    if (refresh)
      unawaited(ref.read(operationalOpenOrdersProvider.notifier).refresh());
    final cadence = ref.read(activeOrdersPollIntervalProvider);
    if (cadence != null) {
      _timer = Timer.periodic(
        cadence,
        (_) => unawaited(
          ref.read(operationalOpenOrdersProvider.notifier).refresh(),
        ),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _stopNetwork();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(dashboardRefreshControllerProvider, (previous, refreshing) {
      if (previous == true && !refreshing && _online && _visible) {
        unawaited(ref.read(operationalOpenOrdersProvider.notifier).refresh());
      }
    });
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(operationalOpenOrdersProvider);
    final snapshot = state.snapshot;
    final age = snapshot == null || snapshot.rows.isEmpty
        ? null
        : activeAgeText(
            l10n,
            openMinutes(
              snapshot.rows.first,
              ref.watch(activeOrdersClockProvider)(),
            ),
          );
    final updated = state.lastUpdated?.toLocal();
    final material = MaterialLocalizations.of(context);
    final stamp = updated == null
        ? null
        : '${material.formatShortDate(updated)} ${material.formatTimeOfDay(TimeOfDay.fromDateTime(updated))}';
    void openOrders() {
      ref.read(activeOrdersQueryProvider.notifier).state = ref.read(
        operationalOpenQueryProvider,
      );
      ref.read(ordersInitialTabProvider.notifier).state = OrdersTab.active;
      widget.onOpen();
    }

    if (widget.compact) {
      final problem = !_online
          ? l10n.offlineBootTitle
          : state.error != null
          ? l10n.ordersErrorHint
          : state.refreshError
          ? l10n.ordersActiveRefreshFailed
          : null;
      final details = [
        l10n.overviewOpenNow,
        if (age != null) l10n.overviewOldestOpen(age),
        if (stamp != null) l10n.ordersActiveLastUpdated(stamp),
        ?problem,
      ].join('\n');
      return Tooltip(
        message: details,
        child: TextButton.icon(
          key: const Key('overview-open-now'),
          style: TextButton.styleFrom(
            foregroundColor: problem == null
                ? const Color(0xFF275D4D)
                : theme.colorScheme.error,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: const Size(44, 44),
          ),
          icon: Icon(
            problem == null ? Icons.receipt_long_outlined : Icons.info_outline,
            size: 17,
          ),
          onPressed: openOrders,
          label: Text(
            snapshot == null
                ? l10n.overviewOpenNow
                : l10n.overviewLabelValue(
                    l10n.overviewOpenNow,
                    dashboardCount(snapshot.summary.total),
                  ),
          ),
        ),
      );
    }
    return Card(
      key: const Key('overview-open-now'),
      child: ListTile(
        leading: const Icon(Icons.receipt_long_outlined),
        title: Text(l10n.overviewOpenNow),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (snapshot != null)
              Text(
                dashboardCount(snapshot.summary.total),
                style: theme.textTheme.headlineSmall,
              ),
            if (age != null) Text(l10n.overviewOldestOpen(age)),
            if (stamp != null) Text(l10n.ordersActiveLastUpdated(stamp)),
            if (!_online)
              Text(l10n.offlineBootTitle)
            else if (state.error != null)
              Text(l10n.ordersErrorHint)
            else if (state.refreshError)
              Text(l10n.ordersActiveRefreshFailed)
            else if (state.loading)
              const RestoflowSkeleton(width: 52, height: 18),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l10n.adminRetry,
              icon: const Icon(Icons.refresh),
              onPressed: !_online || state.refreshing || state.loading
                  ? null
                  : () => ref
                        .read(operationalOpenOrdersProvider.notifier)
                        .refresh(),
            ),
            const Icon(Icons.arrow_forward_ios, size: 18),
          ],
        ),
        onTap: openOrders,
      ),
    );
  }
}
