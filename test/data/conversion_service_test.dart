import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/data/conversion_service.dart';
import 'package:arthiq/data/drift_repositories.dart';
import 'package:arthiq/domain/domain.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stores conversions once and keeps them when rates change', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db
        .into(db.txns)
        .insert(
          TxnsCompanion.insert(
            accountId: 1,
            type: 'debit',
            amountMinor: 2500,
            date: DateTime(2025, 12, 5).millisecondsSinceEpoch,
            category: 'other',
            source: 'sms',
          ),
        );
    await (db.update(db.txns))
        .write(const TxnsCompanion(currency: Value('USD')));
    final rates = DriftExchangeRateRepository(db);
    final svc = ConversionService(db);

    expect(await svc.apply('INR'), 0, reason: 'no rate yet');

    await rates.save(
      ExchangeRate(
        base: 'USD',
        quote: 'INR',
        rateE8: parseRateE8('84')!,
        date: DateTime(2025, 12, 1),
      ),
    );
    expect(await svc.apply('INR'), 1);
    var row = await db.select(db.txns).getSingle();
    expect(row.fxAmountMinor, 210000);
    expect(row.fxCurrency, 'INR');

    await rates.save(
      ExchangeRate(
        base: 'USD',
        quote: 'INR',
        rateE8: parseRateE8('90')!,
        date: DateTime(2025, 12, 2),
      ),
    );
    expect(await svc.apply('INR'), 0);
    row = await db.select(db.txns).getSingle();
    expect(row.fxAmountMinor, 210000);
  });
}
