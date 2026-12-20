/// Domain models. Amounts are integer minor units of the transaction's own
/// currency (paise for INR); see `currency.dart`.
library;

import 'currency.dart';

enum TxnType { credit, debit, transfer }

/// `statement` rows come only from the user-confirmed bank statement import.
/// `email` exists for future compatibility only; no code path creates it.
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
    this.currency = kDefaultCurrency,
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
    String currency = kDefaultCurrency,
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
      currency: currency,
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

  /// The currency this account is held in (ISO 4217). Its transactions keep
  /// their own currency, which may differ.
  final String currency;

  bool get isOther => id == kOtherAccountId;

  Account copyWith({
    String? nickname,
    String? bank,
    bool? isDefaultUpi,
    String? currency,
  }) => Account(
    id: id,
    nickname: nickname ?? this.nickname,
    bank: bank ?? this.bank,
    last4: last4,
    isDefaultUpi: isDefaultUpi ?? this.isDefaultUpi,
    currency: currency ?? this.currency,
  );

  @override
  bool operator ==(Object other) =>
      other is Account &&
      other.id == id &&
      other.nickname == nickname &&
      other.bank == bank &&
      other.last4 == last4 &&
      other.isDefaultUpi == isDefaultUpi &&
      other.currency == currency;

  @override
  int get hashCode =>
      Object.hash(id, nickname, bank, last4, isDefaultUpi, currency);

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
    required this.amountMinor,
    this.currency = kDefaultCurrency,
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
    this.fxAmountMinor,
    this.fxCurrency,
    this.fxRateE8,
    this.fxRateDate,
    this.fxRateSource,
  }) : assert(amountMinor > 0);

  /// Null until the repository assigns one.
  final int? id;
  final int accountId;

  /// Receiving account; set only for [TxnType.transfer].
  final int? toAccountId;
  final TxnType type;

  /// The original amount in minor units of [currency]. Never rewritten by a
  /// change of preferred currency.
  final int amountMinor;

  /// ISO 4217 code of the original amount; [kUnknownCurrency] while the
  /// currency is unconfirmed.
  final String currency;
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

  /// Optional stored conversion into [fxCurrency] (the reporting currency at
  /// the time), with the manual rate that produced it.
  final int? fxAmountMinor;
  final String? fxCurrency;
  final int? fxRateE8;
  final DateTime? fxRateDate;
  final String? fxRateSource;

  /// True while the currency still needs the user's confirmation.
  bool get currencyUnconfirmed => currency == kUnknownCurrency;

  Txn copyWith({
    int? id,
    int? accountId,
    int? toAccountId,
    TxnType? type,
    int? amountMinor,
    String? currency,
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
    int? fxAmountMinor,
    String? fxCurrency,
    int? fxRateE8,
    DateTime? fxRateDate,
    String? fxRateSource,
    bool clearFx = false,
  }) => Txn(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId ?? this.toAccountId,
    type: type ?? this.type,
    amountMinor: amountMinor ?? this.amountMinor,
    currency: currency ?? this.currency,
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
    fxAmountMinor: clearFx ? null : fxAmountMinor ?? this.fxAmountMinor,
    fxCurrency: clearFx ? null : fxCurrency ?? this.fxCurrency,
    fxRateE8: clearFx ? null : fxRateE8 ?? this.fxRateE8,
    fxRateDate: clearFx ? null : fxRateDate ?? this.fxRateDate,
    fxRateSource: clearFx ? null : fxRateSource ?? this.fxRateSource,
  );

  /// Omits merchant, note and reference so logs never carry personal data.
  @override
  String toString() => 'Txn(id: $id, ${type.name}, $amountMinor $currency)';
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
