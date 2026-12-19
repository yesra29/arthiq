/// Domain models (CLAUDE.md section 1.8). Amounts are integer paise.
library;

enum TxnType { credit, debit, transfer }

/// `email` and `statement` exist for future compatibility only; no MVP code
/// path may create a Txn with either value.
enum TxnSource { notification, sms, email, statement, manual }

enum MonthState { estimated, verified }

enum RawEventSource { sms, notification }

/// Id of the synthetic "Other account" that receives unmatched transactions.
/// Real accounts must use ids greater than zero.
const int kOtherAccountId = 0;

class Account {
  const Account({
    required this.id,
    required this.nickname,
    this.bank,
    required this.last4,
    this.isDefaultUpi = false,
  }) : assert(last4.length <= 4);

  /// Builds an account from what the user typed: a full account number or just
  /// the last digits. Only the last 4 digits are kept; the full number is never
  /// stored. Throws [ArgumentError] when fewer than 4 digits are given.
  factory Account.fromNumber({
    required int id,
    required String nickname,
    required String accountNumber,
    String? bank,
    bool isDefaultUpi = false,
  }) {
    final digits = accountNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) {
      throw ArgumentError('At least the last 4 digits are required');
    }
    return Account(
      id: id,
      nickname: nickname,
      bank: bank,
      last4: digits.substring(digits.length - 4),
      isDefaultUpi: isDefaultUpi,
    );
  }

  /// The synthetic bucket for transactions that match no account.
  static const Account other = Account(
    id: kOtherAccountId,
    nickname: 'Other account',
    last4: '',
  );

  final int id;
  final String nickname;

  /// Canonical bank key such as `HDFC`, or null when unknown.
  final String? bank;
  final String last4;
  final bool isDefaultUpi;

  bool get isOther => id == kOtherAccountId;

  Account copyWith({String? nickname, String? bank, bool? isDefaultUpi}) =>
      Account(
        id: id,
        nickname: nickname ?? this.nickname,
        bank: bank ?? this.bank,
        last4: last4,
        isDefaultUpi: isDefaultUpi ?? this.isDefaultUpi,
      );

  @override
  bool operator ==(Object other) =>
      other is Account &&
      other.id == id &&
      other.nickname == nickname &&
      other.bank == bank &&
      other.last4 == last4 &&
      other.isDefaultUpi == isDefaultUpi;

  @override
  int get hashCode => Object.hash(id, nickname, bank, last4, isDefaultUpi);

  @override
  String toString() => 'Account(id: $id)';
}

class Category {
  const Category(this.name);
  final String name;

  static const uncategorised = Category('Uncategorised');
  static const transfer = Category('Transfer');
  static const food = Category('Food');
  static const travel = Category('Travel');
  static const shopping = Category('Shopping');
  static const groceries = Category('Groceries');
  static const bills = Category('Bills');
  static const entertainment = Category('Entertainment');
  static const health = Category('Health');

  @override
  bool operator ==(Object other) => other is Category && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => name;
}

class Txn {
  const Txn({
    this.id,
    required this.accountId,
    this.toAccountId,
    required this.type,
    required this.amountPaise,
    required this.date,
    this.category = Category.uncategorised,
    this.merchant,
    this.note,
    this.refNo,
    this.editedByUser = false,
    required this.source,
    this.verified = false,
    this.excludedByStatement = false,
    this.rawEventId,
  }) : assert(amountPaise > 0);

  /// Null until the repository assigns one.
  final int? id;
  final int accountId;

  /// Receiving account; set only for [TxnType.transfer].
  final int? toAccountId;
  final TxnType type;
  final int amountPaise;
  final DateTime date;
  final Category category;
  final String? merchant;
  final String? note;
  final String? refNo;
  final bool editedByUser;
  final TxnSource source;
  final bool verified;
  final bool excludedByStatement;
  final int? rawEventId;

  Txn copyWith({
    int? id,
    int? accountId,
    int? toAccountId,
    TxnType? type,
    int? amountPaise,
    DateTime? date,
    Category? category,
    String? merchant,
    String? note,
    String? refNo,
    bool? editedByUser,
    TxnSource? source,
    bool? verified,
    bool? excludedByStatement,
    int? rawEventId,
  }) => Txn(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId ?? this.toAccountId,
    type: type ?? this.type,
    amountPaise: amountPaise ?? this.amountPaise,
    date: date ?? this.date,
    category: category ?? this.category,
    merchant: merchant ?? this.merchant,
    note: note ?? this.note,
    refNo: refNo ?? this.refNo,
    editedByUser: editedByUser ?? this.editedByUser,
    source: source ?? this.source,
    verified: verified ?? this.verified,
    excludedByStatement: excludedByStatement ?? this.excludedByStatement,
    rawEventId: rawEventId ?? this.rawEventId,
  );

  /// Omits merchant, note and reference so logs never carry personal data.
  @override
  String toString() => 'Txn(id: $id, ${type.name}, $amountPaise paise)';
}

class MonthStatus {
  const MonthStatus({
    required this.accountId,
    required this.year,
    required this.month,
    this.state = MonthState.estimated,
    this.openingBalPaise,
    this.closingBalPaise,
    this.matched = 0,
    this.added = 0,
    this.removed = 0,
  });

  final int accountId;
  final int year;
  final int month;
  final MonthState state;
  final int? openingBalPaise;
  final int? closingBalPaise;
  final int matched;
  final int added;
  final int removed;
}

/// A message that already passed the sender and content gates.
///
/// Rejected messages are never represented by this type.
class RawEvent {
  const RawEvent({
    this.id,
    required this.source,
    this.sender,
    this.packageName,
    required this.body,
    required this.receivedAt,
    this.processed = false,
  });

  final int? id;
  final RawEventSource source;

  /// SMS header (`AX-HDFCBK-S`) for SMS and SMS-app notifications; null for
  /// payment-app and bank-app notifications.
  final String? sender;

  /// Notification source app; null for raw SMS.
  final String? packageName;
  final String body;
  final DateTime receivedAt;
  final bool processed;

  RawEvent copyWith({int? id, bool? processed}) => RawEvent(
    id: id ?? this.id,
    source: source,
    sender: sender,
    packageName: packageName,
    body: body,
    receivedAt: receivedAt,
    processed: processed ?? this.processed,
  );

  /// Never includes the body or sender.
  @override
  String toString() =>
      'RawEvent(id: $id, ${source.name}, processed: $processed)';
}
