import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/providers.dart';
import '../../ui/theme.dart';
import '../accounts/account_form.dart';

/// Three steps: how it works, accounts, then capture permissions. Permission
/// requests happen only after an explicit tap on the disclosure.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _step = 0;

  Future<void> _finish() async {
    await ref.read(settingsRepoProvider).setOnboarded(true);
    ref.read(ingestionProvider.notifier).run();
  }

  @override
  Widget build(BuildContext context) {
    final steps = [_intro(), _accounts(), _capture()];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: SingleChildScrollView(child: steps[_step])),
              Row(
                children: [
                  if (_step > 0)
                    TextButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  FilledButton(
                    key: const Key('onboarding-next'),
                    onPressed: _step == 2
                        ? _finish
                        : () => setState(() => _step++),
                    child: Text(_step == 2 ? 'Start' : 'Next'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _intro() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 24),
      Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [brandColor, brandDeep],
          ),
        ),
        child: const Icon(Icons.trending_up, size: 46, color: Colors.white),
      ),
      const SizedBox(height: 28),
      Text(
        'Arthiq',
        style: Theme.of(context).textTheme.displayMedium
            ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1.5),
      ),
      const SizedBox(height: 8),
      Text(
        'Your spending, tracked automatically.',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 28),
      const _Point(
        Icons.bolt,
        'Fully automatic',
        'Payment alerts become transactions. Nothing to confirm or type.',
      ),
      const _Point(
        Icons.lock_outline,
        'Private by design',
        'No account, no server, no analytics. Everything stays on this phone.',
      ),
      const _Point(
        Icons.swap_horiz,
        'Smart about transfers',
        'Moving money between your own accounts is not counted as spending.',
      ),
    ],
  );

  Widget _accounts() {
    final accounts = ref.watch(accountsProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your accounts', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text(
          'Add the bank accounts you use. Only the last 4 digits are saved; they '
          'are used to match each notification to an account.',
        ),
        const SizedBox(height: 12),
        for (final a in accounts)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.account_balance),
            title: Text(a.nickname),
            subtitle: Text(
              '••${a.last4}${a.isDefaultUpi ? ' · UPI default' : ''}',
            ),
          ),
        OutlinedButton.icon(
          key: const Key('add-account'),
          icon: const Icon(Icons.add),
          label: const Text('Add account'),
          onPressed: () async {
            final a = await showAccountForm(context);
            if (a != null) await ref.read(accountRepoProvider).add(a);
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'You can skip this and add accounts later; unmatched payments are '
          'kept under "Other account".',
          style: TextStyle(fontStyle: FontStyle.italic),
        ),
      ],
    );
  }

  Widget _capture() {
    final status = ref.watch(captureStatusProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Allow capture', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text(
          'Notification access lets Arthiq see notifications from the payment '
          'and banking apps on its allow-list (UPI apps, bank apps). Only '
          'notifications that look like a payment are kept; everything else is '
          'ignored immediately. Nothing leaves your phone.',
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('allow-notifications'),
          icon: const Icon(Icons.notifications_active),
          label: Text(
            status?.notificationAccessEnabled == true
                ? 'Notification access is on'
                : 'Allow notification access',
          ),
          onPressed: () async {
            await ref.read(queueApiProvider).openNotificationAccessSettings();
            ref.invalidate(captureStatusProvider);
          },
        ),
        if (status?.smsCaptureAvailable == true) ...[
          const SizedBox(height: 20),
          const Text(
            'SMS access lets Arthiq read bank messages. Only messages from '
            'allow-listed bank sender IDs that contain a transaction are '
            'kept. Personal messages and one-time passwords are never read '
            'or stored.',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('allow-sms'),
            icon: const Icon(Icons.sms),
            label: Text(
              status!.smsPermissionGranted
                  ? 'SMS access is on'
                  : 'Allow SMS access',
            ),
            onPressed: () async {
              await ref.read(queueApiProvider).requestSmsPermission();
              ref.invalidate(captureStatusProvider);
            },
          ),
        ],
        const SizedBox(height: 20),
        Text('Keep it running', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        const Text(
          'On Xiaomi, Oppo, Vivo, Realme, OnePlus and Samsung phones, battery '
          'savers can stop capture in the background. In system settings, set '
          'Arthiq\'s battery use to "Unrestricted" and allow auto-start. '
          'Arthiq also catches up every time you open it.',
        ),
      ],
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 22,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(body),
            ],
          ),
        ),
      ],
    ),
  );
}
