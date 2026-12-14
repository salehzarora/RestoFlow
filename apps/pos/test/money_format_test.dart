import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_money/restoflow_money.dart';
import 'package:restoflow_pos/src/format/money_format.dart';

void main() {
  test('formats ILS minor units with the shekel symbol and two decimals', () {
    expect(MoneyFormatter.formatMinor(4200, 'ILS'), '₪42.00');
    expect(MoneyFormatter.formatMinor(900, 'ILS'), '₪9.00');
    expect(MoneyFormatter.formatMinor(0, 'ILS'), '₪0.00');
    expect(MoneyFormatter.formatMinor(1299, 'ILS'), '₪12.99');
    expect(MoneyFormatter.formatMinor(5, 'ILS'), '₪0.05');
  });

  test('formats a Money value object', () {
    expect(MoneyFormatter.format(Money(4200, 'ILS')), '₪42.00');
  });

  test('renders negative amounts with a leading minus', () {
    expect(MoneyFormatter.formatMinor(-500, 'ILS'), '-₪5.00');
  });

  test('only groups whole units and preserves the currency exponent', () {
    expect(MoneyFormatter.formatMinor(99999, 'ILS'), '₪999.99');
    expect(MoneyFormatter.formatMinor(100000, 'ILS'), '₪1,000.00');
    expect(MoneyFormatter.format(Money(1518700, 'ILS')), '₪15,187.00');
    expect(MoneyFormatter.formatMinor(-123456789, 'ILS'), '-₪1,234,567.89');
    expect(MoneyFormatter.formatMinor(1234567, 'JPY'), 'JPY 1,234,567');
    expect(MoneyFormatter.formatMinor(1234005, 'JOD'), 'JOD 1,234.005');
  });

  test('modifier and order edit deltas retain their explicit signs', () {
    expect(
      MoneyFormatter.formatSignedDeltaMinor(1518750, 'ILS'),
      '+₪15,187.50',
    );
    expect(MoneyFormatter.formatSignedDeltaMinor(-100001, 'ILS'), '−₪1,000.01');
    expect(MoneyFormatter.formatSignedDeltaMinor(0, 'ILS'), '+₪0.00');
  });
}
