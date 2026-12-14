import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/owner_overview_breakdown.dart';

/// Requests awaiting cashier acceptance at the last read, separate from sales.
class PendingWebRequestsCard extends StatelessWidget {
  const PendingWebRequestsCard({super.key, required this.requests});

  final List<PendingWebRequest> requests;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.shopping_bag_outlined),
        title: Text(
          l10n.overviewLabelValue(
            l10n.overviewWebWaiting,
            dashboardCount(requests.length),
          ),
        ),
        subtitle: Text(l10n.overviewWebPendingBasis),
        children: [
          for (final request in requests)
            ListTile(
              title: Text(request.code),
              subtitle: Text(request.branch),
              trailing: Text(
                material.formatTimeOfDay(
                  TimeOfDay.fromDateTime(request.received.toLocal()),
                ),
              ),
            ),
          if (requests.isEmpty)
            ListTile(title: Text(l10n.dashboardNoDataForRange)),
        ],
      ),
    );
  }
}
