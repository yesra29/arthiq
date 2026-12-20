// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/allowlists.dart';
import '../../domain/currency.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../ui/theme.dart';
import '../accounts/account_form.dart';
import '../consent/capture_disclosure.dart';
import '../currency/currency_picker.dart';
import '../currency/exchange_rates_page.dart';
import '../statement/statement_import_page.dart';
import '../lock/lock_gate.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    final accounts = ref.watch(accountsProvider).value ?? <Account>[];
    final status = ref.watch(captureStatusProvider).value;
    final installed = ref.watch(installedAppsProvider).value;
    final repo = ref.read(settingsRepoProvider);
    final api = ref.read(queueApiProvider);
    if (settings == null) return Scaffold();
    final shownApps = [
      for (final a in settings.apps)
        if (installed != null && installed.contains(a.packageName)) a,
    ];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('Settings')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 0.h, 16.w, 32.h),
        children: [
          SectionTitle('Accounts & Capture'),
          _Group([
            for (final a in accounts)
              ListTile(
                leading: Icon(Icons.account_balance),
                title: Text(a.nickname),
                subtitle: Text(
                  '••${a.last4} · ${a.currency}'
                  '${a.isDefaultUpi ? ' · Default for UPI' : ''}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (v) async {
                    final r = ref.read(accountRepoProvider);
                    switch (v) {
                      case 'upi':
                        await r.setDefaultUpi(a.id);
                      case 'rename':
                        final name = await _ask(
                          context,
                          'Rename account',
                          a.nickname,
                        );
                        if (name != null && name.isNotEmpty) {
                          await r.rename(a.id, name);
                        }
                      case 'remove':
                        await r.remove(a.id);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'upi',
                      child: Text('Make default for UPI'),
                    ),
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove (transactions move to Other)'),
                    ),
                  ],
                ),
              ),
            ListTile(
              leading: Icon(Icons.add_circle_outline, color: scheme.primary),
              title: Text('Add account'),
              onTap: () async {
                final a = await showAccountForm(context);
                if (a != null) {
                  await ref.read(accountRepoProvider).add(a);
                }
              },
            ),
          ]),
          SectionTitle('Currency'),
          _Group([
            ListTile(
              key: Key('preferred-currency'),
              leading: Icon(Icons.currency_exchange),
              title: Text('Preferred currency'),
              subtitle: Text(
                '${settings.reportingCurrency} · '
                '${Currency.find(settings.reportingCurrency)?.name ?? ''}. '
                'Totals and insights are shown in it; original amounts are '
                'never changed.',
              ),
              onTap: () async {
                final c = await pickCurrency(
                  context,
                  selected: settings.reportingCurrency,
                  only: (c) => c.code != kUnknownCurrency,
                  title: 'Preferred currency',
                );
                if (c == null) return;
                await repo.setReportingCurrency(c);
                await ref.read(conversionServiceProvider).apply(c);
              },
            ),
            ListTile(
              key: Key('exchange-rates'),
              leading: Icon(Icons.swap_horiz),
              title: Text('Exchange rates'),
              subtitle: Text(
                'Enter rates by hand to convert foreign transactions. Nothing '
                'is looked up online.',
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => ExchangeRatesPage()),
              ),
            ),
          ]),
          SectionTitle('Statements'),
          _Group([
            ListTile(
              key: Key('import-statement'),
              leading: Icon(Icons.upload_file),
              title: Text('Import bank statement (PDF)'),
              subtitle: Text(
                'Read on this device. Nothing is uploaded or kept.',
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => StatementImportPage()),
              ),
            ),
          ]),
          SectionTitle('Capture sources'),
          _Group([
            ListTile(
              leading: _StatusDot(status?.notificationAccessEnabled == true),
              title: Text('Notification access'),
              subtitle: Text(
                status?.notificationAccessEnabled == true
                    ? 'On. Payment notifications are captured.'
                    : 'Off. Tap to turn it on.',
              ),
              onTap: () => enableNotificationAccess(context, ref),
            ),
            if (status?.smsCaptureAvailable == true) ...[
              ListTile(
                leading: _StatusDot(status!.smsPermissionGranted),
                title: Text('SMS capture'),
                subtitle: Text(
                  status.smsPermissionGranted
                      ? 'On. Only bank-sender transaction messages are kept.'
                      : 'Off. Tap to allow reading bank SMS.',
                ),
                onTap: status.smsPermissionGranted
                    ? null
                    : () => enableSmsCapture(context, ref),
              ),
              if (status.smsPermissionGranted)
                ListTile(
                  leading: Icon(Icons.history),
                  title: Text('Import last 3 months of bank SMS'),
                  subtitle: Text(
                    settings.backfillDone
                        ? 'Done'
                        : 'Same sender and content filters apply',
                  ),
                  onTap: () async {
                    final since = DateTime.now().subtract(Duration(days: 92));
                    final n = await api.backfillSms(
                      since.millisecondsSinceEpoch,
                    );
                    await repo.setBackfillDone(true);
                    await ref.read(ingestionProvider.notifier).run();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Queued $n messages')),
                      );
                    }
                  },
                ),
            ],
            ListTile(
              leading: Icon(Icons.hourglass_empty),
              title: Text('Waiting to process'),
              trailing: Text('${status?.pending ?? 0}'),
            ),
            SwitchListTile(
              title: Text('Strict payment-app filter'),
              subtitle: Text(
                'Require an account number or UPI reference in payment-app '
                'notifications. Off captures more, such as "Paid ₹250 to X".',
              ),
              value: settings.requireRefForPaymentApps,
              onChanged: repo.setRequireRef,
            ),
          ]),
          SectionTitle('Apps on this phone'),
          _Group([
            if (installed != null && shownApps.isEmpty)
              ListTile(
                title: Text('No supported payment or banking apps found'),
                subtitle: Text('Add one below by its package name.'),
              ),
            for (final app in shownApps)
              SwitchListTile(
                secondary: Icon(Icons.apps),
                title: Text(app.label),
                subtitle: Text(_describe(app)),
                value: app.enabled,
                onChanged: (v) => repo.setApps([
                  for (final x in settings.apps)
                    x.packageName == app.packageName
                        ? x.copyWith(enabled: v)
                        : x,
                ]),
              ),
            ListTile(
              leading: Icon(Icons.add_circle_outline, color: scheme.primary),
              title: Text('Add an app by package name'),
              onTap: () async {
                final pkg = await _ask(context, 'Package name', '');
                if (pkg == null || pkg.trim().isEmpty) return;
                final p = pkg.trim();
                if (settings.apps.any((a) => a.packageName == p)) return;
                await repo.setApps([
                  ...settings.apps,
                  NotificationApp(
                    packageName: p,
                    label: p,
                    kind: NotificationAppKind.payment,
                  ),
                ]);
              },
            ),
          ]),
          SectionTitle('Bank SMS senders'),
          _Group([
            ExpansionTile(
              shape: Border(),
              collapsedShape: Border(),
              leading: Icon(Icons.sms_outlined),
              title: Text('${settings.senders.length} bank senders recognised'),
              subtitle: Text(
                'Only messages from these sender IDs are considered',
              ),
              childrenPadding: EdgeInsets.fromLTRB(16.w, 0.h, 16.w, 12.h),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in (settings.senders.toList()..sort()))
                        InputChip(
                          label: Text(s),
                          onDeleted: () =>
                              repo.setSenders({...settings.senders}..remove(s)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            ListTile(
              leading: Icon(Icons.add_circle_outline, color: scheme.primary),
              title: Text('Add a sender header'),
              subtitle: Text('The part between the dashes, e.g. HDFCBK'),
              onTap: () async {
                final h = await _ask(context, 'Sender header', '');
                final v = h?.trim().toUpperCase();
                if (v == null || !RegExp(r'^[A-Z0-9]{3,9}$').hasMatch(v)) {
                  return;
                }
                await repo.setSenders({...settings.senders, v});
              },
            ),
          ]),
          SectionTitle('Security & Appearance'),
          _Group([
            SwitchListTile(
              secondary: Icon(Icons.lock_outline),
              title: Text('App lock'),
              subtitle: Text(
                'Ask for your phone\'s fingerprint, face or screen lock on open',
              ),
              value: settings.lockEnabled,
              onChanged: (on) => _toggleLock(context, ref, on),
            ),
            ListTile(
              leading: Icon(Icons.shield_outlined),
              title: Text('Everything stays on this phone'),
              subtitle: Text(
                'No account, no server, no analytics. Message text is never '
                'logged and OTPs are never stored.',
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.children);
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );
}

class _StatusDot extends StatelessWidget {
  const _StatusDot(this.on);
  final bool on;
  @override
  Widget build(BuildContext context) => Icon(
    on ? Icons.check_circle : Icons.error_outline,
    color: on ? creditColor(context) : Theme.of(context).colorScheme.error,
  );
}

Future<String?> _ask(BuildContext context, String title, String initial) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, autofocus: true),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text),
          child: Text('OK'),
        ),
      ],
    ),
  );
}

String _describe(NotificationApp app) {
  final seeded = NotificationAppAllowlist.seeded().apps.any(
    (a) => a.packageName == app.packageName,
  );
  if (!seeded) return 'Added by you · ${app.packageName}';
  return switch (app.kind) {
    NotificationAppKind.payment => 'Payment app · reads payment notifications',
    NotificationAppKind.bank => 'Bank app · reads transaction notifications',
  };
}

Future<void> _toggleLock(BuildContext context, WidgetRef ref, bool on) async {
  final repo = ref.read(settingsRepoProvider);
  if (!on) {
    await repo.setLockEnabled(false);
    return;
  }
  final auth = ref.read(authenticatorProvider);
  if (!await auth.isAvailable()) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.lock_outline),
        title: Text('Set up a screen lock first'),
        content: Text(
          'App lock uses your phone\'s own screen lock. Your phone has no PIN, '
          'pattern, password or fingerprint set up yet. Add one in Android '
          'Settings > Security, then turn App lock on here.',
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text('OK')),
        ],
      ),
    );
    return;
  }
  // Confirm it works before turning it on, so the user can never lock
  // themselves out.
  if (await auth.authenticate()) await repo.setLockEnabled(true);
}
