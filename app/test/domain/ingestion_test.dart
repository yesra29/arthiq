import 'dart:async';

import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const min = Duration(minutes: 1);

void main() {
  group('creating transactions', () {
    test(
      'bank SMS debit becomes a final Txn on the matching account',
      () async {
        final env = makeEnv();
        final out = await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
        expect(out.kind, IngestionKind.created);
        final all = env.txns.snapshot();
        expect(all.length, 1);
        final t = all.single;
        expect(t.accountId, 1);
        expect(t.type, TxnType.debit);
        expect(t.amountPaise, 25000);
        expect(t.date, t0);
        expect(t.category, Category.food);
        expect(t.merchant, 'SWIGGY FOOD');
        expect(t.refNo, '534012345678');
        expect(t.source, TxnSource.sms);
        expect(t.verified, isFalse);
        expect(t.excludedByStatement, isFalse);
        expect(t.editedByUser, isFalse);
        expect(t.rawEventId, isNotNull);
        expect(env.raw.snapshot().single.processed, isTrue);
      },
    );

    test('notification-sourced Txn has source notification', () async {
      final env = makeEnv();
      await env.ingest(notifEvent(gpay, gpayPaid250, t0));
      expect(env.txns.snapshot().single.source, TxnSource.notification);
    });

    test(
      'a message the parser rejects creates no Txn but is marked processed',
      () async {
        final env = makeEnv();
        final out = await env.ingest(
          smsEvent(
            'AX-HDFCBK-S',
            'Rs.5,000.00 is due on 20-12-25 a/c XX1234',
            t0,
          ),
        );
        expect(out.kind, IngestionKind.notATransaction);
        expect(env.txns.snapshot(), isEmpty);
        expect(env.raw.snapshot().single.processed, isTrue);
      },
    );

    test('no code path creates email or statement sourced Txns', () async {
      final env = makeEnv();
      await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
      await env.ingest(
        notifEvent(
          gpay,
          'Sent ₹40 to FAKE SHOP',
          t0.add(const Duration(hours: 2)),
        ),
      );
      await env.ingest(
        smsEvent('VM-SBIINB-S', sbiCredit500, t0.add(const Duration(hours: 5))),
      );
      for (final t in env.txns.snapshot()) {
        expect(t.source, anyOf(TxnSource.sms, TxnSource.notification));
      }
    });
  });

  group('synthetic Other account', () {
    test('digits matching no account go to Other', () async {
      final env = makeEnv();
      await env.ingest(
        smsEvent(
          'AX-HDFCBK-S',
          'Rs.100.00 debited from a/c XX9999 on 12-12-25 to VPA x@fakebank (UPI Ref No 222222222222)',
          t0,
        ),
      );
      expect(env.txns.snapshot().single.accountId, kOtherAccountId);
    });

    test('no digits and no default UPI account goes to Other', () async {
      final env = makeEnv([sbiAcct]);
      await env.ingest(notifEvent(gpay, gpayPaid250, t0));
      expect(env.txns.snapshot().single.accountId, kOtherAccountId);
    });

    test('no digits with a default UPI account uses it', () async {
      final env = makeEnv();
      await env.ingest(notifEvent(gpay, gpayPaid250, t0));
      expect(env.txns.snapshot().single.accountId, 1);
    });

    test(
      'Other never blocks or asks: user with zero accounts still captures',
      () async {
        final env = makeEnv([]);
        final out = await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
        expect(out.kind, IngestionKind.created);
        expect(env.txns.snapshot().single.accountId, kOtherAccountId);
      },
    );
  });

  group('de-duplication across sources', () {
    test('bank SMS then payment-app notification -> one Txn', () async {
      final env = makeEnv();
      await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
      final out = await env.ingest(
        notifEvent(gpay, 'Paid ₹250 to SWIGGY FOOD ORDER', t0 + min * 2),
      );
      expect(out.kind, IngestionKind.merged);
      final all = env.txns.snapshot();
      expect(all.length, 1);
      expect(all.single.accountId, 1);
      expect(all.single.refNo, '534012345678');
      expect(
        all.single.merchant,
        'SWIGGY FOOD ORDER',
      ); // payment app name preferred
      expect(all.single.category, Category.food);
      expect(all.single.source, TxnSource.sms);
    });

    test('payment-app first, SMS later: SMS decides the account', () async {
      final env = makeEnv();
      await env.ingest(
        notifEvent(gpay, gpayPaid250, t0),
      ); // guessed -> default acct 1
      expect(env.txns.snapshot().single.accountId, 1);
      final out = await env.ingest(
        smsEvent(
          'VM-SBIINB-S',
          'Rs.250.00 debited from a/c XX5678 on 12-12-25 to VPA swiggy@icici (UPI Ref No 333333333333)',
          t0 + min * 1,
        ),
      );
      expect(out.kind, IngestionKind.merged);
      final t = env.txns.snapshot().single;
      expect(t.accountId, 2);
      expect(t.refNo, '333333333333');
      expect(t.merchant, 'SWIGGY FOOD'); // keeps the payment-app name
    });

    test(
      'raw SMS and SMS-app notification of the same SMS -> one Txn',
      () async {
        final env = makeEnv();
        await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
        await env.ingest(
          notifEvent(
            gmessages,
            hdfcDebit250,
            t0 + min * 1,
            header: 'AX-HDFCBK-S',
          ),
        );
        expect(env.txns.snapshot().length, 1);
      },
    );

    test(
      'GPay and PhonePe both reporting the same payment -> one Txn',
      () async {
        final env = makeEnv();
        await env.ingest(notifEvent(gpay, gpayPaid250, t0));
        await env.ingest(notifEvent(phonepe, gpayPaid250, t0 + min * 1));
        expect(env.txns.snapshot().length, 1);
      },
    );

    test('two identical purchases from one channel stay separate', () async {
      final env = makeEnv();
      await env.ingest(notifEvent(gpay, 'Paid ₹40 to CHAI POINT', t0));
      await env.ingest(
        notifEvent(gpay, 'Paid ₹40 to CHAI POINT', t0 + min * 5),
      );
      expect(env.txns.snapshot().length, 2);
    });

    test('same payment outside the window is a new Txn', () async {
      final env = makeEnv();
      await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
      await env.ingest(notifEvent(gpay, gpayPaid250, t0 + min * 11));
      expect(env.txns.snapshot().length, 2);
    });

    test(
      'different refs from the same SMS channel are different payments',
      () async {
        final env = makeEnv();
        await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
        await env.ingest(
          smsEvent(
            'AX-HDFCBK-S',
            hdfcDebit250.replaceAll('534012345678', '534099999999'),
            t0 + min * 2,
          ),
        );
        expect(env.txns.snapshot().length, 2);
      },
    );

    test('user-edited Txn survives a late duplicate', () async {
      final env = makeEnv();
      await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
      final t = env.txns.snapshot().single;
      await env.txns.update(
        t.copyWith(
          merchant: 'Lunch',
          category: Category.health,
          editedByUser: true,
        ),
      );
      await env.ingest(notifEvent(gpay, 'Paid ₹250 to ZOMATO', t0 + min * 1));
      final after = env.txns.snapshot().single;
      expect(after.merchant, 'Lunch');
      expect(after.category, Category.health);
    });

    test('manual cash entries are never merged with captured ones', () async {
      final env = makeEnv();
      await env.txns.insert(
        Txn(
          accountId: 1,
          type: TxnType.debit,
          amountPaise: 25000,
          date: t0,
          source: TxnSource.manual,
        ),
      );
      await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0 + min * 1));
      expect(env.txns.snapshot().length, 2);
    });
  });

  group('transfers between own accounts', () {
    test(
      'debit then credit leg -> the existing Txn becomes ONE transfer',
      () async {
        final env = makeEnv();
        await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit500, t0));
        final first = env.txns.snapshot().single;
        expect(first.type, TxnType.debit);

        final out = await env.ingest(
          smsEvent('VM-SBIINB-S', sbiCredit500, t0 + min * 3),
        );
        expect(out.kind, IngestionKind.transferFormed);
        final all = env.txns.snapshot();
        expect(all.length, 1);
        final t = all.single;
        expect(t.id, first.id); // the existing record was updated
        expect(t.type, TxnType.transfer);
        expect(t.accountId, 1);
        expect(t.toAccountId, 2);
        expect(t.amountPaise, 50000);
        expect(t.category, Category.transfer);
        expect(env.raw.snapshot().every((e) => e.processed), isTrue);
      },
    );

    test('credit then debit leg -> from is the debited account', () async {
      final env = makeEnv();
      await env.ingest(smsEvent('VM-SBIINB-S', sbiCredit500, t0));
      await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit500, t0 + min * 4));
      final t = env.txns.snapshot().single;
      expect(t.type, TxnType.transfer);
      expect(t.accountId, 1);
      expect(t.toAccountId, 2);
    });

    test(
      'a late duplicate of a leg merges into the transfer, no new Txn',
      () async {
        final env = makeEnv();
        await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit500, t0));
        await env.ingest(smsEvent('VM-SBIINB-S', sbiCredit500, t0 + min * 2));
        final out = await env.ingest(
          notifEvent(gpay, 'Paid ₹500 to SELF ACCOUNT', t0 + min * 4),
        );
        expect(out.kind, IngestionKind.merged);
        final all = env.txns.snapshot();
        expect(all.length, 1);
        expect(all.single.type, TxnType.transfer);
      },
    );

    test('outside 15 minutes stays as separate debit and credit', () async {
      final env = makeEnv();
      await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit500, t0));
      await env.ingest(smsEvent('VM-SBIINB-S', sbiCredit500, t0 + min * 16));
      final types = env.txns.snapshot().map((t) => t.type).toList();
      expect(types, [TxnType.debit, TxnType.credit]);
    });

    test('a credit from an unknown account is not a transfer', () async {
      final env = makeEnv();
      await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit500, t0));
      await env.ingest(
        smsEvent(
          'VM-SBIINB-S',
          'Rs.500.00 credited to a/c XX9999 on 12-12-25 by a/c linked to VPA x@fakebank (UPI Ref No 444444444444)',
          t0 + min * 2,
        ),
      );
      expect(env.txns.snapshot().length, 2);
      expect(
        env.txns.snapshot().any((t) => t.type == TxnType.transfer),
        isFalse,
      );
    });

    test(
      'transfer is excluded from totals; surrounding txns are counted',
      () async {
        final env = makeEnv();
        await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit500, t0));
        await env.ingest(smsEvent('VM-SBIINB-S', sbiCredit500, t0 + min * 2));
        await env.ingest(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0 + min * 120));
        final r = TotalsCalculator.forMonth(
          env.txns.snapshot(),
          year: 2025,
          month: 12,
          accounts: await env.accounts.all(),
        );
        expect(r.spentPaise, 25000);
        expect(r.creditedPaise, 0);
      },
    );

    test('a merge that corrects the account can reveal a transfer with an older leg', () async {
      final env = makeEnv();
      // Credit into HDFC (acct 1), then a GPay debit guessed onto the same
      // default account 1 (same account, so not a transfer yet).
      await env.ingest(
        smsEvent(
          'AX-HDFCBK-S',
          'Rs.500.00 credited to a/c XX1234 on 12-12-25 by a/c linked to VPA self2@fakebank (UPI Ref No 555555555555)',
          t0,
        ),
      );
      await env.ingest(
        notifEvent(gpay, 'Paid ₹500 to SELF ACCOUNT', t0 + min * 1),
      );
      expect(env.txns.snapshot().length, 2);
      // The SBI debit SMS merges into the GPay debit and corrects it to acct 2.
      final out = await env.ingest(
        smsEvent(
          'VM-SBIINB-S',
          'Rs.500.00 debited from a/c XX5678 on 12-12-25 to VPA self@fakebank (UPI Ref No 666666666666)',
          t0 + min * 2,
        ),
      );
      expect(out.kind, IngestionKind.transferFormed);
      final all = env.txns.snapshot();
      expect(all.length, 1);
      expect(all.single.type, TxnType.transfer);
      expect(all.single.accountId, 2); // debited
      expect(all.single.toAccountId, 1); // credited
    });

    test(
      'SMS arriving later improves the account and forms the transfer',
      () async {
        final env = makeEnv();
        // GPay debit guessed onto default acct 1; credit SMS on acct 2 then arrives.
        await env.ingest(notifEvent(gpay, 'Paid ₹500 to SELF ACCOUNT', t0));
        final out = await env.ingest(
          smsEvent('VM-SBIINB-S', sbiCredit500, t0 + min * 2),
        );
        expect(out.kind, IngestionKind.transferFormed);
        final t = env.txns.snapshot().single;
        expect(t.type, TxnType.transfer);
        expect(t.accountId, 1);
        expect(t.toAccountId, 2);
      },
    );
  });

  group('processing', () {
    test(
      'processAllUnprocessed handles events oldest first and only once',
      () async {
        final env = makeEnv();
        await env.raw.add(notifEvent(gpay, gpayPaid250, t0 + min * 2));
        await env.raw.add(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
        final first = await env.service.processAllUnprocessed();
        expect(first.length, 2);
        expect(env.txns.snapshot().length, 1); // merged, SMS processed first
        final second = await env.service.processAllUnprocessed();
        expect(second, isEmpty);
      },
    );

    test('processing the same event twice does not duplicate', () async {
      final env = makeEnv();
      final e = await env.raw.add(smsEvent('AX-HDFCBK-S', hdfcDebit250, t0));
      await env.service.process(e);
      final again = await env.service.process(e);
      expect(again.kind, IngestionKind.alreadyProcessed);
      expect(env.txns.snapshot().length, 1);
    });
  });

  test('ingestion never prints or exposes message bodies', () async {
    final printed = <String>[];
    final env = makeEnv();
    const secret = 'SECRETMARKER';
    final outcomes = <IngestionOutcome>[];
    await runZoned(
      () async {
        outcomes.add(
          await env.ingest(
            smsEvent(
              'AX-HDFCBK-S',
              '$secret Rs.250.00 debited from a/c XX1234 on 12-12-25 to VPA x@fakebank (UPI Ref No 534012345678)',
              t0,
            ),
          ),
        );
        outcomes.add(
          await env.ingest(
            smsEvent('AX-HDFCBK-S', '$secret OTP 1234 Rs.5', t0 + min * 20),
          ),
        );
      },
      zoneSpecification: ZoneSpecification(
        print: (s, p, z, line) => printed.add(line),
      ),
    );
    expect(printed, isEmpty);
    for (final o in outcomes) {
      expect(o.toString().contains(secret), isFalse);
    }
    for (final t in env.txns.snapshot()) {
      expect(t.toString().contains(secret), isFalse);
    }
  });
}
