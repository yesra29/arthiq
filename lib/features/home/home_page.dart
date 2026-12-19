import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/totals.dart';
import '../../state/providers.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import '../accounts/account_form.dart';
import 'month_header.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(monthTotalsProvider);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final status = ref.watch(captureStatusProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Arthiq')),
      body: RefreshIndicator(
        onRefresh: () => ref.read(ingestionProvider.notifier).run(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const MonthHeader(),
            if (status != null &&
                !status.notificationAccessEnabled &&
                !status.smsPermissionGranted)
              _CaptureBanner(
                onTap: () =>
                    ref.read(queueApiProvider).openNotificationAccessSettings(),
              ),
            if (totals == null)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              _Hero(totals: totals),
              const SectionTitle('Accounts'),
              if (accounts.isEmpty)
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: const _IconBadge(Icons.account_balance),
                    title: const Text('Add your first account'),
                    subtitle: const Text(
                      'Payments are matched to accounts by their last digits.',
                    ),
                    trailing: const Icon(Icons.add_circle_outline),
                    onTap: () async {
                      final a = await showAccountForm(context);
                      if (a != null) {
                        await ref.read(accountRepoProvider).add(a);
                      }
                    },
                  ),
                ),
              for (final a in [
                ...accounts,
                if (totals.perAccount.containsKey(kOtherAccountId))
                  Account.other,
              ])
                _AccountCard(account: a, totals: totals.perAccount[a.id]),
              const SizedBox(height: 12),
              Text(
                'Transfers between your own accounts are not counted as income or spending.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: s.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: s.onPrimaryContainer),
    );
  }
}

class _CaptureBanner extends StatelessWidget {
  const _CaptureBanner({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Card(
      color: s.tertiaryContainer,
      child: ListTile(
        leading: Icon(Icons.notifications_off, color: s.onTertiaryContainer),
        title: Text(
          'Capture is off',
          style: TextStyle(
            color: s.onTertiaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          'Allow notification access to track payments automatically.',
          style: TextStyle(color: s.onTertiaryContainer),
        ),
        trailing: Icon(Icons.chevron_right, color: s.onTertiaryContainer),
        onTap: onTap,
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.totals});
  final MonthlyTotals totals;

  @override
  Widget build(BuildContext context) {
    const onHero = Colors.white;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [brandColor, brandDeep],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Net this month',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: onHero.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: 4),
          Text(
            formatRupees(totals.netPaise, sign: true),
            key: const Key('figure-Net'),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: onHero,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  label: 'Credited',
                  icon: Icons.south_west,
                  paise: totals.creditedPaise,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroStat(
                  label: 'Spent',
                  icon: Icons.north_east,
                  paise: totals.spentPaise,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.icon,
    required this.paise,
  });
  final String label;
  final IconData icon;
  final int paise;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            formatRupees(paise),
            key: Key('figure-$label'),
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account, required this.totals});
  final Account account;
  final AccountTotals? totals;

  @override
  Widget build(BuildContext context) {
    final inP = totals?.inPaise ?? 0, outP = totals?.outPaise ?? 0;
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _IconBadge(
                  account.isOther ? Icons.help_outline : Icons.account_balance,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(account.nickname, style: t.titleMedium),
                      if (!account.isOther)
                        Text(
                          '••${account.last4}${account.bank != null ? ' · ${account.bank}' : ''}',
                          style: t.bodySmall,
                        ),
                    ],
                  ),
                ),
                if (account.isDefaultUpi)
                  const Chip(
                    label: Text('UPI'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _Flow(
                    label: 'In',
                    paise: inP,
                    color: creditColor(context),
                  ),
                ),
                Expanded(
                  child: _Flow(
                    label: 'Out',
                    paise: outP,
                    color: debitColor(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Flow extends StatelessWidget {
  const _Flow({required this.label, required this.paise, required this.color});
  final String label;
  final int paise;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelMedium),
      Text(
        formatRupees(paise),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color),
      ),
    ],
  );
}
