/// Header-driven statement table parser with per-bank recognition.
///
/// A statement is recognised by bank markers in its text. The table columns
/// are located from the header line on each page, so differences in column
/// order between banks need no per-bank code. Layouts are only claimed as
/// supported when a fixture covers them (see test/statement).
library;

import 'layout.dart';
import 'models.dart';

class BankProfile {
  const BankProfile(this.id, this.name, this.marker);
  final String id;
  final String name;
  final RegExp marker;
}

final List<BankProfile> kBankProfiles = [
  BankProfile(
    'hdfc',
    'HDFC Bank',
    RegExp(r'HDFC\s*BANK', caseSensitive: false),
  ),
  BankProfile(
    'icici',
    'ICICI Bank',
    RegExp(r'ICICI\s*BANK', caseSensitive: false),
  ),
  BankProfile(
    'sbi',
    'State Bank of India',
    RegExp(r'STATE\s+BANK\s+OF\s+INDIA', caseSensitive: false),
  ),
  BankProfile(
    'axis',
    'Axis Bank',
    RegExp(r'AXIS\s*BANK', caseSensitive: false),
  ),
  BankProfile(
    'kotak',
    'Kotak Mahindra Bank',
    RegExp(r'KOTAK\s+MAHINDRA', caseSensitive: false),
  ),
];

enum _Col { sno, date, valueDate, desc, ref, debit, credit, amount, balance }

class _Header {
  _Header(this.cols);
  final List<(_Col, Cell)> cols; // left to right

  bool has(_Col c) => cols.any((e) => e.$1 == c);

  /// Zone boundaries: the midpoints of the gaps between header cells.
  int zoneOf(double x) {
    for (var i = 0; i < cols.length - 1; i++) {
      final b = (cols[i].$2.x1 + cols[i + 1].$2.x0) / 2;
      if (x < b) return i;
    }
    return cols.length - 1;
  }

  _Col? colAtLeft(Cell c) => cols[zoneOf(c.x0)].$1;
  _Col? colAtCenter(Cell c) => cols[zoneOf(c.center)].$1;
}

_Col? _classify(String raw) {
  final t = raw.toLowerCase().trim();
  if (t.contains('balance')) return _Col.balance;
  if (RegExp(r'value\s*(date|dt)').hasMatch(t)) return _Col.valueDate;
  if (RegExp(r'narration|description|particulars|remarks|details')
      .hasMatch(t)) {
    return _Col.desc;
  }
  if (RegExp(r'chq|cheque|ref').hasMatch(t)) return _Col.ref;
  // One column holding both directions, e.g. "Withdrawal(Dr)/ Deposit(Cr)".
  if (RegExp(r'withdraw|debit').hasMatch(t) &&
      RegExp(r'deposit|credit').hasMatch(t)) {
    return _Col.amount;
  }
  if (RegExp(r'withdraw|debit').hasMatch(t)) return _Col.debit;
  if (RegExp(r'deposit|credit').hasMatch(t)) return _Col.credit;
  if (RegExp(r'^amount').hasMatch(t)) return _Col.amount;
  if (RegExp(r'^s\.?\s*no').hasMatch(t)) return _Col.sno;
  if (RegExp(r'date|\bdt\b').hasMatch(t)) return _Col.date;
  return null;
}

_Header? _detectHeader(TextLine line) {
  if (line.cells.length < 4) return null;
  final cols = <(_Col, Cell)>[];
  var known = 0;
  var dateSeen = false;
  for (final c in line.cells) {
    var k = _classify(c.text);
    if (k == _Col.date) {
      // Prefer the transaction date over a value date; keep the first.
      if (dateSeen) k = null;
      dateSeen = true;
    }
    if (k != null) known++;
    // Unknown columns (branch, serial number, ...) are inert.
    cols.add((k ?? _Col.sno, c));
  }
  final h = _Header(cols);
  final hasMoney =
      h.has(_Col.balance) ||
      h.has(_Col.amount) ||
      (h.has(_Col.debit) && h.has(_Col.credit));
  if (known >= 4 && h.has(_Col.date) && h.has(_Col.desc) && hasMoney) return h;
  return null;
}

final RegExp _amountRe = RegExp(
  r'^\(?([\d,]*\d\.\d{2})\)?\s*\(?\s*(dr|cr|d|c)?\.?\s*\)?$',
  caseSensitive: false,
);

