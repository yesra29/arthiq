import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/data/drift_repositories.dart';
import 'package:arthiq/domain/domain.dart';
import 'package:arthiq/statement/import_service.dart';
import 'package:arthiq/statement/models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

StatementRow row(
  int day,
  String desc,
  int amount, {
  bool debit = true,
  String? ref,
}) => StatementRow(
  date: DateTime(2025, 12, day),
  description: desc,
  amountMinor: amount,
  isDebit: debit,
  ref: ref,
);

ParsedStatement stmt(List<StatementRow> rows) =>
    ParsedStatement(bankId: 'hdfc', bankName: 'HDFC Bank', rows: rows);

void main() {
  late AppDatabase db;
  late DriftTxnRepository txns;
  late DriftImportedRowRepository imported;
  late StatementImportService svc;
  late Account hdfc, sbi;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    txns = DriftTxnRepository(db);
    imported = DriftImportedRowRepository(db);
    final accounts = DriftAccountRepository(db);
    hdfc = await accounts.add(
      Account.fromNumber(id: 0, nickname: 'HDFC', accountNumber: '1234'),
    );
    sbi = await accounts.add(
      Account.fromNumber(id: 0, nickname: 'SBI', accountNumber: '5678'),
    );
    svc = StatementImportService(
      txns: txns,
      imported: imported,
      unitOfWork: DriftUnitOfWork(db),
    );
  });
  tearDown(() => db.close());

  Future<List<Txn>> all() => txns.between(DateTime(2025), DateTime(2026));

  Future<Txn> seed({
    required int day,
    int hour = 14,
    int amount = 125000,
    TxnType type = TxnType.debit,
    TxnSource source = TxnSource.sms,
    String? merchant,
    String? ref,
    int? account,
    bool edited = false,
    Category category = Category.uncategorised,
    String currency = 'INR',
  }) => txns.insert(
    Txn(
      accountId: account ?? hdfc.id,
      type: type,
      amountMinor: amount,
      currency: currency,
      date: DateTime(2025, 12, day, hour),
      merchant: merchant,
      refNo: ref,
      source: source,
      editedByUser: edited,
      category: category,
    ),
  );

  test('new rows become verified statement transactions', () async {
    final plan = await svc.plan(
      stmt([row(1, 'UPI-SWIGGY-swiggy@ybl-534012345671', 125000)]),
      account: hdfc,
      currency: 'INR',
    );
    expect(plan.toCreate, 1);
    final r = await svc.commit(plan);
    expect(r.created, 1);
    final t = (await all()).single;
    expect(t.source, TxnSource.statement);
    expect(t.verified, isTrue);
    expect(t.merchant, 'SWIGGY');
    expect(t.category, Category.food);
    expect(t.refNo, '534012345671');
    expect(t.date, DateTime(2025, 12, 1));
  });

  test('re-importing the same statement adds nothing', () async {
    final s = stmt([
      row(1, 'UPI-A-111111111111', 100000),
      row(2, 'UPI-B-222222222222', 200000),
    ]);
    await svc.commit(await svc.plan(s, account: hdfc, currency: 'INR'));
    final again = await svc.plan(s, account: hdfc, currency: 'INR');
    expect(again.alreadyImported, 2);
    final r = await svc.commit(again);
    expect(r.created + r.merged, 0);
    expect(await all(), hasLength(2));
  });

  test('two identical rows on one day stay two transactions', () async {
    final s = stmt([row(3, 'POS COFFEE', 15000), row(3, 'POS COFFEE', 15000)]);
    await svc.commit(await svc.plan(s, account: hdfc, currency: 'INR'));
    expect(await all(), hasLength(2));
    final again = await svc.plan(s, account: hdfc, currency: 'INR');
    expect(again.alreadyImported, 2);
  });

  test(
    'deleting an imported transaction lets that row be imported again',
    () async {
      final s = stmt([row(1, 'UPI-A-111111111111', 100000)]);
      await svc.commit(await svc.plan(s, account: hdfc, currency: 'INR'));
      final t = (await all()).single;
      await txns.delete(t.id!);
      final plan = await svc.plan(s, account: hdfc, currency: 'INR');
      expect(plan.toCreate, 1);
    },
  );

  group('merging into captured transactions', () {
    test('verifies the SMS transaction instead of duplicating it', () async {
      final sms = await seed(day: 1, merchant: 'Swiggy', ref: '534012345671');
      final plan = await svc.plan(
        stmt([row(1, 'UPI-SWIGGY-swiggy@ybl', 125000, ref: '534012345671')]),
        account: hdfc,
        currency: 'INR',
      );
      expect(plan.toMerge, 1);
      final r = await svc.commit(plan);
      expect(r.merged, 1);
      final t = (await all()).single;
      expect(t.id, sms.id);
      expect(t.verified, isTrue);
      expect(t.source, TxnSource.sms);
      expect(t.date, sms.date, reason: 'keeps the SMS timestamp');
    });

    test('fills only what is missing', () async {
      await seed(day: 1);
      await svc.commit(
        await svc.plan(
          stmt([row(1, 'UPI-ZOMATO-zomato@icici-534012345674', 125000)]),
          account: hdfc,
          currency: 'INR',
        ),
      );
      final t = (await all()).single;
      expect(t.merchant, 'ZOMATO');
      expect(t.refNo, '534012345674');
      expect(t.category, Category.food);
    });

    test('never overwrites what the user edited', () async {
      await seed(
        day: 1,
        merchant: 'My cafe',
        edited: true,
        category: Category.entertainment,
      );
      await svc.commit(
        await svc.plan(
          stmt([row(1, 'UPI-ZOMATO-zomato@icici', 125000)]),
          account: hdfc,
          currency: 'INR',
        ),
      );
      final t = (await all()).single;
      expect(t.merchant, 'My cafe');
      expect(t.category, Category.entertainment);
      expect(t.verified, isTrue);
    });

    test('conflicting references are different payments', () async {
      await seed(day: 1, ref: '111111111111');
      final plan = await svc.plan(
        stmt([row(1, 'UPI-X', 125000, ref: '222222222222')]),
        account: hdfc,
        currency: 'INR',
      );
      expect(plan.toMerge, 0);
      expect(plan.toCreate, 1);
    });

    test('a different currency is never merged', () async {
      await seed(day: 1, currency: 'USD');
      final plan = await svc.plan(
        stmt([row(1, 'CARD', 125000)]),
        account: hdfc,
        currency: 'INR',
      );
      expect(plan.toMerge, 0);
    });

    test('an unconfirmed currency takes the statement currency', () async {
      await seed(day: 1, currency: 'XXX');
      await svc.commit(
        await svc.plan(
          stmt([row(1, 'CARD', 125000)]),
          account: hdfc,
          currency: 'USD',
        ),
      );
      expect((await all()).single.currency, 'USD');
    });

    test('pairing is one-to-one', () async {
      await seed(day: 4, amount: 50000);
      final plan = await svc.plan(
        stmt([row(4, 'POS A', 50000), row(4, 'POS B', 50000)]),
        account: hdfc,
        currency: 'INR',
      );
      expect(plan.toMerge, 1);
      expect(plan.toCreate, 1);
    });

    test('another account\'s transaction is not a match', () async {
      await seed(day: 1, account: sbi.id);
      final plan = await svc.plan(
        stmt([row(1, 'X', 125000)]),
        account: hdfc,
        currency: 'INR',
      );
      expect(plan.toMerge, 0);
    });
  });

  group('manual transactions', () {
    test('are flagged and skipped by default', () async {
      await seed(day: 1, source: TxnSource.manual);
      final plan = await svc.plan(
        stmt([row(1, 'UPI-X', 125000)]),
        account: hdfc,
        currency: 'INR',
      );
      expect(plan.possibleDuplicates, 1);
      final r = await svc.commit(plan);
      expect(r.created, 0);
      expect(r.skipped, 1);
      expect(await all(), hasLength(1));
    });

    test('can be imported anyway', () async {
      await seed(day: 1, source: TxnSource.manual);
      final plan = await svc.plan(
        stmt([row(1, 'UPI-X', 125000)]),
        account: hdfc,
        currency: 'INR',
      );
      final r = await svc.commit(plan, addAnyway: {plan.items.single.key});
      expect(r.created, 1);
      expect(await all(), hasLength(2));
    });
  });

  group('transfers', () {
    Future<ImportPlan> debitPlan() => svc.plan(
      stmt([row(5, 'NEFT TO SELF', 300000)]),
      account: hdfc,
      currency: 'INR',
    );

    test(
      'a unique opposite leg is suggested but not linked by default',
      () async {
        await seed(
          day: 5,
          amount: 300000,
          type: TxnType.credit,
          account: sbi.id,
        );
        final plan = await debitPlan();
        expect(plan.transferSuggestions, 1);
        final r = await svc.commit(plan);
        expect(r.linkedTransfers, 0);
        expect(await all(), hasLength(2));
      },
    );

    test('links into one transfer when the user opts in', () async {
      await seed(day: 5, amount: 300000, type: TxnType.credit, account: sbi.id);
      final plan = await debitPlan();
      final r = await svc.commit(plan, linkTransfers: {plan.items.single.key});
      expect(r.linkedTransfers, 1);
      final t = (await all()).single;
      expect(t.type, TxnType.transfer);
      expect(t.accountId, hdfc.id);
      expect(t.toAccountId, sbi.id);
    });

    test('an ambiguous partner is not suggested', () async {
      for (final h in [9, 15]) {
        await seed(
          day: 5,
          hour: h,
          amount: 300000,
          type: TxnType.credit,
          account: sbi.id,
        );
      }
      expect((await debitPlan()).transferSuggestions, 0);
    });

    test('different currencies are not paired', () async {
      await seed(
        day: 5,
        amount: 300000,
        type: TxnType.credit,
        account: sbi.id,
        currency: 'USD',
      );
      expect((await debitPlan()).transferSuggestions, 0);
    });
  });

  test('a later SMS for an imported statement row merges into it', () async {
    await svc.commit(
      await svc.plan(
        stmt([row(6, 'UPI-ZOMATO-zomato@icici', 45000, ref: '534012345674')]),
        account: hdfc,
        currency: 'INR',
      ),
    );
    final before = await all();
    expect(before, hasLength(1));
    // Same payment arrives by SMS afterwards: the matcher must see it.
    final incoming = Txn(
      accountId: hdfc.id,
      type: TxnType.debit,
      amountMinor: 45000,
      date: DateTime(2025, 12, 6, 13, 30),
      refNo: '534012345674',
      source: TxnSource.sms,
    );
    expect(
      TxnMatcher.isDuplicate(
        existing: before.single,
        existingOrigin: TxnOrigin.manual,
        incoming: incoming,
        incomingOrigin: const TxnOrigin(channelKey: 'sms', isPaymentApp: false),
      ),
      isTrue,
    );
  });

  test('a failure part-way leaves nothing behind', () async {
    final failing = StatementImportService(
      txns: _FailingSecondInsert(txns),
      imported: imported,
      unitOfWork: DriftUnitOfWork(db),
    );
    final plan = await failing.plan(
      stmt([row(1, 'A', 100000), row(2, 'B', 200000)]),
      account: hdfc,
      currency: 'INR',
    );
    await expectLater(failing.commit(plan), throwsA(isA<StateError>()));
    expect(await all(), isEmpty);
    expect(
      await imported.existing([for (final i in plan.items) i.key]),
      isEmpty,
    );
  });
}

class _FailingSecondInsert implements TxnRepository {
  _FailingSecondInsert(this._inner);
  final TxnRepository _inner;
  var _n = 0;

  @override
  Future<Txn> insert(Txn txn) async {
    if (++_n == 2) throw StateError('boom');
    return _inner.insert(txn);
  }

  @override
  Future<void> update(Txn txn) => _inner.update(txn);
  @override
  Future<void> delete(int id) => _inner.delete(id);
  @override
  Future<List<Txn>> between(DateTime from, DateTime to) =>
      _inner.between(from, to);
}
