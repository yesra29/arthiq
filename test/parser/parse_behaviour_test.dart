import 'package:arthiq/parser/bank_sms_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('safety', () {
    test('never throws on arbitrary input', () {
      for (final s in [
        '',
        ' ',
        '\n\n',
        '₹',
        'Rs.',
        'Rs.,',
        'debited',
        '@@@',
        'A/c XX',
        '🙂' * 50,
      ]) {
        expect(() => parse(s), returnsNormally);
      }
    });

    test('very long input returns null quickly instead of hanging', () {
      final big = 'Rs.1 debited ${'a' * 200000}';
      final sw = Stopwatch()..start();
      expect(parse(big), isNull);
      expect(sw.elapsedMilliseconds, lessThan(1000));
    });

    test('pathological repeated input stays fast', () {
      final nasty = 'Rs.${'1,' * 400} debited ${'to ' * 300}';
      final sw = Stopwatch()..start();
      parse(nasty);
      expect(sw.elapsedMilliseconds, lessThan(1000));
    });

    test('ParsedTxn never exposes or prints the message body', () {
      const body = 'Rs.250.00 debited from a/c XX1234 to VPA secret@fakebank';
      final r = parse(body)!;
      expect(r.toString().contains('debited from'), isFalse);
    });
  });

  group('OTP and non-transaction rejection', () {
    for (final body in [
      'Rs.250.00 debited from a/c XX1234. Use OTP 123456 to confirm',
      'Your verification code is 4455 for payment of Rs.250.00 debited',
      'Rs.250.00 debited. One time password 123456',
      'Rs.250 debited, offer on next spend',
      'Rs.250 credited. You are pre-approved for a loan',
      'Rs.250 debited. Bill is overdue',
      'Reminder: Rs.250 debited tomorrow',
    ]) {
      test(
        'rejects message containing a rejection keyword (${body.hashCode})',
        () {
          expect(parse(body), isNull);
        },
      );
    }

    test('"due to" is not treated as a payment-due reminder', () {
      expect(
        parse('Rs.250.00 debited from a/c XX1234 due to a UPI payment'),
        isNotNull,
      );
    });
  });

  group('amounts', () {
    test(
      'picks the transaction amount, not the balance, regardless of order',
      () {
        final r = parse(
          'Avl Bal Rs.9,000.00. Rs.100.00 debited from a/c XX1234',
        )!;
        expect(r.amountMinor, 10000);
        expect(r.availableBalanceMinor, 900000);
      },
    );

    test('Indian digit grouping', () {
      expect(
        parse('Rs.1,25,000.50 credited to a/c XX1234')!.amountMinor,
        12500050,
      );
    });

    test('rupee symbol, Rs and INR spellings', () {
      expect(parse('₹10 debited from a/c XX1234')!.amountMinor, 1000);
      expect(parse('Rs 10 debited from a/c XX1234')!.amountMinor, 1000);
      expect(parse('INR10.5 debited from a/c XX1234')!.amountMinor, 1050);
    });
  });

  group('account digits', () {
    test('3 and 4 digit suffixes are kept as shown', () {
      expect(parse('Rs.5 debited from a/c XX123')!.last4, '123');
      expect(parse('Rs.5 debited from a/c XXXX1234')!.last4, '1234');
    });

    test('a full account number is not captured', () {
      expect(parse('Rs.5 debited from a/c 123456789012')!.last4, isNull);
    });
  });

  group('merchant', () {
    test('boilerplate after "not you / call" is never taken as merchant', () {
      expect(
        parse(
          'Rs.250.00 debited from a/c XX1234 on 12-12-25. If not you, call 1800 to report',
        )!.merchant,
        isNull,
      );
      expect(
        parse('Rs.100 debited from a/c XX1234. Not you? Call to block')!
            .merchant,
        isNull,
      );
    });
  });

  group('confidence', () {
    test('more extracted fields give higher confidence', () {
      final low = parse('Paid ₹250 to FAKE STORE')!;
      final high = parse(
        'Rs.250 debited from a/c XX1234 to VPA fake@fakebank UPI Ref 123456789012 Avl Bal Rs.100',
      )!;
      expect(high.confidence, greaterThan(low.confidence));
      expect(high.confidence, lessThanOrEqualTo(1.0));
    });
  });

  test(
    'sender is accepted and does not change the result for the same body',
    () {
      const body = 'Rs.250 debited from a/c XX1234';
      expect(parse(body, sender: 'AX-HDFCBK-S'), parse(body));
    },
  );
}
