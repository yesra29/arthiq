import 'exchange.dart';
import 'models.dart';

/// Persistence boundaries. The domain is independent of the database; the
/// Drift implementations live in `lib/data`.
abstract interface class AccountRepository {
  /// All accounts, always including the synthetic [Account.other].
  Future<List<Account>> all();

  /// Saves a new account and returns it with an assigned id (the id of
  /// [account] is ignored). When [account] is the default for UPI, every
  /// other account stops being the default, atomically.
  Future<Account> add(Account account);

  /// Makes [id] the only default-for-UPI account. Throws [StateError] if no
  /// such account exists.
  Future<void> setDefaultUpi(int id);
}

/// Runs several repository calls as one all-or-nothing unit.
abstract interface class UnitOfWork {
  Future<T> run<T>(Future<T> Function() action);
}

/// For tests and other stores that have no transactions.
class NoTransaction implements UnitOfWork {
  const NoTransaction();

  @override
  Future<T> run<T>(Future<T> Function() action) => action();
}

abstract interface class RawEventRepository {
  /// Stores [event] and returns it with an id assigned.
  Future<RawEvent> add(RawEvent event);
  Future<RawEvent?> byId(int id);

  /// Events whose `receivedAt` is within `[from, to]` inclusive.
  Future<List<RawEvent>> receivedBetween(DateTime from, DateTime to);
  Future<List<RawEvent>> unprocessed();
  Future<void> markProcessed(int id);
}

abstract interface class TxnRepository {
  Future<Txn> insert(Txn txn);
  Future<void> update(Txn txn);
  Future<void> delete(int id);

  /// Transactions whose `date` is within `[from, to]` inclusive.
  Future<List<Txn>> between(DateTime from, DateTime to);
}

/// Manually entered exchange rates.
abstract interface class ExchangeRateRepository {
  Future<List<ExchangeRate>> all();

  /// Adds the rate, replacing one for the same pair and day.
  Future<void> save(ExchangeRate rate);
  Future<void> delete(ExchangeRate rate);
}

/// Keys of statement rows that were already imported.
abstract interface class ImportedRowRepository {
  /// The subset of [keys] that were imported before.
  Future<Set<String>> existing(Iterable<String> keys);
  Future<void> add(String key, int? txnId);
}
