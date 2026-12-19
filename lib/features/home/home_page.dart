import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/totals.dart';
import '../../state/providers.dart';
import '../../ui/format.dart';
import '../accounts/account_form.dart';
import 'month_header.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(monthTotalsProvider);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Arthiq')),
      body: RefreshIndicator(
        onRefresh: () => ref.read(ingestionProvider.notifier).run(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const MonthHeader(),
            const SizedBox(height: 8),
            if (totals == null)
              const Center(child: CircularProgressIndicator())
            else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _Figure(
                            'Credited',
                            totals.creditedPaise,
                            Colors.green.shade700,
                          ),
                          _Figure('Spent', totals.spentPaise, scheme.error),
                        ],
                      ),
                      const Divider(height: 24),
                      _Figure(
                        'Net',
                        totals.netPaise,
                        scheme.primary,
                        big: true,
                        sign: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (accounts.isEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.account_balance),
                    title: const Text('Add your first account'),
                    subtitle: const Text(
                      'Transactions are matched to accounts by their last digits.',
                    ),
                    onTap: () async {
                      final a = await showAccountForm(context);
                      if (a != null) await ref.read(accountRepoProvider).add(a);
                    },
                  ),
                ),
              for (final a in [
                ...accounts,
                if (totals.perAccount.containsKey(kOtherAccountId))
                  Account.other,
              ])
                _AccountCard(account: a, totals: totals.perAccount[a.id]),
              const SizedBox(height: 8),
              Text(
                'Transfers between your own accounts are not counted as income or spending.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(
    this.label,
    this.paise,
    this.color, {
    this.big = false,
    this.sign = false,
  });
  final String label;
  final int paise;
  final Color color;
  final bool big;
  final bool sign;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final w = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.labelMedium),
        Text(
          formatRupees(paise, sign: sign),
          key: Key('figure-$label'),
          style: (big ? t.headlineMedium : t.titleLarge)?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
    return big
        ? SizedBox(width: double.infinity, child: w)
        : Expanded(child: w);
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account, required this.totals});
  final Account account;
  final AccountTotals? totals;

  @override
  Widget build(BuildContext context) {
    final inP = totals?.inPaise ?? 0, outP = totals?.outPaise ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    account.isOther
                        ? account.nickname
                        : '${account.nickname}  ••${account.last4}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (account.isDefaultUpi)
                  const Chip(
                    label: Text('UPI default'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'In  ${formatRupees(inP)}',
                    style: TextStyle(color: Colors.green.shade700),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Out  ${formatRupees(outP)}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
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
