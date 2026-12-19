import 'allowlists.dart';

/// Result of the capture gates. Carries only a reason code, never message text.
enum GateDecision { accepted, rejectedSender, rejectedPackage, rejectedContent }

RegExp _i(String source) => RegExp(source, caseSensitive: false);

/// Reference implementation of the sender and content gates (CLAUDE.md 1.4).
///
/// The production gates run in Kotlin before anything is stored; the Kotlin
/// code must mirror this class and its test fixtures. Methods are pure and
/// never log, print or retain message text.
class CaptureGates {
  CaptureGates({
    required this.senders,
    required this.apps,
    this.requireAccountOrRefForPaymentApps = true,
  });

  final BankSenderAllowlist senders;
  final NotificationAppAllowlist apps;

  /// CLAUDE.md 1.4 requires an account or UPI ref in every transaction. Typical
  /// payment-app notifications ("Paid ₹250 to X") have neither, so with the
  /// spec-literal default (`true`) they are dropped. Setting this to `false`
  /// waives only that third condition for payment/bank-app notifications. This
  /// is an open product decision; raw SMS is never relaxed.
  final bool requireAccountOrRefForPaymentApps;

  /// Raw SMS and READ_SMS backfill.
  GateDecision checkSms(String sender, String body) {
    if (!_senderOk(sender)) return GateDecision.rejectedSender;
    return passesContent(body, requireAccountOrRef: true)
        ? GateDecision.accepted
        : GateDecision.rejectedContent;
  }

  /// Notifications. SMS apps are validated by the original SMS header carried
  /// in [title]; payment and bank apps by package name only (no DLT header).
  GateDecision checkNotification({
    required String packageName,
    String? title,
    required String body,
  }) {
    final app = apps.find(packageName);
    if (app == null || !app.enabled) return GateDecision.rejectedPackage;
    if (app.kind == NotificationAppKind.sms) {
      if (title == null || !_senderOk(title)) {
        return GateDecision.rejectedSender;
      }
      return passesContent(body, requireAccountOrRef: true)
          ? GateDecision.accepted
          : GateDecision.rejectedContent;
    }
    return passesContent(
          body,
          requireAccountOrRef: requireAccountOrRefForPaymentApps,
        )
        ? GateDecision.accepted
        : GateDecision.rejectedContent;
  }

  bool _senderOk(String raw) {
    final h = SenderHeader.tryParse(raw);
    if (h == null || !h.isTransactional) return false; // drops -P, numbers
    return senders.contains(h.header);
  }

  /// The transaction content gate. Public for fixture tests.
  static bool passesContent(String body, {required bool requireAccountOrRef}) {
    if (body.isEmpty || body.length > 2000) return false;
    for (final p in _reject) {
      if (p.hasMatch(body)) return false;
    }
    if (!_amount.hasMatch(body)) return false;
    if (!_verb.hasMatch(body)) return false;
    if (requireAccountOrRef &&
        !(_account.hasMatch(body) || _upiRef.hasMatch(body))) {
      return false;
    }
    return true;
  }

  static final RegExp _amount = _i(r'(?:(?<![a-z])(?:rs\.?|inr)|₹)\s*\d');
  static final RegExp _verb = _i(
    r'\b(?:debited|debit|credited|credit|withdrawn|spent|sent|paid|received|deposited|refunded|purchased?|deducted)\b',
  );
  static final RegExp _account = _i(
    r'\b(?:a/?c(?:count)?|acct|card)\b\.?\s*(?:no\.?|number|ending(?:\s+with)?)?\s*[:.\-]?\s*(?:[x*]+\s*)?\d{3,4}(?!\d)',
  );
  static final RegExp _upiRef = _i(
    r'\b(?:upi|ref(?:erence)?|rrn)\b(?:[^\d\n]|P2[A-Z]){0,15}\d{6,}',
  );

  static final List<RegExp> _reject = [
    // Spec list.
    _i(r'\botp\b'),
    _i(r'one[\s-]?time\s+(?:password|pin|passcode)'),
    _i(r'verification\s+code|security\s+code|\bcvv\b'),
    _i(r'\b(?:over)?due\b(?!\s+to\b)'),
    _i(r'\breminder\b'),
    _i(r'\boffers?\b'),
    _i(r'pre[\s-]?approved'),
    _i(r'statement\s+(?:is\s+)?ready'),
    // Defence in depth (not in the spec list): not-a-completed-transaction.
    _i(r'\b(?:will|to)\s+be\s+(?:debited|credited|charged|deducted)\b'),
    _i(r'\b(?:collect|payment|money)\s+requests?\b|\brequested\b'),
    _i(
      r'\b(?:failed|declined|unsuccessful)\b|not\s+successful|could\s+not\s+be\s+processed',
    ),
  ];
}
