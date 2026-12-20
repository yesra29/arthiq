import 'package:arthiq/parser/parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('INR stays the default', () {
    final p = parse('Rs.500.00 debited from A/c XX1234 on 05-12-25 to Cafe');
    expect(p?.currency, 'INR');
    expect(p?.amountMinor, 50000);
  });

  test('ISO code before and after the amount', () {
    final a = parse('Your card XX1234 was debited with USD 25.00 at Amazon');
    expect(a?.currency, 'USD');
    expect(a?.amountMinor, 2500);
    expect(a?.currencyUncertain, isFalse);
    final b = parse('Spent 12.50 EUR on card XX1234 at Cafe Paris');
    expect(b?.currency, 'EUR');
    expect(b?.amountMinor, 1250);
  });

  test('unambiguous symbols are accepted', () {
    final p = parse('Your card XX1234 was debited with £9.99 at Spotify');
    expect(p?.currency, 'GBP');
    expect(p?.amountMinor, 999);
  });

  test('ambiguous symbols are never guessed', () {
    final p = parse('Your card XX1234 was debited with \$10.00 at Store');
    expect(p?.currency, 'XXX');
    expect(p?.currencyUncertain, isTrue);
  });

  test('currency minor digits are respected', () {
    expect(parse('Card XX1234 debited JPY 1500 at Shop')?.amountMinor, 1500);
    expect(parse('Card XX1234 debited KWD 1.234 at Shop')?.amountMinor, 1234);
    expect(parse('Card XX1234 debited USD 1.234 at Shop'), isNull);
  });

  test('an INR amount wins over a foreign code in the same message', () {
    final p = parse(
      'Rs.2100.00 debited from A/c XX1234 for USD 25.00 purchase at Amazon',
    );
    expect(p?.currency, 'INR');
    expect(p?.amountMinor, 210000);
  });
}
