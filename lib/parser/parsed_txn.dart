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
    required this.amountMinor,
    required this.type,
    required this.confidence,
    this.currency = 'INR',
    this.currencyUncertain = false,
    this.last4,
    this.merchant,
    this.refNo,
    this.availableBalanceMinor,
  });

  /// Transaction amount in integer minor units of [currency] (paise for INR).
  final int amountMinor;

  /// ISO 4217 code. INR unless the message explicitly names another currency.
  /// `XXX` when the message uses an ambiguous symbol such as `$`; then
  /// [currencyUncertain] is true and the app asks the user to confirm.
  final String currency;
  final bool currencyUncertain;

  final ParsedTxnType type;

  /// The trailing account digits exactly as shown in the message. Normally 4
  /// digits, but some banks show only 3.
  final String? last4;

  /// Counterparty: a UPI VPA, payee or payer name, or place of purchase.
  final String? merchant;

  /// UPI reference / RRN / bank reference number.
  final String? refNo;

  /// Available balance in minor units, when the message reports one.
  final int? availableBalanceMinor;

  /// Heuristic 0.0–1.0 based on how many fields could be extracted.
  final double confidence;

  @override
  bool operator ==(Object other) =>
      other is ParsedTxn &&
      other.amountMinor == amountMinor &&
      other.currency == currency &&
      other.currencyUncertain == currencyUncertain &&
      other.type == type &&
      other.last4 == last4 &&
      other.merchant == merchant &&
      other.refNo == refNo &&
      other.availableBalanceMinor == availableBalanceMinor &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(
    amountMinor,
    currency,
    currencyUncertain,
    type,
    last4,
    merchant,
    refNo,
    availableBalanceMinor,
    confidence,
  );

  /// Omits merchant and reference so logs never carry personal data.
  @override
  String toString() =>
      'ParsedTxn(${type.name}, $amountMinor $currency, confidence: $confidence)';
}
