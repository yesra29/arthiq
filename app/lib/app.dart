import 'package:material_ui/material_ui.dart';

import 'data/app_database.dart';
import 'data/ingestion_pipeline.dart';
import 'platform/ingestion_lifecycle.dart';
import 'platform/queue_api.g.dart';

/// Application root. Screens come later; for now it only keeps ingestion
/// running on start and resume.
class ArthiqApp extends StatelessWidget {
  const ArthiqApp({super.key, required this.database, required this.queueApi});

  final AppDatabase database;
  final QueueHostApi queueApi;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arthiq',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
      ),
      home: IngestionLifecycle(
        onTrigger: (_) async {
          await runIngestion(database, queueApi);
        },
        child: const Scaffold(body: Center(child: Text('Arthiq'))),
      ),
    );
  }
}
