import 'models.dart';

/// Persistence boundaries. The domain is independent of the database; Drift
/// implementations come later (after investigation 1.3.1).
abstract interface class AccountRepository {
  /// All accounts, always including the synthetic [Account.other].
  Future<List<Account>> all();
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
