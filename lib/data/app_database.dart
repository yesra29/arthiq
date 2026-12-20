import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Captures imported from the native queue. Mirrors the domain `RawEvent`.
@DataClassName('RawEventRow')
class RawEvents extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Native queue row id; null for events that did not come from the queue.
  /// UNIQUE makes re-importing a replayed row a no-op, which is what makes
  /// at-least-once delivery safe (SQLite allows many NULLs).
  IntColumn get queueId => integer().nullable().unique()();
  TextColumn get source => text()();
  TextColumn get sender => text().nullable()();
  TextColumn get packageName => text().nullable()();
  TextColumn get body => text()();

  /// Epoch milliseconds.
  IntColumn get receivedAt => integer()();
  BoolColumn get processed => boolean().withDefault(const Constant(false))();
}

/// Only the last 4 digits are ever stored. The synthetic "Other account"
/// (id 0) is not a row; the repository adds it.
@DataClassName('AccountRow')
class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nickname => text()();
  TextColumn get bank => text().nullable()();
  // ignore: recursive_getters
  TextColumn get last4 => text().check(last4.length.isSmallerOrEqualValue(4))();
  BoolColumn get isDefaultUpi => boolean().withDefault(const Constant(false))();

  /// ISO 4217 code the account is held in.
  TextColumn get currency => text().withDefault(const Constant('INR'))();
}

/// Amounts are integer minor units of the row's own [currency]; dates are
/// epoch milliseconds. The SQL column keeps its original name `amount_paise`
/// so existing rows need no rewrite.
@DataClassName('TxnRow')
@TableIndex(name: 'txns_date', columns: {#date})
class Txns extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Deliberately not a foreign key: unmatched transactions use account 0,
  /// which has no row.
  IntColumn get accountId => integer()();
  IntColumn get toAccountId => integer().nullable()();
  TextColumn get type => text()();
  IntColumn get amountMinor => integer()
      .named('amount_paise')
      .check(
        // ignore: recursive_getters
        amountMinor.isBiggerThanValue(0),
      )();

  /// ISO 4217 code of [amountMinor]; `XXX` while unconfirmed.
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  IntColumn get date => integer()();
  TextColumn get category => text()();
  TextColumn get merchant => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get refNo => text().nullable()();
  BoolColumn get editedByUser => boolean().withDefault(const Constant(false))();
  TextColumn get source => text()();
  BoolColumn get verified => boolean().withDefault(const Constant(false))();
  BoolColumn get excludedByStatement =>
      boolean().withDefault(const Constant(false))();

  /// The capture that created this transaction. UNIQUE: a raw event can create
  /// at most one transaction, so a replay cannot duplicate it even if the
  /// `processed` flag were lost.
  IntColumn get rawEventId =>
      integer().nullable().unique().references(RawEvents, #id)();

  /// Optional stored conversion into the reporting currency in force when it
  /// was made, with the manual rate (scaled by 10^8), its date and source.
  IntColumn get fxAmountMinor => integer().nullable()();
  TextColumn get fxCurrency => text().nullable()();
  IntColumn get fxRateE8 => integer().nullable()();
  IntColumn get fxRateDate => integer().nullable()();
  TextColumn get fxRateSource => text().nullable()();
}

/// Manually entered exchange rates: 1 [base] = `rateE8 / 1e8` [quote] from
/// [day] (epoch ms at local midnight). No rate is ever fetched.
@DataClassName('ExchangeRateRow')
class ExchangeRates extends Table {
  TextColumn get base => text()();
  TextColumn get quote => text()();
  IntColumn get day => integer()();
  IntColumn get rateE8 => integer()();
  TextColumn get source => text().withDefault(const Constant('manual'))();

  @override
  Set<Column> get primaryKey => {base, quote, day};
}

/// A one-way hash of each statement row that was imported, so re-importing
/// the same statement adds nothing. Holds no description, amount or date.
@DataClassName('ImportedRowRow')
class ImportedRows extends Table {
  TextColumn get key => text()();

  /// The transaction the row created or merged into; null once it is gone.
  IntColumn get txnId => integer().nullable()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Schema only: statement reconciliation is a later phase. Every month is
/// implicitly `estimated` until a row says otherwise.
@DataClassName('MonthStatusRow')
class MonthStatuses extends Table {
  IntColumn get accountId => integer()();
  IntColumn get year => integer()();
  IntColumn get month => integer()();
  TextColumn get state => text().withDefault(const Constant('estimated'))();
  IntColumn get openingBalPaise => integer().nullable()();
  IntColumn get closingBalPaise => integer().nullable()();
  IntColumn get matched => integer().withDefault(const Constant(0))();
  IntColumn get added => integer().withDefault(const Constant(0))();
  IntColumn get removed => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {accountId, year, month};
}

/// Simple key/value settings (allowlists, onboarding, lock). No financial data.
@DataClassName('SettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// The Dart-owned application database. Kotlin never opens this file.
@DriftDatabase(
  tables: [
    RawEvents,
    Accounts,
    Txns,
    MonthStatuses,
    AppSettings,
    ExchangeRates,
    ImportedRows,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'arthiq',
              native: DriftNativeOptions(
                setup: (db) {
                  // Two engines (app and background worker) may use the file.
                  db.execute('PRAGMA journal_mode = WAL');
                  db.execute('PRAGMA busy_timeout = 5000');
                },
              ),
            ),
      );

  /// 1: initial schema (INR only). 2: per-transaction currency, stored
  /// conversions, account currency, manual exchange rates and the imported
  /// statement-row keys. Existing rows keep their values and become INR.
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(accounts, accounts.currency);
        await m.addColumn(txns, txns.currency);
        await m.addColumn(txns, txns.fxAmountMinor);
        await m.addColumn(txns, txns.fxCurrency);
        await m.addColumn(txns, txns.fxRateE8);
        await m.addColumn(txns, txns.fxRateDate);
        await m.addColumn(txns, txns.fxRateSource);
        await m.createTable(exchangeRates);
        await m.createTable(importedRows);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
