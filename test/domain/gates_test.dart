import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const goodBody =
    'Rs.250.00 debited from a/c XX1234 on 12-12-25 to VPA shop@fakebank (UPI Ref No 534012345679)';

CaptureGates gates({
  BankSenderAllowlist? senders,
  NotificationAppAllowlist? apps,
  bool relaxed = false,
}) => CaptureGates(
  senders: senders ?? BankSenderAllowlist.seeded(),
  apps: apps ?? NotificationAppAllowlist.seeded(),
  requireAccountOrRefForPaymentApps: !relaxed,
);

void main() {
  group('sender gate (SMS)', () {
    final g = gates();
    for (final s in [
      'AX-HDFCBK-S',
      'VM-SBIINB-T',
      'vk-icicit-s',
      ' AX-AXISBK-S ',
    ]) {
      test('accepts allowlisted DLT header "$s"', () {
        expect(g.checkSms(s, goodBody), GateDecision.accepted);
      });
    }
    for (final s in [
      '9876543210', // 10-digit personal number
      '+919876543210',
      '09876543210',
      'AX-HDFCBK-P', // promotional, always dropped
      'AX-HDFCBK', // no S/T suffix
      'AX-NOTABANK-S', // header not on allowlist
      'HDFCBK',
      '',
      'AX-HDFCBK-S-X',
    ]) {
      test('rejects sender "$s"', () {
        expect(g.checkSms(s, goodBody), GateDecision.rejectedSender);
      });
    }

    test('sender allowlist is user-editable', () {
      final added = BankSenderAllowlist.seeded().withAdded('MYBANK');
      expect(
        gates(senders: added).checkSms('AX-MYBANK-S', goodBody),
        GateDecision.accepted,
      );
      final removed = BankSenderAllowlist.seeded().withRemoved('HDFCBK');
      expect(
        gates(senders: removed).checkSms('AX-HDFCBK-S', goodBody),
        GateDecision.rejectedSender,
      );
    });
  });

  group('content gate', () {
    final g = gates();
    bool ok(String body) =>
        g.checkSms('AX-HDFCBK-S', body) == GateDecision.accepted;

    test('accepts amount + verb + account', () {
      expect(ok('Rs.250.00 debited from a/c XX1234 on 12-12-25'), isTrue);
      expect(ok('INR 1,000.00 credited to A/c XXXX5678'), isTrue);
      expect(ok('₹75 spent on Debit Card XX1234'), isTrue);
    });
    test('accepts amount + verb + UPI ref instead of account', () {
      expect(ok('Rs.250 debited. UPI Ref No 534012345679'), isTrue);
      expect(ok('Rs.250 debited UPI:534012345679'), isTrue);
      expect(ok('Debit INR 500.00 UPI/P2M/534012345686/FAKE CAFE'), isTrue);
    });
    test('rejects missing amount, verb or account/ref', () {
      expect(ok('debited from a/c XX1234'), isFalse);
      expect(ok('Rs.250 from a/c XX1234 on 12-12-25'), isFalse);
      expect(ok('Rs.250.00 debited from your account'), isFalse);
    });
    test('rejects balance-only messages', () {
      expect(ok('Your A/c XX1234 balance is Rs.5,000.00'), isFalse);
    });

    for (final body in [
      '123456 is the OTP for txn of Rs.250.00 debited from a/c XX1234',
      'Your verification code is 4455. Rs.250 debited a/c XX1234',
      'Rs.250 debited a/c XX1234. one time password 998877',
      'Payment due: Rs.5,000 debited a/c XX1234 on 20-12-25',
      'Reminder: Rs.250 debited a/c XX1234',
      'Special offer! Rs.250 cashback credited a/c XX1234',
      'Pre-approved loan Rs.50000 credited a/c XX1234',
      'Your statement is ready. Rs.250 debited a/c XX1234',
    ]) {
      test('rejects ${body.substring(0, 18)}...', () {
        expect(ok(body), isFalse);
      });
    }

    test('bank OTPs on -T and -S headers are rejected', () {
      const otp = '482913 is your OTP for Rs.250.00 debit from a/c XX1234.';
      expect(g.checkSms('AX-HDFCBK-T', otp), GateDecision.rejectedContent);
      expect(g.checkSms('AX-HDFCBK-S', otp), GateDecision.rejectedContent);
    });

    test('also rejects failed, declined, future and request messages', () {
      expect(ok('Rs.250 debit failed a/c XX1234'), isFalse);
      expect(ok('Rs.250 will be debited from a/c XX1234'), isFalse);
      expect(ok('Collect request: Rs.250 debit a/c XX1234'), isFalse);
    });

    test('SPEC GAP: SBI-style "debited by 250.0" has no Rs/INR/₹ so the gate '
        'rejects it, although bank_sms_parser can parse it', () {
      expect(
        ok(
          'Dear UPI user A/C X1234 debited by 250.0 on date 12Dec25 Refno 534012345682',
        ),
        isFalse,
      );
    });
  });

  group('notification gate', () {
    test('payment app: package + content, no DLT header needed', () {
      expect(
        gates().checkNotification(packageName: gpay, body: goodBody),
        GateDecision.accepted,
      );
    });

    test('package outside the allowlist is rejected before content', () {
      expect(
        gates().checkNotification(packageName: 'com.evil.app', body: goodBody),
        GateDecision.rejectedPackage,
      );
    });

    test('a disabled package is rejected', () {
      final apps = NotificationAppAllowlist.seeded().withEnabled(gpay, false);
      expect(
        gates(apps: apps).checkNotification(packageName: gpay, body: goodBody),
        GateDecision.rejectedPackage,
      );
    });

    test('user can add an app', () {
      final apps = NotificationAppAllowlist.seeded().withAdded(
        const NotificationApp(
          packageName: 'com.example.pay',
          label: 'Example',
          kind: NotificationAppKind.payment,
        ),
      );
      expect(
        gates(apps: apps)
            .checkNotification(packageName: 'com.example.pay', body: goodBody),
        GateDecision.accepted,
      );
    });

    test('payment-app OTP is rejected', () {
      expect(
        gates().checkNotification(
          packageName: gpay,
          body: 'OTP 123456 for Rs.250 debited a/c XX1234',
        ),
        GateDecision.rejectedContent,
      );
    });

    group('SMS-app notifications validate the original SMS header', () {
      final g = gates();
      test('bank header in title is accepted', () {
        expect(
          g.checkNotification(
            packageName: gmessages,
            title: 'AX-HDFCBK-S',
            body: goodBody,
          ),
          GateDecision.accepted,
        );
      });
      test('personal number title is rejected', () {
        expect(
          g.checkNotification(
            packageName: gmessages,
            title: '9876543210',
            body: goodBody,
          ),
          GateDecision.rejectedSender,
        );
      });
      test('promotional header is rejected', () {
        expect(
          g.checkNotification(
            packageName: gmessages,
            title: 'AX-HDFCBK-P',
            body: goodBody,
          ),
          GateDecision.rejectedSender,
        );
      });
      test('missing title is rejected', () {
        expect(
          g.checkNotification(packageName: gmessages, body: goodBody),
          GateDecision.rejectedSender,
        );
      });
      test('bank OTP via SMS app is rejected by content', () {
        expect(
          g.checkNotification(
            packageName: gmessages,
            title: 'AX-HDFCBK-T',
            body: 'OTP 1234 for Rs.250 debit a/c XX1234',
          ),
          GateDecision.rejectedContent,
        );
      });
    });

    group('account/ref requirement for payment apps', () {
      const gpayText = 'Paid ₹250 to FAKE STORE';
      test('spec-literal default rejects text without account or UPI ref', () {
        expect(
          gates().checkNotification(packageName: gpay, body: gpayText),
          GateDecision.rejectedContent,
        );
      });
      test('relaxed policy accepts it (needs product decision)', () {
        expect(
          gates(relaxed: true)
              .checkNotification(packageName: gpay, body: gpayText),
          GateDecision.accepted,
        );
      });
      test('relaxed policy still needs amount and verb and rejects OTPs', () {
        final g = gates(relaxed: true);
        expect(
          g.checkNotification(packageName: gpay, body: 'Hello ₹250'),
          GateDecision.rejectedContent,
        );
        expect(
          g.checkNotification(packageName: gpay, body: 'OTP paid ₹250'),
          GateDecision.rejectedContent,
        );
      });
      test('relaxed policy does not loosen raw SMS', () {
        expect(
          gates(relaxed: true)
              .checkSms('AX-HDFCBK-S', 'Paid ₹250 to FAKE STORE'),
          GateDecision.rejectedContent,
        );
      });
    });
  });
}
