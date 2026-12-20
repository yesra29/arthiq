import 'package:drift/drift.dart';

import '../domain/currency.dart';
import '../domain/exchange.dart';
import 'app_database.dart';
import 'drift_repositories.dart';
import 'settings_repository.dart';

/// Stores the conversion of foreign-currency transactions into the preferred
/// (reporting) currency, using the manual rates the user entered.
///
/// A stored conversion is never recomputed while the reporting currency stays
/// the same, so later rate changes do not alter historical results.
class ConversionService {
  ConversionService(this._db);
  final AppDatabase _db;

  /// Converts every transaction that still lacks a conversion into
  /// [reporting] (or the saved preference when omitted). Returns how many
  /// transactions were updated. Transactions with no matching rate stay
  /// unconverted and are reported as such in totals.
  Future<int> apply([String? reporting]) async {
    final target =
        reporting ?? (await SettingsRepository(_db).load()).reportingCurrency;
    final rates = await DriftExchangeRateRepository(_db).all();
    if (rates.isEmpty) return 0;
    final book = RateBook(rates);
    final repo = DriftTxnRepository(_db);
    var changed = 0;
    await _db.transaction(() async {
      final rows =
          await (_db.select(_db.txns)..where(
                (t) =>
                    t.currency.equals(target).not() &
                    t.currency.equals(kUnknownCurrency).not() &
                    (t.fxCurrency.isNull() | t.fxCurrency.equals(target).not()),
              ))
              .get();
      for (final r in rows) {
        final txn = repo.mapRow(r);
        final converted = Conversions.apply(txn, target, book);
        if (!identical(converted, txn)) {
          await repo.update(converted);
          changed++;
        }
      }
    });
    return changed;
  }
}
