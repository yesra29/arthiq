import 'package:arthiq/platform/queue_api.g.dart';

/// In-memory stand-in for the Kotlin queue. Overrides every host method so
/// no test ever reaches a platform channel.
class FakeQueue extends QueueHostApi {
  final pending = <int, QueueItem>{};
  GateConfigMessage? gateConfig;
  bool notificationAccess = false;
  bool smsAvailable = false;
  bool smsGranted = false;
  int notificationSettingsOpened = 0;

  /// What the document picker returns; null means the user cancelled.
  PickedPdf? pickResult;
  int picks = 0;

  /// Packages that count as installed; null means all of them.
  Set<String>? installed;

  void add(int id, {String? body, String sender = 'XX-FAKEBK-S'}) =>
      pending[id] = QueueItem(
        id: id,
        source: 'sms',
        sender: sender,
        body: body ?? 'fake body $id',
        receivedAt: id,
      );

  @override
  Future<List<QueueItem>> fetchPending(int limit) async =>
      pending.values.take(limit).toList();

  @override
  Future<void> ack(List<int> ids) async => ids.forEach(pending.remove);

  @override
  Future<int> pendingCount() async => pending.length;

  @override
  Future<void> ingestDone(int imported) async {}

  @override
  Future<void> scheduleDrain() async {}

  @override
  Future<void> setGateConfig(GateConfigMessage config) async =>
      gateConfig = config;

  @override
  Future<CaptureStatus> captureStatus() async => CaptureStatus(
    notificationAccessEnabled: notificationAccess,
    smsCaptureAvailable: smsAvailable,
    smsPermissionGranted: smsGranted,
    pending: pending.length,
  );

  @override
  Future<void> openNotificationAccessSettings() async =>
      notificationSettingsOpened++;

  @override
  Future<PickedPdf?> pickStatementPdf(int maxBytes) async {
    picks++;
    return pickResult;
  }

  @override
  Future<List<String>> installedPackages(List<String> packageNames) async =>
      packageNames.where((p) => installed?.contains(p) ?? true).toList();

  @override
  Future<bool> requestSmsPermission() async => smsGranted = true;

  @override
  Future<int> backfillSms(int sinceMs) async => 0;
}
