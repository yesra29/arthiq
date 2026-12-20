import 'models.dart';

/// Detects money moved between the user's own accounts (CLAUDE.md 1.3 step 5).
class TransferDetector {
  static const Duration window = Duration(minutes: 15);

  static bool _eligible(Txn t) =>
      t.type != TxnType.transfer &&
      !t.excludedByStatement &&
      !t.currencyUnconfirmed &&
      t.accountId != kOtherAccountId;

  /// The counter-leg for [candidate] among [pool], or null. A partner is an
  /// opposite-direction transaction of the same amount within 15 minutes on a
  /// DIFFERENT real account (neither side may be the Other account).
  static Txn? findPartner(Txn candidate, Iterable<Txn> pool) {
    if (!_eligible(candidate)) return null;
    Txn? best;
    Duration? bestGap;
    for (final p in pool) {
      if (candidate.id != null && p.id == candidate.id) continue;
      if (!_eligible(p) ||
          p.type == candidate.type ||
          p.amountMinor != candidate.amountMinor ||
          p.currency != candidate.currency ||
          p.accountId == candidate.accountId) {
        continue;
      }
      final gap = p.date.difference(candidate.date).abs();
      if (gap > window) continue;
      if (bestGap == null || gap < bestGap) {
        best = p;
        bestGap = gap;
      }
    }
    return best;
  }

  /// One transfer record: updates [existing] (keeping its id, date, source and
  /// raw event) using the other leg. `accountId` is the debited account and
  /// `toAccountId` the credited one.
  static Txn merge({required Txn existing, required Txn incoming}) {
    final debit = existing.type == TxnType.debit ? existing : incoming;
    final credit = existing.type == TxnType.debit ? incoming : existing;
    return existing.copyWith(
      type: TxnType.transfer,
      accountId: debit.accountId,
      toAccountId: credit.accountId,
      category: existing.editedByUser ? existing.category : Category.transfer,
      merchant: existing.merchant ?? incoming.merchant,
      refNo: existing.refNo ?? incoming.refNo,
    );
  }
}
