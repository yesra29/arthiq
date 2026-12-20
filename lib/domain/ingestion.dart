// Named parameters cannot be private, so fields are assigned in the initializer list.
// ignore_for_file: prefer_initializing_formals

import 'package:arthiq/parser/bank_sms_parser.dart' as parser;

import 'account_mapper.dart';
import 'allowlists.dart';
import 'category_rules.dart';
import 'dedup.dart';
import 'models.dart';
import 'repositories.dart';
import 'transfer.dart';

enum IngestionKind {
  created,
  merged,
  transferFormed,
  notATransaction,
  alreadyProcessed,

  /// Processing threw; its changes were rolled back and the event stays
  /// unprocessed so the next run retries it.
  failed,
}

/// Result of processing one RawEvent. Carries no message text.
class IngestionOutcome {
  const IngestionOutcome(this.kind, [this.txnId]);
  final IngestionKind kind;
  final int? txnId;

  @override
  String toString() => 'IngestionOutcome(${kind.name}, txnId: $txnId)';
}

/// RawEvent -> parse -> map account -> de-duplicate -> detect transfer ->
/// final Txn. Everything is saved as final: no inbox, no confirmation.
///
/// This is pure domain logic over repository interfaces. How and when it is
/// triggered (app start/resume, background worker) is not decided here.
class IngestionService {
  IngestionService({
    required AccountRepository accounts,
    required TxnRepository txns,
    required RawEventRepository rawEvents,
    required NotificationAppAllowlist apps,
    UnitOfWork unitOfWork = const NoTransaction(),
    BankDirectory? directory,
    CategoryRules? rules,
  }) : _accounts = accounts,
       _txns = txns,
       _raw = rawEvents,
       _apps = apps,
       _uow = unitOfWork,
       _directory = directory ?? BankDirectory.defaults(),
       _rules = rules ?? CategoryRules.defaults();

  final AccountRepository _accounts;
  final TxnRepository _txns;
  final RawEventRepository _raw;
  final NotificationAppAllowlist _apps;
  final UnitOfWork _uow;
  final BankDirectory _directory;
  final CategoryRules _rules;

  static const Duration _lookup = Duration(minutes: 15);

  /// Processes every unprocessed event, oldest first.
  Future<List<IngestionOutcome>> processAllUnprocessed() async {
    final events = [...await _raw.unprocessed()]
      ..sort((a, b) {
        final c = a.receivedAt.compareTo(b.receivedAt);
        return c != 0 ? c : (a.id ?? 0).compareTo(b.id ?? 0);
      });
    final out = <IngestionOutcome>[];
    for (final e in events) {
      try {
        out.add(await process(e));
      } catch (_) {
        // Rolled back by [process]. Never log the error text: it may quote
        // message content. The event stays unprocessed and is retried.
        out.add(const IngestionOutcome(IngestionKind.failed));
      }
    }
    return out;
  }

  /// Processes one event as a single unit of work: the transaction changes
  /// and the `processed` flag commit together or not at all, so replaying an
  /// event can never create a second transaction.
  Future<IngestionOutcome> process(RawEvent event) =>
      _uow.run(() => _process(event));

  Future<IngestionOutcome> _process(RawEvent event) async {
    final id = event.id;
    if (id != null) {
      final current = await _raw.byId(id);
      if (current?.processed ?? false) {
        return const IngestionOutcome(IngestionKind.alreadyProcessed);
      }
    }

    final parsed = parser.parse(event.body, sender: event.sender);
    if (parsed == null) {
      await _done(event);
      return const IngestionOutcome(IngestionKind.notATransaction);
    }

    final accounts = await _accounts.all();
    final match = AccountMapper(
      accounts: accounts,
      directory: _directory,
    ).map(last4: parsed.last4, senderHeader: event.sender);
    final origin = TxnOrigin.of(event, _apps);
    final authoritative =
        !origin.isPaymentApp &&
        (match.basis == MappingBasis.digits ||
            match.basis == MappingBasis.digitsAndBank);

    final incoming = Txn(
      accountId: match.account.id,
      type: parsed.type == parser.ParsedTxnType.credit
          ? TxnType.credit
          : TxnType.debit,
      amountMinor: parsed.amountMinor,
      currency: parsed.currency,
      date: event.receivedAt,
      category: _rules.categorise(parsed.merchant),
      merchant: parsed.merchant,
      refNo: parsed.refNo,
      source: event.source == RawEventSource.sms
          ? TxnSource.sms
          : TxnSource.notification,
      rawEventId: event.id,
    );

    final nearby = await _txns.between(
      incoming.date.subtract(_lookup),
      incoming.date.add(_lookup),
    );

    // Statement rows are dated to the day, so they are looked up by day.
    final dayStart = DateTime(
      incoming.date.year,
      incoming.date.month,
      incoming.date.day,
    );
    final statementRows =
        (await _txns.between(
          dayStart.subtract(const Duration(days: 1)),
          dayStart.add(const Duration(days: 2)),
        )).where(
          (t) =>
              t.source == TxnSource.statement &&
              !nearby.any((n) => n.id == t.id),
        );

    // 1. Same payment already captured from another source?
    for (final existing in [...nearby, ...statementRows]) {
      final existingOrigin = await _originOf(existing);
      if (!TxnMatcher.isDuplicate(
        existing: existing,
        existingOrigin: existingOrigin,
        incoming: incoming,
        incomingOrigin: origin,
      )) {
        continue;
      }
      final merged = TxnMerger.merge(
        existing: existing,
        incoming: incoming,
        incomingOrigin: origin,
        incomingAccountAuthoritative: authoritative,
        rules: _rules,
      );
      await _txns.update(merged);
      await _done(event);
      // A better account may now reveal a transfer with another leg.
      final others = nearby.where((t) => t.id != merged.id);
      final partner = TransferDetector.findPartner(merged, others);
      if (partner != null) {
        final older = _older(merged, partner);
        final newer = identical(older, merged) ? partner : merged;
        final t = TransferDetector.merge(existing: older, incoming: newer);
        await _txns.update(t);
        await _txns.delete(newer.id!);
        return IngestionOutcome(IngestionKind.transferFormed, t.id);
      }
      return IngestionOutcome(IngestionKind.merged, merged.id);
    }

    // 2. Second leg of a transfer: update the existing record, add nothing.
    final partner = TransferDetector.findPartner(incoming, nearby);
    if (partner != null) {
      final t = TransferDetector.merge(existing: partner, incoming: incoming);
      await _txns.update(t);
      await _done(event);
      return IngestionOutcome(IngestionKind.transferFormed, t.id);
    }

    // 3. A new transaction.
    final saved = await _txns.insert(incoming);
    await _done(event);
    return IngestionOutcome(IngestionKind.created, saved.id);
  }

  Txn _older(Txn a, Txn b) {
    final c = a.date.compareTo(b.date);
    if (c != 0) return c < 0 ? a : b;
    return (a.id ?? 0) <= (b.id ?? 0) ? a : b;
  }

  Future<TxnOrigin> _originOf(Txn t) async {
    final rid = t.rawEventId;
    if (rid == null) return TxnOrigin.manual;
    final e = await _raw.byId(rid);
    if (e == null) {
      return TxnOrigin(channelKey: 'unknown:$rid', isPaymentApp: false);
    }
    return TxnOrigin.of(e, _apps);
  }

  Future<void> _done(RawEvent e) async {
    if (e.id != null) await _raw.markProcessed(e.id!);
  }
}
