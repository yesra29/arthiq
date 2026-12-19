import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/allowlists.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../ui/theme.dart';
import '../accounts/account_form.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final status = ref.watch(captureStatusProvider).value;
    final installed = ref.watch(installedAppsProvider).value;
    final repo = ref.read(settingsRepoProvider);
    final api = ref.read(queueApiProvider);
    if (settings == null) return const Scaffold();
    final shownApps = [
      for (final a in settings.apps)
        if (installed != null && installed.contains(a.packageName)) a,
    ];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const SectionTitle('Accounts'),
          _Group([
            for (final a in accounts)
              ListTile(
                leading: const Icon(Icons.account_balance),
                title: Text(a.nickname),
                subtitle: Text(
                  '••${a.last4}${a.isDefaultUpi ? ' · Default for UPI' : ''}',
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
                  itemBuilder: (_) => const [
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
              title: const Text('Add account'),
              onTap: () async {
                final a = await showAccountForm(context);
                if (a != null) {
                  await ref.read(accountRepoProvider).add(a);
                }
              },
            ),
          ]),
          const SectionTitle('Capture'),
          _Group([
            ListTile(
              leading: _StatusDot(status?.notificationAccessEnabled == true),
              title: const Text('Notification access'),
              subtitle: Text(
                status?.notificationAccessEnabled == true
                    ? 'On. Payment notifications are captured.'
                    : 'Off. Tap to turn it on.',
              ),
              onTap: () => api.openNotificationAccessSettings(),
            ),
            if (status?.smsCaptureAvailable == true) ...[
              ListTile(
                leading: _StatusDot(status!.smsPermissionGranted),
                title: const Text('SMS capture'),
                subtitle: Text(
                  status.smsPermissionGranted
                      ? 'On. Only bank-sender transaction messages are kept.'
                      : 'Off. Tap to allow reading bank SMS.',
                ),
                onTap: status.smsPermissionGranted
                    ? null
                    : () async {
                        await api.requestSmsPermission();
                        ref.invalidate(captureStatusProvider);
                      },
              ),
              if (status.smsPermissionGranted)
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Import last 3 months of bank SMS'),
                  subtitle: Text(
                    settings.backfillDone
                        ? 'Done'
                        : 'Same sender and content filters apply',
                  ),
                  onTap: () async {
                    final since = DateTime.now().subtract(
                      const Duration(days: 92),
                    );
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
              leading: const Icon(Icons.hourglass_empty),
              title: const Text('Waiting to process'),
              trailing: Text('${status?.pending ?? 0}'),
            ),
            SwitchListTile(
              title: const Text('Strict payment-app filter'),
              subtitle: const Text(
                'Require an account number or UPI reference in payment-app '
                'notifications. Off captures more, such as "Paid ₹250 to X".',
              ),
              value: settings.requireRefForPaymentApps,
              onChanged: repo.setRequireRef,
            ),
          ]),
          const SectionTitle('Apps on this phone'),
          _Group([
            if (installed != null && shownApps.isEmpty)
              const ListTile(
                title: Text('No supported payment or banking apps found'),
                subtitle: Text('Add one below by its package name.'),
              ),
            for (final app in shownApps)
              SwitchListTile(
                secondary: const Icon(Icons.apps),
                title: Text(app.label),
                subtitle: Text(app.packageName),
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
              title: const Text('Add an app by package name'),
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
          const SectionTitle('Bank SMS senders'),
          _Group([
            Padding(
              padding: const EdgeInsets.all(14),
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
            ListTile(
              leading: Icon(Icons.add_circle_outline, color: scheme.primary),
              title: const Text('Add a sender header'),
              subtitle: const Text('The part between the dashes, e.g. HDFCBK'),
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
          const SectionTitle('Privacy'),
          _Group([
            SwitchListTile(
              secondary: const Icon(Icons.lock_outline),
              title: const Text('App lock'),
              subtitle: const Text('Fingerprint, face or screen lock on open'),
              value: settings.lockEnabled,
              onChanged: repo.setLockEnabled,
            ),
            const ListTile(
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
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
