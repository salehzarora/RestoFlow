/// Use the same Western digits and commas as Dashboard amounts in all locales.
/// Keep numeric inputs and identifiers raw.
String dashboardCount(int value) => dashboardDecimal(value.toString());

/// Format an already rendered decimal without rounding its fractional part.
String dashboardDecimal(String value) => value.replaceFirstMapped(
  _leadingInteger,
  (match) => '${match[1]}${_groupDigits(match[2]!)}',
);

final _leadingInteger = RegExp(r'^([+-]?)([0-9]{4,})');

/// Group integer counts *after* ICU plural selection. Only use with labels
/// containing counts, never user text, dates, phone numbers or identifiers.
String dashboardCountsLabel(String text) =>
    text.replaceAllMapped(_countDigits, (match) => _groupDigits(match[0]!));

final _countDigits = RegExp(r'[0-9]{4,}');

// Group the original digits directly so even long quantities retain precision.
String _groupDigits(String digits) {
  final result = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) result.write(',');
    result.writeCharCode(digits.codeUnitAt(i));
  }
  return result.toString();
}
