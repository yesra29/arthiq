import '../domain/currency.dart';
import 'money.dart';
import 'parsed_txn.dart';
import 'rejection.dart';

/// Messages longer than this are not bank alerts; refusing them bounds the
/// work done by the regular expressions.
const int _maxBodyLength = 2000;

/// Parses a bank SMS or payment-app notification.
///
/// Returns null when the text is not a completed credit or debit (OTPs,
/// promotions, due reminders, failed payments, balance-only messages, ...).
///
/// [sender] is accepted so callers can pass the SMS header; it does not
/// currently influence parsing (bank identification and account mapping are
/// done by the app's domain layer).
ParsedTxn? parse(String body, {String? sender}) {
  if (body.isEmpty || body.length > _maxBodyLength) return null;
  final text = body.replaceAll(RegExp(r'[ \t\r\f\u00A0]+'), ' ').trim();
  if (text.isEmpty || looksLikeNonTransaction(text)) return null;

  final type = _detectType(text);
  if (type == null) return null;

  final balance = _balanceRegex.firstMatch(text);
  final balanceMinor = balance == null
      ? null
      : parseAmountToMinor(balance.group(1)!);

  // INR first: every message that parsed before parses exactly as before.
  var amount = _extractAmount(text, balance);
  var currency = 'INR';
  var uncertain = false;
  if (amount == null) {
    final foreign = _extractForeignAmount(text);
    if (foreign == null) return null;
    amount = foreign.minor;
    currency = foreign.currency;
    uncertain = foreign.uncertain;
  }

  final last4 = _last4Regex.firstMatch(text)?.group(1);
  final refNo = _extractRef(text);
  final merchant = _extractMerchant(text, type);

  var confidence = 0.5;
  if (last4 != null) confidence += 0.15;
  if (refNo != null) confidence += 0.15;
  if (merchant != null) confidence += 0.1;
  if (balanceMinor != null) confidence += 0.1;
  if (confidence > 1.0) confidence = 1.0;

  return ParsedTxn(
    amountMinor: amount,
    currency: currency,
    currencyUncertain: uncertain,
    type: type,
    last4: last4,
    merchant: merchant,
    refNo: refNo,
    availableBalanceMinor: balanceMinor,
    confidence: confidence,
  );
}

RegExp _r(String source) => RegExp(source, caseSensitive: false);

const String _num = r'([\d,]*\d(?:\.\d{1,2})?)';
const String _cur = r'(?:(?<![a-z])(?:rs\.?|inr)|₹)';

final RegExp _debitVerb = _r(
  r'\b(?:debited|debit(?!\s*card)|withdrawn|spent|sent|paid(?!\s+you)|purchased?|deducted)\b',
);
final RegExp _creditVerb = _r(
  r'\b(?:credited|credit(?!\s*(?:card|limit))|received|deposited|refunded|paid\s+you)\b',
);

ParsedTxnType? _detectType(String text) {
  final d = _debitVerb.firstMatch(text);
  final c = _creditVerb.firstMatch(text);
  if (d == null && c == null) return null;
  if (d == null) return ParsedTxnType.credit;
  if (c == null) return ParsedTxnType.debit;
  return d.start <= c.start ? ParsedTxnType.debit : ParsedTxnType.credit;
}

final RegExp _balanceRegex = _r(
  r'(?<![a-z])bal(?:ance|\.)?\s*(?:is|of|:|-)?\s*'
  '$_cur?'
  r'\s*'
  '$_num',
);

final RegExp _verbAdjacentAmount = _r(
  r'\b(?:debited|credited)\s+(?:by|for|with|of)\s+'
  '$_cur?'
  r'\s*'
  '$_num',
);

final RegExp _currencyAmount = _r(
  '$_cur'
  r'\s*'
  '$_num',
);

