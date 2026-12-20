import 'package:arthiq/domain/models.dart';
import 'package:arthiq/domain/repositories.dart';

/// In-memory fakes for tests. Not for production use.
class InMemoryAccountRepository implements AccountRepository {
  InMemoryAccountRepository(Iterable<Account> accounts)
    : _accounts = List.of(accounts);
  final List<Account> _accounts;

  @override
  Future<List<Account>> all() async => [Account.other, ..._accounts];

  @override
  Future<Account> add(Account account) async {
    final saved = Account(
      id: _accounts.fold(0, (m, a) => a.id > m ? a.id : m) + 1,
      nickname: account.nickname,
      bank: account.bank,
      last4: account.last4,
      isDefaultUpi: account.isDefaultUpi,
      currency: account.currency,
    );
    if (saved.isDefaultUpi) await setDefaultUpi(-1);
    _accounts.add(saved);
    return saved;
  }

  @override
  Future<void> setDefaultUpi(int id) async {
    for (var i = 0; i < _accounts.length; i++) {
      _accounts[i] = _accounts[i].copyWith(isDefaultUpi: _accounts[i].id == id);
    }
  }
}

class InMemoryRawEventRepository implements RawEventRepository {
  final Map<int, RawEvent> _events = {};
  int _next = 1;

  List<RawEvent> snapshot() =>
      (_events.values.toList()..sort((a, b) => a.id!.compareTo(b.id!)));

  @override
  Future<RawEvent> add(RawEvent event) async {
    final saved = event.copyWith(id: _next++);
    _events[saved.id!] = saved;
    return saved;
  }

  @override
  Future<RawEvent?> byId(int id) async => _events[id];

  @override
  Future<List<RawEvent>> receivedBetween(DateTime from, DateTime to) async =>
      snapshot()
          .where(
            (e) => !e.receivedAt.isBefore(from) && !e.receivedAt.isAfter(to),
          )
          .toList();

  @override
  Future<List<RawEvent>> unprocessed() async =>
      snapshot().where((e) => !e.processed).toList();

  @override
  Future<void> markProcessed(int id) async {
    final e = _events[id];
    if (e != null) _events[id] = e.copyWith(processed: true);
  }
}

class InMemoryTxnRepository implements TxnRepository {
  final Map<int, Txn> _txns = {};
  int _next = 1;

  List<Txn> snapshot() =>
      (_txns.values.toList()..sort((a, b) => a.id!.compareTo(b.id!)));

  @override
  Future<Txn> insert(Txn txn) async {
    final saved = txn.copyWith(id: _next++);
    _txns[saved.id!] = saved;
    return saved;
  }

  @override
  Future<void> update(Txn txn) async {
    if (txn.id == null || !_txns.containsKey(txn.id)) {
      throw StateError('Cannot update an unsaved transaction');
    }
    _txns[txn.id!] = txn;
  }

  @override
  Future<void> delete(int id) async => _txns.remove(id);

  @override
  Future<List<Txn>> between(DateTime from, DateTime to) async => snapshot()
      .where((t) => !t.date.isBefore(from) && !t.date.isAfter(to))
      .toList();
}
