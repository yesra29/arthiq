import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

const a1 = Account(
  id: 1,
  nickname: 'a',
  bank: 'HDFC',
  last4: '1234',
  isDefaultUpi: true,
);
const a2 = Account(id: 2, nickname: 'b', bank: 'SBI', last4: '5678');
const a3 = Account(id: 3, nickname: 'c', bank: 'ICICI', last4: '5234');
const noBank1 = Account(id: 4, nickname: 'd', last4: '9234');

AccountMapper mapper(List<Account> accts) => AccountMapper(accounts: accts);

void main() {
  test('4-digit match', () {
    final m = mapper([a1, a2]).map(last4: '5678');
    expect(m.account, a2);
    expect(m.basis, MappingBasis.digits);
  });

  test('3-digit suffix matches account whose digits END WITH it', () {
    expect(mapper([a1, a2]).map(last4: '678').account, a2);
    expect(mapper([a1, a2]).map(last4: '234').account, a1);
  });

  test('prefix or middle digits do not match', () {
    expect(mapper([a1, a2]).map(last4: '123').account.isOther, isTrue);
    expect(mapper([a1, a2]).map(last4: '567').account.isOther, isTrue);
  });

  group('ambiguous 3-digit suffix', () {
    // 1234 (HDFC) and 5234 (ICICI) both end with 234.
    test('broken by the sender header bank', () {
      final m = mapper([a1, a3]);
      expect(m.map(last4: '234', senderHeader: 'AX-HDFCBK-S').account, a1);
      expect(m.map(last4: '234', senderHeader: 'VK-ICICIT-S').account, a3);
      expect(
        m.map(last4: '234', senderHeader: 'AX-HDFCBK-S').basis,
        MappingBasis.digitsAndBank,
      );
    });

    test('without a usable header it falls to Other, not a guess', () {
      final m = mapper([a1, a3]);
      expect(m.map(last4: '234').account.isOther, isTrue);
      expect(
        m.map(last4: '234', senderHeader: 'AX-AXISBK-S').account.isOther,
        isTrue,
      );
      expect(m.map(last4: '234').basis, MappingBasis.unmatched);
    });

    test('accounts with unknown bank cannot be separated by header', () {
      final m = mapper([a1, noBank1]);
      expect(m.map(last4: '234', senderHeader: 'AX-HDFCBK-S').account, a1);
      final two = mapper([
        noBank1,
        const Account(id: 5, nickname: 'e', last4: '8234'),
      ]);
      expect(
        two.map(last4: '234', senderHeader: 'AX-HDFCBK-S').account.isOther,
        isTrue,
      );
    });

    test('full 4 digits resolve what 3 digits cannot', () {
      expect(mapper([a1, a3]).map(last4: '5234').account, a3);
    });
  });

  group('no digits (UPI app notifications)', () {
    test('uses the default UPI account', () {
      final m = mapper([a1, a2]).map();
      expect(m.account, a1);
      expect(m.basis, MappingBasis.defaultUpi);
    });
    test('falls to Other when no default is set', () {
      expect(mapper([a2, a3]).map().account.isOther, isTrue);
    });
  });

  test('digits that match nothing go to Other, never to the UPI default', () {
    final m = mapper([a1, a2]).map(last4: '9999');
    expect(m.account.isOther, isTrue);
    expect(m.basis, MappingBasis.unmatched);
  });

  test('the Other account is never matched by digits or default', () {
    final m = AccountMapper(accounts: [Account.other, a2]);
    expect(m.map(last4: '').account.isOther, isTrue);
    expect(m.map().account.isOther, isTrue);
  });

  test('digits shorter than 3 are ignored as unreliable', () {
    expect(mapper([a1, a2]).map(last4: '34').account.isOther, isTrue);
  });
}
