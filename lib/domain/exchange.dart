/// Manual exchange rates and integer currency conversion.
///
/// Rates are entered by the user; Arthiq never fetches them. A rate is stored
/// as an integer scaled by 10^8 (`rateE8`), so no floating point is involved:
/// 1 unit of [ExchangeRate.base] equals `rateE8 / 1e8` units of
/// [ExchangeRate.quote].
library;

import 'currency.dart';
import 'models.dart';

const int _scale = 100000000; // 10^8

/// One manually entered rate, effective from [date] (a calendar day).
class ExchangeRate {
  const ExchangeRate({
    required this.base,
    required this.quote,
    required this.rateE8,
    required this.date,
    this.source = kManualRateSource,
  }) : assert(rateE8 > 0);

  final String base;
  final String quote;
  final int rateE8;
  final DateTime date;
  final String source;

  @override
  bool operator ==(Object other) =>
      other is ExchangeRate &&
      other.base == base &&
      other.quote == quote &&
      other.rateE8 == rateE8 &&
      other.date == date &&
      other.source == source;

  @override
  int get hashCode => Object.hash(base, quote, rateE8, date, source);
}

const String kManualRateSource = 'manual';

/// Drops the time of day.
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Parses a typed rate such as `84.25` into a scaled integer, or null when it
/// is not a positive number with at most 8 decimals.
int? parseRateE8(String input) {
  final m = RegExp(r'^(\d{1,9})(?:\.(\d{1,8}))?$')
      .firstMatch(input.replaceAll(',', '').trim());
  if (m == null) return null;
  final whole = int.parse(m.group(1)!);
  final frac = int.parse((m.group(2) ?? '').padRight(8, '0'));
  final v = whole * _scale + frac;
  return v > 0 ? v : null;
}

/// Formats a scaled rate without trailing zeros, e.g. `84.25`.
String formatRateE8(int rateE8) {
  final whole = rateE8 ~/ _scale;
  final frac = (rateE8 % _scale).toString().padLeft(8, '0');
  final trimmed = frac.replaceFirst(RegExp(r'0+$'), '');
  return trimmed.isEmpty ? '$whole' : '$whole.$trimmed';
}

/// Converts [fromMinor] (minor units of [from]) to minor units of [to] using
/// [rateE8] (units of [to] per unit of [from], scaled by 10^8). Rounds half
/// away from zero. Uses [BigInt], so large amounts cannot overflow.
int convertMinor({
  required int fromMinor,
  required String from,
  required String to,
  required int rateE8,
}) {
  final fromDigits = Currency.of(from).minorDigits;
  final toDigits = Currency.of(to).minorDigits;
  final num = BigInt.from(fromMinor) * BigInt.from(rateE8) * _pow10(toDigits);
  final den = BigInt.from(_scale) * _pow10(fromDigits);
  final negative = num.isNegative;
  final abs = num.abs();
  final q = (abs * BigInt.two + den) ~/ (den * BigInt.two);
  return (negative ? -q : q).toInt();
}

BigInt _pow10(int n) => BigInt.from(10).pow(n);

/// The rate that converts [from] to [to] on [on], or null.
///
/// Uses the most recent rate dated on or before [on]. A rate entered in the
/// opposite direction is inverted (rounded to 8 decimals).
class RateBook {
  RateBook(Iterable<ExchangeRate> rates) : _rates = List.of(rates);

  final List<ExchangeRate> _rates;

  ExchangeRate? find(String from, String to, DateTime on) {
    if (from == to) return null;
    final day = dayOf(on);
    ExchangeRate? best;
    bool inverted = false;
    for (final r in _rates) {
      final direct = r.base == from && r.quote == to;
      final inverse = r.base == to && r.quote == from;
      if (!direct && !inverse) continue;
      if (r.date.isAfter(day)) continue;
      if (best == null ||
          r.date.isAfter(best.date) ||
          (r.date == best.date && direct && inverted)) {
        best = r;
        inverted = inverse;
      }
    }
    if (best == null) return null;
    if (!inverted) return best;
    final inv =
        ((BigInt.from(_scale) * BigInt.from(_scale) * BigInt.two +
                    BigInt.from(best.rateE8)) ~/
                (BigInt.from(best.rateE8) * BigInt.two))
            .toInt();
    if (inv <= 0) return null;
    return ExchangeRate(
      base: from,
      quote: to,
      rateE8: inv,
      date: best.date,
      source: best.source,
    );
  }
}

/// Fills in the stored conversion of transactions.
///
/// A conversion is written once and kept: later rate changes never alter
/// transactions that already carry one, so reports stay stable.
class Conversions {
  /// The transaction with its conversion into [reporting], or the same
  /// transaction when it needs none or no rate exists.
  static Txn apply(Txn t, String reporting, RateBook book) {
    if (t.currency == reporting || t.currency == kUnknownCurrency) return t;
    if (t.fxCurrency == reporting && t.fxAmountMinor != null) return t;
    final r = book.find(t.currency, reporting, t.date);
    if (r == null) return t;
    return t.copyWith(
      fxAmountMinor: convertMinor(
        fromMinor: t.amountMinor,
        from: t.currency,
        to: reporting,
        rateE8: r.rateE8,
      ),
      fxCurrency: reporting,
      fxRateE8: r.rateE8,
      fxRateDate: r.date,
      fxRateSource: r.source,
    );
  }

  /// [t] expressed in [reporting] minor units, or null when it has no
  /// conversion (a missing exchange rate or an unconfirmed currency).
  static int? inReporting(Txn t, String reporting) {
    if (t.currency == reporting) return t.amountMinor;
    if (t.fxCurrency == reporting) return t.fxAmountMinor;
    return null;
  }
}
