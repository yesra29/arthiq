import 'package:arthiq/parser/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseAmountToMinor', () {
    final cases = <String, int?>{
      '1,234.50': 123450,
      '250': 25000,
      '250.0': 25000,
      '250.5': 25050,
      '0.99': 99,
      '5,00,000': 50000000,
      '1,00,00,000.01': 1000000001,
      '': null,
      'abc': null,
      '1.234': null,
      '-5': null,
    };
    cases.forEach((input, expected) {
      test(
        '"$input" -> $expected',
        () => expect(parseAmountToMinor(input), expected),
      );
    });

    test('result is exact for amounts that floats cannot represent', () {
      expect(parseAmountToMinor('0.10'), 10);
      expect(parseAmountToMinor('0.30'), 30);
      expect(parseAmountToMinor('1234567890.07'), 123456789007);
    });
  });
}
