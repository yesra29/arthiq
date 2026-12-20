import 'package:drift/drift.dart';

import '../domain/exchange.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import 'app_database.dart';

/// Runs repository calls in one Drift transaction.
class DriftUnitOfWork implements UnitOfWork {
  DriftUnitOfWork(this._db);
  final AppDatabase _db;

  @override
  Future<T> run<T>(Future<T> Function() action) => _db.transaction(action);
}

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db);
  final AppDatabase _db;

  Account _map(AccountRow r) => Account(
    id: r.id,
    nickname: r.nickname,
    bank: r.bank,
    last4: r.last4,
    isDefaultUpi: r.isDefaultUpi,
    currency: r.currency,
  );

  @override
  Future<List<Account>> all() async {
    final rows = await (_db.select(
      _db.accounts,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    return [Account.other, ...rows.map(_map)];
  }

  /// Live list of real accounts (excludes the synthetic Other account).
  Stream<List<Account>> watch() =>
      (_db.select(_db.accounts)..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .watch()
          .map((rows) => rows.map(_map).toList());

  @override
  Future<Account> add(Account account) => _db.transaction(() async {
    if (account.isDefaultUpi) {
      await _db
          .update(_db.accounts)
          .write(const AccountsCompanion(isDefaultUpi: Value(false)));
    }
    final id = await _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            nickname: account.nickname,
            bank: Value(account.bank),
            last4: account.last4,
            isDefaultUpi: Value(account.isDefaultUpi),
            currency: Value(account.currency),
          ),
        );
    return Account(
      id: id,
      nickname: account.nickname,
      bank: account.bank,
      last4: account.last4,
      isDefaultUpi: account.isDefaultUpi,
      currency: account.currency,
    );
  });

  @override
  Future<void> setDefaultUpi(int id) => _db.transaction(() async {
    final exists = await (_db.select(
      _db.accounts,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (exists == null) throw StateError('No such account');
    await _db
        .update(_db.accounts)
        .write(const AccountsCompanion(isDefaultUpi: Value(false)));
    await (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
      const AccountsCompanion(isDefaultUpi: Value(true)),
    );
  });

  Future<void> setCurrency(int id, String currency) =>
      (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
        AccountsCompanion(currency: Value(currency)),
      );

  Future<void> rename(int id, String nickname) =>
      (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
        AccountsCompanion(nickname: Value(nickname)),
      );

  /// Deletes the account. Its transactions are kept and move to the Other
  /// account, so history and totals never silently disappear.
  Future<void> remove(int id) => _db.transaction(() async {
    await (_db.update(_db.txns)..where((t) => t.accountId.equals(id))).write(
      const TxnsCompanion(accountId: Value(kOtherAccountId)),
    );
    await (_db.update(_db.txns)..where((t) => t.toAccountId.equals(id))).write(
      const TxnsCompanion(toAccountId: Value(null)),
    );
    await (_db.delete(_db.accounts)..where((t) => t.id.equals(id))).go();
  });
}

class DriftRawEventRepository implements RawEventRepository {
  DriftRawEventRepository(this._db);
  final AppDatabase _db;

  RawEvent _map(RawEventRow r) => RawEvent(
    id: r.id,
    source: RawEventSource.values.byName(r.source),
    sender: r.sender,
    packageName: r.packageName,
    body: r.body,
    receivedAt: DateTime.fromMillisecondsSinceEpoch(r.receivedAt),
    processed: r.processed,
  );

  @override
  Future<RawEvent> add(RawEvent event) async {
    final id = await _db
        .into(_db.rawEvents)
        .insert(
          RawEventsCompanion.insert(
            source: event.source.name,
            sender: Value(event.sender),
            packageName: Value(event.packageName),
            body: event.body,
            receivedAt: event.receivedAt.millisecondsSinceEpoch,
            processed: Value(event.processed),
          ),
        );
    return event.copyWith(id: id);
  }

  @override
  Future<RawEvent?> byId(int id) async {
    final r = await (_db.select(
      _db.rawEvents,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return r == null ? null : _map(r);
  }

  @override
  Future<List<RawEvent>> receivedBetween(DateTime from, DateTime to) async {
    final rows =
        await (_db.select(_db.rawEvents)
              ..where(
                (t) => t.receivedAt.isBetweenValues(
                  from.millisecondsSinceEpoch,
                  to.millisecondsSinceEpoch,
                ),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    return rows.map(_map).toList();
  }

  @override
  Future<List<RawEvent>> unprocessed() async {
    final rows =
        await (_db.select(_db.rawEvents)
              ..where((t) => t.processed.equals(false))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    return rows.map(_map).toList();
  }

  @override
  Future<void> markProcessed(int id) =>
      (_db.update(_db.rawEvents)..where((t) => t.id.equals(id))).write(
        const RawEventsCompanion(processed: Value(true)),
      );

  /// Message bodies are not needed once parsed. Wipes the text of processed
  /// events older than [olderThan] while keeping the row (and its link).
  Future<int> scrubProcessedBefore(DateTime olderThan) =>
      (_db.update(_db.rawEvents)..where(
            (t) =>
                t.processed.equals(true) &
                t.receivedAt.isSmallerThanValue(
                  olderThan.millisecondsSinceEpoch,
                ),
          ))
          .write(const RawEventsCompanion(body: Value('')));
}

class DriftTxnRepository implements TxnRepository {
  DriftTxnRepository(this._db);
  final AppDatabase _db;

  /// Converts a database row to the domain model.
  Txn mapRow(TxnRow r) => _map(r);

  Txn _map(TxnRow r) => Txn(
    id: r.id,
    accountId: r.accountId,
    toAccountId: r.toAccountId,
    type: TxnType.values.byName(r.type),
    amountMinor: r.amountMinor,
    currency: r.currency,
    date: DateTime.fromMillisecondsSinceEpoch(r.date),
    category: Category(r.category),
    merchant: r.merchant,
    note: r.note,
    refNo: r.refNo,
    editedByUser: r.editedByUser,
    source: TxnSource.values.byName(r.source),
    verified: r.verified,
    excludedByStatement: r.excludedByStatement,
    rawEventId: r.rawEventId,
    fxAmountMinor: r.fxAmountMinor,
    fxCurrency: r.fxCurrency,
    fxRateE8: r.fxRateE8,
    fxRateDate: r.fxRateDate == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(r.fxRateDate!),
    fxRateSource: r.fxRateSource,
  );

  TxnsCompanion _companion(Txn t) => TxnsCompanion.insert(
    accountId: t.accountId,
    toAccountId: Value(t.toAccountId),
    type: t.type.name,
    amountMinor: t.amountMinor,
    currency: Value(t.currency),
    date: t.date.millisecondsSinceEpoch,
    category: t.category.name,
    merchant: Value(t.merchant),
    note: Value(t.note),
    refNo: Value(t.refNo),
    editedByUser: Value(t.editedByUser),
    source: t.source.name,
    verified: Value(t.verified),
    excludedByStatement: Value(t.excludedByStatement),
    rawEventId: Value(t.rawEventId),
    fxAmountMinor: Value(t.fxAmountMinor),
    fxCurrency: Value(t.fxCurrency),
    fxRateE8: Value(t.fxRateE8),
    fxRateDate: Value(t.fxRateDate?.millisecondsSinceEpoch),
    fxRateSource: Value(t.fxRateSource),
  );

  @override
  Future<Txn> insert(Txn txn) async {
    final id = await _db.into(_db.txns).insert(_companion(txn));
    return txn.copyWith(id: id);
  }

  @override
  Future<void> update(Txn txn) async {
    final id = txn.id;
    if (id == null) throw StateError('Cannot update an unsaved transaction');
    final n = await (_db.update(
      _db.txns,
    )..where((t) => t.id.equals(id))).write(_companion(txn));
    if (n == 0) throw StateError('Cannot update an unsaved transaction');
  }

  @override
  Future<void> delete(int id) => _db.transaction(() async {
    await (_db.delete(_db.txns)..where((t) => t.id.equals(id))).go();
    // Deleting a transaction frees its statement-row key, so importing the
    // statement again can restore it.
    await (_db.delete(_db.importedRows)..where((t) => t.txnId.equals(id))).go();
  });

  @override
  Future<List<Txn>> between(DateTime from, DateTime to) async {
    final rows =
        await (_db.select(_db.txns)
              ..where(
                (t) => t.date.isBetweenValues(
                  from.millisecondsSinceEpoch,
                  to.millisecondsSinceEpoch,
                ),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.date)]))
            .get();
    return rows.map(_map).toList();
  }

  /// Live transactions in `[from, to]`, newest first.
  Stream<List<Txn>> watchBetween(DateTime from, DateTime to) =>
      (_db.select(_db.txns)
            ..where(
              (t) => t.date.isBetweenValues(
                from.millisecondsSinceEpoch,
                to.millisecondsSinceEpoch,
              ),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .watch()
          .map((rows) => rows.map(_map).toList());
}

class DriftExchangeRateRepository implements ExchangeRateRepository {
  DriftExchangeRateRepository(this._db);
  final AppDatabase _db;

  ExchangeRate _map(ExchangeRateRow r) => ExchangeRate(
    base: r.base,
    quote: r.quote,
    rateE8: r.rateE8,
    date: DateTime.fromMillisecondsSinceEpoch(r.day),
    source: r.source,
  );

  @override
  Future<List<ExchangeRate>> all() async {
    final rows =
        await (_db.select(_db.exchangeRates)..orderBy([
              (t) => OrderingTerm.desc(t.day),
              (t) => OrderingTerm.asc(t.base),
              (t) => OrderingTerm.asc(t.quote),
            ]))
            .get();
    return rows.map(_map).toList();
  }

  Stream<List<ExchangeRate>> watch() =>
      (_db.select(_db.exchangeRates)..orderBy([
            (t) => OrderingTerm.desc(t.day),
            (t) => OrderingTerm.asc(t.base),
            (t) => OrderingTerm.asc(t.quote),
          ]))
          .watch()
          .map((rows) => rows.map(_map).toList());

  @override
  Future<void> save(ExchangeRate rate) => _db
      .into(_db.exchangeRates)
      .insertOnConflictUpdate(
        ExchangeRatesCompanion.insert(
          base: rate.base,
          quote: rate.quote,
          day: dayOf(rate.date).millisecondsSinceEpoch,
          rateE8: rate.rateE8,
          source: Value(rate.source),
        ),
      );

  @override
  Future<void> delete(ExchangeRate rate) =>
      (_db.delete(_db.exchangeRates)..where(
            (t) =>
                t.base.equals(rate.base) &
                t.quote.equals(rate.quote) &
                t.day.equals(dayOf(rate.date).millisecondsSinceEpoch),
          ))
          .go();
}

class DriftImportedRowRepository implements ImportedRowRepository {
  DriftImportedRowRepository(this._db);
  final AppDatabase _db;

  @override
  Future<Set<String>> existing(Iterable<String> keys) async {
    final list = keys.toList();
    final found = <String>{};
    for (var i = 0; i < list.length; i += 500) {
      final chunk = list.sublist(
        i,
        i + 500 > list.length ? list.length : i + 500,
      );
      final rows = await (_db.select(
        _db.importedRows,
      )..where((t) => t.key.isIn(chunk))).get();
      found.addAll(rows.map((r) => r.key));
    }
    return found;
  }

  @override
  Future<void> add(String key, int? txnId) => _db
      .into(_db.importedRows)
      .insertOnConflictUpdate(
        ImportedRowsCompanion.insert(key: key, txnId: Value(txnId)),
      );
}
