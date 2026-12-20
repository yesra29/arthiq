import 'allowlists.dart';
import 'category_rules.dart';
import 'currency.dart';
import 'models.dart';

/// Where a transaction was captured from; used for de-duplication.
class TxnOrigin {
  const TxnOrigin({required this.channelKey, required this.isPaymentApp});

  /// `sms` for raw SMS, `notif:<package>` for notifications.
  final String channelKey;

  /// Payment-app notifications carry the best merchant name but no reliable
  /// account digits, so their account is only a guess.
  final bool isPaymentApp;

  static const manual = TxnOrigin(channelKey: 'manual', isPaymentApp: false);

  factory TxnOrigin.of(RawEvent e, NotificationAppAllowlist apps) {
    if (e.source == RawEventSource.sms) {
      return const TxnOrigin(channelKey: 'sms', isPaymentApp: false);
    }
    final pkg = e.packageName ?? '';
    final kind = apps.find(pkg)?.kind;
    // Unknown packages are treated as payment apps: lowest account authority.
    final isPayment = kind == null || kind == NotificationAppKind.payment;
    return TxnOrigin(channelKey: 'notif:$pkg', isPaymentApp: isPayment);
  }
}

/// Two captures can describe one payment only in the same currency. An
/// unconfirmed currency (`XXX`) is compatible with any: it is resolved to the
/// other capture's currency when they merge.
bool currenciesCompatible(String a, String b) =>
    a == b || a == kUnknownCurrency || b == kUnknownCurrency;

/// Decides whether two captures describe the same real-world payment.
class TxnMatcher {
  static const Duration window = Duration(minutes: 10);

  /// Match on amount + type + time (±10 min) + UPI ref / account when present
  /// (CLAUDE.md 1.3 step 3).
  ///
  /// Two captures from the SAME channel with no shared reference are treated
  /// as two payments (for example two identical coffees); duplicates come from
  /// different channels (bank SMS, SMS-app notification, payment app).
  static bool isDuplicate({
    required Txn existing,
    required TxnOrigin existingOrigin,
    required Txn incoming,
    required TxnOrigin incomingOrigin,
  }) {
    if (existing.source == TxnSource.manual ||
        incoming.source == TxnSource.manual) {
      return false;
    }
    if (existing.amountMinor != incoming.amountMinor) return false;
    if (!currenciesCompatible(existing.currency, incoming.currency)) {
      return false;
    }
    // A statement row carries only a date, so it matches a capture made on
    // the same or an adjacent day; captures compare within minutes.
    final statementInvolved =
        existing.source == TxnSource.statement ||
        incoming.source == TxnSource.statement;
    if (statementInvolved) {
      if (existing.source == incoming.source) return false;
      final days =
          DateTime(existing.date.year, existing.date.month, existing.date.day)
              .difference(
                DateTime(
                  incoming.date.year,
                  incoming.date.month,
                  incoming.date.day,
                ),
              )
              .inDays
              .abs();
      if (days > 1) return false;
    } else if (existing.date.difference(incoming.date).abs() > window) {
      return false;
    }

    final int legAccount;
    if (existing.type == TxnType.transfer) {
      if (incoming.type == TxnType.debit) {
        legAccount = existing.accountId;
      } else if (incoming.type == TxnType.credit) {
        legAccount = existing.toAccountId ?? kOtherAccountId;
      } else {
        return false;
      }
    } else {
      if (existing.type != incoming.type) return false;
      legAccount = existing.accountId;
    }

    final er = existing.refNo;
    final ir = incoming.refNo;
    if (er != null && ir != null) return er == ir;

    // A payment-app account is a guess, so only SMS-text channels can prove a
    // conflict.
    final conflict =
        legAccount != incoming.accountId &&
        legAccount != kOtherAccountId &&
        incoming.accountId != kOtherAccountId;
    if (conflict &&
        !existingOrigin.isPaymentApp &&
        !incomingOrigin.isPaymentApp) {
      return false;
    }
    return existingOrigin.channelKey != incomingOrigin.channelKey;
  }
}

/// Folds a duplicate capture into the existing transaction.
class TxnMerger {
  /// Prefers bank SMS (account digits) for the account and the payment-app
  /// notification for the merchant name. Never overrides user edits.
  static Txn merge({
    required Txn existing,
    required Txn incoming,
    required TxnOrigin incomingOrigin,
    required bool incomingAccountAuthoritative,
    required CategoryRules rules,
  }) {
    final isTransfer = existing.type == TxnType.transfer;
    final edited = existing.editedByUser;

    var account = existing.accountId;
    if (!edited &&
        !isTransfer &&
        incoming.accountId != kOtherAccountId &&
        (incomingAccountAuthoritative ||
            existing.accountId == kOtherAccountId)) {
      account = incoming.accountId;
    }

    var merchant = existing.merchant;
    if (!edited && incoming.merchant != null) {
      if (merchant == null || incomingOrigin.isPaymentApp) {
        merchant = incoming.merchant;
      }
    }

    var category = existing.category;
    if (!edited && !isTransfer && category == Category.uncategorised) {
      category = rules.categorise(merchant);
    }

    // An unconfirmed currency takes the other capture's confirmed one.
    final resolved =
        existing.currencyUnconfirmed && !incoming.currencyUnconfirmed;
    final currency = resolved ? incoming.currency : existing.currency;

    return existing.copyWith(
      accountId: account,
      currency: currency,
      clearFx: resolved,
      merchant: merchant,
      category: category,
      refNo: existing.refNo ?? incoming.refNo,
    );
  }
}
