/// Direction of a parsed transaction.
///
/// Transfers between a user's own accounts are detected later by the app's
/// domain layer, not by this package.
enum ParsedTxnType { credit, debit }

/// A transaction extracted from a bank SMS or payment notification.
///
/// Deliberately does not retain the original message body.
class ParsedTxn {
  const ParsedTxn({
    required this.amountPaise,
    required this.type,
    required this.confidence,
    this.last4,
    this.merchant,
    this.refNo,
    this.availableBalancePaise,
  });

  /// Transaction amount in integer paise (1 rupee = 100 paise).
  final int amountPaise;

  final ParsedTxnType type;

  /// The trailing account digits exactly as shown in the message. Normally 4
  /// digits, but some banks show only 3.
  final String? last4;

  /// Counterparty: a UPI VPA, payee or payer name, or place of purchase.
  final String? merchant;

  /// UPI reference / RRN / bank reference number.
  final String? refNo;

  /// Available balance in paise, when the message reports one.
  final int? availableBalancePaise;

  /// Heuristic 0.0–1.0 based on how many fields could be extracted.
  final double confidence;

  @override
  bool operator ==(Object other) =>
      other is ParsedTxn &&
      other.amountPaise == amountPaise &&
      other.type == type &&
      other.last4 == last4 &&
      other.merchant == merchant &&
      other.refNo == refNo &&
      other.availableBalancePaise == availableBalancePaise &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(
    amountPaise,
    type,
    last4,
    merchant,
    refNo,
    availableBalancePaise,
    confidence,
  );

  /// Omits merchant and reference so logs never carry personal data.
  @override
  String toString() =>
      'ParsedTxn(${type.name}, $amountPaise paise, confidence: $confidence)';
}
