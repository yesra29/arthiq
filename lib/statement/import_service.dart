// Named parameters cannot be private, so fields are assigned in the initializer list.
// ignore_for_file: prefer_initializing_formals

import '../domain/category_rules.dart';
import '../domain/currency.dart';
import '../domain/dedup.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import '../domain/transfer.dart';
import 'models.dart';

/// What the import will do with one statement row.
enum RowAction {
  /// A new transaction.
  create,

  /// The row describes a payment already captured from SMS or a notification:
  /// that transaction is marked verified instead of adding a second one.
  merge,

  /// This statement row was imported before.
  alreadyImported,

  /// A manual transaction looks like the same payment. Skipped unless the
  /// user chooses to add it anyway.
  possibleManualDuplicate,
}

class PlannedRow {
  PlannedRow({
    required this.row,
    required this.key,
    required this.action,
    this.match,
    this.transferPartner,
  });

  final StatementRow row;

  /// One-way hash identifying this row for idempotent re-import.
  final String key;
  final RowAction action;

  /// The existing transaction a merge or manual duplicate refers to.
  final Txn? match;

  /// For a created row: an own-account transaction on the same day that may be
  /// the other leg of a transfer. Linked only when the user asks.
  final Txn? transferPartner;
}

class ImportPlan {
  ImportPlan({
    required this.account,
    required this.currency,
    required this.items,
  });

  final Account account;
  final String currency;
  final List<PlannedRow> items;

  int count(RowAction a) => items.where((i) => i.action == a).length;
  int get toCreate => count(RowAction.create);
  int get toMerge => count(RowAction.merge);
  int get alreadyImported => count(RowAction.alreadyImported);
  int get possibleDuplicates => count(RowAction.possibleManualDuplicate);
  int get transferSuggestions =>
      items.where((i) => i.transferPartner != null).length;
}

class ImportResult {
  const ImportResult({
    required this.created,
    required this.merged,
    required this.linkedTransfers,
    required this.skipped,
  });
  final int created, merged, linkedTransfers, skipped;
}

/// Imports a parsed statement through the same repositories and rules as live
/// capture: no parallel store, and user edits are never overwritten.
class StatementImportService {
  StatementImportService({
    required TxnRepository txns,
    required ImportedRowRepository imported,
    UnitOfWork unitOfWork = const NoTransaction(),
    CategoryRules? rules,
  }) : _txns = txns,
       _imported = imported,
       _uow = unitOfWork,
       _rules = rules ?? CategoryRules.defaults();

  final TxnRepository _txns;
  final ImportedRowRepository _imported;
  final UnitOfWork _uow;
  final CategoryRules _rules;

  /// Works out what an import would do. Writes nothing.
  Future<ImportPlan> plan(
    ParsedStatement statement, {
    required Account account,
    required String currency,
  }) async {
    final keys = _keys(statement.rows, account, currency);
    final seen = await _imported.existing(keys);
    final used = <int>{};
    final items = <PlannedRow>[];

    for (var i = 0; i < statement.rows.length; i++) {
      final row = statement.rows[i];
      final key = keys[i];
      if (seen.contains(key)) {
        items.add(
          PlannedRow(row: row, key: key, action: RowAction.alreadyImported),
        );
        continue;
      }
      final day = DateTime(row.date.year, row.date.month, row.date.day);
      final nearby = await _txns.between(
        day.subtract(const Duration(days: 1)),
        day.add(const Duration(days: 2)).subtract(const Duration(seconds: 1)),
      );
      final captured = _best(
        row,
        account,
        currency,
        nearby.where((t) => _isCapture(t) && !used.contains(t.id)),
      );
      if (captured != null) {
        used.add(captured.id!);
        items.add(
          PlannedRow(
            row: row,
            key: key,
            action: RowAction.merge,
            match: captured,
          ),
        );
        continue;
      }
      final manual = _best(
        row,
        account,
        currency,
        nearby.where(
          (t) => t.source == TxnSource.manual && !used.contains(t.id),
        ),
      );
      if (manual != null) {
        used.add(manual.id!);
        items.add(
          PlannedRow(
            row: row,
            key: key,
            action: RowAction.possibleManualDuplicate,
            match: manual,
          ),
        );
        continue;
      }
      items.add(
        PlannedRow(
          row: row,
          key: key,
          action: RowAction.create,
          transferPartner: _transferPartner(row, account, currency, nearby),
        ),
      );
    }
    return ImportPlan(account: account, currency: currency, items: items);
  }

