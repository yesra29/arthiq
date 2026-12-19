import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Txn t({
  int id = 1,
  int account = 1,
  TxnType type = TxnType.debit,
  int amount = 50000,
  int minutes = 0,
  bool excluded = false,
  String? merchant,
  String? ref,
}) => Txn(
  id: id,
  accountId: account,
  type: type,
  amountPaise: amount,
  date: t0.add(Duration(minutes: minutes)),
  source: TxnSource.sms,
  excludedByStatement: excluded,
  merchant: merchant,
  refNo: ref,
);

void main() {
  final debit1 = t(id: 1, account: 1, type: TxnType.debit);
  Txn credit2({
    int minutes = 3,
    int amount = 50000,
    int account = 2,
    int id = 2,
  }) => t(
    id: id,
    account: account,
    type: TxnType.credit,
    amount: amount,
    minutes: minutes,
  );

  group('findPartner', () {
    test(
      'opposite type, same amount, different own accounts, within 15 min',
      () {
        expect(
          TransferDetector.findPartner(credit2(minutes: 15), [debit1])?.id,
          1,
        );
        expect(TransferDetector.findPartner(debit1, [credit2()])?.id, 2);
      },
    );

    test('not beyond 15 minutes', () {
      expect(
        TransferDetector.findPartner(credit2(minutes: 16), [debit1]),
        isNull,
      );
    });

    test('different amount is not a transfer', () {
      expect(
        TransferDetector.findPartner(credit2(amount: 50001), [debit1]),
        isNull,
      );
    });

    test('same account is not a transfer', () {
      expect(
        TransferDetector.findPartner(credit2(account: 1), [debit1]),
        isNull,
      );
    });

    test('Other account on either side is not a transfer', () {
      expect(
        TransferDetector.findPartner(credit2(account: kOtherAccountId), [
          debit1,
        ]),
        isNull,
      );
      expect(
        TransferDetector.findPartner(credit2(), [
          t(account: kOtherAccountId, type: TxnType.debit),
        ]),
        isNull,
      );
    });

    test('same direction is not a transfer', () {
      expect(
        TransferDetector.findPartner(
          t(id: 3, account: 2, type: TxnType.debit, minutes: 1),
          [debit1],
        ),
        isNull,
      );
    });

    test('already-transfer and excluded rows are ignored', () {
      final tr = Txn(
        id: 5,
        accountId: 1,
        toAccountId: 2,
        type: TxnType.transfer,
        amountPaise: 50000,
        date: t0,
        source: TxnSource.sms,
      );
      expect(TransferDetector.findPartner(credit2(), [tr]), isNull);
      expect(
        TransferDetector.findPartner(credit2(), [t(excluded: true)]),
        isNull,
      );
    });

    test('a transfer candidate itself never finds a partner', () {
      final tr = debit1.copyWith(type: TxnType.transfer, toAccountId: 2);
      expect(TransferDetector.findPartner(tr, [credit2()]), isNull);
    });

    test('closest in time wins', () {
      final far = t(id: 10, account: 1, minutes: -9);
      final near = t(id: 11, account: 1, minutes: 2);
      expect(
        TransferDetector.findPartner(credit2(minutes: 3), [far, near])?.id,
        11,
      );
    });
  });

  group('merge into one transfer', () {
    test('debit first, credit second', () {
      final m = TransferDetector.merge(
        existing: debit1.copyWith(merchant: 'self@fakebank'),
        incoming: credit2(minutes: 3).copyWith(refNo: '777'),
      );
      expect(m.id, 1);
      expect(m.type, TxnType.transfer);
      expect(m.accountId, 1); // from (debited)
      expect(m.toAccountId, 2); // to (credited)
      expect(m.amountPaise, 50000);
      expect(m.date, t0);
      expect(m.category, Category.transfer);
      expect(m.merchant, 'self@fakebank');
      expect(m.refNo, '777');
    });

    test('credit first, debit second: from is still the debited account', () {
      final first = t(id: 4, account: 2, type: TxnType.credit);
      final second = t(id: 5, account: 1, type: TxnType.debit, minutes: 2);
      final m = TransferDetector.merge(existing: first, incoming: second);
      expect(m.id, 4);
      expect(m.accountId, 1);
      expect(m.toAccountId, 2);
    });

    test('user-edited category survives', () {
      final m = TransferDetector.merge(
        existing: debit1.copyWith(editedByUser: true, category: Category.bills),
        incoming: credit2(),
      );
      expect(m.category, Category.bills);
      expect(m.editedByUser, isTrue);
    });
  });
}
