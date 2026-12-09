import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/data/currency_breakdown_repository.dart';
import 'package:restoflow_dashboard/src/data/owner_overview_breakdown.dart';

Map<String, Object> sales(String code, int net, int collected) => {
  'currency_code': code,
  'order_count': 1,
  'gross_minor': net,
  'discount_minor': 0,
  'net_minor': net,
  'collected_minor': collected,
  'cash_minor': collected,
};

OwnerOverviewBreakdown breakdown(
  List<String> current,
  List<String> prior,
  List<Map> totals,
) => OwnerOverviewBreakdown.fromPayload({
  'branches': [],
  'channels': [],
  'order_types': [],
  'current_currencies': current,
  'prior_currencies': prior,
  'currency_totals': totals,
});

void main() {
  test(
    'each currency keeps its own branch-local net and collection amounts',
    () {
      final data = breakdown(['ILS', 'USD'], ['ILS'], [
        sales('ILS', 200, 300),
        sales('USD', 650, 0),
      ]);
      final guard = data.currencyGuard('EUR')!;
      expect(guard.mode, ReportMoneyMode.mixed);
      expect(
        guard.totals.map((t) => (t.currencyCode, t.netMinor, t.collectedMinor)),
        [('ILS', 200, 300), ('USD', 650, 0)],
      );
      expect(data.canCompareMoney('ILS'), isFalse);
    },
  );
  test(
    'a void-only currency is not relabelled with the configured currency',
    () {
      final data = breakdown(['USD'], ['ILS'], []);
      expect(data.currencyGuard('ILS')!.displayCurrency, 'USD');
      expect(data.canCompareMoney('USD'), isFalse);
    },
  );
  test('conflicting currency evidence withholds aggregated amounts', () {
    expect(
      breakdown(['ILS'], [], [sales('USD', 100, 0)]).currencyGuard('ILS')!.mode,
      ReportMoneyMode.unknown,
    );
  });
}