  /// Applies [plan] as one all-or-nothing unit. [addAnyway] lists the keys of
  /// possible manual duplicates the user chose to import; [linkTransfers]
  /// lists the keys of rows to fold into a transfer with their suggested
  /// partner.
  Future<ImportResult> commit(
    ImportPlan plan, {
    Set<String> addAnyway = const {},
    Set<String> linkTransfers = const {},
  }) => _uow.run(() async {
    var created = 0, merged = 0, linked = 0, skipped = 0;
    // Rows already imported are re-checked inside the unit of work so two
    // taps cannot import twice.
    final seen = await _imported.existing([for (final i in plan.items) i.key]);
    for (final item in plan.items) {
      if (seen.contains(item.key) || item.action == RowAction.alreadyImported) {
        skipped++;
        continue;
      }
      switch (item.action) {
        case RowAction.alreadyImported:
          skipped++;
        case RowAction.merge:
          final existing = item.match!;
          await _txns.update(_mergeInto(existing, item.row, plan.currency));
          await _imported.add(item.key, existing.id);
          merged++;
        case RowAction.possibleManualDuplicate:
          if (!addAnyway.contains(item.key)) {
            skipped++;
            continue;
          }
          final saved = await _txns.insert(_newTxn(item.row, plan));
          await _imported.add(item.key, saved.id);
          created++;
        case RowAction.create:
          final txn = _newTxn(item.row, plan);
          final partner = item.transferPartner;
          if (partner != null && linkTransfers.contains(item.key)) {
            final t = TransferDetector.merge(existing: partner, incoming: txn);
            await _txns.update(t);
            await _imported.add(item.key, partner.id);
            linked++;
          } else {
            final saved = await _txns.insert(txn);
            await _imported.add(item.key, saved.id);
            created++;
          }
      }
    }
    return ImportResult(
      created: created,
      merged: merged,
      linkedTransfers: linked,
      skipped: skipped,
    );
  });

  // -- matching ---------------------------------------------------------

  static bool _isCapture(Txn t) =>
      t.source == TxnSource.sms || t.source == TxnSource.notification;

  /// The single best candidate for [row], scored; null when none qualifies.
  Txn? _best(
    StatementRow row,
    Account account,
    String currency,
    Iterable<Txn> pool,
  ) {
    Txn? best;
    var bestScore = 0;
    final ref = _refOf(row);
    for (final t in pool) {
      final score = _score(row, ref, t, account, currency);
      if (score > bestScore) {
        best = t;
        bestScore = score;
      }
    }
    return best;
  }

  int _score(
    StatementRow row,
    String? ref,
    Txn t,
    Account account,
    String currency,
  ) {
    if (t.amountMinor != row.amountMinor) return 0;
    if (!currenciesCompatible(t.currency, currency)) return 0;
    if (t.type == TxnType.transfer) {
      // A transfer record stands for both legs.
      final leg = row.isDebit ? t.accountId : t.toAccountId;
      if (leg != account.id) return 0;
    } else {
      if ((t.type == TxnType.debit) != row.isDebit) return 0;
      if (t.accountId != account.id && t.accountId != kOtherAccountId) {
        return 0;
      }
    }
    var score = 10;
    final tr = t.refNo;
    if (ref != null && tr != null) {
      if (ref != tr) return 0; // conflicting references: different payments
      score += 100;
    }
    if (t.accountId == account.id) score += 20;
    if (_overlap(row.description, t.merchant) > 0) score += 10;
    // Prefer the same day.
    if (DateTime(t.date.year, t.date.month, t.date.day) ==
        DateTime(row.date.year, row.date.month, row.date.day)) {
      score += 5;
    }
    return score;
  }

  static int _overlap(String description, String? merchant) {
    if (merchant == null) return 0;
    final a = _tokens(description), b = _tokens(merchant);
    return a.intersection(b).length;
  }

  static Set<String> _tokens(String s) => s
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((t) => t.length >= 3)
      .toSet();

  Txn? _transferPartner(
    StatementRow row,
    Account account,
    String currency,
    List<Txn> nearby,
  ) {
    final incoming = _newTxnFor(row, account.id, currency);
    final sameDay = nearby.where(
      (t) =>
          t.date.year == row.date.year &&
          t.date.month == row.date.month &&
          t.date.day == row.date.day &&
          t.source != TxnSource.manual &&
          t.accountId != account.id &&
          t.accountId != kOtherAccountId &&
          t.type != TxnType.transfer &&
          t.type != incoming.type &&
          t.amountMinor == incoming.amountMinor &&
          t.currency == currency &&
          !t.currencyUnconfirmed &&
          !t.excludedByStatement &&
          _refsAgree(t.refNo, incoming.refNo),
    );
    final list = sameDay.toList();
    // Only a unique candidate is offered.
    return list.length == 1 ? list.single : null;
  }

