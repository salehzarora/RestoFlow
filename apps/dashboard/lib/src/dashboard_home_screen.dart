import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_currency/restoflow_currency.dart'
    show currencySelectorLabel;
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'analytics/analytics_labels.dart';
import 'analytics/analytics_range.dart';
import 'analytics/analytics_comparison_labels.dart';
import 'analytics/analytics_window.dart';
import 'analytics/comparison_delta.dart';
import 'analytics/custom_range_sheet.dart';
import 'analytics/overview_range_choice.dart';
import 'analytics/dashboard_analytics_scope.dart';
import 'analytics/dashboard_destination.dart';
import 'analytics/dashboard_drilldown.dart';
import 'analytics/order_type_analytics.dart';
import 'analytics/owner_sales_series_query_key.dart';
import 'analytics/payment_method_analytics.dart';
import 'analytics/payment_tender_colors.dart';
import 'data/audit_log_models.dart' show AuditBranchOption;
import 'data/currency_breakdown_repository.dart';
import 'data/demo_report.dart';
import 'data/owner_overview_breakdown.dart';
import 'data/owner_sales_series.dart';
import 'data/owner_top_items.dart';
import 'format/money_format.dart';
import 'state/analytics_branch_providers.dart'
    show analyticsBranchOptionsProvider, resolvedLiveAnalyticsBranchProvider;
import 'state/dashboard_providers.dart';
// CLIENT-D: the ONE localized order-type mapper, already shared by the order
// history list, the active board and the detail sheet. Imported rather than
// re-declared so this surface cannot drift from what those call a dine-in.
import 'orders/order_detail_sheet.dart' show showOrderDetailSheet;
import 'orders/delivery_labels.dart';
import 'orders/order_history_screen.dart' show orderTypeLabel;
import 'widgets/daily_summary_card.dart';
import 'widgets/recent_order_tile.dart';
import 'widgets/section_card.dart';
import 'overview/overview_metric_card.dart';
import 'overview/pending_web_requests_card.dart';
import 'overview/same_time_comparison_card.dart';
import 'overview/overview_contributors.dart';
import 'overview/overview_shift_records.dart';
import 'overview/overview_visuals.dart';
import 'overview/overview_alert_strip.dart';
import 'overview/order_edits_card.dart';
import 'support/support_mode_scope.dart';

part 'overview/overview_insights.dart';

/// The RF-104/RF-119 owner/manager reports dashboard, redesigned under RF-127
/// into a calm, data-forward Overview: calm page chrome (title + period + range
/// + refresh) over the RF-125 shell, the real readiness/setup content high up
/// (via the [setupPanel] slot), six prioritized primary KPIs, a compact
/// secondary operational summary, a dominant sales-by-hour area chart beside the
/// payment-mix donut, then top sellers / recent orders and the remaining
/// summaries in a clear responsive hierarchy.
///
/// The report is loaded through the [dashboardReportProvider] seam (unchanged),
/// so the screen keeps its honest loading / error / empty / range-unavailable
/// states and its refresh. Money is integer minor units (DECISION D-007); chrome
/// is localized; layout is responsive and RTL/LTR-correct. RF-127 reorganizes
/// presentation only — no data source, calculation, provider, or repository
/// changed.
class DashboardHomeScreen extends ConsumerWidget {
  const DashboardHomeScreen({
    this.setupPanel,
    this.openOrdersStatus,
    this.deviceSummary,
    this.onNavigate,
    this.scopeInHeader = false,
    super.key,
  });

  /// Branch readiness and an independently refreshed open-order count.
  final Widget? setupPanel;
  final Widget? openOrdersStatus;

  /// Dashboard V2 presentation-only slot: the shell passes an honest device
  /// readiness card (active-of-configured counts from the SAME real devices
  /// repository the tabs use) that joins the lower operational card row. Null
  /// (demo mode / tests / no real repos) => the row keeps its three report
  /// cards, exactly as before. Never fabricated: no repository, no card.
  final Widget? deviceSummary;

  /// F0.4: the shell's NAMED navigation seam. Null (tests / demo harnesses
  /// that mount this screen directly) leaves every KPI display-only, exactly
  /// as before — a drill-down is offered only when there is somewhere to go.
  final void Function(DashboardDestination destination)? onNavigate;

  /// The full shell hosts the same authorized filter in its persistent header.
  /// Standalone Overview consumers retain the original in-page placement.
  final bool scopeInHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // RF-140: the same demo/real switch the repository seam reads, so the
    // banner/header are honest about the data source (never claim demo data in
    // real mode, nor vice versa). Demo is the DEFAULT.
    final isDemo = ref.watch(runtimeConfigProvider).isDemoMode;
    // F2.1 — the ONE committed window, read where a ref exists and handed
    // down as a value so the content widget stays Riverpod-free.
    final window = ref.watch(analyticsWindowProvider);
    final reportAsync = ref.watch(dashboardReportProvider);

    // F0.6: refresh the CURRENT report key only. Invalidating
    // dashboardReportProvider itself would just rebuild the projection
    // without re-running the request, and a global invalidate would throw
    // away every other range/scope the owner had already loaded.
    // CODEX F-1B-3-R1C: the refresh now also re-reads the branch list, so it is
    // asynchronous. `unawaited` rather than a discarded arrow-body future — the
    // action reports nothing back and handles its own failures, and saying so
    // explicitly beats leaving a Future to be dropped silently.
    void refresh() => unawaited(refreshOwnerReport(ref));

    // Calm persistent chrome (RF-127): the page header + range chips stay above
    // the loading/error/data states so the title, period, refresh, and range are
    // available in every state (range switchable at any time, as before).
    // CLIENT-A: the daily sales trend, for the multi-day ranges only. A null key
    // means the selected range keeps its sales-by-HOUR curve, and — because the
    // family entry is then never watched — no `owner_sales_series` request is
    // issued at all. Built HERE so the card is a composition slot like
    // [setupPanel]/[deviceSummary] and `_ReportContent` stays Riverpod-free.
    final seriesKey = ref.watch(currentOwnerSalesSeriesKeyProvider);
    // OPS-043 Phase 5A: resolved ONCE here, so the sales chart is labelled from
    // the same authority as everything else on the page.
    // REPORT-123: `unknown` is a VERDICT ("we checked and could not tell"),
    // not a synonym for "still checking". Collapsing the two made the Overview
    // flash the permanent money-hidden state on every load, which is how a
    // transient breakdown failure came to look like a settled fact.
    // ORDER-EDIT-001G — the "Order edits" block. Never requested in platform
    // support mode: the reader names staff, so the server refuses a support
    // session (42501), and asking anyway would only paint an error card. The
    // block appears once its first answer says there is something to show
    // (editing turned on in this scope, or edits in this window) or when the
    // request failed; while it first loads, and for a scope that never turned
    // editing on, it takes no space at all.
    final supportMode = SupportModeScope.of(context);
    final breakdown = isDemo || supportMode
        ? null
        : ref.watch(
            ownerOverviewBreakdownProvider(
              ref.watch(currentOwnerReportKeyProvider),
            ),
          );
    final awaitingExactScope =
        breakdown?.isLoading == true && breakdown?.asData == null;
    final precise = breakdown?.asData?.value.currencyGuard(
      reportAsync.asData?.value.currencyCode,
    );
    final guardAsync = precise == null && !awaitingExactScope
        ? ref.watch(dashboardCurrencyGuardProvider)
        : null;
    final guard = awaitingExactScope
        ? const ReportCurrencyGuard.unknown()
        : precise ??
              guardAsync?.asData?.value ??
              const ReportCurrencyGuard.unknown();
    final guardPending =
        awaitingExactScope ||
        (precise == null &&
            guardAsync?.isLoading == true &&
            guardAsync?.asData == null);
    final orderEditsKey = supportMode
        ? null
        : ref.watch(currentOwnerOrderEditsKeyProvider);
    final orderEditsAsync = orderEditsKey == null
        ? null
        : ref.watch(ownerOrderEditsForKeyProvider(orderEditsKey));
    final showOrderEdits =
        orderEditsAsync != null &&
        (orderEditsAsync.hasError ||
            (orderEditsAsync.valueOrNull?.visibleOnOverview ?? false));

    final pending = breakdown?.asData?.value.pendingWeb;
    final operations = setupPanel == null && pending == null
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (pending != null) PendingWebRequestsCard(requests: pending),
              if (pending != null && setupPanel != null)
                const SizedBox(height: RestoflowSpacing.md),
              ?setupPanel,
            ],
          );
    Widget reportState(Widget state) => Column(
      children: [
        state,
        if (operations != null)
          Padding(
            padding: const EdgeInsets.all(RestoflowSpacing.lg),
            child: operations,
          ),
      ],
    );
    final nav = onNavigate;
    return OverviewVisualScope(
      child: Builder(
        builder: (context) => Scaffold(
          body: ColoredBox(
            color: OverviewVisuals.canvas,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1600),
                // One scroll owner keeps every control reachable when readiness and
                // translated range chips grow at phone widths / 2x text scale.
                child: ListView(
                  key: const Key('overview-scroll'),
                  children: [
                    _OverviewChrome(
                      onRefresh: refresh,
                      scopeInHeader: scopeInHeader,
                      openOrdersStatus: openOrdersStatus,
                    ),
                    reportAsync.when(
                      data: (report) => _ReportContent(
                        report: report,
                        operationsPanel: operations,
                        // OPS-043 Phase 2B: the currency gate, resolved once per
                        // window. `unknown` while it is still loading, so money can
                        // never flash on screen before it is known to be addable.
                        currencyGuard: guard,
                        currencyGuardPending: guardPending,
                        window: window,
                        isDemo: isDemo,
                        breakdown: breakdown,
                        deviceSummary: deviceSummary,
                        salesByDay: seriesKey == null
                            ? null
                            : _SalesByDayCard(
                                queryKey: seriesKey,
                                canInspect:
                                    nav != null &&
                                    !isDemo &&
                                    !SupportModeScope.of(context),
                                currencyCode:
                                    guard.displayCurrency ??
                                    report.currencyCode,
                              ),
                        salesSeriesKey: seriesKey,
                        orderEdits: showOrderEdits
                            ? OrderEditsCard(
                                queryKey: orderEditsKey!,
                                currencyCode:
                                    guard.displayCurrency ??
                                    report.currencyCode,
                              )
                            : null,
                        // F0.4: bound HERE, where a WidgetRef exists. The child
                        // stays a plain StatelessWidget and never learns about
                        // Riverpod or the shell's tab indices.
                        onDrillDown: nav == null
                            ? null
                            : (drillDown) => runDashboardDrillDown(
                                ref: ref,
                                drillDown: drillDown,
                                navigate: nav,
                              ),
                      ),
                      loading: () => reportState(const _LoadingState()),
                      error: (_, _) =>
                          reportState(_ErrorState(onRetry: refresh)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps the report period, refresh action and current open orders available
/// across report states. Standalone pages also own the branch and range inputs.
class _OverviewChrome extends ConsumerWidget {
  const _OverviewChrome({
    required this.onRefresh,
    required this.scopeInHeader,
    this.openOrdersStatus,
  });
  final VoidCallback onRefresh;
  final bool scopeInHeader;
  final Widget? openOrdersStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final range = ref.watch(reportRangeProvider);
    final selected = ref.watch(analyticsWindowProvider);
    final scope = ref.watch(dashboardAnalyticsScopeProvider);
    final allBranches = scope != null && scope.branchId == null;
    final report = ref.watch(dashboardReportProvider).asData?.value;
    final readAt = report?.readAt?.toLocal();
    final material = MaterialLocalizations.of(context);
    final hasScope =
        !scopeInHeader && ref.watch(dashboardCoveredScopeProvider) != null;
    final theme = Theme.of(context);
    final phone = OverviewVisuals.isPhone(context);
    final String period;
    if (selected is CustomAnalyticsWindow) {
      period = l10n.dashboardRangeCustomSelected(
        material.formatShortDate(selected.startDay),
        material.formatShortDate(selected.endDay),
      );
    } else if (allBranches) {
      period = l10n.overviewLabelValue(
        _rangeLabel(l10n, range),
        l10n.overviewBranchLocalTime,
      );
    } else {
      period = _subtitleFor(l10n, range, report);
    }
    final stamp = readAt == null
        ? null
        : l10n.ordersActiveLastUpdated(
            l10n.overviewLabelValue(
              material.formatShortDate(readAt),
              material.formatTimeOfDay(TimeOfDay.fromDateTime(readAt)),
            ),
          );
    if (scopeInHeader) {
      final title = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(period, style: theme.textTheme.bodySmall),
          Semantics(
            header: true,
            child: Text(
              l10n.dashboardNavOverview,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: OverviewVisuals.ink,
                fontSize: phone ? 30 : 36,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
      final refresh = IconButton(
        key: const Key('reports-refresh-button'),
        onPressed: onRefresh,
        tooltip: stamp == null
            ? l10n.dashboardRefresh
            : l10n.overviewLabelValue(l10n.dashboardRefresh, stamp),
        icon: const Icon(Icons.refresh, size: 19),
      );
      return Padding(
        key: const Key('reports-heading'),
        padding: EdgeInsets.fromLTRB(16, phone ? 8 : 16, 16, 4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (openOrdersStatus != null &&
                constraints.maxWidth < 300 * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: title),
                      refresh,
                    ],
                  ),
                  openOrdersStatus!,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: title),
                if (openOrdersStatus != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: (constraints.maxWidth - 48) / 2,
                    ),
                    child: openOrdersStatus!,
                  ),
                refresh,
              ],
            );
          },
        ),
      );
    }
    final heading = Row(
      key: const Key('reports-heading'),
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.dashboardNavOverview,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              Text(period, style: theme.textTheme.bodySmall),
              if (stamp != null) Text(stamp, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        IconButton(
          key: const Key('reports-refresh-button'),
          onPressed: onRefresh,
          tooltip: l10n.dashboardRefresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
              if (hasScope && constraints.maxWidth >= 760 * scale) {
                return Row(
                  children: [
                    Expanded(child: heading),
                    const SizedBox(width: 16),
                    const SizedBox(
                      width: 300,
                      child: DashboardOverviewScopeSelector(embedded: true),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  if (hasScope) ...[
                    const SizedBox(height: 8),
                    const DashboardOverviewScopeSelector(embedded: true),
                  ],
                ],
              );
            },
          ),
        ),
        const _RangeFilterBar(),
      ],
    );
  }
}

/// DASHBOARD-OWNER-ANALYTICS-PHASE-A (CLIENT-E1) — the analytics scope control.
///
/// Sits ABOVE the range chips and the KPIs, because the scope changes what
/// every figure below it means and an owner has to see it before they read a
/// number, not after.
///
/// It is a FILTER over already-authorized coverage. It writes one provider —
/// the selected branch — and touches no membership, role or token. The options
/// come from the SAME scope-safe source the Activity branch filter uses
/// (`list_org_structure`, then filtered to the caller's role coverage), so a
/// branch this owner cannot read is never even offered.
///
/// Three shapes, decided by what the membership actually covers:
///
///  * a scope-LIMITED membership (manager, cashier, …) covers exactly one
///    branch, so it gets a read-only label. No dropdown, and above all no "All
///    permitted branches" option — offering a choice that does not exist would
///    imply the data might be broader than it is;
///  * a broad membership gets "All permitted branches" plus its authorized
///    branches, and STARTS on the broad option. That default is the fix: the
///    resolved membership had already been pinned to the first branch, so the
///    old Overview silently reported one branch of an organization;
///  * no membership at all (demo mode) renders nothing, exactly as before.
///
/// A failed option load leaves the broad default in place and simply offers no
/// individual branches. It never falls back to a branch, and never widens.
class DashboardOverviewScopeSelector extends ConsumerWidget {
  const DashboardOverviewScopeSelector({this.embedded = false, super.key});
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final covered = ref.watch(dashboardCoveredScopeProvider);
    if (covered == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final phone = OverviewVisuals.isPhone(context);
    final padding = embedded
        ? EdgeInsets.zero
        : const EdgeInsetsDirectional.fromSTEB(
            RestoflowSpacing.lg,
            RestoflowSpacing.md,
            RestoflowSpacing.lg,
            0,
          );

    // A membership that covers ONE branch has nothing to choose. Show what is
    // being reported on and stop there.
    if (covered.kind == DashboardAnalyticsScopeKind.singleBranch) {
      final name = covered.branchLabel;
      if (name == null || name.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: padding,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            key: const Key('overview-scope-fixed'),
            '${l10n.activityLogFilterBranch}: $name',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    // CODEX F-1B — THE CONTROL SHOWS THE SCOPE THE REPORTS ARE ACTUALLY USING.
    //
    // The item list and the selected value are derived from ONE list, so
    // "exactly one item carries the selected value" is true by construction
    // rather than by a check that has to be kept in step. The list itself comes
    // from [analyticsBranchOptionsProvider] — the same conflict-sanitised,
    // coverage-filtered source the scope resolves against (F-1B-2), so the
    // control and the transport cannot disagree about which branches are real.
    //
    // Two states, and the difference between them is F-1B-3:
    //
    //  * options LOADED — offer them, and show whatever
    //    [resolvedLiveAnalyticsBranchProvider] resolved to. That is either one
    //    of these very options (matched on IDENTITY, so a renamed branch keeps
    //    its place and shows its NEW name — F-1B-1) or null, because the list
    //    no longer contains the selection at all. Null then means the broad
    //    scope, and the figures below have moved to the broad scope too;
    //
    //  * NEVER ANSWERED — a first load in flight or failed. Nothing
    //    authoritative is known, so the selection still drives the reports.
    //    Offering only "All permitted branches" here would have the control
    //    claim a breadth the transport does not have, so the branch being
    //    queried is offered as the single individual option. The owner sees the
    //    scope their numbers are in, and the field still holds a value present
    //    exactly once.
    //
    // A refresh that is in flight or has failed keeps showing the LAST ANSWER
    // (F-1B-3-R1), so a branch a successful list already retired cannot
    // reappear in the control any more than it can in the transport.
    final answered = ref.watch(analyticsBranchOptionsProvider);
    final resolved = ref.watch(resolvedLiveAnalyticsBranchProvider);
    final List<AuditBranchOption> selectable;
    if (answered != null) {
      selectable = answered;
    } else if (resolved != null) {
      selectable = [resolved];
    } else {
      selectable = const [];
    }
    final selectedId = resolved?.branchId;

    return Padding(
      padding: padding,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: embedded ? double.infinity : 320,
          ),
          child: DropdownButtonFormField<String?>(
            key: const Key('overview-scope-selector'),
            initialValue: selectedId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.activityLogFilterBranch,
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              constraints: phone ? const BoxConstraints(minHeight: 48) : null,
              prefixIconConstraints: phone
                  ? const BoxConstraints(minWidth: 40, minHeight: 48)
                  : null,
              prefixIcon: const Icon(
                Icons.storefront_outlined,
                size: 20,
                color: OverviewVisuals.deep,
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: phone ? 6 : 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: OverviewVisuals.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: OverviewVisuals.deep,
                  width: 2,
                ),
              ),
            ),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(
                  l10n.activityLogBranchAll,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              for (final b in selectable)
                DropdownMenuItem<String?>(
                  value: b.branchId,
                  child: Text(b.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) {
              ref
                  .read(selectedAnalyticsBranchProvider.notifier)
                  .state = id == null
                  ? null
                  : selectable.firstWhere((b) => b.branchId == id);
            },
          ),
        ),
      ),
    );
  }
}

