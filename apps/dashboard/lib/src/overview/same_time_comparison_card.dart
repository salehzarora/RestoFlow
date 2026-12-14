import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/owner_overview_breakdown.dart';
import '../format/money_format.dart';
import 'overview_contributors.dart';
import 'overview_visuals.dart';

class SameTimeComparisonCard extends StatelessWidget {
  const SameTimeComparisonCard({
    super.key,
    required this.comparison,
    required this.canInspect,
  });

  final OverviewDayComparison comparison;
  final bool canInspect;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final currency = comparison.currency;
    final periods = [
      (
        title: labels.dashboardRangeToday,
        metric: 'today_so_far',
        count: comparison.todayCount,
        net: comparison.todayNet,
      ),
      (
        title: labels.dashboardRangeYesterday,
        metric: 'yesterday_so_far',
        count: comparison.yesterdayCount,
        net: comparison.yesterdayNet,
      ),
    ];
    return OverviewSectionCard(
      icon: Icons.schedule_outlined,
      title: labels.dashboardSameTimeTitle,
      subtitle: labels.dashboardSameTimeSubtitle,
      children: [
        for (final period in periods)
          ListTile(
            key: ValueKey(period.metric),
            contentPadding: EdgeInsets.zero,
            title: Text(period.title),
            subtitle: Wrap(
              spacing: 16,
              children: [
                Text(
                  labels.overviewLabelValue(
                    labels.dashboardOrders,
                    dashboardCount(period.count),
                  ),
                ),
                if (currency != null && period.net != null)
                  Text(
                    labels.overviewLabelValue(
                      labels.dashboardNetSales,
                      MoneyFormatter.formatMinor(period.net!, currency),
                    ),
                  ),
              ],
            ),
            trailing: canInspect ? const Icon(Icons.chevron_right) : null,
            onTap: !canInspect
                ? null
                : () => showOverviewContributors(
                    context,
                    metric: period.metric,
                    title: labels.overviewLabelValue(
                      labels.dashboardSameTimeTitle,
                      period.title,
                    ),
                    filter: comparison.asOf,
                  ),
          ),
        if (currency == null &&
            comparison.todayCount + comparison.yesterdayCount > 0)
          Text(
            labels.dashboardCurrencyMixedTitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }
}
