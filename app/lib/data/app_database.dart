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
}

/// Amounts are integer paise; dates are epoch milliseconds.
@DataClassName('TxnRow')
@TableIndex(name: 'txns_date', columns: {#date})
class Txns extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Deliberately not a foreign key: unmatched transactions use account 0,
  /// which has no row.
  IntColumn get accountId => integer()();
  IntColumn get toAccountId => integer().nullable()();
  TextColumn get type => text()();
  IntColumn get amountPaise => integer().check(
    // ignore: recursive_getters
    amountPaise.isBiggerThanValue(0),
  )();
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
@DriftDatabase(tables: [RawEvents, Accounts, Txns, MonthStatuses, AppSettings])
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

  /// Version 1 has not shipped, so the tables above are still the initial
  /// schema. Any change after the first release needs a migration.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