class _Amt {
  _Amt(this.minor, this.isDebit);
  final int minor;
  final bool? isDebit; // from a Dr/Cr marker, when present
}

_Amt? _readAmount(String s) {
  final m = _amountRe.firstMatch(s.trim());
  if (m == null) return null;
  final v = _minor(m.group(1)!);
  if (v == null) return null;
  final tag = m.group(2)?.toLowerCase();
  return _Amt(v, tag == null ? null : (tag == 'dr' || tag == 'd'));
}

int? _minor(String s) {
  final parts = s.replaceAll(',', '').split('.');
  if (parts.length != 2 || parts[1].length != 2) return null;
  final w = int.tryParse(parts[0]), f = int.tryParse(parts[1]);
  if (w == null || f == null) return null;
  return w * 100 + f;
}

const _months = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

/// Day-first dates: 05/12/2025, 05-12-25, 05 Dec 2025, 05-Dec-25.
DateTime? parseStatementDate(String raw) {
  final m = RegExp(
    r'^(\d{1,2})[/\-. ]\s*(\d{1,2}|[A-Za-z]{3})[/\-. ]\s*(\d{2}|\d{4})$',
  ).firstMatch(raw.trim());
  if (m == null) return null;
  final d = int.parse(m.group(1)!);
  final mo = int.tryParse(m.group(2)!) ?? _months[m.group(2)!.toLowerCase()];
  var y = int.parse(m.group(3)!);
  if (mo == null) return null;
  if (y < 100) y += 2000;
  final dt = DateTime(y, mo, d);
  if (dt.year != y || dt.month != mo || dt.day != d) return null;
  return dt;
}

final RegExp _stopRe = RegExp(
  r'closing balance|statement summary|total\b|end of statement|'
  r'registered office|this is a computer generated|page \d+ of \d+',
  caseSensitive: false,
);

class StatementParser {
  const StatementParser();

  /// Parses extracted [pages]. Throws [StatementException] for scanned,
  /// unsupported or empty statements.
  ParsedStatement parse(List<PageText> pages) {
    final allLines = [for (final p in pages) ...p.lines];
    final charCount = allLines.fold<int>(0, (s, l) => s + l.text.length);
    if (allLines.isEmpty ||
        charCount < 40 * pages.length.clamp(1, 1 << 20) ~/ 4) {
      throw const StatementException(StatementProblem.scanned);
    }
    final head = allLines.take(60).map((l) => l.text).join('\n');
    final whole = allLines.take(300).map((l) => l.text).join('\n');
    final bank = kBankProfiles
        .where((b) => b.marker.hasMatch(head) || b.marker.hasMatch(whole))
        .firstOrNull;
    if (bank == null) {
      throw const StatementException(StatementProblem.unsupportedBank);
    }

    final rows = <StatementRow>[];
    var skipped = 0;
    final warnings = <String>[];
    int? prevBalance;
    int? opening;

    for (final page in pages) {
      _Header? header;
      _Pending? cur;
      var inTable = false;

      void flush() {
        final c = cur;
        cur = null;
        if (c == null) return;
        final row = c.build(prevBalance);
        if (row == null) {
          skipped++;
          return;
        }
        if (rows.isEmpty && row.balanceMinor != null) {
          opening = row.balanceMinor! - row.signedMinor;
        }
        rows.add(row);
        if (row.balanceMinor != null) prevBalance = row.balanceMinor;
      }

      for (final line in page.lines) {
        final h = _detectHeader(line);
        if (h != null) {
          flush();
          header = h;
          inTable = true;
          continue;
        }
        if (!inTable || header == null) continue;
        final date = _dateCell(line, header);
        if (date != null) {
          flush();
          cur = _Pending(date, header)..addLine(line);
          continue;
        }
        if (_stopRe.hasMatch(line.text)) {
          flush();
          inTable = false;
          continue;
        }
        final open = cur;
        if (open != null &&
            open.continuations < 3 &&
            open.addContinuation(line)) {
          continue;
        }
        // A non-row line inside the table: ignore.
      }
      flush();
    }

    if (rows.isEmpty) {
      throw const StatementException(StatementProblem.noTransactions);
    }
    if (skipped > 0) {
      warnings.add(
        '$skipped line(s) looked like transactions but could not be read.',
      );
    }
    final last = rows.lastWhere(
      (r) => r.balanceMinor != null,
      orElse: () => rows.last,
    );
    return ParsedStatement(
      bankId: bank.id,
      bankName: bank.name,
      rows: rows,
      currency: _currency(whole),
      last4: _last4(head),
      openingMinor: opening,
      closingMinor: last.balanceMinor,
      skippedLines: skipped,
      warnings: warnings,
    );
  }
}

