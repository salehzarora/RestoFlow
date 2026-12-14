import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../analytics/analytics_labels.dart';
import '../analytics/analytics_range.dart';
import '../analytics/analytics_window.dart';
import '../analytics/dashboard_analytics_scope.dart';
import '../format/money_format.dart';
import '../orders/order_detail_sheet.dart';
import '../state/dashboard_membership_identity.dart';
import '../state/dashboard_providers.dart';
import '../support/support_mode_scope.dart';
import 'overview_contributor_data.dart';

String overviewWindowLabel(
  BuildContext context,
  AnalyticsWindow window, {
  AnalyticsRange? rangeOverride,
}) {
  final l10n = AppLocalizations.of(context);
  final material = MaterialLocalizations.of(context);
  return switch (rangeOverride ?? window.presetRange) {
    AnalyticsRange.today => l10n.dashboardRangeToday,
    AnalyticsRange.yesterday => l10n.dashboardRangeYesterday,
    AnalyticsRange.last7 => l10n.dashboardRangeLast7,
    AnalyticsRange.last30 => l10n.dashboardRangeLast30,
    AnalyticsRange.last60 => l10n.dashboardRangeLast60,
    AnalyticsRange.last90 => l10n.dashboardRangeLast90,
    null =>
      '${material.formatCompactDate(window.startDay!)} – ${material.formatCompactDate(window.endDay!)}',
  };
}

Future<void> showOverviewContributors(
  BuildContext context, {
  required String metric,
  required String title,
  String? filter,
  String? currencyCode,
  AnalyticsWindow? windowOverride,
}) async {
  if (SupportModeScope.of(context)) return;
  final container = ProviderScope.containerOf(context, listen: false);
  final scope = container.read(dashboardAnalyticsScopeProvider);
  final membership = container.read(dashboardMembershipIdentityProvider);
  final selectedWindow = container.read(analyticsWindowProvider);
  final window = windowOverride ?? selectedWindow;
  final isDemo = container.read(runtimeConfigProvider).isDemoMode;
  final transport = isDemo
      ? null
      : container.read(dashboardAuthTransportProvider);
  final demoRepo = isDemo
      ? container.read(ownerReportsRepositoryProvider)
      : null;
  Future<ContributorPage?> load(String? cursor) => loadOverviewPage(
    isDemo: isDemo,
    demoRepository: demoRepo,
    transport: transport,
    scope: scope,
    membershipOrganizationId: membership?.organizationId,
    window: window,
    metric: metric,
    filter: filter,
    cursor: cursor,
    currencyCode: currencyCode,
  );

  await showDialog<void>(
    context: context,
    builder: (_) => UncontrolledProviderScope(
      container: container,
      child: _ContributorDialog(
        title: title,
        metric: metric,
        selectedWindow: selectedWindow,
        window: window,
        scope: scope,
        membership: membership,
        load: load,
      ),
    ),
  );
}

class _ContributorDialog extends ConsumerStatefulWidget {
  const _ContributorDialog({
    required this.title,
    required this.metric,
    required this.selectedWindow,
    required this.window,
    required this.scope,
    required this.membership,
    required this.load,
  });
  final String title;
  final String metric;
  final AnalyticsWindow selectedWindow;
  final AnalyticsWindow window;
  final DashboardAnalyticsScope? scope;
  final DashboardMembershipIdentity? membership;
  final Future<ContributorPage?> Function(String? cursor) load;

  @override
  ConsumerState<_ContributorDialog> createState() => _ContributorDialogState();
}

