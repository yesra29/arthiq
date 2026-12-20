import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../domain/totals.dart';
import '../../state/providers.dart';
import '../../ui/category_style.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import '../accounts/account_form.dart';
import '../transactions/txn_editor.dart';
import 'month_header.dart';

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key, this.onOpenTransactions, this.onOpenSettings});

  final VoidCallback? onOpenTransactions;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(monthTotalsProvider);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final txns = ref.watch(monthTxnsProvider).value ?? const <Txn>[];
    final status = ref.watch(captureStatusProvider).value;
    final capturing =
        status != null &&
        (status.notificationAccessEnabled || status.smsPermissionGranted);
    final names = {
      for (final a in [...accounts, Account.other])
        a.id: a.isOther ? a.nickname : '${a.bank ?? a.nickname} ••${a.last4}',
    };

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(ingestionProvider.notifier).run(),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _Hero(
              totals: totals,
              capturing: capturing,
              onSettings: onOpenSettings,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (status != null && !capturing)
                    _CaptureBanner(
                      onTap: () => ref
                          .read(queueApiProvider)
                          .openNotificationAccessSettings(),
                    ),
                  if (totals == null)
                    const Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    SectionTitle(
                      'Accounts',
                      trailing: TextButton(
                        onPressed: onOpenSettings,
                        child: const Text('Manage'),
                      ),
                    ),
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
                    for (final (i, a) in [
                      ...accounts,
                      if (totals.perAccount.containsKey(kOtherAccountId))
                        Account.other,
                    ].indexed)
                      _AccountCard(
                        account: a,
                        totals: totals.perAccount[a.id],
                        tinted: i.isOdd,
                      ),
                    SectionTitle(
                      'Recent transactions',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => showTxnEditor(context, ref),
                            child: const Pill('+ Cash', bg: forest, fg: cream),
                          ),
                          TextButton(
                            onPressed: onOpenTransactions,
                            child: const Text('View all'),
                          ),
                        ],
                      ),
                    ),
                    if (txns.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Nothing yet. Payments appear here automatically.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      )
                    else
                      Card(
                        child: Column(
                          children: [
                            for (final t in txns.take(5))
                              TxnRow(txn: t, accountName: names[t.accountId]),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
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
          ],
        ),
      ),
    );
  }
}

/// A single transaction line, shared by Home and Transactions.
class TxnRow extends ConsumerWidget {
  const TxnRow({super.key, required this.txn, this.accountName});
  final Txn txn;
  final String? accountName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = txn;
    final scheme = Theme.of(context).colorScheme;
    final isTransfer = t.type == TxnType.transfer;
    final isCash = t.source == TxnSource.manual && t.type != TxnType.transfer;
    final cat = isTransfer ? Category.transfer : t.category;
    final color = switch (t.type) {
      TxnType.credit => creditColor(context),
      TxnType.debit => debitColor(context),
      TxnType.transfer => scheme.onSurfaceVariant,
    };
    final iconBg = isTransfer
        ? scheme.outline
        : isCash
        ? sunshine
        : t.type == TxnType.credit
        ? tealTint
        : redTint;
    final iconFg = isCash ? forest : (isTransfer ? mutedGreen : color);
    final where = isCash ? 'Cash (Manual)' : (accountName ?? '');
    final label = switch (t.type) {
      TxnType.credit => 'Credit',
      TxnType.debit => 'Debit',
      TxnType.transfer => 'Transfer',
    };
    return InkWell(
      onTap: () => showTxnEditor(context, ref, existing: t),
      child: Opacity(
        opacity: isTransfer ? 0.7 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isCash ? Icons.payments : categoryIcon(cat),
                  size: 20,
                  color: iconFg,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.merchant ?? (isTransfer ? 'Transfer' : 'Unknown'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${t.date.day} ${monthShort(t.date.month)} • $where',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatRupees(
                      t.type == TxnType.debit ? -t.amountPaise : t.amountPaise,
                      sign: t.type == TxnType.credit,
                    ),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Pill(
                    isTransfer ? 'Excluded' : label,
                    bg: isTransfer
                        ? scheme.outline
                        : t.type == TxnType.credit
                        ? tealTint
                        : redTint,
                    fg: isTransfer ? mutedGreen : color,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge(this.icon, {this.bg, this.fg});
  final IconData icon;
  final Color? bg;
  final Color? fg;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: bg ?? s.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: fg ?? s.onPrimaryContainer),
    );
  }
}

