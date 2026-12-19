import 'allowlists.dart';
import 'gates.dart';
import 'models.dart';
import 'repositories.dart';

/// Outcome of offering a captured message to [RawEventIntake].
///
/// Deliberately has no field for message text.
class IntakeOutcome {
  const IntakeOutcome(this.decision, {this.stored, this.duplicate = false});
  final GateDecision decision;

  /// The stored RawEvent; null when rejected or a duplicate.
  final RawEvent? stored;

  /// True when an identical message was already stored moments ago.
  final bool duplicate;

  @override
  String toString() =>
      'IntakeOutcome(${decision.name}, stored: ${stored != null}, duplicate: $duplicate)';
}

/// Applies the gates, and stores a RawEvent only for messages that pass.
/// Rejected messages are dropped in memory: never stored, logged or returned.
class RawEventIntake {
  RawEventIntake({
    required this.gates,
    required this.rawEvents,
    this.repostWindow = const Duration(minutes: 2),
  });

  final CaptureGates gates;
  final RawEventRepository rawEvents;

  /// Identical re-posts inside this window (notifications are often updated or
  /// re-posted) are stored once.
  final Duration repostWindow;

  Future<IntakeOutcome> captureSms({
    required String sender,
    required String body,
    required DateTime receivedAt,
  }) async {
    final d = gates.checkSms(sender, body);
    if (d != GateDecision.accepted) return IntakeOutcome(d);
    return _store(
      RawEvent(
        source: RawEventSource.sms,
        sender: sender,
        body: body,
        receivedAt: receivedAt,
      ),
    );
  }

  /// [title] is the SMS header for SMS-app notifications.
  Future<IntakeOutcome> captureNotification({
    required String packageName,
    String? title,
    required String body,
    required DateTime receivedAt,
  }) async {
    final d = gates.checkNotification(
      packageName: packageName,
      title: title,
      body: body,
    );
    if (d != GateDecision.accepted) return IntakeOutcome(d);
    final isSmsApp =
        gates.apps.find(packageName)?.kind == NotificationAppKind.sms;
    return _store(
      RawEvent(
        source: RawEventSource.notification,
        sender: isSmsApp ? title : null,
        packageName: packageName,
        body: body,
        receivedAt: receivedAt,
      ),
    );
  }

  Future<IntakeOutcome> _store(RawEvent e) async {
    final nearby = await rawEvents.receivedBetween(
      e.receivedAt.subtract(repostWindow),
      e.receivedAt.add(repostWindow),
    );
    for (final n in nearby) {
      if (n.source == e.source &&
          n.sender == e.sender &&
          n.packageName == e.packageName &&
          n.body == e.body) {
        return const IntakeOutcome(GateDecision.accepted, duplicate: true);
      }
    }
    final saved = await rawEvents.add(e);
    return IntakeOutcome(GateDecision.accepted, stored: saved);
  }
}
