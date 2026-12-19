/// Parses a decimal rupee string such as `1,234.50` into integer paise.
///
/// Uses integer arithmetic only; monetary amounts are never floating point.
/// Returns null for anything that is not a plain non-negative amount with at
/// most two decimals and at most 12 integer digits.
int? parseAmountToPaise(String input) {
  final cleaned = input.replaceAll(',', '').trim();
  final m = _amountPattern.firstMatch(cleaned);
  if (m == null) return null;
  final rupees = int.parse(m.group(1)!);
  final fraction = int.parse((m.group(2) ?? '').padRight(2, '0'));
  return rupees * 100 + fraction;
}

final RegExp _amountPattern = RegExp(r'^(\d{1,12})(?:\.(\d{1,2}))?$');