class _CaptureBanner extends StatelessWidget {
  const _CaptureBanner({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Material(
        color: sunshine,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.notifications_off, color: forest),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Capture is off',
                        style: TextStyle(
                          color: forest,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Allow notification access to track payments automatically.',
                        style: TextStyle(color: forest, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: forest),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.totals, required this.capturing, this.onSettings});
  final MonthlyTotals? totals;
  final bool capturing;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final t = totals;
    return Padding(
      padding: const EdgeInsets.only(bottom: 56),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, top + 16, 20, 96),
            decoration: const BoxDecoration(
              color: forest,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ArthiqLogo(size: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting(),
                            style: TextStyle(
                              color: cream.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                          const Text(
                            'Arthiq',
                            style: TextStyle(
                              color: cream,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Pill(
                      capturing ? 'Auto' : 'Paused',
                      bg: capturing ? sunshine : cream.withValues(alpha: 0.2),
                      fg: capturing ? forest : cream,
                      icon: capturing ? Icons.bolt : Icons.pause,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Text(
                      'Net monthly activity',
                      style: TextStyle(
                        color: cream.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Pill(
                      'Excl. transfers',
                      bg: Color(0x33FAFDF2),
                      fg: cream,
                    ),
                    const Spacer(),
                    const _MonthChip(),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  t == null ? '—' : formatRupees(t.netPaise, sign: true),
                  key: const Key('figure-Net'),
                  style: const TextStyle(
                    color: cream,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                Text(
                  'Credited minus spent • Not a bank balance',
                  style: TextStyle(
                    color: cream.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: -56,
            child: Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Credited',
                    title: 'Total Credited',
                    paise: t?.creditedPaise ?? 0,
                    bg: sunshine,
                    fg: forest,
                    icon: Icons.south_west,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'Spent',
                    title: 'Total Spent',
                    paise: t?.spentPaise ?? 0,
                    bg: cream,
                    fg: inkColor,
                    icon: Icons.north_east,
                    border: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthChip extends ConsumerWidget {
  const _MonthChip();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(selectedMonthProvider);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => pickMonth(context, ref),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: cream.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${monthShort(m.month)} ${m.year}',
              style: const TextStyle(
                color: cream,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const Icon(Icons.expand_more, size: 16, color: cream),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.title,
    required this.paise,
    required this.bg,
    required this.fg,
    required this.icon,
    this.border = false,
  });
  final String label;
  final String title;
  final int paise;
  final Color bg;
  final Color fg;
  final IconData icon;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
        border: border ? Border.all(color: lineColor) : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A132E25),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRupees(paise),
              key: Key('figure-$label'),
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w800,
                fontSize: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.totals,
    required this.tinted,
  });
  final Account account;
  final AccountTotals? totals;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final inP = totals?.inPaise ?? 0, outP = totals?.outPaise ?? 0;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tinted ? tealTint : scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tinted ? tealTint : scheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconBadge(
                account.isOther ? Icons.help_outline : Icons.account_balance,
                bg: tinted ? cream : tealTint,
                fg: forest,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.nickname,
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: inkColor,
                      ),
                    ),
                    if (!account.isOther)
                      Text(
                        '••${account.last4}${account.bank != null ? ' · ${account.bank}' : ''}',
                        style: t.bodySmall?.copyWith(color: mutedGreen),
                      ),
                  ],
                ),
              ),
              if (account.isDefaultUpi)
                const Pill('UPI', bg: sunshine, fg: forest),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Flow(
                  label: 'In',
                  paise: inP,
                  color: const Color(0xFF15803D),
                ),
              ),
              Expanded(
                child: _Flow(
                  label: 'Out',
                  paise: outP,
                  color: const Color(0xFFC2352B),
                ),
              ),
            ],
          ),
        ],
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
      Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: mutedGreen,
          fontWeight: FontWeight.w600,
        ),
      ),
      Text(
        formatRupees(paise),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ),
    ],
  );
}