/// RF-REPORT-004 / RF-132 — the reporting range filter (Today / Yesterday /
/// Last 7 days / Last 30 days) as ONE cohesive segmented control (the four
/// options are a single mutually-exclusive group, per the approved reference).
/// Selecting a segment writes [reportRangeProvider]; the report provider
/// watches it and reloads for the new window. Rendered ABOVE the
/// loading/error/data states so the range can be changed at any time. The
/// labels are localized; each segment keeps its stable `range-chip-<wire>` key.
/// On narrow widths the segments flex to the full width; on wide layouts the
/// control sits at the reading end (reference composition).
class _RangeFilterBar extends ConsumerWidget {
  const _RangeFilterBar();

  /// Wide groups align to the reading end; all seven choices still wrap.
  static const double _wideBreakpoint = 900;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final window = ref.watch(analyticsWindowProvider);
    final phone = OverviewVisuals.isPhone(context);
    final selected = switch (window) {
      PresetAnalyticsWindow(:final range) => OverviewRangeChoice.preset(
        range.asReportRange,
      ),
      CustomAnalyticsWindow() => const OverviewRangeChoice.custom(),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        RestoflowSpacing.lg,
        8,
        RestoflowSpacing.lg,
        0,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= _wideBreakpoint;
          final chips = [
            for (final choice in kOverviewRangeChoices)
              _RangeChip(
                key: Key('range-chip-${choice.id}'),
                label: _choiceLabel(l10n, choice),
                selected: choice == selected,
                onTap: () => _selectOverviewRange(context, ref, choice),
              ),
          ];

          // ONE Wrap at every width — it flows to the reading end on wide
          // layouts and on to as many lines as it needs on narrow ones.
          //
          // WHY NOT A HORIZONTAL SCROLL ROW ON MOBILE, which was the first
          // shape tried: at 390px only three of the seven pills fit, so Custom
          // and the 60/90 presets sat outside the viewport. A choice you must
          // discover by dragging is barely a choice, and making the selected one
          // auto-scroll into view is exactly the scroll bookkeeping this slice
          // set out to avoid. A Wrap keeps all seven laid out, hit-testable and
          // reachable with no gesture, costs one extra line of height inside an
          // already-scrolling page, and gets RTL ordering from Directionality
          // for free. Seven equal-width segments were never an option — the
          // labels are unreadable below about 700px.
          // The key outlives the widget TYPE deliberately: it names "the range
          // filter", which still exists, so the suites that assert the filter is
          // present keep testing that fact rather than the shape it happens to
          // have this quarter.
          final row = Wrap(
            key: const Key('reports-range-filter'),
            spacing: phone ? 4 : RestoflowSpacing.sm,
            runSpacing: phone ? 4 : RestoflowSpacing.sm,
            alignment: wide ? WrapAlignment.end : WrapAlignment.start,
            children: chips,
          );
          return Column(
            crossAxisAlignment: wide
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.start,
            children: [
              row,
              _CustomRangeCaption(window: window),
            ],
          );
        },
      ),
    );
  }
}

void _selectOverviewRange(
  BuildContext context,
  WidgetRef ref,
  OverviewRangeChoice choice,
) {
  switch (choice) {
    case PresetRangeChoice(:final range):
      commitAnalyticsPreset(ref, range);
    case CustomRangeChoice():
      unawaited(showCustomRangeSheet(context, ref));
  }
}

/// The shell's compact version of the standalone range bar.
class DashboardOverviewRangeSelector extends ConsumerWidget {
  const DashboardOverviewRangeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final window = ref.watch(analyticsWindowProvider);
    final selected = switch (window) {
      PresetAnalyticsWindow(:final range) => OverviewRangeChoice.preset(
        range.asReportRange,
      ),
      CustomAnalyticsWindow() => const OverviewRangeChoice.custom(),
    };
    return PopupMenuButton<OverviewRangeChoice>(
      key: const Key('reports-range-filter'),
      tooltip: _choiceLabel(l10n, selected),
      initialValue: selected,
      position: PopupMenuPosition.under,
      onSelected: (choice) => _selectOverviewRange(context, ref, choice),
      itemBuilder: (_) => [
        for (final choice in kOverviewRangeChoices)
          CheckedPopupMenuItem<OverviewRangeChoice>(
            key: Key('range-chip-${choice.id}'),
            value: choice,
            checked: selected == choice,
            child: Text(_choiceLabel(l10n, choice)),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: OverviewVisuals.border),
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _choiceLabel(l10n, selected),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }
}

/// The localized label for one selector choice.
String _choiceLabel(AppLocalizations l10n, OverviewRangeChoice choice) =>
    switch (choice) {
      PresetRangeChoice(:final range) => _rangeLabel(l10n, range),
      CustomRangeChoice() => l10n.dashboardRangeCustom,
    };

/// One selector pill.
///
/// Selected uses the brand primary (V0's navy) with its on-primary foreground;
/// unselected is a neutral surface with a hairline border, so the selected state
/// reads from colour AND weight rather than colour alone.
class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final phone = OverviewVisuals.isPhone(context);
    final fg = selected ? scheme.onPrimary : kRestoflowInk2;
    // MergeSemantics, not a wrapping Semantics node: the InkWell already
    // contributes the tap/focus actions and the Text contributes the label, so
    // wrapping them produced TWO nodes — one that said "selected" without being
    // tappable and one that was tappable without saying so. Merging yields the
    // single node a screen reader expects: button, selected, labelled, tappable.
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? scheme.primary : kRestoflowSurface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              // 44px minimum height keeps the touch target at the platform
              // standard even though the label is small.
              constraints: const BoxConstraints(minHeight: 44),
              padding: EdgeInsets.symmetric(
                horizontal: phone ? 10 : RestoflowSpacing.lg,
                vertical: RestoflowSpacing.sm,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: selected
                    ? const LinearGradient(
                        colors: [OverviewVisuals.primary, OverviewVisuals.deep],
                      )
                    : null,
                boxShadow: selected
                    ? const [
                        BoxShadow(
                          color: Color(0x20047857),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ]
                    : null,
                border: Border.all(
                  color: selected ? scheme.primary : kRestoflowHairline,
                ),
              ),
              // Align with a widthFactor, NOT `Container(alignment:)`.
              //
              // A Container given a non-null `alignment` wraps its child in a
              // bare `Align`, and an `Align` with no widthFactor expands to
              // fill whatever bounded width it is offered. Inside the selector
              // Wrap that is the FULL row, so all seven pills claimed a line
              // each and the range control ate the entire first viewport at
              // every width — a chip that fills its row is not a chip. The
              // widthFactor makes the box hug its label again while still
              // centring the text inside the 44px touch target.
              child: Align(
                alignment: Alignment.center,
                widthFactor: 1,
                child: Stack(
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: fg,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                    // UI-ORANGE-BALANCE-POLISH-001: the selected range earns a
                    // thin orange underline under its label.
                    //
                    // WHY IT IS DRAWN, NOT LAID OUT. This chip's width is
                    // load-bearing: the `Align(widthFactor: 1)` above exists
                    // because an unbounded Align made all seven pills claim a
                    // row each and swallow the first viewport. So the marker
                    // rides in a Stack as a POSITIONED child — it contributes
                    // nothing to the measured size, and selected and
                    // unselected chips stay byte-identical in geometry. The
                    // alternative, a thicker bottom border on the decoration,
                    // would inset the child and move the label.
                    //
                    // Orange is the second signal, not the only one: the label
                    // already thickens to w600 when selected, so selection
                    // survives for anyone who cannot separate the two hues.
                    if (selected)
                      PositionedDirectional(
                        start: 0,
                        end: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: Container(
                            key: const Key('range-chip-active-marker'),
                            height: 2,
                            decoration: BoxDecoration(
                              color: RestoflowBrandPalette.of(
                                Brightness.light,
                              ).accentOrange,
                              borderRadius: BorderRadius.circular(
                                RestoflowRadii.pill,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// UI-ORANGE-BALANCE-POLISH-001: reaches the REAL range chip from a test.
///
/// The chip is private because nothing outside this screen may build one. The
/// tests that hold its geometry and its orange marker still have to exercise
/// the shipped widget rather than a copy of it, so this exposes it without
/// widening the public surface.
@visibleForTesting
class DashboardRangeChipProbe extends StatelessWidget {
  const DashboardRangeChipProbe({
    required this.label,
    required this.selected,
    super.key,
  });

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) =>
      _RangeChip(label: label, selected: selected, onTap: () {});
}

/// F3 — Top Selling Items, on the committed analytics window.
///
/// Every state is honest and LOCAL to this card, exactly as [_SalesByDayCard]
/// established: a failed or absent top-items RPC never removes the KPIs beside
/// it. The four answers are deliberately distinct —
///
///   * loading      -> a skeleton, never a zeroed list;
///   * unavailable  -> the RPC is not deployed on this database (PGRST202);
///   * empty        -> the server's REAL answer that this window sold nothing;
///   * error        -> the shared error state.
///
/// "Unavailable" and "empty" are the pair that matters. Collapsing them would
/// tell an owner their best week sold nothing because a migration had not run.
class _TopItemsCard extends ConsumerWidget {
  const _TopItemsCard({required this.currencyCode, required this.canInspect});
  final bool canInspect;

  /// OPS-043 Phase 5A: the WINDOW's currency, not the top-items envelope's.
  /// `owner_top_items` carries its own label, and a card that disagreed with
  /// the KPI row above it is exactly the failure this phase closes.
  final String currencyCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final byQuantity = ref.watch(topItemsByQuantityProvider);
    final async = ref.watch(
      ownerTopItemsForKeyProvider(ref.watch(currentOwnerTopItemsKeyProvider)),
    );
    return OverviewSectionCard(
      key: const Key('top-items-card'),
      icon: Icons.leaderboard_outlined,
      title: l10n.dashboardTopItems,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final quantity in [false, true])
              ChoiceChip(
                label: Text(
                  quantity ? l10n.overviewByQuantity : l10n.overviewByRevenue,
                ),
                selected: quantity == byQuantity,
                onSelected: (_) =>
                    ref.read(topItemsByQuantityProvider.notifier).state =
                        quantity,
              ),
          ],
        ),
        const SizedBox(height: RestoflowSpacing.sm),
        async.when(
          loading: () => const Padding(
            key: Key('top-items-loading'),
            padding: EdgeInsets.symmetric(vertical: RestoflowSpacing.sm),
            // A skeleton rather than a spinner: three cards can be in flight at
            // once on this page, and stacked indicators read as a broken screen.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RestoflowSkeleton(height: 18),
                SizedBox(height: RestoflowSpacing.sm),
                RestoflowSkeleton(height: 18),
                SizedBox(height: RestoflowSpacing.sm),
                RestoflowSkeleton(height: 18),
              ],
            ),
          ),
          error: (_, _) => RestoflowStateView(
            key: const Key('top-items-error'),
            icon: Icons.error_outline,
            tone: RestoflowTone.danger,
            message: l10n.dashboardReportsError,
          ),
          data: (items) => _topItemsBody(context, l10n, items, byQuantity),
        ),
      ],
    );
  }

  Widget _topItemsBody(
    BuildContext context,
    AppLocalizations l10n,
    OwnerTopItems items,
    bool byQuantity,
  ) {
    if (!items.supported) {
      return RestoflowStateView(
        key: const Key('top-items-unavailable'),
        icon: Icons.event_busy_outlined,
        message: l10n.dashboardRangeUnavailable,
      );
    }
    if (items.isEmpty) {
      return RestoflowStateView(
        key: const Key('top-items-empty'),
        icon: Icons.inbox_outlined,
        message: l10n.dashboardNoDataForRange,
      );
    }
    final top = byQuantity ? items.items.first.quantity : items.topRevenueMinor;
    return Column(
      key: const Key('top-items-list'),
      // STRETCH, not the Column default of center: a centred child sizes to its
      // intrinsic width, and a rank row at 2x text scale on a 390px phone is
      // wider than the card — a 5px overflow with no visible cause.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.items.length; i++)
          _MaybeTappableRow(
            onTap: !canInspect
                ? null
                : () => showOverviewContributors(
                    context,
                    metric: 'item',
                    title: items.items[i].name,
                    filter: items.items[i].menuItemId,
                    currencyCode: currencyCode,
                  ),
            child: _OverviewRankRow(
              rank: i + 1,
              name: items.items[i].name,
              meta:
                  '×${dashboardCount(items.items[i].quantity)} · '
                  '${MoneyFormatter.formatMinor(items.items[i].lineRevenueMinor, currencyCode)}',
              // Display-only ratio for the share bar. Money itself stays integer
              // minor everywhere above (D-007) — this never reaches a total.
              fraction: top == 0
                  ? 0
                  : (byQuantity
                            ? items.items[i].quantity
                            : items.items[i].lineRevenueMinor) /
                        top,
            ),
          ),
      ],
    );
  }
}

