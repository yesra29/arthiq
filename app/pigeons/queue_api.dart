import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/queue_api.g.dart',
    kotlinOut: 'android/app/src/main/kotlin/dev/arthiq/arthiq/QueueApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.arthiq.arthiq'),
  ),
)
/// One gate-passed capture waiting in the Kotlin-owned queue.
class QueueItem {
  QueueItem({
    required this.id,
    required this.source,
    required this.body,
    required this.receivedAt,
    this.sender,
    this.packageName,
  });
  int id;

  /// `sms` or `notification`.
  String source;
  String? sender;
  String? packageName;
  String body;

  /// Epoch milliseconds.
  int receivedAt;
}

@HostApi()
abstract class QueueHostApi {
  /// Oldest-first batch of queued captures. Does not remove them.
  List<QueueItem> fetchPending(int limit);

  /// Removes captures. Call only after they are durably stored in Drift.
  void ack(List<int> ids);

  int pendingCount();

  /// Headless run reports completion so the Kotlin worker can finish.
  void ingestDone(int imported);

  /// Enqueue a best-effort background drain (WorkManager).
  void scheduleDrain();
}

@FlutterApi()
abstract class QueueFlutterApi {
  /// Native side added to the queue while this engine is alive.
  void queueChanged();
}
