import 'package:arthiq/domain/domain.dart';
import 'package:arthiq/ui/format.dart';
import 'package:flutter_test/flutter_test.dart';

Txn _t(String cur, int minor, {DateTime? date}) => Txn(
  accountId: 1,
  type: TxnType.debit,
  amountMinor: minor,
  currency: cur,
  date: date ?? DateTime(2025, 12, 5),
  source: TxnSource.sms,
);

void main() {
  group('currency metadata', () {
    test('minor digits', () {
      expect(Currency.of('INR').minorDigits, 2);
      expect(Currency.of('JPY').minorDigits, 0);
      expect(Currency.of('KWD').minorDigits, 3);
      expect(Currency.isKnown('ZZZ'), isFalse);
    });
    test('parseMinor is integer-only and strict', () {
      expect(parseMinor('1,250.5', 'INR'), 125050);
      expect(parseMinor('500', 'JPY'), 500);
      expect(parseMinor('500.5', 'JPY'), isNull);
      expect(parseMinor('1.234', 'KWD'), 1234);
      expect(parseMinor('1.234', 'USD'), isNull);
      expect(parseMinor('-5', 'USD'), isNull);
      expect(parseMinor('abc', 'USD'), isNull);
    });
  });

  group('rates', () {
    test('parse and format', () {
      expect(parseRateE8('84.25'), 8425000000);
      expect(formatRateE8(8425000000), '84.25');
      expect(parseRateE8('0'), isNull);
      expect(parseRateE8('1.123456789'), isNull);
    });
    test('USD 25 at 84 is 2100 INR', () {
      expect(
        convertMinor(
          fromMinor: 2500,
          from: 'USD',
          to: 'INR',
          rateE8: parseRateE8('84')!,
        ),
        210000,
      );
    });
    test('different minor digits and rounding', () {
      expect(
        convertMinor(
          fromMinor: 1000,
          from: 'JPY',
          to: 'INR',
          rateE8: parseRateE8('0.55')!,
        ),
        55000,
      );
      expect(
        convertMinor(
          fromMinor: 1,
          from: 'USD',
          to: 'INR',
          rateE8: parseRateE8('0.5')!,
        ),
        1,
      );
    });
    test('large amounts do not overflow', () {
      expect(
        convertMinor(
          fromMinor: 999999999999,
          from: 'USD',
          to: 'INR',
          rateE8: parseRateE8('100')!,
        ),
        99999999999900,
      );
    });
    test('book uses latest rate on or before, and inverts', () {
      final book = RateBook([
        ExchangeRate(
          base: 'USD',
          quote: 'INR',
          rateE8: parseRateE8('80')!,
          date: DateTime(2025, 12, 1),
        ),
        ExchangeRate(
          base: 'USD',
          quote: 'INR',
          rateE8: parseRateE8('84')!,
          date: DateTime(2025, 12, 10),
        ),
      ]);
      expect(book.find('USD', 'INR', DateTime(2025, 11, 30)), isNull);
      expect(
        book.find('USD', 'INR', DateTime(2025, 12, 5))!.rateE8,
        parseRateE8('80'),
      );
      expect(
        book.find('USD', 'INR', DateTime(2025, 12, 20))!.rateE8,
        parseRateE8('84'),
      );
      final inv = book.find('INR', 'USD', DateTime(2025, 12, 20))!;
      expect(inv.rateE8, 1190476);
    });
    test('stored conversion is stable and never mixes currencies', () {
      final book = RateBook([
        ExchangeRate(
          base: 'USD',
          quote: 'INR',
          rateE8: parseRateE8('80')!,
          date: DateTime(2025, 12, 1),
        ),
      ]);
      final a = Conversions.apply(_t('USD', 1000), 'INR', book);
      expect(a.fxAmountMinor, 80000);
      final later = RateBook([
        ExchangeRate(
          base: 'USD',
          quote: 'INR',
          rateE8: parseRateE8('90')!,
          date: DateTime(2025, 12, 2),
        ),
      ]);
      expect(Conversions.apply(a, 'INR', later).fxAmountMinor, 80000);
      expect(Conversions.inReporting(a, 'INR'), 80000);
      expect(Conversions.inReporting(a, 'EUR'), isNull);
      expect(
        Conversions.apply(_t('XXX', 5), 'INR', book).fxAmountMinor,
        isNull,
      );
      expect(Conversions.inReporting(_t('INR', 7), 'INR'), 7);
    });
  });

  group('formatting', () {
    test('INR grouping and whole amounts', () {
      expect(formatMoney(12345600, 'INR'), contains('1,23,456'));
    });
    test('JPY has no decimals, KWD has three', () {
      expect(formatMoney(1500, 'JPY'), contains('1,500'));
      expect(formatMoney(1234, 'KWD'), contains('1.234'));
    });
  });

  group('currency-aware dedup and transfer', () {
    test('currencies compatibility', () {
      expect(currenciesCompatible('INR', 'INR'), isTrue);
      expect(currenciesCompatible('INR', 'USD'), isFalse);
      expect(currenciesCompatible('XXX', 'USD'), isTrue);
    });
  });
}
