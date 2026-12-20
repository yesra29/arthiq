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

/// One app on the notification-source allowlist.
class GateApp {
  GateApp({
    required this.packageName,
    required this.kind,
    required this.enabled,
  });
  String packageName;

  /// `payment`, `bank` or `sms`.
  String kind;
  bool enabled;
}

/// Capture-gate configuration. Dart owns it (Settings); Kotlin applies it.
class GateConfigMessage {
  GateConfigMessage({
    required this.senders,
    required this.apps,
    required this.requireAccountOrRefForPaymentApps,
  });
  List<String> senders;
  List<GateApp> apps;
  bool requireAccountOrRefForPaymentApps;
}

/// What this build and device can currently capture.
class CaptureStatus {
  CaptureStatus({
    required this.notificationAccessEnabled,
    required this.smsCaptureAvailable,
    required this.smsPermissionGranted,
    required this.pending,
  });
  bool notificationAccessEnabled;

  /// True only in the `full` flavour.
  bool smsCaptureAvailable;
  bool smsPermissionGranted;
  int pending;
}

/// A PDF chosen with the system file picker, held in memory only.
class PickedPdf {
  PickedPdf({this.bytes, this.error});
  Uint8List? bytes;

  /// `too_large` or `read_failed` when [bytes] is null.
  String? error;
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

  /// Replaces the gate configuration used by every capture source.
  void setGateConfig(GateConfigMessage config);

  CaptureStatus captureStatus();

  /// Opens the system notification-access settings page.
  void openNotificationAccessSettings();

  /// Subset of [packageNames] installed on this device (declared in
  /// `<queries>`; no QUERY_ALL_PACKAGES).
  List<String> installedPackages(List<String> packageNames);

  /// `full` flavour only. Asks for RECEIVE_SMS/READ_SMS; true when granted.
  @async
  bool requestSmsPermission();

  /// Opens the system document picker for a PDF (no storage permission needed)
  /// and returns its bytes, or null when the user cancels. The file is read
  /// into memory, never copied to app storage. Larger than [maxBytes] gives
  /// `error: too_large`.
  @async
  PickedPdf? pickStatementPdf(int maxBytes);

  /// `full` flavour only. Reads SMS from [sinceMs], applies the same gates,
  /// queues what passes and returns how many were queued.
  @async
  int backfillSms(int sinceMs);
}

@FlutterApi()
abstract class QueueFlutterApi {
  /// Native side added to the queue while this engine is alive.
  void queueChanged();
}
