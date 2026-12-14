import 'package:restoflow_l10n/restoflow_l10n.dart'
    show dashboardCount, dashboardCountsLabel;

/// Match Dashboard quantities without changing stored values or identifiers.
const posCount = dashboardCount;

/// Use after plural selection, only for labels whose numbers are all counts.
/// Never pass item names, order codes, phone numbers or editor values here.
const posCountsLabel = dashboardCountsLabel;
