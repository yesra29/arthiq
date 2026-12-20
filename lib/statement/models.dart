/// What a statement import produces. No raw PDF text is kept after parsing.
library;

class StatementRow {
  StatementRow({
    required this.date,
    required this.description,
    required this.amountMinor,
    required this.isDebit,
    this.ref,
    this.balanceMinor,
    this.balanceMismatch = false,
  });

  final DateTime date;
  final String description;
  final int amountMinor;
  final bool isDebit;
  final String? ref;

  /// The running balance printed on the row, when the layout has one.
  final int? balanceMinor;

  /// True when the printed balance does not follow from the previous one.
  final bool balanceMismatch;

  int get signedMinor => isDebit ? -amountMinor : amountMinor;
}

class ParsedStatement {
  ParsedStatement({
    required this.bankId,
    required this.bankName,
    required this.rows,
    this.currency,
    this.last4,
    this.openingMinor,
    this.closingMinor,
    this.skippedLines = 0,
    this.warnings = const [],
  });

  final String bankId;
  final String bankName;
  final List<StatementRow> rows;

  /// ISO code only when the statement states it; null means "ask the user".
  final String? currency;

  /// Last four digits of the account number; the rest is never kept.
  final String? last4;
  final int? openingMinor;
  final int? closingMinor;

  /// Table lines that looked like rows but could not be read.
  final int skippedLines;
  final List<String> warnings;

  int get debitsMinor =>
      rows.where((r) => r.isDebit).fold(0, (s, r) => s + r.amountMinor);
  int get creditsMinor =>
      rows.where((r) => !r.isDebit).fold(0, (s, r) => s + r.amountMinor);

  /// opening + credits - debits - closing; null when a balance is unknown.
  /// Shown to the user, never adjusted.
  int? get differenceMinor {
    final o = openingMinor, c = closingMinor;
    if (o == null || c == null) return null;
    return o + creditsMinor - debitsMinor - c;
  }

  bool get reconciles => differenceMinor == 0;
  int get mismatchedRows => rows.where((r) => r.balanceMismatch).length;
  DateTime? get from => rows.isEmpty
      ? null
      : rows.map((r) => r.date).reduce((a, b) => a.isBefore(b) ? a : b);
  DateTime? get to => rows.isEmpty
      ? null
      : rows.map((r) => r.date).reduce((a, b) => a.isAfter(b) ? a : b);
}

enum StatementProblem {
  tooLarge,
  unreadable,
  passwordRequired,
  wrongPassword,
  scanned,
  unsupportedBank,
  noTransactions,
}

class StatementException implements Exception {
  const StatementException(this.problem);
  final StatementProblem problem;

  String get message => switch (problem) {
    StatementProblem.tooLarge =>
      'That PDF is too large to import (limit 25 MB).',
    StatementProblem.unreadable => 'That file could not be read as a PDF.',
    StatementProblem.passwordRequired => 'This PDF is password protected.',
    StatementProblem.wrongPassword => 'That password did not open the PDF.',
    StatementProblem.scanned =>
      'This looks like a scanned or image-only PDF. Arthiq cannot read '
          'scanned statements. Download the text version from your bank.',
    StatementProblem.unsupportedBank =>
      'Arthiq does not recognise this statement layout yet. Supported banks: '
          'HDFC, ICICI, SBI, Axis and Kotak.',
    StatementProblem.noTransactions =>
      'No transactions could be read from this statement.',
  };

  @override
  String toString() => 'StatementException(${problem.name})';
}
