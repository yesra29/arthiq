import 'package:arthiq/app.dart';
import 'package:arthiq/data/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'data/queue_import_test.dart' show FakeQueue;

void main() {
  testWidgets('app starts and drains the queue on start', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final queue = FakeQueue()..add(1);
    await tester.pumpWidget(ArthiqApp(database: db, queueApi: queue));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    expect(find.text('Arthiq'), findsOneWidget);
    expect(queue.pending, isEmpty);
    await tester.runAsync(db.close);
  });
}