DateTime? _dateCell(TextLine line, _Header h) {
  for (final c in line.cells) {
    if (h.colAtLeft(c) != _Col.date) continue;
    final d = parseStatementDate(c.text);
    if (d != null) return d;
  }
  return null;
}

String? _currency(String text) {
  final explicit = RegExp(r'(?:currency|ccy)\s*[:\-]?\s*([A-Z]{3})\b')
      .firstMatch(text);
  if (explicit != null) return explicit.group(1);
  if (RegExp(
    r'\bINR\b|₹|\bRs\.?(?=\W|\d)|Indian\s+Rupee',
    caseSensitive: false,
  ).hasMatch(text)) {
    return 'INR';
  }
  return null;
}

/// Only the last four digits of an account number are kept.
String? _last4(String head) {
  final m = RegExp(
    r'(?:a/?c\.?|account)\s*(?:no\.?|number|#)?\s*[:.\-]?\s*([0-9Xx*\-]{5,})',
    caseSensitive: false,
  ).firstMatch(head);
  if (m == null) return null;
  final tail = RegExp(r'(\d{4})$').firstMatch(m.group(1)!);
  return tail?.group(1);
}

class _Pending {
  _Pending(this.date, this.header);
  final DateTime date;
  final _Header header;
  final desc = <String>[];
  String? ref;
  _Amt? debit, credit, amount, balance;
  var continuations = 0;

  void addLine(TextLine line) {
    for (final c in line.cells) {
      final col = header.colAtLeft(c);
      final numeric = _readAmount(c.text);
      if (numeric != null) {
        final byCenter = header.colAtCenter(c);
        switch (byCenter) {
          case _Col.debit:
            debit ??= numeric;
          case _Col.credit:
            credit ??= numeric;
          case _Col.amount:
            amount ??= numeric;
          case _Col.balance:
            balance ??= numeric;
          default:
            if (col == _Col.desc) desc.add(c.text);
        }
        continue;
      }
      switch (col) {
        case _Col.desc:
          desc.add(c.text);
        case _Col.ref:
          ref = ref == null ? c.text : '$ref ${c.text}';
        default:
      }
    }
  }

  /// A wrapped description: text only, inside the description zone.
  bool addContinuation(TextLine line) {
    for (final c in line.cells) {
      if (_readAmount(c.text) != null) return false;
      if (header.colAtLeft(c) != _Col.desc && header.colAtLeft(c) != _Col.ref) {
        return false;
      }
    }
    continuations++;
    addLine(line);
    return true;
  }

  StatementRow? build(int? prevBalance) {
    int? minor;
    bool? isDebit;
    if (debit != null &&
        debit!.minor > 0 &&
        (credit == null || credit!.minor == 0)) {
      minor = debit!.minor;
      isDebit = true;
    } else if (credit != null &&
        credit!.minor > 0 &&
        (debit == null || debit!.minor == 0)) {
      minor = credit!.minor;
      isDebit = false;
    } else if (amount != null && amount!.minor > 0) {
      minor = amount!.minor;
      isDebit = amount!.isDebit;
    }
    int? bal;
    final b = balance;
    if (b != null) bal = b.isDebit == true ? -b.minor : b.minor;
    // A single amount column without Dr/Cr: the balance movement decides.
    if (minor != null &&
        isDebit == null &&
        bal != null &&
        prevBalance != null) {
      isDebit = bal < prevBalance;
    }
    if (minor == null || isDebit == null) return null;
    var mismatch = false;
    if (bal != null && prevBalance != null) {
      mismatch = prevBalance + (isDebit ? -minor : minor) != bal;
    }
    final text = desc.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return StatementRow(
      date: date,
      description: text.length > 200 ? text.substring(0, 200) : text,
      amountMinor: minor,
      isDebit: isDebit,
      ref: ref?.trim().isEmpty ?? true ? null : ref!.trim(),
      balanceMinor: bal,
      balanceMismatch: mismatch,
    );
  }
}
