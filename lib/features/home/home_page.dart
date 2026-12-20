// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
import '../../domain/exchange.dart';
import '../../domain/models.dart';
import '../../domain/totals.dart';
import '../../state/providers.dart';
import '../../ui/category_style.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import '../accounts/account_form.dart';
import '../consent/capture_disclosure.dart';
import '../accounts/accounts_page.dart';
import '../transactions/txn_detail_page.dart';
import '../transactions/txn_editor.dart';
import 'month_header.dart';

/// Greeting for the phone's local time.
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 12) return 'Good morning';
  if (h >= 12 && h < 17) return 'Good afternoon';
  if (h >= 17 && h < 21) return 'Good evening';
  return 'Good night';
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key, this.onOpenTransactions, this.onOpenSettings});

  final VoidCallback? onOpenTransactions;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(monthTotalsProvider);
    final accounts = ref.watch(accountsProvider).value ?? <Account>[];
    final txns = ref.watch(monthTxnsProvider).value ?? <Txn>[];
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
              padding: EdgeInsets.fromLTRB(16.w, 0.h, 16.w, 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (status != null && !capturing)
                    _CaptureBanner(
                      onTap: () => enableNotificationAccess(context, ref),
                    ),
                  if (totals == null)
                    Padding(
                      padding: EdgeInsets.all(48.w),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    SectionTitle(
                      'Accounts',
                      trailing: TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => LinkedAccountsPage(),
                          ),
                        ),
                        child: Text('Manage'),
                      ),
                    ),
                    if (accounts.isEmpty)
                      Card(
                        child: ListTile(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 8.h,
                          ),
                          leading: const _IconBadge(Icons.account_balance),
                          title: Text('Add your first account'),
                          subtitle: Text(
                            'Payments are matched to accounts by their last digits.',
                          ),
                          trailing: Icon(Icons.add_circle_outline),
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
                            borderRadius: BorderRadius.circular(999.r),
                            onTap: () => showTxnEditor(context, ref),
                            child: Pill('+ Cash', bg: forest, fg: cream),
                          ),
                          TextButton(
                            onPressed: onOpenTransactions,
                            child: Text('View all'),
                          ),
                        ],
                      ),
                    ),
                    if (txns.isEmpty)
                      Padding(
                        padding: EdgeInsets.all(20.w),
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
                    SizedBox(height: 16.h),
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
    final reporting = ref.watch(reportingCurrencyProvider);
    final converted = t.currency == reporting || t.currencyUnconfirmed
        ? null
        : Conversions.inReporting(t, reporting);
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => TxnDetailPage(txn: t, accountName: accountName),
        ),
      ),
      child: Opacity(
        opacity: isTransfer ? 0.7 : 1,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.h,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  isCash ? Icons.payments : categoryIcon(cat),
                  size: 20.r,
                  color: iconFg,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.merchant ?? (isTransfer ? 'Transfer' : 'Unknown'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      '${t.date.day} ${monthShort(t.date.month)} • $where',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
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
                    formatMoney(
                      t.type == TxnType.debit ? -t.amountMinor : t.amountMinor,
                      t.currency,
                      sign: t.type == TxnType.credit,
                    ),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 15.sp,
                    ),
                  ),
                  if (converted != null)
                    Text(
                      '≈ ${formatMoney(converted, reporting)}',
                      style: TextStyle(fontSize: 11.sp, color: mutedGreen),
                    ),
                  SizedBox(height: 4.h),
                  Pill(
                    t.currencyUnconfirmed
                        ? 'Confirm currency'
                        : isTransfer
                        ? 'Excluded'
                        : label,
                    bg: t.currencyUnconfirmed
                        ? sunshine
                        : isTransfer
                        ? scheme.outline
                        : t.type == TxnType.credit
                        ? tealTint
                        : redTint,
                    fg: t.currencyUnconfirmed
                        ? forest
                        : isTransfer
                        ? mutedGreen
                        : color,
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
      width: 44.w,
      height: 44.h,
      decoration: BoxDecoration(
        color: bg ?? s.primaryContainer,
        borderRadius: BorderRadius.circular(14.r),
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
      padding: EdgeInsets.only(top: 16.h),
      child: Material(
        color: sunshine,
        borderRadius: BorderRadius.circular(20.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(20.r),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Row(
              children: [
                Icon(Icons.notifications_off, color: forest),
                SizedBox(width: 12.w),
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
                        style: TextStyle(color: forest, fontSize: 12.sp),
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
      padding: EdgeInsets.only(bottom: 56.h),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20.w, top + 16, 20.w, 96.h),
            decoration: BoxDecoration(
              color: forest,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(36.r),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ArthiqLogo(size: 40.r),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greetingFor(DateTime.now()),
                            style: TextStyle(
                              color: cream,
                              fontWeight: FontWeight.w800,
                              fontSize: 20.sp,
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
                SizedBox(height: 22.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8.w,
                        runSpacing: 4.h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Net monthly activity',
                            style: TextStyle(
                              color: cream.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Pill(
                            'Excl. transfers',
                            bg: Color(0x33FAFDF2),
                            fg: cream,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    const _MonthChip(),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  t == null
                      ? '—'
                      : formatMoney(t.netMinor, t.reporting, sign: true),
                  key: Key('figure-Net'),
                  style: TextStyle(
                    color: cream,
                    fontSize: 40.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                Text(
                  'Credited minus spent • Not a bank balance',
                  style: TextStyle(
                    color: cream.withValues(alpha: 0.65),
                    fontSize: 12.sp,
                  ),
                ),
                if (t != null && t.isPartial)
                  Padding(
                    padding: EdgeInsets.only(top: 4.h),
                    child: Text(
                      key: Key('partial-note'),
                      _partialNote(t),
                      style: TextStyle(color: sunshine, fontSize: 12.sp),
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
                    minor: t?.creditedMinor ?? 0,
                    currency: t?.reporting ?? kDefaultCurrency,
                    bg: sunshine,
                    fg: forest,
                    icon: Icons.south_west,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _StatCard(
                    label: 'Spent',
                    title: 'Total Spent',
                    minor: t?.spentMinor ?? 0,
                    currency: t?.reporting ?? kDefaultCurrency,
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
      borderRadius: BorderRadius.circular(999.r),
      onTap: () => pickMonth(context, ref),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: cream.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(999.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${monthShort(m.month)} ${m.year}',
              style: TextStyle(
                color: cream,
                fontWeight: FontWeight.w700,
                fontSize: 12.sp,
              ),
            ),
            Icon(Icons.expand_more, size: 16.r, color: cream),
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
    required this.minor,
    required this.currency,
    required this.bg,
    required this.fg,
    required this.icon,
    this.border = false,
  });
  final String label;
  final String title;
  final int minor;
  final String currency;
  final Color bg;
  final Color fg;
  final IconData icon;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24.r),
        border: border ? Border.all(color: lineColor) : null,
        boxShadow: [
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
              Icon(icon, size: 16.r, color: fg),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMoney(minor, currency),
              key: Key('figure-$label'),
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w800,
                fontSize: 24.sp,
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
    final currencies = totals == null || totals!.byCurrency.isEmpty
        ? [account.currency]
        : totals!.currencies(first: account.currency);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: EdgeInsets.symmetric(vertical: 6.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: tinted ? tealTint : scheme.surface,
        borderRadius: BorderRadius.circular(22.r),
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
              SizedBox(width: 12.w),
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
              if (account.isDefaultUpi) Pill('UPI', bg: sunshine, fg: forest),
            ],
          ),
          SizedBox(height: 14.h),
          for (final c in currencies)
            Padding(
              padding: EdgeInsets.only(bottom: 6.h),
              child: Row(
                children: [
                  Expanded(
                    child: _Flow(
                      label: 'In',
                      minor: totals?.of(c).inMinor ?? 0,
                      currency: c,
                      color: Color(0xFF15803D),
                    ),
                  ),
                  Expanded(
                    child: _Flow(
                      label: 'Out',
                      minor: totals?.of(c).outMinor ?? 0,
                      currency: c,
                      color: Color(0xFFC2352B),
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

class _Flow extends StatelessWidget {
  const _Flow({
    required this.label,
    required this.minor,
    required this.currency,
    required this.color,
  });
  final String label;
  final int minor;
  final String currency;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: 12.sp,
          color: mutedGreen,
          fontWeight: FontWeight.w600,
        ),
      ),
      Text(
        formatMoney(minor, currency),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 16.sp,
        ),
      ),
    ],
  );
}

/// Explains what the consolidated figures leave out.
String _partialNote(MonthlyTotals t) {
  final parts = <String>[];
  if (t.unconverted.isNotEmpty) {
    final codes = (t.unconverted.keys.toList()..sort()).join(', ');
    parts.add('no exchange rate for $codes');
  }
  if (t.unconfirmed > 0) {
    parts.add('${t.unconfirmed} with unconfirmed currency');
  }
  return 'Excludes transactions with ${parts.join(' and ')}';
}
