import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';
import '../data/conversion_service.dart';
import '../data/drift_repositories.dart';
import '../data/ingestion_pipeline.dart';
import '../data/settings_repository.dart';
import '../domain/allowlists.dart';
import '../domain/currency.dart';
import '../domain/exchange.dart';
import '../domain/models.dart';
import '../domain/totals.dart';
import '../platform/queue_api.g.dart';
import '../statement/import_service.dart';
import '../statement/pdf_reader.dart';

/// Overridden in `main` (and in tests) with the real database / queue.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);
final queueApiProvider = Provider<QueueHostApi>(
  (ref) => throw UnimplementedError('queueApiProvider must be overridden'),
);

/// Reads statement PDFs in memory. Overridden with a fake in widget tests.
final statementReaderProvider = Provider<StatementTextReader>(
  (ref) => PdfrxStatementReader(),
);
final statementImportServiceProvider = Provider(
  (ref) => StatementImportService(
    txns: ref.watch(txnRepoProvider),
    imported: DriftImportedRowRepository(ref.watch(databaseProvider)),
    unitOfWork: DriftUnitOfWork(ref.watch(databaseProvider)),
  ),
);

final accountRepoProvider = Provider(
  (ref) => DriftAccountRepository(ref.watch(databaseProvider)),
);
final txnRepoProvider = Provider(
  (ref) => DriftTxnRepository(ref.watch(databaseProvider)),
);
final settingsRepoProvider = Provider(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final exchangeRateRepoProvider = Provider(
  (ref) => DriftExchangeRateRepository(ref.watch(databaseProvider)),
);
final conversionServiceProvider = Provider(
  (ref) => ConversionService(ref.watch(databaseProvider)),
);

/// Manually entered exchange rates, newest first.
final exchangeRatesProvider = StreamProvider<List<ExchangeRate>>(
  (ref) => ref.watch(exchangeRateRepoProvider).watch(),
);

/// Real accounts only (the synthetic Other account is not included).
final accountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepoProvider).watch(),
);

final settingsProvider = StreamProvider<Settings>(
  (ref) => ref.watch(settingsRepoProvider).watch(),
);

/// The preferred currency that consolidated figures are shown in.
final reportingCurrencyProvider = Provider<String>(
  (ref) =>
      ref.watch(settingsProvider).value?.reportingCurrency ?? kDefaultCurrency,
);

/// Pushes the gate configuration to Kotlin whenever settings change.
final gateSyncProvider = Provider<void>((ref) {
  final settings = ref.watch(settingsProvider).value;
  if (settings == null) return;
  final api = ref.read(queueApiProvider);
  () async {
    try {
      await api.setGateConfig(settings.toGateConfig());
    } catch (_) {
      // Native side unavailable (tests, desktop). Capture keeps its defaults.
    }
  }();
});

class MonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final n = DateTime.now();
    return DateTime(n.year, n.month);
  }

  void previous() => state = DateTime(state.year, state.month - 1);
  void next() => state = DateTime(state.year, state.month + 1);
  void set(DateTime d) => state = DateTime(d.year, d.month);
}

final selectedMonthProvider = NotifierProvider<MonthNotifier, DateTime>(
  MonthNotifier.new,
);

DateTime _monthEnd(DateTime m) =>
    DateTime(m.year, m.month + 1).subtract(const Duration(milliseconds: 1));

/// Transactions of the selected month, newest first.
final monthTxnsProvider = StreamProvider<List<Txn>>((ref) {
  final m = ref.watch(selectedMonthProvider);
  return ref
      .watch(txnRepoProvider)
      .watchBetween(DateTime(m.year, m.month), _monthEnd(m));
});

final monthTotalsProvider = Provider<MonthlyTotals?>((ref) {
  final txns = ref.watch(monthTxnsProvider).value;
  final accounts = ref.watch(accountsProvider).value;
  if (txns == null || accounts == null) return null;
  final m = ref.watch(selectedMonthProvider);
  return TotalsCalculator.forMonth(
    txns,
    year: m.year,
    month: m.month,
    accounts: accounts,
    reporting: ref.watch(reportingCurrencyProvider),
  );
});

/// The last six months up to and including the selected one (for insights).
final trendTxnsProvider = StreamProvider<List<Txn>>((ref) {
  final m = ref.watch(selectedMonthProvider);
  return ref
      .watch(txnRepoProvider)
      .watchBetween(DateTime(m.year, m.month - 5), _monthEnd(m));
});

final captureStatusProvider = FutureProvider.autoDispose<CaptureStatus>(
  (ref) => ref.watch(queueApiProvider).captureStatus(),
);

/// Runs the full pipeline: native queue -> Drift -> transactions.
class IngestionController extends Notifier<int> {
  @override
  int build() => 0;

  Future<void> run() async {
    final r = await runIngestion(
      ref.read(databaseProvider),
      ref.read(queueApiProvider),
      apps: ref.read(settingsProvider).value?.appAllowlist,
    );
    state += r.outcomes.length;
    ref.invalidate(captureStatusProvider);
    ref.invalidate(installedAppsProvider);
  }
}

final ingestionProvider = NotifierProvider<IngestionController, int>(
  IngestionController.new,
);

/// Allow-listed packages that are actually installed on this device. Custom
/// apps the user added by package name are always included.
final installedAppsProvider = FutureProvider.autoDispose<Set<String>>((
  ref,
) async {
  final settings = await ref.watch(settingsProvider.future);
  final seeded = NotificationAppAllowlist.seeded().apps
      .map((a) => a.packageName)
      .toSet();
  final all = settings.apps.map((a) => a.packageName).toList();
  List<String> installed;
  try {
    installed = await ref.read(queueApiProvider).installedPackages(all);
  } catch (_) {
    installed = all; // native side unavailable: show everything
  }
  return {...installed, ...all.where((p) => !seeded.contains(p))};
});