  static bool _refsAgree(String? a, String? b) =>
      a == null || b == null || a == b;

  // -- building ---------------------------------------------------------

  Txn _newTxn(StatementRow row, ImportPlan plan) =>
      _newTxnFor(row, plan.account.id, plan.currency);

  Txn _newTxnFor(StatementRow row, int accountId, String currency) {
    final merchant = merchantOf(row.description);
    return Txn(
      accountId: accountId,
      type: row.isDebit ? TxnType.debit : TxnType.credit,
      amountMinor: row.amountMinor,
      currency: currency,
      date: DateTime(row.date.year, row.date.month, row.date.day),
      category: _rules.categorise(
        row.description.isEmpty ? merchant : row.description,
      ),
      merchant: merchant,
      refNo: _refOf(row),
      source: TxnSource.statement,
      verified: true,
    );
  }

  /// Marks an existing capture verified and fills only what it lacks. The
  /// original timestamp, account and category are kept, and a transaction the
  /// user edited changes in no way except becoming verified.
  Txn _mergeInto(Txn existing, StatementRow row, String currency) {
    if (existing.editedByUser) return existing.copyWith(verified: true);
    final resolved =
        existing.currencyUnconfirmed && currency != kUnknownCurrency;
    final merchant = existing.merchant ?? merchantOf(row.description);
    var category = existing.category;
    if (category == Category.uncategorised) {
      category = _rules.categorise(merchant ?? row.description);
    }
    return existing.copyWith(
      verified: true,
      refNo: existing.refNo ?? _refOf(row),
      merchant: merchant,
      category: category,
      currency: resolved ? currency : existing.currency,
      clearFx: resolved,
    );
  }

  // -- keys -------------------------------------------------------------

  /// One key per row: a 64-bit FNV-1a hash of its own fields plus how many
  /// identical rows came before it, so two real identical payments on one
  /// day stay distinct but a re-import maps to the same keys.
  List<String> _keys(
    List<StatementRow> rows,
    Account account,
    String currency,
  ) {
    final counts = <String, int>{};
    return [
      for (final r in rows)
        () {
          final base =
              '${account.last4}|${r.date.year}-${r.date.month}-${r.date.day}|'
              '${r.signedMinor}|$currency|${_norm(r.description)}|${_refOf(r) ?? ''}';
          final n = counts.update(base, (v) => v + 1, ifAbsent: () => 0);
          return _fnv64('$base|#$n');
        }(),
    ];
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  static String _fnv64(String s) {
    var h = BigInt.parse('cbf29ce484222325', radix: 16);
    final prime = BigInt.parse('100000001b3', radix: 16);
    final mask = (BigInt.one << 64) - BigInt.one;
    for (final c in s.codeUnits) {
      h = ((h ^ BigInt.from(c)) * prime) & mask;
    }
    return h.toRadixString(16).padLeft(16, '0');
  }
}

/// The payment reference of a statement row: the printed reference column, or
/// a 12-digit UPI reference found in the description. All-zero placeholders
/// are ignored.
String? _refOf(StatementRow row) {
  String? clean(String? s) {
    final t = s?.replaceAll(RegExp(r'\s+'), '');
    if (t == null || t.length < 6) return null;
    if (RegExp(r'^0+$').hasMatch(t)) return null;
    return t;
  }

  return clean(row.ref) ??
      clean(
        RegExp(r'(?<!\d)\d{12}(?!\d)').firstMatch(row.description)?.group(0),
      );
}

/// A short merchant name from a statement narration such as
/// `UPI-SWIGGY-swiggy@ybl-HDFC0000001-534012345671`.
String? merchantOf(String description) {
  final parts = description
      .split(RegExp(r'[-/]'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();
  const channel = {
    'upi',
    'imps',
    'neft',
    'rtgs',
    'pos',
    'ach',
    'nach',
    'atm',
    'wdl',
    'bil',
    'mmt',
    'inf',
    'cr',
    'dr',
    'ib',
    'ecom',
    'int.pd',
  };
  for (final p in parts) {
    final words = p.toLowerCase().split(RegExp(r'\s+'));
    if (words.every(channel.contains)) continue;
    if (!RegExp(r'[A-Za-z]{3}').hasMatch(p)) continue;
    if (p.contains('@')) continue;
    return p.length > 40 ? p.substring(0, 40) : p;
  }
  return null;
}