class _ContributorDialogState extends ConsumerState<_ContributorDialog> {
  final rows = <OverviewContributor>[];
  String? cursor;
  bool loading = true;
  bool failed = false;
  bool unavailable = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await widget.load(cursor);
      if (!mounted) return;
      setState(() {
        unavailable = result == null;
        if (result != null) {
          rows.addAll(result.rows);
          cursor = result.nextCursor;
        }
        loading = false;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          failed = true;
          loading = false;
        });
    }
  }

  void _next() {
    if (loading) return;
    setState(() {
      failed = false;
      loading = true;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final liveScope = ref.watch(dashboardAnalyticsScopeProvider);
    final sameScope =
        liveScope?.transportIdentity == widget.scope?.transportIdentity &&
        ref.watch(dashboardMembershipIdentityProvider) == widget.membership &&
        ref.watch(analyticsWindowProvider) == widget.selectedWindow;
    final window = widget.window;
    final material = MaterialLocalizations.of(context);
    final displayedRange = widget.metric == 'yesterday_so_far'
        ? AnalyticsRange.yesterday
        : window.presetRange;
    var period = overviewWindowLabel(
      context,
      window,
      rangeOverride: displayedRange,
    );
    if (widget.metric.startsWith('prior_')) {
      if (window.isCustom) {
        final duration = Duration(days: window.inclusiveDayCount);
        period = l10n.dashboardRangeCustomSelected(
          material.formatCompactDate(window.startDay!.subtract(duration)),
          material.formatCompactDate(window.endDay!.subtract(duration)),
        );
      } else if (displayedRange == AnalyticsRange.today) {
        period = l10n.dashboardRangeYesterday;
      } else {
        period = l10n.overviewLabelValue(
          l10n.overviewPreviousPeriod,
          dashboardCountsLabel(
            l10n.dashboardRangeCustomDays(window.inclusiveDayCount),
          ),
        );
      }
    }
    final basis = widget.metric == 'average'
        ? l10n.dashboardAverageBasis
        : widget.metric == 'edit_activity'
        ? l10n.overviewByEditDate
        : isPaymentContribution(widget.metric)
        ? l10n.dashboardByPaymentDate
        : l10n.dashboardByOrderDate;
    final branch =
        liveScope?.branchLabel ??
        (liveScope?.branchId == null
            ? l10n.activityLogBranchAll
            : rows.isEmpty
            ? l10n.activityLogFilterBranch
            : rows.first.branchName);
    final reconciled =
        sameScope && rows.isNotEmpty && !loading && !failed && cursor == null
        ? _reconciledValue(l10n)
        : null;
    final size = MediaQuery.sizeOf(context);
    final phone = size.width < 600;
    return Dialog(
      key: const Key('overview-contributors'),
      alignment: phone
          ? Alignment.bottomCenter
          : AlignmentDirectional.centerEnd,
      shape: RoundedRectangleBorder(
        borderRadius: phone
            ? const BorderRadius.vertical(top: Radius.circular(18))
            : BorderRadius.zero,
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      insetPadding: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: phone ? size.width : 360,
          maxWidth: phone ? size.width : 480,
          minHeight: phone ? 0 : size.height,
          maxHeight: phone ? size.height * 0.86 : size.height,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: material.closeButtonLabel,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            if (sameScope)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  l10n.overviewPeriodBranchBasis(period, branch, basis),
                ),
              ),
            if (reconciled != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffe9f4ec),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  reconciled,
                  key: const Key('contributor-reconciled-value'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xff154c39),
                  ),
                ),
              ),
            const Divider(),
            Flexible(
              child: !sameScope || unavailable
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.dashboardRangeUnavailable,
                        textAlign: TextAlign.center,
                      ),
                    )
                  : rows.isEmpty && !failed && !loading
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.dashboardNoDataForRange,
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: rows.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) => OverviewContributorTile(
                        row: rows[i],
                        hideAmount: widget.metric == 'edit_activity',
                      ),
                    ),
            ),
            if (sameScope && loading) const LinearProgressIndicator(),
            if (sameScope && failed)
              Text(l10n.ordersError, textAlign: TextAlign.center),
            if (sameScope && !loading && (failed || cursor != null))
              TextButton(
                onPressed: _next,
                child: Text(failed ? l10n.dashboardRetry : l10n.ordersLoadMore),
              ),
          ],
        ),
      ),
    );
  }

  String _reconciledValue(AppLocalizations l10n) {
    if (const {
      'orders',
      'edit_activity',
      'completed',
      'prior_completed',
      'open',
      'unpaid',
    }.contains(widget.metric)) {
      return dashboardCount(rows.length);
    }
    final sums = <String, int>{};
    for (final row in rows) {
      sums.update(
        row.currencyCode,
        (sum) => sum + row.amountMinor,
        ifAbsent: () => row.amountMinor,
      );
    }
    if (widget.metric == 'average' && sums.length != 1) return '—';
    final money = sums.entries
        .map(
          (entry) => MoneyFormatter.formatMinor(
            widget.metric == 'average'
                ? entry.value ~/ rows.length
                : entry.value,
            entry.key,
          ),
        )
        .join(' · ');
    if (widget.metric == 'item') {
      final quantity = rows.fold<int>(
        0,
        (sum, row) => sum + (row.quantity ?? 0),
      );
      return '×${dashboardCount(quantity)} · $money';
    }
    if (const {
      'branch',
      'channel',
      'order_type',
      'voids',
    }.contains(widget.metric)) {
      return l10n.overviewLabelValue(
        l10n.overviewLabelValue(
          l10n.dashboardOrders,
          dashboardCount(rows.length),
        ),
        money,
      );
    }
    return money;
  }
}

/// A payment may be one of several on the same order. Keep its own timestamp,
/// amount and currency on both the dashboard preview and the full paged list.
class OverviewContributorTile extends ConsumerWidget {
  const OverviewContributorTile({
    required this.row,
    this.hideAmount = false,
    super.key,
  });
  final OverviewContributor row;
  final bool hideAmount;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final when = overviewLocalTimestamp(context, row.occurredAt);
    final description = [
      when,
      row.branchName,
      if (row.editNumber case final number?)
        l10n.kitchenEditChangeNumber(number),
      if (row.method case final method?) paymentMethodLabel(l10n, method),
      if (row.paymentId case final id? when id.length >= 6)
        '#${id.substring(id.length - 6).toUpperCase()}',
      if (row.quantity case final qty?) '×${dashboardCount(qty)}',
    ].join(' · ');
    return ListTile(
      title: Text(row.orderCode, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(description),
      trailing: hideAmount
          ? null
          : Text(
              MoneyFormatter.formatMinor(row.amountMinor, row.currencyCode),
              style: Theme.of(context).textTheme.titleMedium,
            ),
      onTap: () => showOrderDetailById(
        context,
        ref,
        orderId: row.orderId,
        orderCode: row.orderCode,
        detailLoader: row.demoOrder == null
            ? null
            : () async => demoContributorDetail(row),
      ),
    );
  }
}

/// The RPC already resolved this timestamp in the branch's time zone.
String overviewLocalTimestamp(BuildContext context, String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  final material = MaterialLocalizations.of(context);
  return '${material.formatCompactDate(date)} ${material.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
}