/// Overview presentation of the server-ranked item, without thumbnails.
class _OverviewRankRow extends RestoflowRankRow {
  const _OverviewRankRow({
    required super.rank,
    required super.name,
    required super.meta,
    required super.fraction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            padding: const EdgeInsets.all(4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rank == 1
                  ? OverviewVisuals.deep
                  : OverviewVisuals.softMint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              dashboardCount(rank),
              style: theme.textTheme.labelLarge?.copyWith(
                color: rank == 1 ? Colors.white : OverviewVisuals.deep,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final scale =
                        MediaQuery.textScalerOf(context).scale(14) / 14;
                    final label = Text(name, style: theme.textTheme.titleSmall);
                    final details = Text(
                      meta,
                      style: theme.textTheme.bodySmall,
                    );
                    if (constraints.maxWidth < 300 * scale) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [label, const SizedBox(height: 2), details],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: label),
                        const SizedBox(width: 12),
                        Flexible(child: details),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: fraction.clamp(0.0, 1.0),
                    minHeight: 4,
                    color: OverviewVisuals.primary,
                    backgroundColor: OverviewVisuals.softMint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// F3 — Recent Orders, on the committed analytics window.
///
/// Reads the SAME order-history repository the Orders screen uses, through its
/// own keyed entry asking for the newest eight rows of the current window. An
/// empty window is an empty STATE here, never an error: "no orders in these
/// dates" is a fact about the business, not a failure of the dashboard.
class _RecentOrdersCard extends ConsumerStatefulWidget {
  const _RecentOrdersCard({this.onViewAll});

  /// V2.2 — opens the full order history. Null (tests / demo harnesses that
  /// mount the Overview without a navigation seam) hides the action entirely
  /// rather than offering a control that goes nowhere.
  final VoidCallback? onViewAll;

  @override
  ConsumerState<_RecentOrdersCard> createState() => _RecentOrdersCardState();
}

class _RecentOrdersCardState extends ConsumerState<_RecentOrdersCard> {
  bool payments = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewAll = widget.onViewAll;
    final showBranch =
        ref.watch(currentOwnerReportKeyProvider).branchId == null;
    final canOpen = !SupportModeScope.of(context);
    return OverviewSectionCard(
      key: const Key('recent-orders-card'),
      icon: Icons.receipt_long_outlined,
      title: l10n.overviewRecordsTitle,
      subtitle: payments
          ? l10n.dashboardByPaymentDate
          : l10n.dashboardByOrderDate,
      // The card shows the newest eight; this is where the other ones are.
      // It travels through the SAME typed drill-down the KPI cards use, whose
      // `applyFilters` already carries the committed analytics window — so the
      // list that opens describes the window the card was describing, and the
      // two can never disagree about which dates are on screen.
      action: viewAll == null
          ? null
          : TextButton.icon(
              key: const Key('recent-orders-view-all'),
              onPressed: !payments
                  ? viewAll
                  : () => showOverviewContributors(
                      context,
                      metric: 'collected',
                      title: l10n.overviewPayments,
                    ),
              style: TextButton.styleFrom(
                foregroundColor: RestoflowBrandPalette.of(
                  Brightness.light,
                ).accentOrange,
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: Text(l10n.dashboardRecentOrdersViewAll),
            ),
      children: [
        const SizedBox(height: RestoflowSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(l10n.dashboardOrders)),
              ButtonSegment(value: true, label: Text(l10n.overviewPayments)),
            ],
            selected: {payments},
            onSelectionChanged: (value) =>
                setState(() => payments = value.single),
          ),
        ),
        if (payments)
          ref
              .watch(overviewPaymentsPreviewProvider)
              .when(
                skipLoadingOnReload: false,
                skipLoadingOnRefresh: false,
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => TextButton(
                  onPressed: () =>
                      ref.invalidate(overviewPaymentsPreviewProvider),
                  child: Text(l10n.dashboardRetry),
                ),
                data: (page) => page == null
                    ? Text(l10n.dashboardRangeUnavailable)
                    : page.rows.isEmpty
                    ? Text(l10n.dashboardNoDataForRange)
                    : Column(
                        children: [
                          for (final row in page.rows.take(8))
                            OverviewContributorTile(row: row),
                        ],
                      ),
              )
        else
          ref
              .watch(
                overviewRecentOrdersForKeyProvider(
                  ref.watch(currentOverviewRecentOrdersKeyProvider),
                ),
              )
              .when(
                skipLoadingOnReload: false,
                skipLoadingOnRefresh: false,
                loading: () => const Padding(
                  key: Key('recent-orders-loading'),
                  padding: EdgeInsets.symmetric(vertical: RestoflowSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      RestoflowSkeleton(height: 18),
                      SizedBox(height: RestoflowSpacing.sm),
                      RestoflowSkeleton(height: 18),
                      SizedBox(height: RestoflowSpacing.sm),
                      RestoflowSkeleton(height: 18),
                    ],
                  ),
                ),
                error: (_, _) => RestoflowStateView(
                  key: const Key('recent-orders-error'),
                  icon: Icons.error_outline,
                  tone: RestoflowTone.danger,
                  message: l10n.dashboardReportsError,
                ),
                data: (page) => page.rows.isEmpty
                    ? RestoflowStateView(
                        key: const Key('recent-orders-empty'),
                        icon: Icons.inbox_outlined,
                        message: l10n.dashboardNoDataForRange,
                      )
                    : Column(
                        key: const Key('recent-orders-list'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RecentOrdersTableHeader(showBranch: showBranch),
                          for (final row in page.rows)
                            InkWell(
                              key: ValueKey('recent-order-${row.orderId}'),
                              onTap: canOpen
                                  ? () =>
                                        showOrderDetailSheet(context, ref, row)
                                  : null,
                              child: RecentOrderTile(
                                row: RecentOrderRow.fromHistory(row),
                                showBranch: showBranch,
                              ),
                            ),
                        ],
                      ),
              ),
      ],
    );
  }
}

/// The committed custom range, spelled out under the chips.
///
/// The CHIP stays the short localized "Custom" — turning it into
/// "01/03/2026 – 09/03/2026" would make one pill wider than the whole scroll row
/// at 430px. The dates belong here, where they can wrap.
class _CustomRangeCaption extends StatelessWidget {
  const _CustomRangeCaption({required this.window});

  final AnalyticsWindow window;

