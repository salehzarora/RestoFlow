import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/format/money_format.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

void main() {
  test('groups whole units and retains currency precision', () {
    expect(MoneyFormatter.formatMinor(1518700, 'ILS'), '₪15,187.00');
    expect(MoneyFormatter.formatMinor(99999, 'ILS'), '₪999.99');
    expect(MoneyFormatter.formatMinor(100000, 'ILS'), '₪1,000.00');
    expect(MoneyFormatter.formatMinor(123456789, 'ILS'), '₪1,234,567.89');
    expect(MoneyFormatter.formatMinor(1234567, 'JPY'), 'JPY 1,234,567');
    expect(MoneyFormatter.formatMinor(1000005, 'JOD'), 'JOD 1,000.005');
    expect(MoneyFormatter.formatMinor(14189, 'ILS'), '₪141.89');
    expect(MoneyFormatter.formatMinor(0, 'ILS'), '₪0.00');
  });

  test(
    'renders negative amounts (e.g. cash variance) with a leading minus',
    () {
      expect(MoneyFormatter.formatMinor(-1300, 'ILS'), '-₪13.00');
      expect(MoneyFormatter.formatMinor(-1518750, 'ILS'), '-₪15,187.50');
    },
  );

  test('groups counts and decimal quantities without rounding', () {
    expect(dashboardCount(0), '0');
    expect(dashboardCount(999), '999');
    expect(dashboardCount(1000), '1,000');
    expect(dashboardCount(-1234567), '-1,234,567');
    expect(dashboardDecimal('+12345.0005'), '+12,345.0005');
    expect(dashboardDecimal('-1234.50'), '-1,234.50');
    expect(dashboardDecimal('0.12345'), '0.12345');
    expect(dashboardDecimal('1,234.00'), '1,234.00');
  });

  test('plural and range labels retain their wording and separators', () {
    expect(dashboardCountsLabel('1-1000 / 15187'), '1-1,000 / 15,187');
    expect(dashboardCountsLabel('−15187%'), '−15,187%');
    expect(dashboardCountsLabel('دفعتان مسجّلتان'), 'دفعتان مسجّلتان');
  });
}
