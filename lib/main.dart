import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/app_database.dart';
import 'data/ingestion_pipeline.dart';
import 'platform/queue_api.g.dart';
import 'state/providers.dart';

/// Entrypoint run by the Kotlin `DrainWorker` in a headless Flutter engine.
/// Must live in this library: the worker starts it by function name.
@pragma('vm:entry-point')
Future<void> ingestMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final api = QueueHostApi();
  var imported = 0;
  final db = AppDatabase();
  try {
    imported = (await runIngestion(db, api)).imported.inserted;
  } catch (_) {
    // Never log message content. Unacked rows stay queued for the next run.
  } finally {
    await db.close();
    await api.ingestDone(imported);
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(AppDatabase()),
        queueApiProvider.overrideWithValue(QueueHostApi()),
      ],
      child: const ArthiqApp(),
    ),
  );
}
