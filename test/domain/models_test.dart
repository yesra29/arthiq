import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Account', () {
    test('fromNumber stores only the last 4 digits of a full number', () {
      final a = Account.fromNumber(
        id: 1,
        nickname: 'x',
        accountNumber: '1234 5678-9012',
      );
      expect(a.last4, '9012');
      expect(a.toString().contains('1234'), isFalse);
    });

    test('fromNumber accepts exactly the last 4 digits', () {
      expect(
        Account.fromNumber(id: 1, nickname: 'x', accountNumber: '4321').last4,
        '4321',
      );
    });

    test('fromNumber rejects fewer than 4 digits', () {
      expect(
        () => Account.fromNumber(id: 1, nickname: 'x', accountNumber: '12'),
        throwsArgumentError,
      );
      expect(
        () => Account.fromNumber(id: 1, nickname: 'x', accountNumber: 'abcd'),
        throwsArgumentError,
      );
    });

    test('synthetic Other account is flagged and has no digits', () {
      expect(Account.other.isOther, isTrue);
      expect(Account.other.id, kOtherAccountId);
      expect(Account.other.last4, isEmpty);
      expect(Account.other.isDefaultUpi, isFalse);
    });
  });

  group('redaction', () {
    test('RawEvent.toString never includes the body or sender', () {
      final e = RawEvent(
        source: RawEventSource.sms,
        sender: 'AX-HDFCBK-S',
        body: 'SECRET BODY 1234',
        receivedAt: DateTime(2025),
      );
      expect(e.toString().contains('SECRET'), isFalse);
      expect(e.toString().contains('HDFCBK'), isFalse);
    });

    test('Txn.toString omits merchant, note and reference', () {
      final t = Txn(
        accountId: 1,
        type: TxnType.debit,
        amountMinor: 100,
        date: DateTime(2025),
        source: TxnSource.sms,
        merchant: 'PRIVATE SHOP',
        note: 'PRIVATE NOTE',
        refNo: '999999999999',
      );
      final s = t.toString();
      expect(s.contains('PRIVATE'), isFalse);
      expect(s.contains('999999999999'), isFalse);
    });
  });

  test('Txn defaults match the spec', () {
    final t = Txn(
      accountId: 1,
      type: TxnType.credit,
      amountMinor: 100,
      date: DateTime(2025),
      source: TxnSource.sms,
    );
    expect(t.verified, isFalse);
    expect(t.excludedByStatement, isFalse);
    expect(t.editedByUser, isFalse);
    expect(t.category, Category.uncategorised);
  });

  test('MonthStatus defaults to estimated', () {
    const m = MonthStatus(accountId: 1, year: 2025, month: 12);
    expect(m.state, MonthState.estimated);
    expect(m.matched, 0);
  });
}
