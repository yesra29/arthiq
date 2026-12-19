import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/data/queue_import.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_queue.dart';

void main() {
  late AppDatabase db;
  late FakeQueue queue;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    queue = FakeQueue()
      ..add(1)
      ..add(2)
      ..add(3);
  });
  tearDown(() => db.close());

  test('imports then acks, leaving the queue empty', () async {
    final r = await importQueue(db, queue);
    expect((r.fetched, r.inserted, r.acked), (3, 3, 3));
    expect(queue.pending, isEmpty);
    expect((await db.select(db.rawEvents).get()).length, 3);
  });

  test(
    'crash before ack keeps rows queued; replay adds no duplicates',
    () async {
      final a = await importQueue(db, queue, simulateCrashBeforeAck: true);
      expect((a.inserted, a.acked), (3, 0));
      expect(queue.pending.length, 3);

      final b = await importQueue(db, queue);
      expect((b.fetched, b.inserted, b.acked), (3, 0, 3));
      expect((await db.select(db.rawEvents).get()).length, 3);
      expect(queue.pending, isEmpty);
    },
  );

  test('imports in batches', () async {
    for (var i = 4; i <= 130; i++) {
      queue.add(i);
    }
    final r = await importQueue(db, queue, batchSize: 50);
    expect((r.inserted, r.acked), (130, 130));
  });

  test('empty queue is a no-op', () async {
    queue.pending.clear();
    final r = await importQueue(db, queue);
    expect((r.fetched, r.inserted, r.acked), (0, 0, 0));
  });
}