int? _extractAmount(String text, RegExpMatch? balance) {
  final adjacent = _verbAdjacentAmount.firstMatch(text);
  if (adjacent != null) {
    final v = parseAmountToMinor(adjacent.group(1)!);
    if (v != null) return v;
  }
  for (final m in _currencyAmount.allMatches(text)) {
    if (balance != null && m.start >= balance.start && m.start < balance.end) {
      continue;
    }
    // Skip limits ("Avl Limit Rs ...") – they are not the amount moved.
    final before = text.substring(m.start < 20 ? 0 : m.start - 20, m.start);
    if (_limitBefore.hasMatch(before)) continue;
    final v = parseAmountToMinor(m.group(1)!);
    if (v != null) return v;
  }
  return null;
}

final RegExp _limitBefore = _r(
  r'(?:limit|bal(?:ance|\.)?)\s*(?:is|of|:|-)?\s*$',
);

class _Foreign {
  const _Foreign(this.minor, this.currency, this.uncertain);
  final int minor;
  final String currency;
  final bool uncertain;
}

/// Symbols that name exactly one currency.
const Map<String, String> _symbolCurrency = {
  '€': 'EUR',
  '£': 'GBP',
  '₩': 'KRW',
  '₺': 'TRY',
  '₫': 'VND',
  '₱': 'PHP',
  '₪': 'ILS',
  '฿': 'THB',
  '₽': 'RUB',
  '₴': 'UAH',
  '₦': 'NGN',
  '৳': 'BDT',
  r'US$': 'USD',
  r'A$': 'AUD',
  r'AU$': 'AUD',
  r'C$': 'CAD',
  r'CA$': 'CAD',
  r'S$': 'SGD',
  r'SG$': 'SGD',
  r'NZ$': 'NZD',
  r'HK$': 'HKD',
  r'R$': 'BRL',
  'CN¥': 'CNY',
  'JP¥': 'JPY',
};

/// Symbols shared by several currencies: never guessed.
const Set<String> _ambiguousSymbols = {r'$', '¥', '￥'};

final String _codes = [
  for (final c in Currency.all)
    if (c.code != 'INR') c.code,
].join('|');
final String _symbols = [
  ...(_symbolCurrency.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length))),
  ..._ambiguousSymbols,
].map(RegExp.escape).join('|');

/// A decimal number with at most three decimals (validated per currency).
const String _fnum = r'(\d{1,3}(?:,\d{3})+(?:\.\d{1,3})?|\d+(?:\.\d{1,3})?)';

final RegExp _foreignAmount = RegExp(
  '(?:(?<![A-Za-z])($_codes)(?![A-Za-z])|($_symbols))\\s*$_fnum'
  '|$_fnum\\s*(?<![A-Za-z])($_codes)(?![A-Za-z])',
);

/// An amount in a currency other than INR, only when the message names the
/// currency explicitly (ISO code or symbol). An ambiguous symbol such as `$`
/// yields the unknown currency `XXX` flagged as uncertain; it is never guessed.
_Foreign? _extractForeignAmount(String text) {
  for (final m in _foreignAmount.allMatches(text)) {
    final before = text.substring(m.start < 20 ? 0 : m.start - 20, m.start);
    if (_limitBefore.hasMatch(before)) continue;
    String? code;
    var uncertain = false;
    String? number;
    if (m.group(1) != null) {
      code = m.group(1)!.toUpperCase();
      number = m.group(3);
    } else if (m.group(2) != null) {
      final sym = m.group(2)!;
      number = m.group(3);
      final known = _symbolCurrency.entries
          .where((e) => e.key.toLowerCase() == sym.toLowerCase())
          .map((e) => e.value)
          .firstOrNull;
      if (known != null) {
        code = known;
      } else {
        code = kUnknownCurrency;
        uncertain = true;
      }
    } else {
      number = m.group(4);
      code = m.group(5)?.toUpperCase();
    }
    if (code == null || number == null) continue;
    final digits = Currency.of(code).minorDigits;
    final v = parseAmountToMinor(number, minorDigits: digits);
    if (v == null || v == 0) continue;
    return _Foreign(v, code, uncertain);
  }
  return null;
}