  @override
  Widget build(BuildContext context) {
    final w = window;
    if (w is! CustomAnalyticsWindow) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: RestoflowSpacing.sm),
      child: Semantics(
        label: dashboardCountsLabel(
          l10n.dashboardRangeCustomDays(w.inclusiveDayCount),
        ),
        child: Text(
          key: const Key('range-custom-caption'),
          l10n.dashboardRangeCustomSelected(
            // Locale-aware through MaterialLocalizations, so ar/he render their
            // own numerals and order without this file importing intl.
            material.formatShortDate(w.startDay),
            material.formatShortDate(w.endDay),
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

/// The loaded report: a scrollable, responsive, data-forward layout (RF-127).
class _ReportContent extends StatelessWidget {
  const _ReportContent({
    required this.report,
    required this.currencyGuard,
    this.currencyGuardPending = false,
    required this.window,
    required this.isDemo,
    this.breakdown,
    this.deviceSummary,
    this.operationsPanel,
    this.salesByDay,
    this.salesSeriesKey,
    this.orderEdits,
    this.onDrillDown,
  });

  final AsyncValue<OwnerOverviewBreakdown>? breakdown;
  final DashboardReport report;

  /// OPS-043 Phase 2B (D3) — how many currencies this window's money is in.
  /// A plain value, not a provider read, so this widget stays Riverpod-free
  /// (the same rule [window] and [salesSeriesKey] follow).
  final ReportCurrencyGuard currencyGuard;

  /// REPORT-123: the currency check is still in flight. Money stays hidden
  /// (the rule never relaxes), but the page says "checking" rather than
  /// asserting the permanent unknown verdict.
  final bool currencyGuardPending;

  /// F2.1 — the COMMITTED analytics window, passed as a plain value so this
  /// widget stays Riverpod-free (the same rule [salesSeriesKey] follows).
  ///
  /// The comparison wording is derived from THIS, not from `report.range`: a
  /// custom window leaves that field holding whatever preset token the request
  /// was built with, which is how a 14-day range came to announce "previous 30
  /// days".
  final AnalyticsWindow window;

  /// Whether the report is demo data (computed locally) or real data. Drives the
  /// banner so the data source is labelled honestly (RF-140).
  final bool isDemo;

  /// The shell-provided device readiness card for the operational row
  /// (Dashboard V2); null hides it (demo mode / no real repositories).
  final Widget? deviceSummary;
  final Widget? operationsPanel;

  /// CLIENT-A: the daily sales-trend card, for the multi-day ranges. Null for
  /// `today`/`yesterday`, which keep the sales-by-hour curve — so this slot and
  /// the hourly chart are never both present, and the analytics row always has
  /// exactly one dominant time series in it.
  final Widget? salesByDay;

  /// CLIENT-C: the identity of the sales series ALREADY being loaded for
  /// [salesByDay], or null when this range has none.
  ///
  /// A plain value, not a provider read — this widget stays Riverpod-free. It
  /// is handed to the per-method trend strip, which watches the SAME family
  /// entry, so the payment trend costs no additional request.
  final OwnerSalesSeriesQueryKey? salesSeriesKey;

  /// ORDER-EDIT-001G — the "Order edits" card, built by the parent where a
  /// WidgetRef exists (the [salesByDay] pattern). Null hides it: support mode,
  /// a scope that never enabled editing and has no edits, or the first load.
  /// It joins the supporting grid right after the payment summary, so it only
  /// ever renders on the single-currency path below the currency guard.
  final Widget? orderEdits;

  /// F0.4: executes a typed drill-down (filters first, then navigate).
  /// Null keeps every KPI display-only, exactly as before.
  final void Function(DashboardDrillDown drillDown)? onDrillDown;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final drill = onDrillDown;
    final canInspect = drill != null && !SupportModeScope.of(context);
    VoidCallback? contributors(String metric, String title, {String? filter}) =>
        !canInspect
        ? null
        : () => showOverviewContributors(
            context,
            metric: metric,
            title: title,
            filter: filter,
          );
    // OPS-043 Phase 2B — LABEL AUTHORITY. The currency comes from the guard,
    // i.e. from what the window's money is ACTUALLY in, falling back to the
    // report envelope. A past range of ILS orders keeps saying ILS after the
    // restaurant moves to USD; relabelling history with today's currency is
    // precisely what D3 forbids.
    // OPS-043 Phase 5A — ONE label for the whole window.
    //
    // Phase 2B gave the KPI row this authority; every other money card kept
    // formatting with `report.currencyCode`, the RPC envelope. That was
    // survivable only while `currency_override` was always null: the moment a
    // restaurant sets an operating currency the envelope says the ORG default
    // and the guard says the restaurant's, and the two disagree on the SAME
    // screen. With different exponents that is not a wrong symbol but a wrong
    // NUMBER — 47400 minor units reads `JOD 47.400` under one and a 2-decimal
    // figure under the other, because the formatter takes its exponent from
    // the label it is handed.
    //
    // Below this point the guard is necessarily SINGLE: `canRenderMergedMoney`
    // has already returned for mixed and unknown windows, which is what keeps
    // this from becoming "label everything with today's currency". A past ILS
    // window still says ILS after the restaurant moves to JOD, because the
    // GUARD describes the window, not the restaurant.
    final windowCurrency = currencyGuard.displayCurrency ?? report.currencyCode;
    String money(int amountMinor) =>
        MoneyFormatter.formatMinor(amountMinor, windowCurrency);

    // DESIGN-002 / RF-REPORT-004: a trend delta vs the prior EQUIVALENT period,
    // when one exists — demo, the live-limited "vs yesterday" (LIVE-UX-001), or
    // the range's prior window (owner_report_range). The label matches the
    // selected range; a null comparison shows no delta (never invented). Integer
    // percentage math only (never floating-point).
    String deltaLabel(int pct) =>
        dashboardCountsLabel(analyticsComparisonDeltaLabel(l10n, window, pct));
    final comparison = report.comparison;
    final groups = breakdown?.asData?.value;
    final exactCurrencies = groups?.currentCurrencies;
    final currencyMismatch =
        exactCurrencies != null &&
        exactCurrencies.isNotEmpty &&
        currencyGuard.canRenderMergedMoney &&
        (exactCurrencies.length != 1 ||
            !exactCurrencies.contains(windowCurrency));
    final comparable =
        isDemo || (groups?.canCompareMoney(windowCurrency) ?? false);
    // CLIENT-B: the KPI deltas now go through the SHARED [ComparisonDelta]
    // instead of the loose `deltaPercent`, so the zero-baseline rule lives in
    // one place for every surface. Behaviour is unchanged by construction —
    // ComparisonDelta's percent is the same truncating integer math, and
    // `noBasis` covers exactly the null/zero prior that returned null before.
    RestoflowMetricDelta? deltaOf(int current, int? prior) {
      final delta = ComparisonDelta.of(current, prior);
      if (!delta.hasBasis) return null;
      if (delta.state == ComparisonState.flat)
        return FlatOverviewDelta(deltaLabel(0));
      return RestoflowMetricDelta(
        label: deltaLabel(delta.percent!.abs()),
        positive: !delta.isDecrease,
      );
    }

    // CLIENT-B: average order value compared against the prior window, computed
    // from INTEGER primitives only — `net ~/ orders` on both sides, never a
    // double. A prior window with no orders has no average to compare against,
    // so the getter returns null and ComparisonDelta renders no basis.
    RestoflowMetricDelta? moneyDelta(int value, int? previous) =>
        comparable ? deltaOf(value, previous) : null;
    final priorAvgOrderValueMinor = comparison?.avgOrderValueMinor;

    // RF-140: demo mode shows the demo-data notice; real mode shows a slim
    // "live · limited" caution notice — never a demo/deferred banner over real
    // data.
    final banner = isDemo
        ? OverviewAlertStrip(
            key: const Key('reports-demo-banner'),
            body: l10n.dashboardDemoReportsNotice,
          )
        : OverviewAlertStrip(
            key: const Key('reports-realmode-banner'),
            title: l10n.dashboardLiveReportsTitle,
            body: l10n.overviewSalesBasis,
            icon: Icons.insights_outlined,
            tone: RestoflowTone.info,
          );

    // RF-REPORT-004: the selected range could not be served — honest note (never
    // today's data mislabelled). Chrome (title + range chips) stays above.
    if (!report.rangeSupported) {
      return _OverviewSections(
        padding: const EdgeInsets.all(RestoflowSpacing.lg),
        children: [
          banner,
          const SizedBox(height: RestoflowSpacing.xl),
          const _RangeUnavailable(),
          if (operationsPanel != null) operationsPanel!,
        ],
      );
    }

    List<Widget> groupCards(
      OwnerOverviewBreakdown data, {
      bool includeOrderTypes = false,
      bool includeBranches = true,
    }) {
      Widget card(String metric, String title, List<OverviewSalesGroup> rows) =>
          OverviewSectionCard(
            key: ValueKey('overview-group-$metric'),
            title: title,
            children: [
              if (rows.isEmpty) Text(l10n.dashboardNoDataForRange),
              for (final row in rows)
                Builder(
                  builder: (context) {
                    final name = switch (metric) {
                      'branch' => row.label,
                      'order_type' => orderTypeLabel(l10n, row.id),
                      _ => switch (row.id) {
                        'pos' => l10n.overviewPos,
                        'kiosk' => l10n.overviewKiosk,
                        'web' => l10n.overviewWeb,
                        _ => l10n.overviewUnknownSource,
                      },
                    };
                    return InkWell(
                      onTap: !canInspect
                          ? null
                          : () => showOverviewContributors(
                              context,
                              metric: metric,
                              filter: row.id,
                              title: name,
                              currencyCode: row.currency,
                            ),
                      child: SectionRow(
                        label: name,
                        secondary: l10n.overviewLabelValue(
                          l10n.dashboardOrders,
                          dashboardCount(row.count),
                        ),
                        trailingValue: MoneyFormatter.formatMinor(
                          row.netMinor,
                          row.currency,
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
      return [
        if (includeBranches && data.branches.isNotEmpty)
          card('branch', l10n.dashboardSalesByBranch, data.branches),
        card('channel', l10n.overviewChannels, data.channels),
        for (final row in data.orderTypes)
          if (row.id == 'delivery' &&
              row.deliveryFeeMinor != null &&
              row.deliveryTotalMinor != null)
            OverviewSectionCard(
              key: ValueKey('delivery-summary-${row.currency}'),
              title: l10n.overviewLabelValue(
                deliveryLabel(l10n),
                dashboardCount(row.count),
              ),
              children: [
                InkWell(
                  onTap: !canInspect
                      ? null
                      : () => showOverviewContributors(
                          context,
                          metric: 'order_type',
                          filter: 'delivery',
                          title: deliveryLabel(l10n),
                          currencyCode: row.currency,
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionRow(
                        label: l10n.ordersSubtotalLabel,
                        trailingValue: MoneyFormatter.formatMinor(
                          row.netMinor,
                          row.currency,
                        ),
                      ),
                      SectionRow(
                        label: separateFeeLabel(l10n),
                        trailingValue: MoneyFormatter.formatMinor(
                          row.deliveryFeeMinor!,
                          row.currency,
                        ),
                      ),
                      SectionRow(
                        label: deliveryInvoicesLabel(l10n),
                        trailingValue: MoneyFormatter.formatMinor(
                          row.deliveryTotalMinor!,
                          row.currency,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        if (includeOrderTypes || salesSeriesKey == null)
          card('order_type', l10n.dashboardSalesByOrderType, data.orderTypes),
      ];
    }

    final editHistory = !isDemo && canInspect
        ? TextButton.icon(
            onPressed: contributors(
              'edit_activity',
              l10n.overviewEditsByExecution,
            ),
            icon: const Icon(Icons.history),
            label: Text(l10n.overviewEditsByExecution),
          )
        : null;

    // RF-REPORT-003: the real (or demo) shift/cash reconciliation card — present
    // whenever shiftCash is populated; null in the fallback so it hides (never
    // fabricated).
    final shiftCash = report.shiftCash;
    final Widget? shiftCashCard = shiftCash == null
        ? null
        : _ShiftCashCard(
            shiftCash: shiftCash,
            canInspect: canInspect,
            currencyCode: isDemo ? windowCurrency : groups?.closedShiftCurrency,
            isToday: window.presetRange?.wire == 'today',
          );

    // OPS-043 Phase 2B (D3): NEVER sum unlike currencies. When the window
    // holds more than one currency — or when we could not establish that it
    // holds only one — every merged monetary figure below is suppressed and
    // this section stands in its place. Suppression is deliberate on the
    // unknown path: a screen that quietly adds ILS to USD is worse than a
    // screen that admits it does not know.
    if (!currencyGuard.canRenderMergedMoney || currencyMismatch) {
      return _OverviewSections(
        padding: const EdgeInsets.all(RestoflowSpacing.lg),
        children: [
          banner,
          const SizedBox(height: RestoflowSpacing.xl),
          if (currencyGuardPending)
            _CurrencyCheckPending(report: report, canInspect: canInspect)
          else
            _CurrencySafetySection(
              guard: currencyMismatch
                  ? const ReportCurrencyGuard.unknown()
                  : currencyGuard,
              report: report,
              canInspect: canInspect,
            ),
          if (operationsPanel != null) operationsPanel!,
          if (editHistory != null) editHistory,
          if (shiftCashCard != null) shiftCashCard,
          if (currencyGuard.mode == ReportMoneyMode.mixed && groups != null)
            ...groupCards(groups, includeOrderTypes: true),
        ],
      );
    }

    if (report.isEmpty) {
      return _OverviewSections(
        padding: const EdgeInsets.all(RestoflowSpacing.lg),
        children: [
          banner,
          const SizedBox(height: RestoflowSpacing.xl),
          const _EmptyState(),
          if (operationsPanel != null) operationsPanel!,
          if (editHistory != null) editHistory,
          if (groups?.sameTime case final sameTime?)
            SameTimeComparisonCard(
              comparison: sameTime,
              canInspect: canInspect,
            ),
        ],
      );
    }

    final recordedPayments = report.paymentMethods.fold<int>(
      0,
      (sum, method) => sum + method.count,
    );
    final paymentCaption = recordedPayments > 0
        ? l10n.overviewLabelValue(
            l10n.overviewAllPaymentMethods,
            dashboardCountsLabel(
              l10n.dashboardRecordedPaymentsCount(recordedPayments),
            ),
          )
        : l10n.overviewAllPaymentMethods;
    final primaryKpis = <Widget>[
      OverviewHeadlineCard(
        key: const Key('kpi-net-sales'),
        featured: true,
        label: window.presetRange?.wire == 'today'
            ? l10n.overviewTodayNet
            : l10n.overviewNet,
        value: money(report.netSalesMinor),
        icon: Icons.show_chart,
        onTap: contributors('net', l10n.dashboardNetSales),
        delta: moneyDelta(report.netSalesMinor, comparison?.netSalesMinor),
        related: OverviewRelatedMetric(
          key: const Key('kpi-gross-sales'),
          label: l10n.dashboardGrossSales,
          value: money(report.grossSalesMinor),
          onTap: contributors('gross', l10n.dashboardGrossSales),
          delta: moneyDelta(
            report.grossSalesMinor,
            comparison?.grossSalesMinor,
          ),
        ),
      ),
      OverviewHeadlineCard(
        key: const Key('kpi-collected'),
        label: l10n.dashboardShiftCollected,
        value: money(report.collectedMinor),
        icon: Icons.account_balance_wallet_outlined,
        onTap: contributors('collected', l10n.dashboardShiftCollected),
        caption: paymentCaption,
      ),
      OverviewHeadlineCard(
        key: const Key('kpi-cash-sales'),
        label: l10n.dashboardCashSales,
        value: money(report.cashSalesMinor),
        icon: Icons.payments_outlined,
        onTap: contributors('cash', l10n.dashboardCashSales),
        caption: l10n.overviewCashWithinCollected,
        delta: moneyDelta(report.cashSalesMinor, comparison?.cashSalesMinor),
      ),
      OverviewHeadlineCard(
        key: const Key('kpi-orders'),
        label: l10n.dashboardOrders,
        value: dashboardCount(report.orderCount),
        icon: Icons.receipt_long_outlined,
        onTap: contributors('orders', l10n.dashboardOrders),
        delta: deltaOf(report.orderCount, comparison?.orderCount),
        related: OverviewRelatedMetric(
          key: const Key('kpi-avg-ticket'),
          label: l10n.dashboardAvgOrderValue,
          value: money(report.avgOrderValueMinor),
          onTap: contributors('average', l10n.dashboardAvgOrderValue),
          delta: report.orderCount == 0
              ? null
              : moneyDelta(report.avgOrderValueMinor, priorAvgOrderValueMinor),
        ),
      ),
    ];

    final secondaryKpis = <Widget>[
      OverviewMetricCard(
        key: const Key('kpi-completed'),
        onTap: contributors('completed', l10n.dashboardCompletedOrders),
        style: RestoflowMetricCardStyle.kpi,
        tone: RestoflowTone.success,
        label: l10n.dashboardCompletedOrders,
        value: dashboardCount(report.completedOrderCount),
        icon: Icons.task_alt,
      ),
      OverviewMetricCard(
        key: const Key('kpi-open'),
        label: l10n.overviewOpenInPeriod,
        value: dashboardCount(report.openOrderCount),
        icon: Icons.pending_outlined,
        onTap: contributors('open', l10n.overviewOpenInPeriod),
      ),
      OverviewMetricCard(
        key: const Key('kpi-unpaid'),
        style: RestoflowMetricCardStyle.kpi,
        tone: RestoflowTone.warning,
        label: l10n.dashboardUnpaidOrders,
        value: dashboardCount(report.unpaidOrderCount),
        icon: Icons.pending_actions_outlined,
        onTap: contributors('unpaid', l10n.dashboardUnpaidOrders),
      ),
      // Dashboard V2: the honest device readiness card (real repositories
      // only) completes the reference's four-card operational row.
      if (deviceSummary case final device?) device,
    ];

    final summary = DailySummaryCard(
      // V2.2: a stable key, matching the sibling `payment-summary-card`, so the
      // "nothing was removed" guard can name it instead of matching localized
      // prose that a translation pass would quietly break.
      key: const Key('daily-summary-card'),
      title: window.presetRange?.wire == 'today'
          ? l10n.dashboardDailySummary
          : l10n.overviewPeriodSummary,
      rows: [
        SummaryRow(
          onTap: contributors('net', l10n.dashboardNetSales),
          label: l10n.dashboardNetSales,
          value: money(report.netSalesMinor),
        ),
        SummaryRow(
          onTap: contributors('discounts', l10n.dashboardDiscounts),
          label: l10n.dashboardDiscounts,
          value: money(report.discountTotalMinor),
        ),
        if (canInspect && !isDemo && orderEdits == null)
          SummaryRow(
            label: l10n.overviewEditsByExecution,
            trailing: const Icon(Icons.history, size: 20),
            onTap: contributors('edit_activity', l10n.overviewEditsByExecution),
          ),
        SummaryRow(
          onTap: contributors('voids', l10n.dashboardVoids),
          label: l10n.dashboardVoids,
          value:
              '${dashboardCount(report.voidCount)} · ${money(report.voidTotalMinor)}',
        ),
        // DASHBOARD-COLLECTED-LABEL-001: collectedMinor is every tender (cash,
        // card, Bit, external), so it carries the tender-neutral "Collected" the
        // Shift & cash card uses for the same figure, never a cash label.
        SummaryRow(
          onTap: contributors('collected', l10n.dashboardShiftCollected),
          label: l10n.dashboardShiftCollected,
          value: money(report.collectedMinor),
        ),
        // RF-REPORT-003: cash reconciliation (variance) + shift status live in the
        // dedicated "Shift & cash" card when it is present.
        //
        // F0.5 — these rows are now omitted when there is NO shift state at all,
        // rather than rendering a fabricated zero beside a raw wire token.
        // `shiftCash == null` was being read as "the richer card is absent, so
        // show the simple rows here", but it actually means "no shift/drawer
        // data was returned". The rows then claimed a variance of ₪0.00 —
        // absence of data presented as a measured zero — next to a status pill
        // reading the literal string `none`.
        //
        // This was not a fallback-only defect: owner_report_range,
        // owner_daily_report AND the sales_summary fallback all hardcode
        // shiftStatus to 'none', so it showed on every real deployment.
        if (report.shiftCash == null && reportHasShiftState(report)) ...[
          SummaryRow(
            label: l10n.dashboardCashVariance,
            value: money(report.varianceMinor),
          ),
          SummaryRow(
            label: l10n.dashboardShiftStatus,
            trailing: RestoflowStatusPill(
              label: shiftStatusLabel(l10n, report.shiftStatus),
              tone: RestoflowTone.info,
            ),
          ),
        ],
      ],
    );

    final payment = DailySummaryCard(
      key: const Key('payment-summary-card'),
      title: l10n.dashboardPaymentSummary,
      rows: [
        // RF-REPORT-003: the DRAWER-reconciliation rows (opening float / expected /
        // counted / variance) are owned by the "Shift & cash" card when present —
        // here they would duplicate it (and read ₪0.00 in real mode). The payment
        // card keeps the collection figures (cash sales, last cash, tenders).
        if (report.shiftCash == null && reportHasShiftState(report))
          SummaryRow(
            label: l10n.dashboardOpeningFloat,
            value: money(report.openingFloatMinor),
          ),
        SummaryRow(
          onTap: contributors('cash', l10n.dashboardCashSales),
          label: l10n.dashboardCashSales,
          value: money(report.cashSalesMinor),
        ),
        if (report.shiftCash == null && reportHasShiftState(report)) ...[
          SummaryRow(
            label: l10n.dashboardExpectedDrawer,
            value: money(report.expectedCashMinor),
          ),
          SummaryRow(
            label: l10n.dashboardCountedCash,
            value: money(report.countedCashMinor),
          ),
          SummaryRow(
            label: l10n.dashboardCashVariance,
            value: money(report.varianceMinor),
          ),
        ],
        SummaryRow(
          onTap: contributors('last_cash', l10n.dashboardLastCashPayment),
          label: l10n.dashboardLastCashPayment,
          value:
              report.paymentMethods.any(
                (m) => m.method == 'cash' && m.count > 0,
              )
              ? money(report.lastCashPaymentMinor)
              : l10n.overviewNoCash,
        ),
        for (final method in report.paymentMethods)
          SummaryRow(
            onTap: contributors(
              'tender',
              _methodLabel(l10n, method.method),
              filter: method.method,
            ),
            label: _methodLabel(l10n, method.method),
            value:
                '${dashboardCount(method.count)} · ${money(method.totalMinor)}',
          ),
      ],
    );

    final branchGroups =
        groups?.branches ??
        [
          for (final row in report.branches)
            OverviewSalesGroup(
              row.branchName,
              row.branchName,
              row.currencyCode,
              row.orderCount,
              row.netSalesMinor,
            ),
        ];
    final branches = branchGroups.isEmpty
        ? null
        : _OverviewBranchBars(
            rows: branchGroups,
            onSelected:
                !canInspect ||
                    (groups == null && (!isDemo || window.wire != 'today'))
                ? null
                : (row) => showOverviewContributors(
                    context,
                    metric: 'branch',
                    filter: row.id,
                    currencyCode: row.currency,
                    title: row.label,
                  ),
          );

    // F3 — both cards now own their own request, keyed on the committed window.
    // They used to be projections of DashboardReport, which meant they were
    // EMPTY in real mode and empty for every demo range except today.
    final topItems = _TopItemsCard(
      currencyCode: windowCurrency,
      canInspect: canInspect,
    );
    final recentOrders = _RecentOrdersCard(
      // The unfiltered history on the CURRENT window: `OrdersHistoryDrillDown`
      // with every filter left at "all". No new navigation path, and no chance
      // of the list landing on a different window from the card.
      onViewAll: drill == null
          ? null
          : () => drill(const OrdersHistoryDrillDown()),
    );

    // RF-127: the sales-by-hour curve is the DOMINANT visualization. It renders
    // only when the report carries hourly data (demo mode / RF-REPORT-002); real
    // mode without it leaves it out, so nothing is fabricated. Money stays
    // integer-minor: the chart takes raw ints and the peak label is formatted
    // here, plus an accessible textual summary. RF-132 adds the reference's
    // y-axis money gridlines (tick VALUES computed with integer math from the
    // real peak; labels formatted by MoneyFormatter — never floating point).
    final hourly = report.hourlyNetSales;
    final Widget? salesByHour;
    if (hourly.isEmpty) {
      salesByHour = null;
    } else {
      // The peak hour drives both the chart's peak marker label and the
      // accessible summary — real hourly data only, never fabricated.
      var peakEntry = hourly.first;
      for (final h in hourly) {
        if (h.netSalesMinor > peakEntry.netSalesMinor) peakEntry = h;
      }
      final peakLabel = money(peakEntry.netSalesMinor);
      salesByHour = OverviewSectionCard(
        key: const Key('sales-by-hour-card'),
        icon: Icons.bar_chart_rounded,
        surface: OverviewSurface.analytics,
        title: l10n.overviewNetByHour,
        action: _ChartPeakValue(
          value: peakLabel,
          semanticsLabel: l10n.dashboardSalesByHourSemantics(
            peakEntry.hourLabel,
            peakLabel,
          ),
        ),
        children: [
          if (canInspect && !isDemo)
            _ChartOrdersMenu<HourlyNetSales>(
              label: l10n.dashboardOrders,
              entries: hourly,
              entryLabel: (h) =>
                  l10n.overviewLabelValue(h.hourLabel, money(h.netSalesMinor)),
              onSelected: (h) => showOverviewContributors(
                context,
                metric: 'hour',
                filter: int.parse(h.hourLabel.split(':').first).toString(),
                title: l10n.overviewLabelValue(
                  l10n.dashboardNetSales,
                  h.hourLabel,
                ),
                currencyCode: windowCurrency,
              ),
            ),
          const SizedBox(height: RestoflowSpacing.sm),
          _OverviewChartSurface(
            child: RestoflowAreaChart(
              key: const Key('sales-by-hour-chart'),
              lineColor: const Color(0xFF008F6A),
              maxLabels: MediaQuery.textScalerOf(context).scale(14) > 20
                  ? 3
                  : 5,
              height: 260,
              points: [
                for (final h in hourly)
                  RestoflowAreaDatum(
                    label: h.hourLabel.split(':').first,
                    value: h.netSalesMinor,
                  ),
              ],
              peakValueLabel: peakLabel,
              yAxisTicks: _axisTicksFor(peakEntry.netSalesMinor),
              yAxisLabelBuilder: money,
              // Dashboard V2: monotone smoothing (never overshoots the real
              // points) + point selection with a tooltip built from the REAL
              // datum — hour label + the MoneyFormatter-formatted value.
              smooth: true,
              tooltipBuilder: (d) => '${d.label}:00\n${money(d.value)}',
              // A meaningful, localized screen-reader summary naming the peak hour
              // and its formatted value (not conveyed by colour/shape alone).
              semanticsLabel: l10n.dashboardSalesByHourSemantics(
                peakEntry.hourLabel,
                peakLabel,
              ),
            ),
          ),
        ],
      );
    }

    // "1c" payment-mix donut (real data only — from report.paymentMethods).
    //
    // CLIENT-C: the rows now carry share and average alongside the amount. The
    // share DENOMINATOR is the window's COLLECTED total, which is the only
    // divisor under which the methods describe one whole — billed sales would
    // shrink every share whenever an order went unpaid, for a reason that has
    // nothing to do with tenders.
    final paymentMix = _PaymentMixCard(
      totalCollectedMinor: report.collectedMinor,
      onTapTotal: contributors('collected', l10n.dashboardShiftCollected),
      analytics: PaymentMethodAnalytics.forLines(
        report.paymentMethods,
        totalCollectedMinor: report.collectedMinor,
      ),
      currencyCode: windowCurrency,
      onTapMethod: !canInspect
          ? null
          : (method) => showOverviewContributors(
              context,
              metric: 'tender',
              title: paymentMethodLabel(l10n, method),
              filter: method,
            ),
      trend: salesSeriesKey == null || report.paymentMethods.isEmpty
          ? null
          : _MethodTrendStrip(
              queryKey: salesSeriesKey!,
              method: _trendMethodFor(report.paymentMethods),
              canInspect: canInspect && !isDemo,
              currencyCode: windowCurrency,
            ),
    );

    // LIVE-UX-001 / RF-132: when the report is live-but-limited (real mode with
    // none of the richer analytics sourced yet), an honest "more analytics
    // coming" panel HOLDS the analytics slot (instead of the legacy tables
    // collapsing into the first viewport). No fake chart, no fake values — a
    // muted icon + the existing explanation. Never shown in demo (full data).
    // F3 — top items and recent orders are NO LONGER part of this predicate.
    // The panel promises they "will appear here once full reporting is enabled";
    // they now load from their own RPCs and answer for themselves, so keeping
    // them in the gate would hide the panel the moment either returned a row
    // while per-branch sales and the hourly curve were still genuinely absent.
    final showLimitedNote =
        !isDemo && report.hourlyNetSales.isEmpty && report.branches.isEmpty;
    final theme = Theme.of(context);
    final limitedNote = OverviewSectionCard(
      key: const Key('reports-limited-analytics'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: RestoflowSpacing.xl),
          child: Column(
            children: [
              Icon(
                Icons.query_stats_outlined,
                size: RestoflowIconSizes.xl,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: RestoflowSpacing.md),
              Text(
                l10n.dashboardLiveReportsPending,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    // CLIENT-D: the dine-in / takeaway split joins the secondary grid beside
    // "Sales by branch", its closest sibling — a compact breakdown of the same
    // window, not a second analytics page. Present only for the multi-day
    // ranges: `owner_report_range` has no order-type breakdown, and today /
    // yesterday deliberately issue no series request to go and find one.
    final Widget? orderTypeCard = salesSeriesKey == null
        ? null
        : _OrderTypeCard(
            queryKey: salesSeriesKey!,
            currencyCode: windowCurrency,
            onTapOrderType: !canInspect
                ? null
                : (type) => showOverviewContributors(
                    context,
                    metric: 'order_type',
                    title: orderTypeLabel(l10n, type),
                    filter: type,
                  ),
          );

    final remaining = <Widget>[
      summary,
      payment,
      if (orderEdits != null) orderEdits!,
      if (groups != null)
        ...groupCards(groups, includeBranches: false)
      else if (breakdown?.hasError == true)
        OverviewSectionCard(
          title: l10n.overviewChannels,
          children: [Text(l10n.dashboardReportsError)],
        ),
      if (orderTypeCard != null) orderTypeCard,
    ];

    // CLIENT-B: the period-comparison strip. It carries ONLY the metrics whose
    // comparison has nowhere else to live — completed orders and discounts —
    // because net, gross, orders, cash and average ticket already show their
    // delta on their own KPI card, and repeating them here would be clutter
    // rather than clarity.
    //
    // It renders only when the server actually sent at least one of SERVER-B's
    // additive comparison keys. Against a database where that migration is not
    // applied yet, both are absent and the whole strip is simply not there —
    // which is the honest outcome, and the reason those fields are nullable.
    final comparisonStrip =
        (comparison != null &&
            (comparison.completedOrderCount != null ||
                (comparable && comparison.discountTotalMinor != null)))
        ? _ComparisonStrip(
            title: analyticsComparisonTitle(l10n, window),
            rows: [
              if (comparison.completedOrderCount != null)
                _ComparisonRowData(
                  key: 'comparison-completed',
                  current: contributors(
                    'completed',
                    l10n.dashboardCompletedOrders,
                  ),
                  prior: contributors(
                    'prior_completed',
                    l10n.dashboardCompletedOrders,
                  ),
                  label: l10n.dashboardCompletedOrders,
                  delta: ComparisonDelta.of(
                    report.completedOrderCount,
                    comparison.completedOrderCount,
                  ),
                  format: dashboardCount,
                ),
              if (comparable && comparison.discountTotalMinor != null)
                _ComparisonRowData(
                  key: 'comparison-discounts',
                  current: contributors('discounts', l10n.dashboardDiscounts),
                  prior: contributors(
                    'prior_discounts',
                    l10n.dashboardDiscounts,
                  ),
                  label: l10n.dashboardDiscounts,
                  delta: ComparisonDelta.of(
                    report.discountTotalMinor,
                    comparison.discountTotalMinor,
                  ),
                  format: money,
                ),
            ],
          )
        : null;

    // The distribution tab uses hourly data for a day and a daily series for longer windows.
    final analyticsStart =
        salesByHour ?? salesByDay ?? (showLimitedNote ? limitedNote : null);

    final previous = previousOverviewWindow(window, report);
    final gauge = _SalesGaugeCard(
      currentMinor: report.netSalesMinor,
      priorMinor: comparable ? comparison?.netSalesMinor : null,
      noPreviousSales:
          comparison?.netSalesMinor == 0 &&
          groups?.priorCurrencies.isEmpty == true,
      currencyCode: windowCurrency,
      window: window,
      onCurrent: contributors('net', l10n.overviewNet),
      onPrevious: !comparable || !canInspect || isDemo || previous == null
          ? null
          : () => showOverviewContributors(
              context,
              metric: 'net',
              title: l10n.overviewNet,
              currencyCode: windowCurrency,
              windowOverride: previous,
            ),
    );
    final zones = <List<Widget>>[
      [_KpiGrid(cards: primaryKpis)],
      [
        _OverviewInsights(
          gauge: gauge,
          payments: paymentMix,
          branches: branches,
          time: analyticsStart,
          preferTime: salesByDay != null,
        ),
      ],
      [if (!SupportModeScope.of(context)) recentOrders],
      [
        if (operationsPanel != null) operationsPanel!,
        _KpiGrid(cards: secondaryKpis, wideColumns: secondaryKpis.length),
        _PairRow(
          sections: [topItems, if (shiftCashCard != null) shiftCashCard],
        ),
      ],
      [
        if (comparisonStrip != null) comparisonStrip,
        if (groups?.sameTime case final sameTime?)
          SameTimeComparisonCard(comparison: sameTime, canInspect: canInspect),
        banner,
      ],
      if (remaining.isNotEmpty) [_TwoColumn(sections: remaining)],
    ];
    return _OverviewSections(
      padding: OverviewVisuals.isPhone(context)
          ? const EdgeInsets.fromLTRB(12, 8, 12, 12)
          : const EdgeInsets.all(RestoflowSpacing.lg),
      children: _zoned(
        zones,
        zoneGap: OverviewVisuals.isPhone(context) ? 8 : 20,
      ),
    );
  }

  /// F0.5: was `method == 'cash' ? … : method`, which leaked the raw `card` /
  /// `bit` / `external` wire tokens into the owner's payment summary. Delegates
  /// to the ONE shared mapper so this surface and the order sheet can never
  /// disagree about what a tender is called.
  static String _methodLabel(AppLocalizations l10n, String method) =>
      paymentMethodLabel(l10n, method);

  /// CLIENT-C: which method the compact daily tender trend shows.
  ///
  /// Deterministic, and deliberately not a control: cash when the window has
  /// any, otherwise the method that carried the most money. A selector would
  /// add interactive state to a secondary strip, and — more importantly — a
  /// chart whose subject can change silently is a chart whose numbers get
  /// attributed to the wrong tender. The heading always names what is drawn.
  static String _trendMethodFor(List<PaymentMethodLine> methods) {
    for (final m in methods) {
      if (m.method == 'cash') return 'cash';
    }
    return methods
        .reduce((a, b) => a.totalMinor >= b.totalMinor ? a : b)
        .method;
  }
}

/// Sections share the page scroll view with its header and readiness panel.
class _OverviewSections extends StatelessWidget {
  const _OverviewSections({
    required this.children,
    required this.padding,
    super.key,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      // The report occupies one ListView paint layer. Cache its sections so
      // chart tooltip layout cannot repaint unrelated KPI/table surfaces.
      children: [
        for (final child in children)
          if (child is SizedBox) child else RepaintBoundary(child: child),
      ],
    ),
  );
}

/// One row of the CLIENT-B comparison strip: a label, a comparison, and the
/// formatter that turns its integer values into display text.
///
/// [format] receives integer minor units for money and a plain count otherwise,
/// so the row itself never decides what a number means — and never divides.
class _ComparisonRowData {
  const _ComparisonRowData({
    required this.key,
    required this.label,
    required this.delta,
    required this.format,
    required this.current,
    required this.prior,
  });

  final String key;
  final String label;
  final ComparisonDelta delta;
  final String Function(int value) format;
  final VoidCallback? current;
  final VoidCallback? prior;
}

/// DASHBOARD-OWNER-ANALYTICS-PHASE-A (CLIENT-B) — the period-comparison strip.
///
/// A compact card that answers one question — "compared with what, and by how
/// much" — for the metrics that have no delta anywhere else. Its title states
/// the comparison window in words, which is where the `today` honesty lives:
/// the server compares a PARTIAL today against a COMPLETE yesterday, so the
/// heading says "all of yesterday" rather than implying an elapsed-time match
/// the backend does not compute.
///
/// DIRECTION IS NOT DESIRABILITY here, and the rendering says so. The KPI cards
/// tone their deltas success/danger because more sales is unambiguously better;
/// these two are not like that. More discount may be a successful promotion or
/// a leak, and fewer completed orders may mean a quiet day or an unpaid
/// backlog. So the arrow shows the direction and the colour stays neutral —
/// the owner is told what moved, not what to feel about it.
///
/// A metric with no honest basis (a prior of zero, or one the server did not
/// send) renders an em dash. A measured no-change renders a real zero, because
/// "did not move" and "cannot be compared" are different answers.
class _ComparisonStrip extends StatelessWidget {
  const _ComparisonStrip({required this.title, required this.rows});

  final String title;
  final List<_ComparisonRowData> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return OverviewSectionCard(
      key: const Key('period-comparison-card'),
      title: title,
      children: [for (final row in rows) _ComparisonRow(data: row)],
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({required this.data});

  final _ComparisonRowData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final delta = data.delta;

    // Deliberately NOT Icons.arrow_upward/arrow_downward: those are the KPI
    // cards' TONED trend arrows, and reusing them here would make a neutral
    // directional mark indistinguishable from a success/danger judgement — on
    // screen and in every `find.byIcon` assertion in the suite.
    final (IconData? icon, String text) = switch (delta.state) {
      // An em dash, never a percentage against nothing.
      ComparisonState.noBasis => (null, '—'),
      ComparisonState.flat => (Icons.remove, _text(delta)),
      ComparisonState.increase => (Icons.north, _text(delta)),
      ComparisonState.decrease => (Icons.south, _text(delta)),
    };

    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: RestoflowSpacing.sm),
      child: OverviewValueRow(
        label: Text(data.label, style: theme.textTheme.titleSmall),
        value: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (icon != null) ...[
              Icon(icon, size: RestoflowIconSizes.xs, color: muted),
              const SizedBox(width: RestoflowSpacing.xs),
            ],
            Flexible(
              child: Text(
                key: Key('${data.key}-delta'),
                text,
                textAlign: TextAlign.end,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (data.current == null) return content;
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<bool>(
      tooltip: data.label,
      onSelected: (previous) =>
          previous ? data.prior?.call() : data.current?.call(),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: false,
          child: Text(
            l10n.overviewLabelValue(
              l10n.overviewSelectedPeriod,
              data.format(delta.current),
            ),
          ),
        ),
        if (delta.prior case final value?)
          PopupMenuItem(
            value: true,
            child: Text(
              l10n.overviewLabelValue(
                l10n.overviewPreviousPeriod,
                data.format(value),
              ),
            ),
          ),
      ],
      child: content,
    );
  }

  /// The signed change and the signed percentage, e.g. `+₪4.00 · +5%`.
  ///
  /// Both come straight from [ComparisonDelta] — integer minor units and
  /// truncating integer percentage — so no money is ever divided into a double
  /// on the way to the screen. A negative amount already carries its sign from
  /// [MoneyFormatter]; only a positive one needs the `+` added.
  String _text(ComparisonDelta delta) {
    final absolute = delta.absolute!;
    final percent = delta.percent!;
    final amount = absolute > 0
        ? '+${data.format(absolute)}'
        : data.format(absolute);
    final pct = "${percent > 0 ? '+' : ''}${dashboardCount(percent)}%";
    return '$amount · $pct';
  }
}

/// DASHBOARD-OWNER-ANALYTICS-PHASE-A (CLIENT-A) — the daily sales trend.
///
/// The multi-day counterpart of the sales-by-hour card, and deliberately the
/// SAME component: [RestoflowAreaChart], not the unused [RestoflowBarChart]. The
/// bar chart was considered and rejected on two concrete grounds — it has no
/// selection/tooltip API at all, so the per-day figures this card exists to
/// expose would have nowhere to go, and it labels every bar with no
/// subsampling, which a 30-day window cannot fit. Matching the hourly chart also
/// means an owner reads one visual language for "sales over time" regardless of
/// which range they picked.
///
/// The metric is BILLED NET (`net_minor`) — the same figure as the "Net sales"
/// KPI above it and the same figure the hourly curve plots, so the bars sum to
/// the headline. Collected cash is deliberately NOT overlaid: billed and
/// collected are different facts, and drawing them as one unlabelled series is
/// exactly the confusion the server split them to prevent.
///
/// Every state is honest and LOCAL to this card — a failed series never removes
/// the KPIs, the payment mix, or the rest of the Overview:
///
///  * loading  -> a spinner, never a zeroed chart;
///  * missing  -> "range unavailable" (the RPC is not deployed on this database
///                yet), which is not the same claim as "no sales";
///  * empty    -> "no report data", the server's real answer;
///  * error    -> the shared error state.
class _SalesByDayCard extends ConsumerWidget {
  const _SalesByDayCard({
    required this.queryKey,
    required this.currencyCode,
    required this.canInspect,
  });
  final bool canInspect;

  /// OPS-043 Phase 5A: the WINDOW's currency. The series envelope carries its
  /// own, and the axis/tooltip must not contradict the KPI row.
  final String currencyCode;

  final OwnerSalesSeriesQueryKey queryKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(ownerSalesSeriesForKeyProvider(queryKey));
    return OverviewSectionCard(
      key: const Key('sales-by-day-card'),
      icon: Icons.bar_chart_rounded,
      surface: OverviewSurface.analytics,
      title: l10n.overviewNetByDay,
      children: [
        const SizedBox(height: RestoflowSpacing.sm),
        async.when(
          loading: () => const Padding(
            key: Key('sales-by-day-loading'),
            padding: EdgeInsets.symmetric(vertical: RestoflowSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => RestoflowStateView(
            key: const Key('sales-by-day-error'),
            icon: Icons.error_outline,
            tone: RestoflowTone.danger,
            message: l10n.dashboardReportsError,
          ),
          data: (series) => _seriesBody(context, l10n, series),
        ),
      ],
    );
  }

  Widget _seriesBody(
    BuildContext context,
    AppLocalizations l10n,
    OwnerSalesSeries series,
  ) {
    if (!series.supported) {
      return RestoflowStateView(
        key: const Key('sales-by-day-unavailable'),
        icon: Icons.event_busy_outlined,
        message: l10n.dashboardRangeUnavailable,
      );
    }
    final peak = series.peakByNet;
    if (peak == null) {
      return RestoflowStateView(
        key: const Key('sales-by-day-empty'),
        icon: Icons.inbox_outlined,
        message: l10n.dashboardNoReportData,
      );
    }

    String money(int amountMinor) =>
        MoneyFormatter.formatMinor(amountMinor, currencyCode);

    // The chart datum carries only a short label and an int, so the tooltip
    // needs a way back to the full bucket. Keyed by IDENTITY, not by the axis
    // label: a 30-day window can span a short month and repeat a day-of-month,
    // and a label lookup would then tooltip the wrong day's money.
    final byDatum = Map<RestoflowAreaDatum, OwnerSalesSeriesBucket>.identity();
    final points = <RestoflowAreaDatum>[];
    for (final bucket in series.buckets) {
      final datum = RestoflowAreaDatum(
        label: bucket.day.dayOfMonthLabel,
        value: bucket.netMinor,
      );
      byDatum[datum] = bucket;
      points.add(datum);
    }
    final peakLabel = money(peak.netMinor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canInspect)
          _ChartOrdersMenu<OwnerSalesSeriesBucket>(
            label: l10n.dashboardOrders,
            entries: series.buckets,
            entryLabel: (b) =>
                l10n.overviewLabelValue(b.day.label, money(b.netMinor)),
            onSelected: (b) {
              final day = DateTime.utc(
                b.day.year,
                b.day.month,
                b.day.dayOfMonth,
              );
              showOverviewContributors(
                context,
                metric: 'net',
                title: l10n.dashboardNetSales,
                currencyCode: currencyCode,
                windowOverride: AnalyticsWindow.custom(day, day),
              );
            },
          ),
        _OverviewChartSurface(
          child: RestoflowAreaChart(
            lineColor: const Color(0xFF008F6A),
            maxLabels: MediaQuery.textScalerOf(context).scale(14) > 20 ? 3 : 5,
            key: const Key('sales-by-day-chart'),
            height: 260,
            points: points,
            peakValueLabel: peakLabel,
            yAxisTicks: _axisTicksFor(peak.netMinor),
            yAxisLabelBuilder: money,
            smooth: true,
            // The full branch-local date, the day's net, and its order count — the
            // three things an owner asks of a bar. The date is the server's exact
            // calendar label, never a device-timezone re-render.
            tooltipBuilder: (datum) {
              final bucket = byDatum[datum];
              if (bucket == null) return money(datum.value);
              return '${bucket.day.label}\n${money(bucket.netMinor)}\n'
                  '${dashboardCount(bucket.orderCount)} · ${l10n.dashboardOrders}';
            },
            semanticsLabel: l10n.dashboardSalesByDaySemantics(
              peak.day.label,
              peakLabel,
            ),
          ),
        ),
      ],
    );
  }
}

/// A keyboard-accessible list of the same buckets as the chart tooltip.
class _ChartOrdersMenu<T> extends StatelessWidget {
  const _ChartOrdersMenu({
    required this.label,
    required this.entries,
    required this.entryLabel,
    required this.onSelected,
  });
  final String label;
  final List<T> entries;
  final String Function(T) entryLabel;
  final ValueChanged<T> onSelected;
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: PopupMenuButton<T>(
      tooltip: label,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final entry in entries)
          PopupMenuItem(value: entry, child: Text(entryLabel(entry))),
      ],
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long_outlined, size: 18),
            const SizedBox(width: 6),
            Text(label),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    ),
  );
}

/// Chart chrome uses the existing painter, raw points, ticks and interactions.
/// Its typography/grid overrides never reach other dashboard widgets.
class _OverviewChartSurface extends StatelessWidget {
  const _OverviewChartSurface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = RestoflowBrandPalette.from(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          onSurfaceVariant: const Color(0xFF69847A),
          onSurface: OverviewVisuals.deep,
        ),
        textTheme: theme.textTheme.copyWith(
          bodySmall: theme.textTheme.bodySmall?.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
          labelSmall: theme.textTheme.labelSmall?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        extensions: [
          for (final extension in theme.extensions.values)
            if (extension is! RestoflowBrandPalette) extension,
          palette.copyWith(chartGridLight: const Color(0xFFDDEDE5)),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00D0F0DF), Color(0x80E4F5EC)],
          ),
        ),
        child: child,
      ),
    );
  }
}

class _ChartPeakValue extends StatelessWidget {
  const _ChartPeakValue({required this.value, required this.semanticsLabel});
  final String value;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel,
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        value,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: OverviewVisuals.deep,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

/// The exact same scoped branch rows supply both the amounts and their bars.
class _OverviewBranchBars extends StatelessWidget {
  const _OverviewBranchBars({required this.rows, required this.onSelected});
  final List<OverviewSalesGroup> rows;
  final ValueChanged<OverviewSalesGroup>? onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = rows.fold<int>(0, (sum, row) => sum + row.netMinor);
    return Column(
      key: const Key('sales-by-branch-card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows)
          InkWell(
            onTap: onSelected == null ? null : () => onSelected!(row),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  SectionRow(
                    label: row.label,
                    secondary: l10n.overviewLabelValue(
                      l10n.dashboardOrders,
                      dashboardCount(row.count),
                    ),
                    trailingValue: MoneyFormatter.formatMinor(
                      row.netMinor,
                      row.currency,
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: ExcludeSemantics(
                      child: LinearProgressIndicator(
                        value: total <= 0
                            ? 0
                            : (row.netMinor / total).clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: const Color(0xffe8eeea),
                        color: OverviewVisuals.deep,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AnalyticsColumns extends MultiChildRenderObjectWidget {
  const _AnalyticsColumns({
    required this.flexes,
    required this.direction,
    required super.children,
  });
  final List<int> flexes;
  final TextDirection direction;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAnalyticsColumns(flexes, direction);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderAnalyticsColumns renderObject,
  ) {
    renderObject.configure(flexes, direction);
  }
}

class _AnalyticsParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderAnalyticsColumns extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _AnalyticsParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _AnalyticsParentData> {
  _RenderAnalyticsColumns(this._flexes, this._direction);
  List<int> _flexes;
  TextDirection _direction;

  void configure(List<int> flexes, TextDirection direction) {
    if (listEquals(_flexes, flexes) && _direction == direction) return;
    _flexes = flexes;
    _direction = direction;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _AnalyticsParentData) {
      child.parentData = _AnalyticsParentData();
    }
  }

  @override
  void performLayout() {
    const gap = 16.0;
    final width = constraints.maxWidth;
    final total = _flexes.fold(0, (sum, flex) => sum + flex);
    final unit = (width - gap * (childCount - 1)) / total;
    var height = 0.0;
    var child = firstChild;
    var index = 0;
    while (child != null) {
      child.layout(
        BoxConstraints.tightFor(width: unit * _flexes[index]),
        parentUsesSize: true,
      );
      if (child.size.height > height) height = child.size.height;
      child = (child.parentData! as _AnalyticsParentData).nextSibling;
      index++;
    }
    size = constraints.constrain(Size(width, height));
    var cursor = 0.0;
    child = firstChild;
    index = 0;
    while (child != null) {
      final cardWidth = unit * _flexes[index];
      child.layout(
        // A minimum aligns the surfaces without creating a tight-height
        // relayout boundary. Asynchronous tender/history content must be able
        // to grow and invalidate this row's natural-height measurement.
        BoxConstraints(
          minWidth: cardWidth,
          maxWidth: cardWidth,
          minHeight: height,
        ),
        parentUsesSize: true,
      );
      final data = child.parentData! as _AnalyticsParentData;
      data.offset = Offset(
        _direction == TextDirection.rtl ? width - cursor - cardWidth : cursor,
        0,
      );
      cursor += cardWidth + gap;
      child = data.nextSibling;
      index++;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Secondary cards pair only when their actual available width permits it.
class _PairRow extends StatelessWidget {
  const _PairRow({required this.sections});

  final List<Widget> sections;

  @override
  Widget build(BuildContext context) {
    if (sections.isEmpty) return const SizedBox.shrink();
    if (sections.length == 1) return sections.first;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >=
            720 * (MediaQuery.textScalerOf(context).scale(14) / 14)) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: sections[0]),
              const SizedBox(width: RestoflowSpacing.lg),
              Expanded(child: sections[1]),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _verticallySpaced(sections),
        );
      },
    );
  }
}

/// RF-127 — the remaining summaries in a balanced two-column grid at wide widths
/// (alternating so both columns fill), or a single column when narrow. Keeps all
/// summaries accessible without a wall of equal-weight cards.
class _TwoColumn extends StatelessWidget {
  const _TwoColumn({required this.sections});

  final List<Widget> sections;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumn =
            constraints.maxWidth >=
                720 * (MediaQuery.textScalerOf(context).scale(14) / 14) &&
            sections.length > 1;
        if (!twoColumn) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _verticallySpaced(sections),
          );
        }
        final left = <Widget>[];
        final right = <Widget>[];
        for (var i = 0; i < sections.length; i++) {
          (i.isEven ? left : right).add(sections[i]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Column(children: _verticallySpaced(left))),
            const SizedBox(width: RestoflowSpacing.lg),
            Expanded(child: Column(children: _verticallySpaced(right))),
          ],
        );
      },
    );
  }
}

/// RF-132 — the sales-by-hour y-axis tick values, derived from the REAL peak
/// with integer math only (DECISION D-007: no floating point anywhere near
/// money). Four evenly-spaced ticks at a "nice" whole-currency step (1/2/5 ×
/// 10^k major units) whose top tick covers the peak. Returns minor units; the
/// chart labels them through the caller's MoneyFormatter closure.
List<int> _axisTicksFor(int peakMinor) {
  if (peakMinor <= 0) return const [];
  // Ceiling of the peak in whole major units (100 minor = 1 major).
  final maxMajor = (peakMinor + 99) ~/ 100;
  var magnitude = 1;
  while (true) {
    for (final s in const [1, 2, 5]) {
      final stepMajor = s * magnitude;
      if (stepMajor * 4 >= maxMajor) {
        return [for (var i = 1; i <= 4; i++) i * stepMajor * 100];
      }
    }
    magnitude *= 10;
  }
}

/// The localized label for a reporting range (shared by the chrome subtitle and
/// the range chips).
String _rangeLabel(AppLocalizations l10n, ReportRange r) => switch (r) {
  ReportRange.today => l10n.dashboardRangeToday,
  ReportRange.yesterday => l10n.dashboardRangeYesterday,
  ReportRange.last7 => l10n.dashboardRangeLast7,
  ReportRange.last30 => l10n.dashboardRangeLast30,
  ReportRange.last60 => l10n.dashboardRangeLast60,
  ReportRange.last90 => l10n.dashboardRangeLast90,
};

/// The chrome subtitle: for today, the business-date "Report day: …" context
/// once the report is loaded; for other ranges, the range + branch-local window;
/// while the report is still loading, just the range label. Never fabricated —
/// only the loaded report's own labels are used.
String _subtitleFor(
  AppLocalizations l10n,
  ReportRange range,
  DashboardReport? report,
) {
  if (report == null) return _rangeLabel(l10n, range);
  if (range == ReportRange.today) {
    return '${l10n.dashboardReportDayLabel}: ${report.businessDateLabel}';
  }
  return _rangeSubtitle(l10n, report);
}

/// Joins [items] into a vertical run with a large gap between them. Gaps are only
/// placed BETWEEN present items (LIVE-UX-001), so a hidden/empty section leaves no
/// dangling double-space.
List<Widget> _verticallySpaced(List<Widget> items) => [
  for (var i = 0; i < items.length; i++) ...[
    if (i > 0) const SizedBox(height: RestoflowSpacing.lg),
    items[i],
  ],
];

/// V2.2 — flattens [zones] into one column, spacing WITHIN a zone at the normal
/// rhythm and BETWEEN zones at the wider one.
///
/// The wide step is what makes the grouping legible; without it the zones exist
/// only in this source file. Empty zones are skipped entirely — a range with no
/// comparison, or a real-mode report with no per-branch rows, must not leave a
/// double gap where a group would have been (the same LIVE-UX-001 rule
/// [_verticallySpaced] follows, one level up).
List<Widget> _zoned(List<List<Widget>> zones, {double zoneGap = 20}) {
  final out = <Widget>[];
  for (final zone in zones) {
    if (zone.isEmpty) continue;
    if (out.isNotEmpty) {
      out.add(SizedBox(height: zoneGap));
    }
    out.addAll(_verticallySpaced(zone));
  }
  return out;
}

/// RF-REPORT-003 — the Overview's "Shift & cash" card: TODAY's closed-shift cash
/// reconciliation (counts + expected/counted/variance aggregate) and the last
/// closed shift. Money is integer-minor formatted here; variance is tinted calmly
/// (never a dramatic red). A day with no closed shifts shows a calm empty state.
class _ShiftCashCard extends StatelessWidget {
  const _ShiftCashCard({
    required this.shiftCash,
    required this.currencyCode,
    required this.isToday,
    required this.canInspect,
  });

  final ShiftCash shiftCash;
  final String? currencyCode;
  final bool canInspect;

  /// RF-REPORT-004 — the selected range, so the "closed" count reads "closed
  /// today" for today and range-neutral "closed" otherwise.
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final verifiedCurrency = currencyCode;
    String money(int m) => MoneyFormatter.formatMinor(m, verifiedCurrency!);
    VoidCallback? inspect(bool open) => !canInspect
        ? null
        : () => showOverviewShiftRecords(
            context,
            open: open,
            shiftCash: shiftCash,
            demoCurrency: verifiedCurrency,
          );

    final last = shiftCash.lastClosedShift;
    // RF-REPORT-004: the additional closed shifts beyond the one shown in detail.
    // Exclude the last-closed by SHIFT ID (not positionally) so a payload whose
    // last_closed_shift is null/absent while recent_closed_shifts is non-empty
    // still shows ALL recent shifts rather than silently dropping the first one.
    final more = last == null
        ? shiftCash.recentClosedShifts
        : shiftCash.recentClosedShifts
              .where((s) => s.shiftId != last.shiftId)
              .toList(growable: false);
    final closedLabel = isToday
        ? dashboardCountsLabel(
            l10n.dashboardShiftClosedToday(shiftCash.closedShiftCount),
          )
        : dashboardCountsLabel(
            l10n.dashboardShiftClosedInRange(shiftCash.closedShiftCount),
          );

    return OverviewSectionCard(
      key: const Key('shift-cash-card'),
      icon: Icons.account_balance_wallet_outlined,
      surface: OverviewSurface.sage,
      title: l10n.dashboardShiftCashTitle,
      children: [
        const SizedBox(height: RestoflowSpacing.sm),
        // DESIGN-SYSTEM-STATUS-PILL-OVERFLOW-001 — the LayoutBuilder +
        // ConstrainedBox + FittedBox(scaleDown) that F3 wrapped these two pills
        // in are gone. `RestoflowStatusPill` now refuses to exceed the box it
        // is handed, so the defence belongs to the component and repeating it
        // here would only shrink a counted label below the text scale the user
        // asked for. A plain Wrap is once again the whole story.
        Wrap(
          spacing: RestoflowSpacing.sm,
          runSpacing: RestoflowSpacing.xs,
          children: [
            _MaybeTappableRow(
              key: const Key('shift-closed-records'),
              onTap: inspect(false),
              child: RestoflowStatusPill(
                label: closedLabel,
                tone: RestoflowTone.info,
              ),
            ),
            _MaybeTappableRow(
              key: const Key('shift-open-records'),
              onTap: inspect(true),
              child: RestoflowStatusPill(
                label: dashboardCountsLabel(
                  l10n.dashboardShiftOpenNow(shiftCash.openShiftCount),
                ),
                tone: RestoflowTone.neutral,
              ),
            ),
          ],
        ),
        if (!shiftCash.hasClosedShifts) ...[
          const SizedBox(height: RestoflowSpacing.md),
          Text(
            isToday
                ? l10n.dashboardShiftNoneToday
                : l10n.dashboardShiftNoneRange,
            key: const Key('shift-cash-empty'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ] else if (verifiedCurrency == null) ...[
          _MaybeTappableRow(
            onTap: inspect(false),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(l10n.overviewShiftCurrencyUnavailable),
            ),
          ),
        ] else ...[
          _MaybeTappableRow(
            onTap: inspect(false),
            child: SectionRow(
              label: l10n.dashboardShiftExpectedCash,
              icon: Icons.payments_outlined,
              trailingValue: money(shiftCash.expectedCashMinor),
            ),
          ),
          _MaybeTappableRow(
            onTap: inspect(false),
            child: SectionRow(
              label: l10n.dashboardCountedCash,
              icon: Icons.account_balance_wallet_outlined,
              trailingValue: money(shiftCash.countedCashMinor),
            ),
          ),
          _MaybeTappableRow(
            onTap: inspect(false),
            child: _VarianceRow(
              label: l10n.dashboardCashVariance,
              varianceMinor: shiftCash.varianceMinor,
              currencyCode: verifiedCurrency,
            ),
          ),
          if (last != null) ...[
            const Divider(height: RestoflowSpacing.xl),
            _LastClosedShift(shift: last, currencyCode: verifiedCurrency),
          ],
          if (more.isNotEmpty) ...[
            const SizedBox(height: RestoflowSpacing.sm),
            _RecentShiftsList(shifts: more, currencyCode: verifiedCurrency),
          ],
        ],
      ],
    );
  }
}

/// A cash-variance row whose value is CALMLY tinted (never dramatic): exact = the
/// default text colour, overage = success, shortage = warning. Integer minor.
class _VarianceRow extends StatelessWidget {
  const _VarianceRow({
    required this.label,
    required this.varianceMinor,
    required this.currencyCode,
  });

  final String label;
  final int varianceMinor;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = varianceMinor == 0
        ? RestoflowTone.neutral
        : (varianceMinor > 0 ? RestoflowTone.success : RestoflowTone.warning);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tone.styleOf(theme).container.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: OverviewValueRow(
        label: Text(label, style: theme.textTheme.bodyMedium),
        value: Text(
          MoneyFormatter.formatMinor(varianceMinor, currencyCode),
          key: const Key('shift-cash-variance'),
          textAlign: TextAlign.end,
          style: theme.textTheme.titleSmall?.copyWith(
            color: varianceMinor == 0
                ? theme.colorScheme.onSurface
                : tone.styleOf(theme).accent,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// A compact summary of the most recent closed shift: which branch + when, who
/// opened/closed it, the RF-REPORT-004 per-shift detail (opening float, duration,
/// orders / collected / cash) when available, and its own cash variance (tinted
/// calmly). The detail rows only render when sourced (owner_report_range), so the
/// today-only fallback shows just branch/time/closed-by/variance.
class _LastClosedShift extends StatelessWidget {
  const _LastClosedShift({required this.shift, required this.currencyCode});

  final ClosedShiftSummary shift;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final subtitle = [
      if (shift.branchName.isNotEmpty) shift.branchName,
      if (shift.closedAtLabel.isNotEmpty) shift.closedAtLabel,
    ].join(' · ');
    return Container(
      key: const Key('shift-cash-last'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OverviewVisuals.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.dashboardShiftLastClosed,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: RestoflowSpacing.xxs),
            Text(subtitle, style: theme.textTheme.bodyMedium),
          ],
          if (shift.openedByName != null && shift.openedByName!.isNotEmpty)
            Text(
              l10n.dashboardShiftOpenedBy(shift.openedByName!),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          if (shift.closedByName.isNotEmpty)
            Text(
              l10n.dashboardShiftClosedBy(shift.closedByName),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ...[
            const SizedBox(height: RestoflowSpacing.xs),
            _ShiftDetailChips(shift: shift, currencyCode: currencyCode),
          ],
          const SizedBox(height: RestoflowSpacing.xs),
          _VarianceRow(
            label: l10n.dashboardCashVariance,
            varianceMinor: shift.varianceMinor,
            currencyCode: currencyCode,
          ),
        ],
      ),
    );
  }
}

/// RF-REPORT-004 — a compact Wrap of the per-shift detail (opening float,
/// duration, order count, collected, cash sales), each rendered only when its
/// value is present. Muted "Label value" pieces so the card stays readable and
/// RTL-correct without a heavy table.
class _ShiftDetailChips extends StatelessWidget {
  const _ShiftDetailChips({required this.shift, required this.currencyCode});

  final ClosedShiftSummary shift;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    String money(int m) => MoneyFormatter.formatMinor(m, currencyCode);
    final pieces = <String>[
      l10n.overviewLabelValue(
        l10n.dashboardShiftExpectedCash,
        money(shift.expectedCashMinor),
      ),
      l10n.overviewLabelValue(
        l10n.dashboardCountedCash,
        money(shift.countedCashMinor),
      ),
      if (shift.orderCount != null)
        '${l10n.dashboardOrders}: ${dashboardCount(shift.orderCount!)}',
      if (shift.collectedMinor != null)
        '${l10n.dashboardShiftCollected}: ${money(shift.collectedMinor!)}',
      if (shift.cashSalesMinor != null)
        '${l10n.dashboardCashSales}: ${money(shift.cashSalesMinor!)}',
      if (shift.openingFloatMinor != null)
        '${l10n.dashboardOpeningFloat}: ${money(shift.openingFloatMinor!)}',
      if (shift.durationMinutes != null)
        '${l10n.dashboardShiftDurationLabel}: '
            '${_shiftDurationText(l10n, shift.durationMinutes!)}',
    ];
    if (pieces.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: RestoflowSpacing.md,
      runSpacing: RestoflowSpacing.xxs,
      children: [
        for (final p in pieces)
          Text(
            p,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

/// RF-REPORT-004 — the remaining closed shifts in the range (beyond the one shown
/// in detail), inside a collapsible section so the card is not overloaded. Each
/// row is a compact branch · time · variance line with the per-shift detail
/// beneath it (when available).
class _RecentShiftsList extends StatelessWidget {
  const _RecentShiftsList({required this.shifts, required this.currencyCode});

  final List<ClosedShiftSummary> shifts;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Theme(
      // Drop the default ExpansionTile dividers so it reads as part of the card.
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: const Key('shift-cash-recent'),
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        title: Text(
          dashboardCountsLabel(l10n.dashboardShiftRecentTitle(shifts.length)),
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        children: [
          for (final s in shifts)
            Padding(
              padding: const EdgeInsets.only(bottom: RestoflowSpacing.sm),
              child: _RecentShiftTile(shift: s, currencyCode: currencyCode),
            ),
        ],
      ),
    );
  }
}

/// One row in the recent-shifts list: branch · closed time on the leading side,
/// a calmly-tinted variance on the trailing side, and the per-shift detail
/// beneath (when sourced).
class _RecentShiftTile extends StatelessWidget {
  const _RecentShiftTile({required this.shift, required this.currencyCode});

  final ClosedShiftSummary shift;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = shift.varianceMinor == 0
        ? RestoflowTone.neutral
        : (shift.varianceMinor > 0
              ? RestoflowTone.success
              : RestoflowTone.warning);
    final title = [
      if (shift.branchName.isNotEmpty) shift.branchName,
      if (shift.closedAtLabel.isNotEmpty) shift.closedAtLabel,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.bodyMedium)),
            Text(
              MoneyFormatter.formatMinor(shift.varianceMinor, currencyCode),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: shift.varianceMinor == 0
                    ? theme.colorScheme.onSurface
                    : tone.styleOf(theme).accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        ...[
          const SizedBox(height: RestoflowSpacing.xxs),
          _ShiftDetailChips(shift: shift, currencyCode: currencyCode),
        ],
      ],
    );
  }
}

/// RF-REPORT-004 — the honest "this range isn't available yet" panel shown in
/// live mode when owner_report_range isn't deployed and the range isn't today
/// (the range chips stay visible above so the owner can switch back).
/// REPORT-123 — the currency check is still running.
///
/// Distinct from [_CurrencySafetySection] on purpose: this state is temporary
/// and says so, while the unknown state is a verdict. Money is withheld in both
/// (the D3 rule does not relax while we wait), but only one of them tells the
/// owner that nothing is wrong yet. The counts that already arrived stay up.
class _CurrencyCheckPending extends StatelessWidget {
  const _CurrencyCheckPending({required this.report, required this.canInspect});
  final bool canInspect;

  final DashboardReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: const Key('reports-currency-pending'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RestoflowNoticeBanner(
          key: const Key('reports-currency-pending-banner'),
          title: l10n.dashboardCurrencyCheckPendingTitle,
          body: l10n.dashboardCurrencyCheckPending,
          icon: Icons.hourglass_empty,
          tone: RestoflowTone.info,
        ),
        const SizedBox(height: RestoflowSpacing.lg),
        // The money-shaped area the check will fill, as a skeleton rather than
        // a claim.
        const RestoflowSkeleton(height: 96),
        const SizedBox(height: RestoflowSpacing.md),
        const RestoflowSkeleton(height: 96),
        const SizedBox(height: RestoflowSpacing.lg),
        OverviewMetricCard(
          key: const Key('currency-pending-order-count'),
          onTap: canInspect
              ? () => showOverviewContributors(
                  context,
                  metric: 'orders',
                  title: l10n.dashboardOrders,
                )
              : null,
          style: RestoflowMetricCardStyle.kpi,
          tone: RestoflowTone.info,
          label: l10n.dashboardOrders,
          value: dashboardCount(report.orderCount),
          icon: Icons.receipt_long_outlined,
        ),
      ],
    );
  }
}

/// OPS-043 Phase 2B (D3) — what the Overview shows INSTEAD of merged money.
///
/// Two states share this widget because they share the rule: a figure that
/// would add unlike currencies together is never rendered.
///   * MIXED  — each currency's own totals, side by side, unconverted.
///   * UNKNOWN — nothing monetary at all, and an honest reason.
/// The non-money counts stay in both: an order count is a valid integer no
/// matter how many currencies the orders were taken in.
class _CurrencySafetySection extends StatelessWidget {
  const _CurrencySafetySection({
    required this.guard,
    required this.report,
    required this.canInspect,
  });
  final bool canInspect;

  final ReportCurrencyGuard guard;
  final DashboardReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (guard.mode == ReportMoneyMode.unknown) {
      // REPORT-123: money stays hidden, but an order count is a valid integer
      // however many currencies the orders were taken in — and it comes from
      // the report envelope, which SUCCEEDED. Blanking the whole page told the
      // owner nothing and made a recoverable failure look terminal.
      return Column(
        key: const Key('reports-currency-unavailable'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RestoflowNoticeBanner(
            key: const Key('reports-currency-unknown-banner'),
            title: l10n.dashboardCurrencyCheckUnavailableTitle,
            body: l10n.dashboardCurrencyCheckUnavailable,
            icon: Icons.currency_exchange_outlined,
            tone: RestoflowTone.warning,
          ),
          const SizedBox(height: RestoflowSpacing.lg),
          OverviewMetricCard(
            key: const Key('currency-safety-order-count'),
            onTap: canInspect
                ? () => showOverviewContributors(
                    context,
                    metric: 'orders',
                    title: l10n.dashboardOrders,
                  )
                : null,
            style: RestoflowMetricCardStyle.kpi,
            tone: RestoflowTone.info,
            label: l10n.dashboardOrders,
            value: dashboardCount(report.orderCount),
            icon: Icons.receipt_long_outlined,
          ),
        ],
      );
    }
    return Column(
      key: const Key('reports-currency-split'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RestoflowNoticeBanner(
          key: const Key('reports-currency-mixed-banner'),
          title: l10n.dashboardCurrencyMixedTitle,
          body: l10n.dashboardCurrencyMixedBody,
          icon: Icons.currency_exchange_outlined,
          tone: RestoflowTone.warning,
        ),
        const SizedBox(height: RestoflowSpacing.lg),
        for (final total in guard.totals)
          Padding(
            padding: const EdgeInsets.only(bottom: RestoflowSpacing.md),
            child: OverviewSectionCard(
              key: Key('currency-split-${total.currencyCode}'),
              title: currencySelectorLabel(total.currencyCode),
              children: [
                for (final entry in [
                  (
                    'net',
                    l10n.dashboardNetSales,
                    MoneyFormatter.formatMinor(
                      total.netMinor,
                      total.currencyCode,
                    ),
                  ),
                  (
                    'collected',
                    l10n.dashboardShiftCollected,
                    MoneyFormatter.formatMinor(
                      total.collectedMinor,
                      total.currencyCode,
                    ),
                  ),
                  (
                    'orders',
                    l10n.dashboardOrders,
                    dashboardCount(total.orderCount),
                  ),
                ])
                  InkWell(
                    onTap: canInspect
                        ? () => showOverviewContributors(
                            context,
                            metric: entry.$1,
                            title: entry.$2,
                            currencyCode: total.currencyCode,
                          )
                        : null,
                    child: SectionRow(
                      key: Key(
                        'currency-split-${entry.$1}-${total.currencyCode}',
                      ),
                      label: entry.$2,
                      trailingValue: entry.$3,
                    ),
                  ),
              ],
            ),
          ),
        // Non-money counts stay: an order count is a valid integer however many
        // currencies the orders were taken in.
        OverviewMetricCard(
          key: const Key('currency-safety-order-count'),
          onTap: canInspect
              ? () => showOverviewContributors(
                  context,
                  metric: 'orders',
                  title: l10n.dashboardOrders,
                )
              : null,
          style: RestoflowMetricCardStyle.kpi,
          tone: RestoflowTone.info,
          label: l10n.dashboardOrders,
          value: dashboardCount(report.orderCount),
          icon: Icons.receipt_long_outlined,
        ),
      ],
    );
  }
}

class _RangeUnavailable extends StatelessWidget {
  const _RangeUnavailable();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RestoflowStateView(
      key: const Key('reports-range-unavailable'),
      icon: Icons.event_busy_outlined,
      message: l10n.dashboardRangeUnavailable,
    );
  }
}

/// The header subtitle for a non-today range: the range label plus its
/// branch-local start→end window when known (single-day windows collapse to one
/// date). Plain data strings — the range label is localized chrome.
String _rangeSubtitle(AppLocalizations l10n, DashboardReport report) {
  final label = _rangeLabel(l10n, report.range);
  final start = report.rangeStartLabel;
  final end = report.rangeEndLabel;
  if (start != null && end != null && start.isNotEmpty && end.isNotEmpty) {
    return start == end ? '$label · $end' : '$label · $start → $end';
  }
  return label;
}

/// Formats a whole-minute shift duration as a localized "Xh Ym" data string.
String _shiftDurationText(AppLocalizations l10n, int minutes) {
  final safe = minutes < 0 ? 0 : minutes;
  return dashboardCountsLabel(
    l10n.dashboardShiftDurationValue(safe ~/ 60, safe % 60),
  );
}

/// DASHBOARD-OWNER-ANALYTICS-PHASE-A (CLIENT-C) — the payment mix, enriched.
///
/// The donut and its legend stay; each legend row now answers what an owner
/// actually asks of a tender line — how much, how many, what share of the money
/// that came in, and how big a typical payment is. Every figure is integer
/// minor units or an integer count, computed by [PaymentMethodAnalytics] from
/// what the report already returned. No extra request, no estimate.
///
/// RECORDED TENDER ONLY. These are the completed payments staff recorded at the
/// till. RestoFlow has no acquirer integration, so the card carries a caption
/// saying exactly that: nothing here is a processor approval, a reconciliation
/// or a settlement, and the wording must never imply one.
///
/// Each tender opens completed payment records using its server method token.
class _PaymentMixCard extends StatelessWidget {
  const _PaymentMixCard({
    required this.analytics,
    required this.currencyCode,
    required this.totalCollectedMinor,
    this.onTapMethod,
    this.onTapTotal,
    this.trend,
  });

  final List<PaymentMethodAnalytics> analytics;
  final String currencyCode;
  final int totalCollectedMinor;
  final void Function(String method)? onTapMethod;
  final VoidCallback? onTapTotal;
  final Widget? trend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final methods = [...analytics]
      ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
    String money(int amountMinor) =>
        MoneyFormatter.formatMinor(amountMinor, currencyCode);
    final segments = [
      for (final m in methods)
        RestoflowDonutSegment(
          value: m.amountMinor,
          color: paymentTenderColorOf(context, m.method),
          label: paymentMethodLabel(l10n, m.method),
        ),
    ];
    final donut = _InteractivePaymentRing(
      methods: methods,
      segments: segments,
      totalLabel: money(totalCollectedMinor),
      summaryLabel: l10n.dashboardShiftCollected,
      onMethod: onTapMethod,
      onTotal: onTapTotal,
    );
    final legend = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (methods.isEmpty) Text(l10n.dashboardNoDataForRange),
        for (final (i, m) in methods.indexed) ...[
          if (i > 0) const Divider(height: 6),
          _MaybeTappableRow(
            key: Key('payment-mix-row-${m.method}'),
            onTap: onTapMethod == null || m.method.isEmpty
                ? null
                : () => onTapMethod!(m.method),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: paymentTenderColorOf(context, m.method),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          paymentMethodLabel(l10n, m.method),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    money(m.amountMinor),
                    key: Key('payment-amount-${m.method}'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    [
                      dashboardCountsLabel(
                        l10n.dashboardRecordedPaymentsCount(m.count),
                      ),
                      if (m.shareBps != null && totalCollectedMinor > 0)
                        l10n.dashboardShareOfCollected(
                          formatShareBps(
                            ((m.amountMinor * 1000 +
                                        totalCollectedMinor ~/ 2) ~/
                                    totalCollectedMinor) *
                                10,
                          ),
                        ),
                      if (m.averageMinor case final avg?)
                        l10n.dashboardAvgRecordedPayment(money(avg)),
                    ].join(' · '),
                    key: Key('payment-meta-${m.method}'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
    return OverviewSectionCard(
      key: const Key('payment-mix-card'),
      title: l10n.dashboardPaymentMix,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >=
                250 * MediaQuery.textScalerOf(context).scale(14) / 14) {
              return Row(
                children: [
                  donut,
                  const SizedBox(width: 12),
                  Expanded(child: legend),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: donut),
                const SizedBox(height: 8),
                legend,
              ],
            );
          },
        ),
        if (trend case final t?) ...[const SizedBox(height: 10), t],
        const Divider(height: 16),
        Text(
          l10n.dashboardRecordedTendersNote,
          key: const Key('payment-recorded-tenders-note'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// DASHBOARD-OWNER-ANALYTICS-PHASE-A (CLIENT-D) — the dine-in / takeaway split.
///
/// Reads the SAME `owner_sales_series` entry the daily sales trend and the
/// per-method tender strip already watch — same query key, same family — so the
/// whole Overview still makes exactly ONE series request per multi-day range.
///
/// SINGLE-DAY RANGES DO NOT GET THIS CARD. `owner_report_range` carries no
/// order-type breakdown, and today/yesterday deliberately never ask for a
/// series (CLIENT-A). Adding a request here to fill one card would quietly
/// double the page's cost on its default range, so the card is simply absent
/// instead — the caller passes no key for those ranges.
///
/// Two figures per type, and they answer different questions: the SHARE is a
/// share of ORDERS, said in words, and the money beside it is that type's billed
/// net. One unlabelled "share" next to an amount would be read as whichever the
/// reader assumed.
///
/// Each reported type opens its matching orders in the selected window.
class _OrderTypeCard extends ConsumerWidget {
  const _OrderTypeCard({
    required this.queryKey,
    required this.currencyCode,
    this.onTapOrderType,
  });

  final OwnerSalesSeriesQueryKey queryKey;
  final String currencyCode;

  /// Opens the order list for one type. Null keeps every row display-only.
  final void Function(String orderType)? onTapOrderType;

  bool _isTappable(String orderType) =>
      onTapOrderType != null && orderType.isNotEmpty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(ownerSalesSeriesForKeyProvider(queryKey));
    final series = async.valueOrNull;
    // Loading, failed, unavailable, or an empty window: no card. Nothing here
    // is worth a placeholder of its own — the daily trend above already reports
    // the state of this exact series, and repeating it would be noise. What
    // matters is that ZERO rows are drawn rather than zero-valued ones.
    if (series == null || !series.supported || series.isEmpty) {
      return const SizedBox.shrink();
    }
    final rows = aggregateOrderTypeAnalytics(series.buckets);
    if (rows.isEmpty) return const SizedBox.shrink();

    String money(int amountMinor) =>
        MoneyFormatter.formatMinor(amountMinor, currencyCode);

    return OverviewSectionCard(
      key: const Key('order-type-card'),
      title: l10n.dashboardSalesByOrderType,
      children: [
        for (final row in rows)
          _MaybeTappableRow(
            key: Key('order-type-row-${row.orderType}'),
            onTap: _isTappable(row.orderType)
                ? () => onTapOrderType!(row.orderType)
                : null,
            child: SectionRow(
              label: orderTypeLabel(l10n, row.orderType),
              // Count first (the existing "N · Orders" idiom), then the share
              // with its denominator spelled out.
              secondary: [
                '${dashboardCount(row.orderCount)} · ${l10n.dashboardOrders}',
                if (row.shareBps case final bps?)
                  l10n.dashboardShareOfOrders(formatShareBps(bps)),
              ].join(' · '),
              trailingValue: money(row.netMinor),
            ),
          ),
      ],
    );
  }
}

/// DASHBOARD-OWNER-ANALYTICS-PHASE-A (CLIENT-C) — the compact per-method daily
/// tender trend, for the multi-day ranges.
///
/// Reads the SAME `owner_sales_series` entry the daily sales trend already
/// loaded — same query key, same family — so this adds NO request. On today and
/// yesterday it is never built, because those ranges deliberately never ask for
/// a series at all.
///
/// ONE method, named in the heading. Four overlapping lines in a card this size
/// would be decoration rather than information, and an unlabelled multi-series
/// chart is exactly how a reader ends up attributing one method's money to
/// another. The method is chosen deterministically — cash when the window has
/// any, otherwise the method that carried the most — so the chart never changes
/// what it is showing without the heading changing with it.
///
/// [RestoflowBarChart] rather than the area chart used for the headline trend:
/// this is a secondary strip inside another card, it needs no tooltip, and the
/// bar chart's compact single-hue rendering is what it was built for. Its axis
/// labels every bar with no subsampling, so a 30-day window would draw thirty
/// overlapping numbers — the labels are therefore thinned here, which the
/// component supports natively by passing an empty label.
class _MethodTrendStrip extends ConsumerWidget {
  const _MethodTrendStrip({
    required this.queryKey,
    required this.method,
    required this.canInspect,
    required this.currencyCode,
  });

  final OwnerSalesSeriesQueryKey queryKey;
  final String method;
  final bool canInspect;
  final String currencyCode;

  /// At most this many x-axis labels; the rest render blank so 30 days stay
  /// readable in a narrow card.
  static const int _maxLabels = 7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final series = ref
        .watch(ownerSalesSeriesForKeyProvider(queryKey))
        .valueOrNull;
    // Loading, failed, or a server without the series RPC: the strip simply is
    // not there. The payment analytics above it come from a different call and
    // must keep rendering — one missing capability may not take another
    // surface's data down with it.
    if (series == null || !series.supported || series.isEmpty) {
      return const SizedBox.shrink();
    }

    final amounts = <int>[
      for (final bucket in series.buckets) _amountFor(bucket),
    ];
    if (amounts.every((a) => a == 0)) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final step = (series.buckets.length / _maxLabels).ceil().clamp(
      1,
      series.buckets.length,
    );
    final peak = amounts.reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          key: const Key('payment-method-trend-title'),
          l10n.dashboardMethodTrendTitle(paymentMethodLabel(l10n, method)),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: RestoflowSpacing.sm),
        if (canInspect)
          _ChartOrdersMenu<OwnerSalesSeriesBucket>(
            label: l10n.ordersDetailPayment,
            entries: series.buckets,
            entryLabel: (b) => l10n.overviewLabelValue(
              b.day.label,
              MoneyFormatter.formatMinor(_amountFor(b), currencyCode),
            ),
            onSelected: (b) {
              final day = DateTime.utc(
                b.day.year,
                b.day.month,
                b.day.dayOfMonth,
              );
              showOverviewContributors(
                context,
                metric: 'tender',
                title: paymentMethodLabel(l10n, method),
                filter: method,
                currencyCode: currencyCode,
                windowOverride: AnalyticsWindow.custom(day, day),
              );
            },
          ),
        RestoflowBarChart(
          key: const Key('payment-method-trend-chart'),
          height: 120,
          bars: [
            for (var i = 0; i < series.buckets.length; i++)
              RestoflowBarDatum(
                // The day-of-month, thinned. Never a re-rendered date: the
                // label comes from the server's own calendar token.
                label: i % step == 0 || i == series.buckets.length - 1
                    ? series.buckets[i].day.dayOfMonthLabel
                    : '',
                value: amounts[i],
              ),
          ],
          peakValueLabel: MoneyFormatter.formatMinor(peak, currencyCode),
        ),
      ],
    );
  }

  /// This method's recorded completed tender for one day.
  ///
  /// A day the method does not appear in collected NOTHING by it — the server
  /// omits a method with no completed payment — so 0 is the truthful value, not
  /// a gap to be interpolated.
  int _amountFor(OwnerSalesSeriesBucket bucket) {
    for (final line in bucket.byMethod) {
      if (line.method == method) return line.totalMinor;
    }
    return 0;
  }
}

/// Lays the KPI metric cards out in a responsive grid. [wideColumns] columns at
/// the wide breakpoint and a pair of headline cards on smaller screens when
/// their values fit. Large amounts or increased text size use more space.
class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.cards, this.wideColumns = 4});

  final List<Widget> cards;
  final int wideColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final width = constraints.maxWidth;
        final gap = OverviewVisuals.isPhone(context) ? 8.0 : 12.0;
        final headline = cards.first is OverviewHeadlineCard;
        final available = width >= 780 * scale
            ? wideColumns
            : width >= 260 * scale
            ? 2
            : 1;
        var columns = available.clamp(1, wideColumns);
        // Keep currency + amount together. Honour larger accessibility fonts or
        // long amounts by widening the cards before ever breaking a value.
        for (final card in cards.whereType<OverviewMetricCard>()) {
          if (columns == 1) break;
          final valueStyle = headline
              ? OverviewHeadlineCard.valueStyle(context)
              : Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                );
          final painter = TextPainter(
            text: TextSpan(text: card.value, style: valueStyle),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          final inset = headline
              ? OverviewHeadlineCard.inset(context)
              : OverviewVisuals.metricContentPadding(context);
          final minimumWidth = painter.width + inset * 2 + 2;
          painter.dispose();
          while (columns > 1 &&
              (width - (columns - 1) * gap) / columns < minimumWidth) {
            columns = headline && columns > 2 ? 2 : columns - 1;
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var start = 0; start < cards.length; start += columns) ...[
              if (start > 0) SizedBox(height: gap),
              if (columns == 1)
                cards[start]
              else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var col = 0; col < columns; col++) ...[
                        if (col > 0) SizedBox(width: gap),
                        Expanded(
                          child: start + col < cards.length
                              ? cards[start + col]
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

/// The loading state while the report is fetched. DESIGN-002: a static skeleton
/// of the Overview (KPI grid + chart) instead of a lone spinner — deliberately
/// spinner-free and non-animated (the shared [RestoflowSkeleton] is static, so it
/// stays `pumpAndSettle`-safe). The localized caption remains for screen readers.
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return _OverviewSections(
      key: const Key('reports-loading'),
      padding: const EdgeInsets.all(RestoflowSpacing.lg),
      children: [
        _KpiGrid(
          cards: const [
            _MetricSkeleton(),
            _MetricSkeleton(),
            _MetricSkeleton(),
            _MetricSkeleton(),
          ],
        ),
        const SizedBox(height: RestoflowSpacing.lg),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(RestoflowSpacing.lg),
            child: RestoflowSkeleton(height: 220, radius: RestoflowRadii.md),
          ),
        ),
        const SizedBox(height: RestoflowSpacing.md),
        Center(
          child: Text(
            l10n.dashboardLoadingReports,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// A single KPI card skeleton (a label bar + a value bar).
class _MetricSkeleton extends StatelessWidget {
  const _MetricSkeleton();

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(RestoflowSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RestoflowSkeleton(width: 90, height: 14),
          SizedBox(height: RestoflowSpacing.md),
          RestoflowSkeleton(width: 120, height: 24),
        ],
      ),
    ),
  );
}

/// The error state when the report fails to load, with a retry action.
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RestoflowStateView(
      key: const Key('reports-error'),
      icon: Icons.error_outline,
      tone: RestoflowTone.danger,
      title: l10n.dashboardReportsError,
      actions: [
        FilledButton.icon(
          key: const Key('reports-retry-button'),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.dashboardRetry),
        ),
      ],
    );
  }
}

/// The empty state when there is no report data for the day.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RestoflowStateView(
      key: const Key('reports-empty'),
      icon: Icons.inbox_outlined,
      message: l10n.dashboardNoReportData,
    );
  }
}

/// F0.4 — wraps a legend row so it is tappable ONLY when a destination exists.
///
/// App-local on purpose: RestoflowDonutChart has no tap API, and adding
/// painter hit-testing to a shared component to make one row clickable would be
/// a large change for a small gain. The legend is built here, so the
/// interaction belongs here too - packages/design_system is untouched.
///
/// With a null [onTap] it renders the child EXACTLY as before: no ripple, no
/// button semantics, no hover target. A row that cannot go anywhere must not
/// look like it can.
class _MaybeTappableRow extends StatelessWidget {
  const _MaybeTappableRow({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tap = onTap;
    if (tap == null) return child;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(RestoflowRadii.sm),
        child: child,
      ),
    );
  }
}
