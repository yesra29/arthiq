import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Captures imported from the native queue. Mirrors the domain `RawEvent`.
class RawEvents extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Native queue row id. UNIQUE makes re-importing a replayed row a no-op,
  /// which is what makes at-least-once delivery safe.
  IntColumn get queueId => integer().unique()();
  TextColumn get source => text()();
  TextColumn get sender => text().nullable()();
  TextColumn get packageName => text().nullable()();
  TextColumn get body => text()();
  IntColumn get receivedAt => integer()();
  BoolColumn get processed => boolean().withDefault(const Constant(false))();
}

/// The Dart-owned application database. Kotlin never opens this file.
@DriftDatabase(tables: [RawEvents])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'arthiq'));

  @override
  int get schemaVersion => 1;
}
