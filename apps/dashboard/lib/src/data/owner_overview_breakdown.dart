import 'currency_breakdown_repository.dart';

class PendingWebRequest {
  PendingWebRequest.fromMap(Map raw)
    : code = raw['request_code'] as String,
      branch = raw['branch_name'] as String,
      received = DateTime.parse(raw['created_at'] as String);
  final String code;
  final String branch;
  final DateTime received;
}

/// One group of sales in one currency.
class OverviewSalesGroup {
  const OverviewSalesGroup(
    this.id,
    this.label,
    this.currency,
    this.count,
    this.netMinor, {
    this.deliveryFeeMinor,
    this.deliveryTotalMinor,
  });

  final String id;
  final String label;
  final String currency;
  final int count;
  final int netMinor;
  final int? deliveryFeeMinor, deliveryTotalMinor;
}

class OwnerOverviewBreakdown {
  OwnerOverviewBreakdown.fromPayload(Map raw)
    : currencyTotals = (raw['currency_totals'] as List?)
          ?.cast<Map>()
          .map(
            (row) => CurrencyTotals(
              currencyCode: row['currency_code'] as String,
              orderCount: row['order_count'] as int,
              grossMinor: row['gross_minor'] as int,
              discountMinor: row['discount_minor'] as int,
              netMinor: row['net_minor'] as int,
              collectedMinor: row['collected_minor'] as int,
              cashMinor: row['cash_minor'] as int,
            ),
          )
          .toList(growable: false),
      closedShiftCurrency = raw['closed_shift_currency'] as String?,
      pendingWeb = (raw['pending_web'] as List?)
          ?.cast<Map>()
          .map(PendingWebRequest.fromMap)
          .toList(growable: false),
      branches = _groups(raw, 'branches', 'branch_id', name: 'branch_name'),
      sameTime = raw['same_time'] == null
          ? null
          : OverviewDayComparison.fromPayload(raw['same_time'] as Map),
      channels = _groups(raw, 'channels', 'channel'),
      orderTypes = _groups(raw, 'order_types', 'order_type'),
      currentCurrencies = Set<String>.from(raw['current_currencies'] as List),
      priorCurrencies = Set<String>.from(raw['prior_currencies'] as List);

  final List<CurrencyTotals>? currencyTotals;
  final String? closedShiftCurrency;

  /// Currency evidence includes voids, which have no billed or collected money.
  /// The sales/payment totals use the exact same local bounds as their details.
  ReportCurrencyGuard? currencyGuard(String? emptyCurrency) {
    final totals = currencyTotals;
    if (totals == null) return null;
    if (totals.any((row) => !currentCurrencies.contains(row.currencyCode))) {
      return const ReportCurrencyGuard.unknown();
    }
    if (currentCurrencies.length > 1) return ReportCurrencyGuard.mixed(totals);
    if (currentCurrencies.length == 1)
      return ReportCurrencyGuard.single(currentCurrencies.single);
    if (emptyCurrency != null && emptyCurrency.isNotEmpty)
      return ReportCurrencyGuard.single(emptyCurrency);
    return const ReportCurrencyGuard.unknown();
  }

  final List<PendingWebRequest>? pendingWeb;
  final List<OverviewSalesGroup> branches, channels, orderTypes;
  final Set<String> currentCurrencies, priorCurrencies;
  final OverviewDayComparison? sameTime;

  bool canCompareMoney(String currency) =>
      currentCurrencies.length == 1 &&
      currentCurrencies.contains(currency) &&
      priorCurrencies.length == 1 &&
      priorCurrencies.contains(currency);

  static List<OverviewSalesGroup> _groups(
    Map raw,
    String field,
    String id, {
    String? name,
  }) => [
    for (final row in (raw[field] as List).cast<Map>())
      OverviewSalesGroup(
        row[id] as String,
        row[name ?? id] as String,
        row['currency_code'] as String,
        row['order_count'] as int,
        row['net_minor'] as int,
        deliveryFeeMinor: row['delivery_fee_minor'] as int?,
        deliveryTotalMinor: row['delivery_total_minor'] as int?,
      ),
  ];
}

/// A single server snapshot, measured against each branch's own wall clock.
class OverviewDayComparison {
  OverviewDayComparison.fromPayload(Map raw)
    : asOf = raw['as_of'] as String,
      todayCount = raw['today_orders'] as int,
      yesterdayCount = raw['yesterday_orders'] as int,
      currency = raw['currency_code'] as String?,
      todayNet = raw['today_net_minor'] as int?,
      yesterdayNet = raw['yesterday_net_minor'] as int?;

  final String asOf;
  final int todayCount, yesterdayCount;
  final String? currency;
  final int? todayNet, yesterdayNet;
}
