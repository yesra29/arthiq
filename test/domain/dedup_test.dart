import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const smsOrigin = TxnOrigin(channelKey: 'sms', isPaymentApp: false);
const appOrigin = TxnOrigin(channelKey: 'notif:gpay', isPaymentApp: true);
const msgNotifOrigin = TxnOrigin(channelKey: 'notif:msgs', isPaymentApp: false);

Txn txn({
  int account = 1,
  TxnType type = TxnType.debit,
  int amount = 25000,
  DateTime? date,
  String? ref,
  String? merchant,
  Category category = Category.uncategorised,
  bool edited = false,
  TxnSource source = TxnSource.sms,
  int? id,
  int? to,
}) => Txn(
  id: id,
  accountId: account,
  toAccountId: to,
  type: type,
  amountMinor: amount,
  date: date ?? t0,
  refNo: ref,
  merchant: merchant,
  category: category,
  editedByUser: edited,
  source: source,
);

bool dup(Txn e, TxnOrigin eo, Txn i, TxnOrigin io) => TxnMatcher.isDuplicate(
  existing: e,
  existingOrigin: eo,
  incoming: i,
  incomingOrigin: io,
);

void main() {
  group('isDuplicate', () {
    test('same amount, type, within 10 min, different channels', () {
      expect(
        dup(
          txn(),
          smsOrigin,
          txn(date: t0.add(const Duration(minutes: 9)), account: 1),
          appOrigin,
        ),
        isTrue,
      );
    });

    test('outside the ±10 minute window is not a duplicate', () {
      expect(
        dup(
          txn(),
          smsOrigin,
          txn(date: t0.add(const Duration(minutes: 11))),
          appOrigin,
        ),
        isFalse,
      );
      expect(
        dup(
          txn(date: t0.add(const Duration(minutes: 11))),
          smsOrigin,
          txn(),
          appOrigin,
        ),
        isFalse,
      );
    });

    test('exactly 10 minutes apart still matches', () {
      expect(
        dup(
          txn(),
          smsOrigin,
          txn(date: t0.add(const Duration(minutes: 10))),
          appOrigin,
        ),
        isTrue,
      );
    });

    test('different amount or different type is not a duplicate', () {
      expect(dup(txn(), smsOrigin, txn(amount: 25001), appOrigin), isFalse);
      expect(
        dup(txn(), smsOrigin, txn(type: TxnType.credit), appOrigin),
        isFalse,
      );
    });

    test('equal ref numbers are duplicates even on the same channel', () {
      expect(
        dup(txn(ref: '111'), smsOrigin, txn(ref: '111'), smsOrigin),
        isTrue,
      );
    });

    test('different ref numbers are never duplicates', () {
      expect(
        dup(txn(ref: '111'), smsOrigin, txn(ref: '222'), appOrigin),
        isFalse,
      );
    });

    test('same channel without refs is a separate payment (two coffees)', () {
      expect(dup(txn(), smsOrigin, txn(), smsOrigin), isFalse);
      expect(dup(txn(), appOrigin, txn(), appOrigin), isFalse);
    });

    test('one ref present and channels differ -> duplicate', () {
      expect(dup(txn(ref: '111'), smsOrigin, txn(), appOrigin), isTrue);
    });

    test('SMS vs SMS-app notification of the same message', () {
      expect(dup(txn(), smsOrigin, txn(), msgNotifOrigin), isTrue);
    });

    test(
      'conflicting real accounts from two SMS-text channels: not duplicates',
      () {
        expect(
          dup(txn(account: 1), smsOrigin, txn(account: 2), msgNotifOrigin),
          isFalse,
        );
      },
    );

    test(
      'account conflict is ignored when one side is a payment app guess',
      () {
        expect(
          dup(txn(account: 1), appOrigin, txn(account: 2), smsOrigin),
          isTrue,
        );
        expect(
          dup(txn(account: 2), smsOrigin, txn(account: 1), appOrigin),
          isTrue,
        );
      },
    );

    test('Other account is compatible with any account', () {
      expect(
        dup(
          txn(account: kOtherAccountId),
          smsOrigin,
          txn(account: 2),
          msgNotifOrigin,
        ),
        isTrue,
      );
    });

    test('manual transactions are never merged with captured ones', () {
      expect(
        dup(
          txn(source: TxnSource.manual),
          const TxnOrigin(channelKey: 'manual', isPaymentApp: false),
          txn(),
          smsOrigin,
        ),
        isFalse,
      );
    });

    group('existing transfer record', () {
      final transfer = txn(
        type: TxnType.transfer,
        account: 1,
        to: 2,
        id: 9,
        ref: null,
      );
      test('a late debit notification matches the debit leg', () {
        expect(dup(transfer, smsOrigin, txn(account: 1), appOrigin), isTrue);
      });
      test('a late credit notification matches the credit leg', () {
        expect(
          dup(
            transfer,
            smsOrigin,
            txn(account: 2, type: TxnType.credit),
            appOrigin,
          ),
          isTrue,
        );
      });
      test('a debit from the receiving account is not the debit leg', () {
        expect(
          dup(transfer, smsOrigin, txn(account: 2), msgNotifOrigin),
          isFalse,
        );
      });
    });
  });

  group('merge', () {
    final rules = CategoryRules.defaults();
    Txn merge(
      Txn e,
      Txn i, {
      required TxnOrigin io,
      bool authoritative = false,
    }) => TxnMerger.merge(
      existing: e,
      incoming: i,
      incomingOrigin: io,
      incomingAccountAuthoritative: authoritative,
      rules: rules,
    );

    test('SMS digits override a payment-app default-account guess', () {
      final m = merge(
        txn(account: 1, source: TxnSource.notification),
        txn(account: 2),
        io: smsOrigin,
        authoritative: true,
      );
      expect(m.accountId, 2);
    });

    test('payment-app guess never overrides an SMS-derived account', () {
      final m = merge(txn(account: 2), txn(account: 1), io: appOrigin);
      expect(m.accountId, 2);
    });

    test('real account replaces Other', () {
      expect(
        merge(
          txn(account: kOtherAccountId),
          txn(account: 2),
          io: appOrigin,
        ).accountId,
        2,
      );
    });

    test('payment-app merchant name wins over SMS merchant (VPA)', () {
      final m = merge(
        txn(merchant: 'swiggy@icici'),
        txn(merchant: 'SWIGGY FOOD', source: TxnSource.notification),
        io: appOrigin,
      );
      expect(m.merchant, 'SWIGGY FOOD');
      expect(m.category, Category.food);
    });

    test('SMS merchant does not replace an existing payment-app merchant', () {
      final m = merge(
        txn(merchant: 'SWIGGY FOOD', source: TxnSource.notification),
        txn(merchant: 'swiggy@icici'),
        io: smsOrigin,
      );
      expect(m.merchant, 'SWIGGY FOOD');
    });

    test('missing merchant and ref are filled from the other source', () {
      final m = merge(
        txn(),
        txn(merchant: 'X SHOP', ref: '555'),
        io: smsOrigin,
      );
      expect(m.merchant, 'X SHOP');
      expect(m.refNo, '555');
    });

    test('user edits are never overwritten', () {
      final e = txn(
        merchant: 'My Name',
        category: Category.health,
        edited: true,
        account: 1,
      );
      final m = merge(e, txn(merchant: 'SWIGGY', account: 2), io: appOrigin);
      expect(m.merchant, 'My Name');
      expect(m.category, Category.health);
      expect(m.accountId, 1);
    });

    test('an already-set category is kept', () {
      final m = merge(
        txn(category: Category.travel, merchant: 'a'),
        txn(merchant: 'SWIGGY'),
        io: appOrigin,
      );
      expect(m.category, Category.travel);
    });

    test('keeps the existing id, date and source', () {
      final e = txn(id: 7, source: TxnSource.sms);
      final m = merge(
        e,
        txn(
          date: t0.add(const Duration(minutes: 3)),
          source: TxnSource.notification,
        ),
        io: appOrigin,
      );
      expect(m.id, 7);
      expect(m.date, t0);
      expect(m.source, TxnSource.sms);
    });

    test('merging into a transfer keeps the transfer shape', () {
      final tr = txn(type: TxnType.transfer, account: 1, to: 2, id: 3);
      final m = merge(
        tr,
        txn(account: 2, merchant: 'X', ref: '9'),
        io: appOrigin,
      );
      expect(m.type, TxnType.transfer);
      expect(m.accountId, 1);
      expect(m.toAccountId, 2);
      expect(m.refNo, '9');
    });
  });
}