final RegExp _last4Regex = _r(
  r'\b(?:a/?c(?:count)?|acct|card)\b\.?\s*(?:no\.?|number|ending(?:\s+with)?)?\s*[:.\-]?\s*(?:[x*]+\s*)?(\d{3,4})(?!\d)',
);

final List<RegExp> _refPatterns = [
  _r(r'\bUPI/P2[A-Z]/(\d{6,})'),
  _r(r'\bUPI\s*[:\-]\s*(\d{9,})'),
  _r(r'\bUPI\s*Ref(?:erence)?(?:\s*(?:No|Number))?\.?\s*[:.\-]?\s*(\d{6,})'),
  _r(
    r'\b(?:Ref(?:erence)?|RRN|Txn)\s*(?:No|Number|Id)?\.?\s*[:.\-]?\s*(\d{6,})',
  ),
];

String? _extractRef(String text) {
  for (final p in _refPatterns) {
    final m = p.firstMatch(text);
    if (m != null) return m.group(1);
  }
  return null;
}

final RegExp _axisUpiMerchant = _r(
  r'UPI/P2[A-Z]/\d+/([^\n]+?)(?=\s+Not\s+you|\s+SMS\b|\n|$)',
);
final RegExp _hdfcUpiMerchant = _r(r'UPI-\d{9,}-([^.;\n]+)');
final RegExp _vpa = _r(r'([a-z0-9._\-]{2,}@[a-z][a-z0-9.\-]*)');

const String _stop =
    r'(?=\s+on\s+\d|\s+(?:ref|upi)|\s+via\b|\s+using\b|[.;\n]|$)';

final List<RegExp> _debitMerchant = [
  _r(r'\b(?:trf|transfer(?:red)?)\s+to\s+(.+?)\s+ref'),
  _r(r';\s*(.+?)\s+credited'),
  _r(
    r'\bto\s+(.+?)'
    '$_stop',
  ),
  _r(r'\bat\s+(.+?)(?=\s+on\b|[.;\n]|$)'),
];

final List<RegExp> _creditMerchant = [
  _r(r'^(.+?)\s+paid\s+you'),
  _r(
    r'\bfrom\s+(.+?)'
    '$_stop',
  ),
];

final RegExp _notMerchant = _r(r'^(?:a/?c|acct|account|your|the|you|vpa)\b');

String? _clean(String? raw) {
  if (raw == null) return null;
  var s = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  s = s.replaceAll(RegExp(r'[\s.,;:!\-]+$'), '').trim();
  if (s.isEmpty || s.length > 60) return null;
  if (!RegExp(r'[A-Za-z]').hasMatch(s)) return null;
  if (_notMerchant.hasMatch(s)) return null;
  return s;
}

final RegExp _footer = _r(
  r'\b(?:if\s+not\s+you|not\s+you|call\b|sms\s+block|dial\b)',
);

String? _extractMerchant(String fullText, ParsedTxnType type) {
  // Ignore trailing "Not you? Call ..." boilerplate when looking for a payee.
  final cut = _footer.firstMatch(fullText);
  final text = cut == null ? fullText : fullText.substring(0, cut.start);
  for (final p in [_axisUpiMerchant, _hdfcUpiMerchant]) {
    final v = _clean(p.firstMatch(text)?.group(1));
    if (v != null) return v;
  }
  final vpa = _clean(_vpa.firstMatch(text)?.group(1));
  if (vpa != null) return vpa;
  final patterns = type == ParsedTxnType.debit
      ? _debitMerchant
      : _creditMerchant;
  for (final p in patterns) {
    final v = _clean(p.firstMatch(text)?.group(1));
    if (v != null) return v;
  }
  return null;
}
