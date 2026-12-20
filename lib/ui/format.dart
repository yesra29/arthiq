import 'package:intl/intl.dart';

import '../domain/currency.dart';

/// Currency symbols shared by several currencies are shown as the code.
final Set<String> _sharedSymbols = () {
  final seen = <String>{};
  final shared = <String>{};
  for (final c in Currency.all) {
    if (!seen.add(c.symbol)) shared.add(c.symbol);
  }
  return shared;
}();

String _symbolFor(String code) {
  final c = Currency.find(code);
  if (c == null) return code;
  if (_sharedSymbols.contains(c.symbol)) return c.code;
  return c.symbol;
}

NumberFormat _grouping(String code, String? locale) {
  final wanted = code == 'INR' ? 'en_IN' : (locale ?? Intl.defaultLocale);
  try {
    return NumberFormat.decimalPattern(wanted ?? 'en_US');
  } catch (_) {
    return NumberFormat.decimalPattern('en_US');
  }
}

/// Formats integer minor units of [currency] for display, using the
/// currency's own number of decimals and locale-aware digit grouping (Indian
/// grouping for INR). Whole amounts drop the decimals. Never uses floating
/// point for the amount.
///
/// Examples: `formatMoney(12345678, 'INR')` -> `₹1,23,456.78`,
/// `formatMoney(2500, 'USD')` -> `$25`, `formatMoney(500, 'JPY')` -> `JP¥500`.
String formatMoney(
  int minor,
  String currency, {
  bool sign = false,
  String? locale,
}) {
  final digits = Currency.find(currency)?.minorDigits ?? 2;
  var factor = 1;
  for (var i = 0; i < digits; i++) {
    factor *= 10;
  }
  final neg = minor < 0;
  final abs = minor.abs();
  final fmt = _grouping(currency, locale);
  final whole = fmt.format(abs ~/ factor);
  final frac = abs % factor;
  final body = frac == 0
      ? whole
      : '$whole${fmt.symbols.DECIMAL_SEP}'
            '${frac.toString().padLeft(digits, '0')}';
  final symbol = _symbolFor(currency);
  final spaced = RegExp(r'[A-Za-z]$').hasMatch(symbol)
      ? '$symbol\u00A0'
      : symbol;
  final prefix = neg ? '-' : (sign ? '+' : '');
  return '$prefix$spaced$body';
}

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String monthName(int month) => _months[month - 1];
String monthShort(int month) => _months[month - 1].substring(0, 3);
String monthLabel(DateTime d) => '${monthName(d.month)} ${d.year}';

String formatDate(DateTime d) => '${d.day} ${monthShort(d.month)} ${d.year}';

/// Parses an amount typed by the user ("1,250.5") into minor units of
/// [currency], or null. A currency symbol is ignored.
int? parseMoneyInput(String input, String currency) {
  final symbol = Currency.find(currency)?.symbol ?? '';
  var t = input.trim();
  if (symbol.isNotEmpty) t = t.replaceAll(symbol, '');
  return parseMinor(t, currency);
}

/// Amount text for an edit field: plain decimals with the currency's own
/// precision and no grouping or symbol (`1250.50`, `500` for JPY).
String minorToInput(int minor, String currency) {
  final digits = Currency.find(currency)?.minorDigits ?? 2;
  if (digits == 0) return '$minor';
  var factor = 1;
  for (var i = 0; i < digits; i++) {
    factor *= 10;
  }
  return '${minor ~/ factor}.${(minor % factor).toString().padLeft(digits, '0')}';
}

/// A currency's label for pickers: `USD · US dollar`.
String currencyLabel(Currency c) => '${c.code} · ${c.name}';
