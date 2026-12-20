import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/data/drift_repositories.dart';
import 'package:arthiq/data/settings_repository.dart';
import 'package:arthiq/domain/models.dart';
import 'package:arthiq/features/insights/insights_page.dart';
import 'package:arthiq/ui/format.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('settings default, persist and round-trip', () async {
    final repo = SettingsRepository(db);
    final d = await repo.load();
    expect(d.onboarded, isFalse);
    expect(d.requireRefForPaymentApps, isFalse);
    expect(d.senders, isNotEmpty);
    await repo.setOnboarded(true);
    await repo.setRequireRef(true);
    await repo.setSenders({'HDFCBK', 'MYBANK'});
    final s = await repo.load();
    expect(s.onboarded && s.requireRefForPaymentApps, isTrue);
    expect(s.senders, {'HDFCBK', 'MYBANK'});
    final cfg = s.toGateConfig();
    expect(cfg.senders, ['HDFCBK', 'MYBANK']);
    expect(cfg.requireAccountOrRefForPaymentApps, isTrue);
  });

  test('stored messaging-app entries are dropped on load', () async {
    final repo = SettingsRepository(db);
    await db
        .into(db.appSettings)
        .insert(
          AppSettingsCompanion.insert(
            key: 'apps',
            value:
                '[{"p":"com.google.android.apps.messaging","l":"Google Messages","k":"sms","e":true},'
                '{"p":"com.phonepe.app","l":"PhonePe","k":"payment","e":true}]',
          ),
        );
    final s = await repo.load();
    expect(s.apps.map((a) => a.packageName), ['com.phonepe.app']);
  });

  test('removing an account keeps its transactions under Other', () async {
    final accounts = DriftAccountRepository(db);
    final a = await accounts.add(
      Account.fromNumber(id: 0, nickname: 'A', accountNumber: '1111'),
    );
    final b = await accounts.add(
      Account.fromNumber(id: 0, nickname: 'B', accountNumber: '2222'),
    );
    final txns = DriftTxnRepository(db);
    final now = DateTime(2026, 3, 10);
    await txns.insert(
      Txn(
        accountId: a.id,
        type: TxnType.debit,
        amountMinor: 100,
        date: now,
        source: TxnSource.manual,
      ),
    );
    await txns.insert(
      Txn(
        accountId: b.id,
        toAccountId: a.id,
        type: TxnType.transfer,
        amountMinor: 200,
        date: now,
        source: TxnSource.manual,
      ),
    );
    await accounts.remove(a.id);
    expect((await accounts.all()).map((x) => x.nickname), [
      Account.other.nickname,
      'B',
    ]);
    final all = await txns.between(DateTime(2026), DateTime(2027));
    expect(all.length, 2);
    expect(
      all.firstWhere((t) => t.type == TxnType.debit).accountId,
      kOtherAccountId,
    );
    expect(
      all.firstWhere((t) => t.type == TxnType.transfer).toAccountId,
      isNull,
    );
  });

  test('rupee formatting and parsing', () {
    expect(formatMoney(12345678, 'INR'), '₹1,23,456.78');
    expect(formatMoney(25000, 'INR'), '₹250');
    expect(formatMoney(-5050, 'INR'), '-₹50.50');
    expect(formatMoney(100, 'INR', sign: true), '+₹1');
    expect(parseMoneyInput('1,250.5', 'INR'), 125050);
    expect(parseMoneyInput('abc', 'INR'), isNull);
    expect(parseMoneyInput('10.123', 'INR'), isNull);
  });

  test('insights count only debits, by category and merchant', () {
    final m = DateTime(2026, 3);
    Txn t(TxnType ty, int p, DateTime d, {Category? c, String? mer}) => Txn(
      accountId: 0,
      type: ty,
      amountMinor: p,
      date: d,
      category: c ?? Category.uncategorised,
      merchant: mer,
      source: TxnSource.manual,
    );
    final ins = Insights([
      t(TxnType.debit, 100, DateTime(2026, 3, 5), c: Category.food, mer: 'Z'),
      t(TxnType.debit, 300, DateTime(2026, 3, 6), c: Category.food, mer: 'Z'),
      t(TxnType.credit, 999, DateTime(2026, 3, 7)),
      t(TxnType.debit, 50, DateTime(2026, 2, 7), c: Category.travel),
    ], m);
    expect(ins.byCategory, {'Food': 400});
    expect(ins.topMerchants().single.value, 400);
    expect(ins.trend[2026 * 12 + 2], 50);
    expect(ins.trend[2026 * 12 + 3], 400);
  });
}
