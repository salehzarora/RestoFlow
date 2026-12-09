import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../analytics/analytics_window.dart';
import '../data/demo_report.dart';
import '../format/money_format.dart';
import '../state/dashboard_providers.dart';
import '../support/support_mode_scope.dart';
import 'overview_contributors.dart' show overviewWindowLabel;

class _ShiftRecord {
  const _ShiftRecord(
    this.branch,
    this.opened,
    this.closed,
    this.openedBy,
    this.closedBy,
    this.expected,
    this.counted,
    this.variance,
    this.currency,
  );
  factory _ShiftRecord.parse(Map row) => _ShiftRecord(
    row['branch_name'] as String,
    row['opened_at'] as String?,
    row['closed_at'] as String?,
    row['opened_by_name'] as String?,
    row['closed_by_name'] as String?,
    row['expected_cash_minor'] as int?,
    row['counted_cash_minor'] as int?,
    row['cash_variance_minor'] as int?,
    row['currency_code'] as String?,
  );
  factory _ShiftRecord.demo(ClosedShiftSummary shift, String currency) =>
      _ShiftRecord(
        shift.branchName,
        shift.openedAtLabel,
        shift.closedAtLabel,
        shift.openedByName,
        shift.closedByName,
        shift.expectedCashMinor,
        shift.countedCashMinor,
        shift.varianceMinor,
        currency,
      );
  final String branch;
  final String? opened, closed, openedBy, closedBy, currency;
  final int? expected, counted, variance;
}

typedef _Page = ({List<_ShiftRecord> rows, String? cursor});

Future<void> showOverviewShiftRecords(
  BuildContext context, {
  required bool open,
  required ShiftCash shiftCash,
  required String? demoCurrency,
}) async {
  if (SupportModeScope.of(context)) return;
  final container = ProviderScope.containerOf(context, listen: false);
  final member = container.read(dashboardMembershipIdentityProvider);
  final scope = container.read(dashboardAnalyticsScopeProvider);
  final window = container.read(analyticsWindowProvider);
  final isDemo = container.read(runtimeConfigProvider).isDemoMode;
  Future<_Page?> read(String? cursor) async {
    if (isDemo) {
      if (open)
        return shiftCash.openShiftCount == 0
            ? (rows: <_ShiftRecord>[], cursor: null)
            : null;
      final complete = {
        for (final shift in [
          ?shiftCash.lastClosedShift,
          ...shiftCash.recentClosedShifts,
        ])
          shift.shiftId: shift,
      };
      if (complete.length != shiftCash.closedShiftCount || demoCurrency == null)
        return null;
      return (
        rows: [
          for (final shift in complete.values)
            _ShiftRecord.demo(shift, demoCurrency),
        ],
        cursor: null,
      );
    }
    final transport = container.read(dashboardAuthTransportProvider);
    if (scope == null ||
        member?.organizationId != scope.organizationId ||
        transport == null) {
      throw StateError('Missing shift read scope');
    }
    final raw = await transport.invoke('owner_overview_shifts', {
      'p_organization_id': scope.organizationId,
      'p_restaurant_id': scope.restaurantId,
      'p_branch_id': scope.branchId,
      'p_mode': open ? 'open' : 'closed',
      ...analyticsWindowParams(window),
      'p_limit': 25,
      'p_cursor': cursor,
    });
    if (raw is! Map || raw['ok'] != true || raw['rows'] is! List)
      throw const FormatException('Invalid shift page');
    return (
      rows: [
        for (final row in raw['rows'] as List) _ShiftRecord.parse(row as Map),
      ],
      cursor: raw['next_cursor'] as String?,
    );
  }

  await showDialog<void>(
    context: context,
    builder: (_) => UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) {
          final live = ref.watch(dashboardAnalyticsScopeProvider);
          final valid =
              ref.watch(dashboardMembershipIdentityProvider) == member &&
              live?.transportIdentity == scope?.transportIdentity &&
              ref.watch(analyticsWindowProvider) == window;
          final l10n = AppLocalizations.of(context);
          final branch =
              live?.branchLabel ??
              (live?.branchId == null
                  ? l10n.activityLogBranchAll
                  : l10n.activityLogFilterBranch);
          return Dialog(
            key: const Key('overview-shifts'),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 24,
            ),
            child: SizedBox(
              width: 600,
              height: 610,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            open
                                ? l10n.overviewOpenShifts
                                : l10n.overviewClosedShifts,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).closeButtonLabel,
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  if (valid)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        open
                            ? branch
                            : '${overviewWindowLabel(context, window)} · $branch',
                      ),
                    ),
                  const Divider(),
                  Expanded(
                    child: valid
                        ? _ShiftPages(load: read, open: open)
                        : Center(child: Text(l10n.dashboardRangeUnavailable)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _ShiftPages extends StatefulWidget {
  const _ShiftPages({required this.load, required this.open});
  final Future<_Page?> Function(String?) load;
  final bool open;
  @override
  State<_ShiftPages> createState() => _ShiftPagesState();
}

class _ShiftPagesState extends State<_ShiftPages> {
  final rows = <_ShiftRecord>[];
  String? cursor;
  bool busy = true, failed = false, unavailable = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final page = await widget.load(cursor);
      if (!mounted) return;
      setState(() {
        unavailable = page == null;
        if (page != null) {
          rows.addAll(page.rows);
          cursor = page.cursor;
        }
        busy = false;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          busy = false;
          failed = true;
        });
    }
  }

  void _next() {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (unavailable) return Center(child: Text(l10n.dashboardRangeUnavailable));
    if (rows.isEmpty && !busy && !failed)
      return Center(child: Text(l10n.dashboardNoDataForRange));
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final row = rows[i];
              final lines = <String>[
                if (row.opened case final value? when value.isNotEmpty)
                  '${l10n.overviewShiftOpenedAt} · $value',
                if (row.closed case final value? when value.isNotEmpty)
                  '${l10n.overviewShiftClosedAt} · $value',
                if (row.openedBy case final name? when name.isNotEmpty)
                  l10n.dashboardShiftOpenedBy(name),
                if (row.closedBy case final name? when name.isNotEmpty)
                  l10n.dashboardShiftClosedBy(name),
              ];
              if (!widget.open) {
                if (row.currency case final currency?) {
                  for (final (label, amount) in [
                    (l10n.dashboardShiftExpectedCash, row.expected),
                    (l10n.dashboardCountedCash, row.counted),
                    (l10n.dashboardCashVariance, row.variance),
                  ]) {
                    if (amount != null)
                      lines.add(
                        '$label · ${MoneyFormatter.formatMinor(amount, currency)}',
                      );
                  }
                } else {
                  lines.add(l10n.overviewShiftCurrencyUnavailable);
                }
              }
              return ListTile(
                title: Text(row.branch),
                subtitle: Text(lines.join('\n')),
              );
            },
          ),
        ),
        if (busy) const LinearProgressIndicator(),
        if (failed) Text(l10n.dashboardReportsError),
        if (!busy && (failed || cursor != null))
          TextButton(
            onPressed: _next,
            child: Text(failed ? l10n.dashboardRetry : l10n.ordersLoadMore),
          ),
      ],
    );
  }
}
