/// Parses a decimal amount string such as `1,234.50` into integer minor units.
///
/// [minorDigits] is the currency's number of decimals (2 for INR/USD, 0 for
/// JPY, 3 for KWD). Uses integer arithmetic only; monetary amounts are never
/// floating point. Returns null for anything that is not a plain non-negative
/// amount with at most [minorDigits] decimals and at most 12 integer digits.
int? parseAmountToMinor(String input, {int minorDigits = 2}) {
  final cleaned = input.replaceAll(',', '').trim();
  final m = _amountPattern.firstMatch(cleaned);
  if (m == null) return null;
  final fraction = m.group(2) ?? '';
  if (fraction.length > minorDigits) return null;
  var factor = 1;
  for (var i = 0; i < minorDigits; i++) {
    factor *= 10;
  }
  final whole = int.parse(m.group(1)!);
  final frac = minorDigits == 0
      ? 0
      : int.parse(fraction.padRight(minorDigits, '0'));
  return whole * factor + frac;
}

final RegExp _amountPattern = RegExp(r'^(\d{1,12})(?:\.(\d{1,3}))?$');
