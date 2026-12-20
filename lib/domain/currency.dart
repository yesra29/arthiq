/// ISO 4217 currency metadata and the [Money] value type.
///
/// Amounts are integer minor units. The number of minor digits depends on the
/// currency (0 for JPY, 2 for INR/USD, 3 for KWD), so nothing in the app may
/// assume two decimals.
library;

/// The ISO 4217 code for "no currency / not yet known". A transaction carries
/// it only while its currency is unconfirmed (an ambiguous symbol such as `$`);
/// it is excluded from consolidated totals until the user picks one.
const String kUnknownCurrency = 'XXX';

/// The default currency for new installations.
const String kDefaultCurrency = 'INR';

class Currency {
  const Currency(this.code, this.symbol, this.minorDigits, this.name);

  /// Upper-case ISO 4217 alphabetic code.
  final String code;
  final String symbol;

  /// Number of digits after the decimal point (0, 2 or 3 here).
  final int minorDigits;
  final String name;

  /// 10 to the power of [minorDigits]: minor units per major unit.
  int get factor {
    var f = 1;
    for (var i = 0; i < minorDigits; i++) {
      f *= 10;
    }
    return f;
  }

  /// Looks up [code] (case-insensitive). Null when it is not a known ISO code.
  static Currency? find(String? code) =>
      code == null ? null : _byCode[code.toUpperCase()];

  /// The currency for [code]; throws [ArgumentError] when unknown.
  static Currency of(String code) =>
      find(code) ?? (throw ArgumentError('Unknown currency'));

  static bool isKnown(String? code) => find(code) != null;

  static const Currency inr = Currency('INR', '₹', 2, 'Indian rupee');
  static const Currency unknown = Currency(
    kUnknownCurrency,
    '¤',
    2,
    'Currency not confirmed',
  );

  /// Every currency the user can choose, in display order (INR first).
  static List<Currency> get all => _all;

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => code;
}

const List<Currency> _all = [
  Currency.inr,
  Currency('USD', r'$', 2, 'US dollar'),
  Currency('EUR', '€', 2, 'Euro'),
  Currency('GBP', '£', 2, 'Pound sterling'),
  Currency('AED', 'د.إ', 2, 'UAE dirham'),
  Currency('AUD', r'A$', 2, 'Australian dollar'),
  Currency('BDT', '৳', 2, 'Bangladeshi taka'),
  Currency('BHD', 'BD', 3, 'Bahraini dinar'),
  Currency('BRL', r'R$', 2, 'Brazilian real'),
  Currency('CAD', r'C$', 2, 'Canadian dollar'),
  Currency('CHF', 'CHF', 2, 'Swiss franc'),
  Currency('CNY', 'CN¥', 2, 'Chinese yuan'),
  Currency('CZK', 'Kč', 2, 'Czech koruna'),
  Currency('DKK', 'kr', 2, 'Danish krone'),
  Currency('EGP', 'E£', 2, 'Egyptian pound'),
  Currency('HKD', r'HK$', 2, 'Hong Kong dollar'),
  Currency('HUF', 'Ft', 2, 'Hungarian forint'),
  Currency('IDR', 'Rp', 2, 'Indonesian rupiah'),
  Currency('ILS', '₪', 2, 'Israeli shekel'),
  Currency('IQD', 'IQD', 3, 'Iraqi dinar'),
  Currency('JOD', 'JD', 3, 'Jordanian dinar'),
  Currency('JPY', 'JP¥', 0, 'Japanese yen'),
  Currency('KES', 'KSh', 2, 'Kenyan shilling'),
  Currency('KRW', '₩', 0, 'South Korean won'),
  Currency('KWD', 'KD', 3, 'Kuwaiti dinar'),
  Currency('LKR', 'Rs', 2, 'Sri Lankan rupee'),
  Currency('MXN', r'MX$', 2, 'Mexican peso'),
  Currency('MYR', 'RM', 2, 'Malaysian ringgit'),
  Currency('NGN', '₦', 2, 'Nigerian naira'),
  Currency('NOK', 'kr', 2, 'Norwegian krone'),
  Currency('NPR', 'Rs', 2, 'Nepalese rupee'),
  Currency('NZD', r'NZ$', 2, 'New Zealand dollar'),
  Currency('OMR', 'OMR', 3, 'Omani rial'),
  Currency('PHP', '₱', 2, 'Philippine peso'),
  Currency('PKR', 'Rs', 2, 'Pakistani rupee'),
  Currency('PLN', 'zł', 2, 'Polish złoty'),
  Currency('QAR', 'QR', 2, 'Qatari riyal'),
  Currency('RUB', '₽', 2, 'Russian rouble'),
  Currency('SAR', 'SR', 2, 'Saudi riyal'),
  Currency('SEK', 'kr', 2, 'Swedish krona'),
  Currency('SGD', r'S$', 2, 'Singapore dollar'),
  Currency('THB', '฿', 2, 'Thai baht'),
  Currency('TND', 'DT', 3, 'Tunisian dinar'),
  Currency('TRY', '₺', 2, 'Turkish lira'),
  Currency('TWD', r'NT$', 2, 'New Taiwan dollar'),
  Currency('UAH', '₴', 2, 'Ukrainian hryvnia'),
  Currency('VND', '₫', 0, 'Vietnamese dong'),
  Currency('ZAR', 'R', 2, 'South African rand'),
];

final Map<String, Currency> _byCode = {
  for (final c in _all) c.code: c,
  kUnknownCurrency: Currency.unknown,
};

/// An amount in integer minor units of a currency.
class Money {
  const Money(this.minor, this.currency);

  final int minor;

  /// ISO 4217 code.
  final String currency;

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => 'Money($minor $currency)';
}

/// Parses a plain decimal amount such as `1250.5` into minor units of
/// [currency] with integer arithmetic only. Thousands separators (`,`) are
/// ignored. Returns null when the text is not a non-negative number, has more
/// decimals than the currency allows, or exceeds 12 integer digits.
int? parseMinor(String input, String currency) {
  final c = Currency.find(currency);
  if (c == null) return null;
  final cleaned = input.replaceAll(',', '').trim();
  final m = RegExp(r'^(\d{1,12})(?:\.(\d{1,3}))?$').firstMatch(cleaned);
  if (m == null) return null;
  final fraction = m.group(2) ?? '';
  if (fraction.length > c.minorDigits) return null;
  final whole = int.parse(m.group(1)!);
  final frac = c.minorDigits == 0
      ? 0
      : int.parse(fraction.padRight(c.minorDigits, '0'));
  return whole * c.factor + frac;
}
