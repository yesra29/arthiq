import 'allowlists.dart';
import 'models.dart';

enum MappingBasis { digits, digitsAndBank, defaultUpi, unmatched }

class AccountMatch {
  const AccountMatch(this.account, this.basis);
  final Account account;
  final MappingBasis basis;
}

/// Automatic account mapping (CLAUDE.md 1.3 step 4). Never blocks or asks:
/// anything unresolved goes to the synthetic [Account.other].
class AccountMapper {
  AccountMapper({required Iterable<Account> accounts, BankDirectory? directory})
    : _accounts = accounts.where((a) => !a.isOther).toList(),
      _directory = directory ?? BankDirectory.defaults();

  final List<Account> _accounts;
  final BankDirectory _directory;

  /// [last4] is the digits exactly as shown in the message (3 or 4);
  /// [senderHeader] is the raw SMS header (for example `AX-HDFCBK-S`).
  AccountMatch map({String? last4, String? senderHeader}) {
    final digits = (last4 ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      for (final a in _accounts) {
        if (a.isDefaultUpi) return AccountMatch(a, MappingBasis.defaultUpi);
      }
      return const AccountMatch(Account.other, MappingBasis.unmatched);
    }
    if (digits.length < 3) {
      return const AccountMatch(Account.other, MappingBasis.unmatched);
    }
    final candidates = _accounts
        .where((a) => a.last4.endsWith(digits))
        .toList();
    if (candidates.length == 1) {
      return AccountMatch(candidates.single, MappingBasis.digits);
    }
    if (candidates.length > 1) {
      final bank = _directory.bankForSender(senderHeader);
      if (bank != null) {
        final byBank = candidates.where((a) => a.bank == bank).toList();
        if (byBank.length == 1) {
          return AccountMatch(byBank.single, MappingBasis.digitsAndBank);
        }
      }
    }
    return const AccountMatch(Account.other, MappingBasis.unmatched);
  }
}
