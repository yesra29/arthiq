import 'package:drift/drift.dart';

import '../platform/queue_api.g.dart';
import 'app_database.dart';

class ImportResult {
  const ImportResult({this.fetched = 0, this.inserted = 0, this.acked = 0});
  final int fetched;
  final int inserted;
  final int acked;

  @override
  String toString() => 'fetched=$fetched inserted=$inserted acked=$acked';
}

/// Copies the native capture queue into Drift.
///
/// At-least-once: rows are acked only after the Drift transaction commits, and
/// `RawEvents.queueId` is UNIQUE, so a crash between commit and ack just
/// replays rows as no-ops. [simulateCrashBeforeAck] exists for tests.
Future<ImportResult> importQueue(
  AppDatabase db,
  QueueHostApi api, {
  int batchSize = 50,
  bool simulateCrashBeforeAck = false,
}) async {
  var fetched = 0, inserted = 0, acked = 0;
  while (true) {
    final batch = await api.fetchPending(batchSize);
    if (batch.isEmpty) break;
    fetched += batch.length;
    final before = await db.rawEvents.count().getSingle();
    await db.transaction(() async {
      for (final e in batch) {
        // insertOrIgnore's return value is not a reliable "was inserted"
        // signal, so inserted rows are counted from the table total instead.
        await db
            .into(db.rawEvents)
            .insert(
              RawEventsCompanion.insert(
                queueId: Value(e.id),
                source: e.source,
                sender: Value(e.sender),
                packageName: Value(e.packageName),
                body: e.body,
                receivedAt: e.receivedAt,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });
    inserted += (await db.rawEvents.count().getSingle()) - before;
    if (simulateCrashBeforeAck) {
      return ImportResult(fetched: fetched, inserted: inserted);
    }
    await api.ack(batch.map((e) => e.id).toList());
    acked += batch.length;
  }
  return ImportResult(fetched: fetched, inserted: inserted, acked: acked);
}
