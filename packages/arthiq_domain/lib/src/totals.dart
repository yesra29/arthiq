import 'models.dart';

class AccountTotals {
  int inPaise = 0;
  int outPaise = 0;
}

class MonthlyTotals {
  MonthlyTotals(this.creditedPaise, this.spentPaise, this.perAccount);
  final int creditedPaise;
  final int spentPaise;
  int get netPaise => creditedPaise - spentPaise;

  /// Keyed by account id.
  final Map<int, AccountTotals> perAccount;
}

class TotalsCalculator {
  /// Totals for one calendar month. Transfers and `excludedByStatement` rows
  /// never count as income or spend. Every real account gets an entry; the
  /// Other account only when it has activity.
  static MonthlyTotals forMonth(
    Iterable<Txn> txns, {
    required int year,
    required int month,
    required Iterable<Account> accounts,
  }) {
    final per = <int, AccountTotals>{
      for (final a in accounts)
        if (!a.isOther) a.id: AccountTotals(),
    };
    var credited = 0;
    var spent = 0;
    for (final t in txns) {
      if (t.date.year != year || t.date.month != month) continue;
      if (t.excludedByStatement || t.type == TxnType.transfer) continue;
      final a = per.putIfAbsent(t.accountId, AccountTotals.new);
      if (t.type == TxnType.credit) {
        credited += t.amountPaise;
        a.inPaise += t.amountPaise;
      } else {
        spent += t.amountPaise;
        a.outPaise += t.amountPaise;
      }
    }
    return MonthlyTotals(credited, spent, per);
  }
}
