import 'dart:convert';

import '../domain/allowlists.dart';
import '../domain/currency.dart';
import '../platform/queue_api.g.dart';
import 'app_database.dart';

/// User settings. Contains no financial data.
class Settings {
  const Settings({
    required this.senders,
    required this.apps,
    this.requireRefForPaymentApps = false,
    this.onboarded = false,
    this.lockEnabled = false,
    this.backfillDone = false,
    this.reportingCurrency = kDefaultCurrency,
  });

  /// Bank sender HEADERs (no region/suffix), upper case.
  final Set<String> senders;
  final List<NotificationApp> apps;

  /// When true, payment-app notifications must also carry an account or UPI
  /// ref (the strict, spec-literal rule). Default false: "Paid ₹250 to X"
  /// notifications have neither and would otherwise be dropped.
  final bool requireRefForPaymentApps;
  final bool onboarded;
  final bool lockEnabled;
  final bool backfillDone;

  /// The preferred currency: consolidated totals and insights are shown in
  /// it. Original transaction amounts and currencies are never changed.
  final String reportingCurrency;

  static Settings defaults() => Settings(
    senders: BankSenderAllowlist.seeded().headers,
    apps: NotificationAppAllowlist.seeded().apps,
  );

  Settings copyWith({
    Set<String>? senders,
    List<NotificationApp>? apps,
    bool? requireRefForPaymentApps,
    bool? onboarded,
    bool? lockEnabled,
    bool? backfillDone,
    String? reportingCurrency,
  }) => Settings(
    senders: senders ?? this.senders,
    apps: apps ?? this.apps,
    requireRefForPaymentApps:
        requireRefForPaymentApps ?? this.requireRefForPaymentApps,
    onboarded: onboarded ?? this.onboarded,
    lockEnabled: lockEnabled ?? this.lockEnabled,
    backfillDone: backfillDone ?? this.backfillDone,
    reportingCurrency: reportingCurrency ?? this.reportingCurrency,
  );

  BankSenderAllowlist get senderAllowlist => BankSenderAllowlist(senders);
  NotificationAppAllowlist get appAllowlist => NotificationAppAllowlist(apps);

  GateConfigMessage toGateConfig() => GateConfigMessage(
    senders: senders.toList()..sort(),
    apps: [
      for (final a in apps)
        GateApp(
          packageName: a.packageName,
          kind: a.kind.name,
          enabled: a.enabled,
        ),
    ],
    requireAccountOrRefForPaymentApps: requireRefForPaymentApps,
  );
}

class SettingsRepository {
  SettingsRepository(this._db);
  final AppDatabase _db;

  Settings _decode(List<SettingRow> rows) {
    final m = {for (final r in rows) r.key: r.value};
    final d = Settings.defaults();
    List<NotificationApp> apps = d.apps;
    if (m['apps'] != null) {
      // Messaging apps were once allowed; they are no longer a capture source,
      // so any stored entry for them is dropped.
      apps = [
        for (final j in jsonDecode(m['apps']!) as List)
          if (j['k'] != 'sms')
            NotificationApp(
              packageName: j['p'] as String,
              label: j['l'] as String,
              kind: NotificationAppKind.values.byName(j['k'] as String),
              enabled: j['e'] as bool,
            ),
      ];
    }
    return Settings(
      senders: m['senders'] == null
          ? d.senders
          : {for (final s in jsonDecode(m['senders']!) as List) s as String},
      apps: apps,
      requireRefForPaymentApps: m['requireRef'] == 'true',
      onboarded: m['onboarded'] == 'true',
      lockEnabled: m['lock'] == 'true',
      backfillDone: m['backfillDone'] == 'true',
      reportingCurrency: Currency.isKnown(m['reportingCurrency'])
          ? m['reportingCurrency']!
          : kDefaultCurrency,
    );
  }

  Future<Settings> load() async =>
      _decode(await _db.select(_db.appSettings).get());

  Stream<Settings> watch() => _db.select(_db.appSettings).watch().map(_decode);

  Future<void> _put(String key, String value) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: value),
      );

  Future<void> setSenders(Set<String> senders) =>
      _put('senders', jsonEncode(senders.toList()..sort()));

  Future<void> setApps(List<NotificationApp> apps) => _put(
    'apps',
    jsonEncode([
      for (final a in apps)
        {'p': a.packageName, 'l': a.label, 'k': a.kind.name, 'e': a.enabled},
    ]),
  );

  Future<void> setRequireRef(bool v) => _put('requireRef', '$v');
  Future<void> setOnboarded(bool v) => _put('onboarded', '$v');
  Future<void> setLockEnabled(bool v) => _put('lock', '$v');
  Future<void> setBackfillDone(bool v) => _put('backfillDone', '$v');
  Future<void> setReportingCurrency(String code) =>
      _put('reportingCurrency', code);
}
