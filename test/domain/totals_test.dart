import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Txn tx(
  int account,
  TxnType type,
  int amount, {
  DateTime? date,
  bool excluded = false,
  int? to,
}) => Txn(
  accountId: account,
  toAccountId: to,
  type: type,
  amountMinor: amount,
  date: date ?? DateTime(2025, 12, 5),
  source: TxnSource.sms,
  excludedByStatement: excluded,
);

void main() {
  multiCurrencyTests();
  final accts = [hdfcAcct, sbiAcct];

  test('credited, spent and net', () {
    final r = TotalsCalculator.forMonth(
      [
        tx(1, TxnType.credit, 100000),
        tx(1, TxnType.debit, 30000),
        tx(2, TxnType.debit, 20000),
      ],
      year: 2025,
      month: 12,
      accounts: accts,
    );
    expect(r.creditedMinor, 100000);
    expect(r.spentMinor, 50000);
    expect(r.netMinor, 50000);
  });

  test(
    'transfers are excluded from income and spend, overall and per account',
    () {
      final r = TotalsCalculator.forMonth(
        [tx(1, TxnType.credit, 100000), tx(1, TxnType.transfer, 999900, to: 2)],
        year: 2025,
        month: 12,
        accounts: accts,
      );
      expect(r.creditedMinor, 100000);
      expect(r.spentMinor, 0);
      expect(r.perAccount[1]!.of('INR').inMinor, 100000);
      expect(r.perAccount[1]!.of('INR').outMinor, 0);
      expect(r.perAccount[2]!.of('INR').inMinor, 0);
      expect(r.perAccount[2]!.of('INR').outMinor, 0);
    },
  );

  test('excludedByStatement rows are excluded', () {
    final r = TotalsCalculator.forMonth(
      [tx(1, TxnType.debit, 5000), tx(1, TxnType.debit, 7000, excluded: true)],
      year: 2025,
      month: 12,
      accounts: accts,
    );
    expect(r.spentMinor, 5000);
  });

  test('only the requested month counts', () {
    final r = TotalsCalculator.forMonth(
      [
        tx(1, TxnType.debit, 5000, date: DateTime(2025, 11, 30, 23, 59)),
        tx(1, TxnType.debit, 7000, date: DateTime(2025, 12, 1)),
        tx(1, TxnType.debit, 9000, date: DateTime(2026, 1, 1)),
      ],
      year: 2025,
      month: 12,
      accounts: accts,
    );
    expect(r.spentMinor, 7000);
  });

  test('every real account has a card even with no activity', () {
    final r = TotalsCalculator.forMonth(
      [],
      year: 2025,
      month: 12,
      accounts: accts,
    );
    expect(r.perAccount.keys.toSet(), {1, 2});
    expect(r.netMinor, 0);
  });

  test('Other account appears only when it has activity', () {
    final none = TotalsCalculator.forMonth(
      [tx(1, TxnType.debit, 1)],
      year: 2025,
      month: 12,
      accounts: [Account.other, ...accts],
    );
    expect(none.perAccount.containsKey(kOtherAccountId), isFalse);
    final some = TotalsCalculator.forMonth(
      [tx(kOtherAccountId, TxnType.debit, 4000)],
      year: 2025,
      month: 12,
      accounts: [Account.other, ...accts],
    );
    expect(some.perAccount[kOtherAccountId]!.of('INR').outMinor, 4000);
    expect(some.spentMinor, 4000);
  });

  test('integer paise are summed exactly', () {
    final r = TotalsCalculator.forMonth(
      List.generate(1000, (_) => tx(1, TxnType.debit, 10)),
      year: 2025,
      month: 12,
      accounts: accts,
    );
    expect(r.spentMinor, 10000);
  });
}

Txn fx(
  String cur,
  int amount, {
  TxnType type = TxnType.debit,
  int? fxAmount,
  String? fxCur,
}) => Txn(
  accountId: 1,
  type: type,
  amountMinor: amount,
  currency: cur,
  fxAmountMinor: fxAmount,
  fxCurrency: fxCur,
  date: DateTime(2025, 12, 5),
  source: TxnSource.sms,
);

void multiCurrencyTests() {
  final accts = [hdfcAcct];
  group('multi-currency totals', () {
    test('converted rows count, unconverted rows are reported not summed', () {
      final r = TotalsCalculator.forMonth(
        [
          fx('INR', 10000),
          fx('USD', 2500, fxAmount: 210000, fxCur: 'INR'),
          fx('EUR', 1000),
        ],
        year: 2025,
        month: 12,
        accounts: accts,
      );
      expect(r.spentMinor, 220000);
      expect(r.unconverted['EUR'], 1);
      expect(r.isPartial, isTrue);
    });

    test('unconfirmed currency is excluded and flagged', () {
      final r = TotalsCalculator.forMonth(
        [fx('INR', 10000), fx('XXX', 5000)],
        year: 2025,
        month: 12,
        accounts: accts,
      );
      expect(r.spentMinor, 10000);
      expect(r.unconfirmed, 1);
      expect(r.isPartial, isTrue);
    });

    test('per-account totals are kept per currency', () {
      final r = TotalsCalculator.forMonth(
        [fx('INR', 100), fx('USD', 300)],
        year: 2025,
        month: 12,
        accounts: accts,
      );
      expect(r.perAccount[1]!.of('INR').outMinor, 100);
      expect(r.perAccount[1]!.of('USD').outMinor, 300);
    });
  });
}
