import 'package:flutter/material.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/demo_report.dart';
import '../data/order_history_models.dart';
import '../orders/settlement_badge.dart';
import '../orders/order_history_screen.dart' show statusLabel, statusTone;
import '../format/money_format.dart';
import '../overview/overview_visuals.dart';

/// One recent-orders row: the order number + net total on the first line, then a
/// muted meta line (time · type · table) with a status pill and a paid/unpaid
/// chip. Money is rendered from integer minor units (DECISION D-007); the order
/// number/time/status are data, the paid/unpaid and type/table words are
/// localized chrome.
class RecentOrderTile extends StatelessWidget {
  const RecentOrderTile({
    required this.row,
    this.showBranch = false,
    super.key,
  });

  final RecentOrderRow row;
  final bool showBranch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final type = row.isDineIn
        ? l10n.posOrderTypeDineIn
        : l10n.posOrderTypeTakeaway;
    final table = row.isDineIn && row.tableLabel != null
        ? ' · ${l10n.posTableLabel} ${row.tableLabel}'
        : '';
    final meta = [
      row.timeLabel,
      '$type$table',
      if (showBranch && row.branchName != null) row.branchName!,
    ].join(' · ');

    final badges = [
      RestoflowStatusPill(
        label: statusLabel(
          l10n,
          row.status,
          hasActiveRound: row.hasActiveRound,
        ),
        tone: statusTone(row.status, hasActiveRound: row.hasActiveRound),
      ),
      settlementPill(
        l10n,
        row.settlement ??
            (row.isPaid ? SettlementState.paid : SettlementState.unpaid),
      ),
    ];
    final service = '$type$table';
    final amount = MoneyFormatter.formatMinor(row.totalMinor, row.currencyCode);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (RecentOrdersTableHeader.fits(context, constraints)) {
          return _RecordColumns(
            code: Text(row.orderNumber, style: theme.textTheme.titleSmall),
            when: Text(row.timeLabel),
            branch: showBranch ? Text(row.branchName ?? '—') : null,
            status: Wrap(spacing: 4, runSpacing: 3, children: badges),
            amount: Text(amount, style: theme.textTheme.titleSmall),
            type: Text(service, style: theme.textTheme.bodySmall),
          );
        }
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: OverviewVisuals.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final identifier = Text(
                    row.orderNumber,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  );
                  final amount = Text(
                    MoneyFormatter.formatMinor(
                      row.totalMinor,
                      row.currencyCode,
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: OverviewVisuals.deep,
                    ),
                  );
                  if (constraints.maxWidth < 240 ||
                      MediaQuery.textScalerOf(context).scale(14) > 20) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [identifier, const SizedBox(height: 4), amount],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: identifier),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: amount,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 2),
              Wrap(
                spacing: RestoflowSpacing.sm,
                runSpacing: RestoflowSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    meta,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  ...badges,
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class RecentOrdersTableHeader extends StatelessWidget {
  const RecentOrdersTableHeader({required this.showBranch, super.key});
  final bool showBranch;
  static bool fits(BuildContext context, BoxConstraints constraints) =>
      constraints.maxWidth >=
      650 * MediaQuery.textScalerOf(context).scale(14) / 14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!fits(context, constraints)) return const SizedBox.shrink();
        return ColoredBox(
          color: const Color(0xfff3f6f3),
          child: DefaultTextStyle(
            style: Theme.of(context).textTheme.labelMedium!,
            child: _RecordColumns(
              code: Text(l10n.posOrderNumberLabel),
              when: Text(l10n.ordersTimeLabel),
              branch: showBranch ? Text(l10n.ordersBranchLabel) : null,
              status: Text(l10n.ordersFilterStatus),
              amount: Text(l10n.posGrandTotal),
            ),
          ),
        );
      },
    );
  }
}

class _RecordColumns extends StatelessWidget {
  const _RecordColumns({
    required this.code,
    required this.when,
    required this.branch,
    required this.status,
    required this.amount,
    this.type,
  });
  final Widget code, when, status, amount;
  final Widget? branch, type;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: OverviewVisuals.border)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [code, if (type != null) type!],
            ),
          ),
          if (branch != null) Expanded(flex: 3, child: branch!),
          Expanded(flex: 3, child: when),
          Expanded(flex: 4, child: status),
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: amount,
            ),
          ),
        ],
      ),
    );
  }
}
