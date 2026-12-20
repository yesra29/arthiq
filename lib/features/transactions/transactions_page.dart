// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import '../home/month_header.dart';
import '../home/home_page.dart' show TxnRow;
import 'categories.dart';
import 'txn_editor.dart';

class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({super.key});

  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  int? _account;
  TxnType? _type;
  Category? _category;
  String _query = '';

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(d).inDays;
    final base = '${d.day} ${monthShort(d.month)}';
    if (diff == 0) return 'Today, $base';
    if (diff == 1) return 'Yesterday, $base';
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final accounts = [
      ...(ref.watch(accountsProvider).value ?? <Account>[]),
      Account.other,
    ];
    final names = {
      for (final a in accounts)
        a.id: a.isOther ? a.nickname : '${a.bank ?? a.nickname} ••${a.last4}',
    };
    final txns = ref.watch(monthTxnsProvider);
    final month = ref.watch(selectedMonthProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 16.w, 12.h),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Transactions',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Auto-captured & cash entries',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => showTxnEditor(context, ref),
                    style: FilledButton.styleFrom(
                      minimumSize: Size(0, 40),
                      padding: EdgeInsets.symmetric(horizontal: 14.w),
                    ),
                    icon: Icon(Icons.add, size: 18.r),
                    label: Text('Cash'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: TextField(
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search merchant, category, or note',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 14.h),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999.r),
                    borderSide: BorderSide(color: scheme.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999.r),
                    borderSide: BorderSide(color: scheme.outline),
                  ),
                ),
              ),
            ),
            SizedBox(height: 10.h),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(999.r),
                    onTap: () => pickMonth(context, ref),
                    child: Chip(
                      backgroundColor: forest,
                      side: BorderSide.none,
                      label: Text(
                        '${monthShort(month.month)} ${month.year}',
                        style: TextStyle(color: cream),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  _Filter<int>(
                    label: 'Account',
                    value: _account,
                    options: {for (final a in accounts) a.id: names[a.id]!},
                    onChanged: (v) => setState(() => _account = v),
                  ),
                  SizedBox(width: 8.w),
                  _Filter<TxnType>(
                    label: 'Type',
                    value: _type,
                    options: {
                      TxnType.debit: 'Spent',
                      TxnType.credit: 'Received',
                      TxnType.transfer: 'Transfer',
                    },
                    onChanged: (v) => setState(() => _type = v),
                  ),
                  SizedBox(width: 8.w),
                  _Filter<Category>(
                    label: 'Category',
                    value: _category,
                    options: {for (final c in allCategories) c: c.name},
                    onChanged: (v) => setState(() => _category = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: txns.when(
                loading: () => Center(child: CircularProgressIndicator()),
                error: (_, _) =>
                    Center(child: Text('Could not load transactions')),
                data: (all) {
                  final list = all
                      .where(
                        (t) =>
                            (_account == null || t.accountId == _account) &&
                            (_type == null || t.type == _type) &&
                            (_category == null || t.category == _category) &&
                            (_query.isEmpty ||
                                (t.merchant ?? '').toLowerCase().contains(
                                  _query,
                                ) ||
                                t.category.name.toLowerCase().contains(
                                  _query,
                                ) ||
                                (t.note ?? '').toLowerCase().contains(_query)),
                      )
                      .toList();
                  if (list.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.w),
                        child: Text(
                          'No transactions here. They appear automatically as '
                          'payment notifications arrive.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  final groups = <DateTime, List<Txn>>{};
                  for (final t in list) {
                    final d = DateTime(t.date.year, t.date.month, t.date.day);
                    (groups[d] ??= []).add(t);
                  }
                  return ListView(
                    padding: EdgeInsets.fromLTRB(16.w, 0.h, 16.w, 24.h),
                    children: [
                      for (final e in groups.entries) ...[
                        Padding(
                          padding: EdgeInsets.fromLTRB(4.w, 18.h, 4.w, 8.h),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _dayLabel(e.key),
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              Text(
                                _dayTotal(e.value),
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Card(
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (final t in e.value)
                                TxnRow(txn: t, accountName: names[t.accountId]),
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Net of the day, ignoring transfers and statement-excluded rows.
  String _dayTotal(List<Txn> ts) {
    // One net per currency: different currencies are never added together.
    final net = <String, int>{};
    for (final t in ts) {
      if (t.excludedByStatement) continue;
      if (t.type == TxnType.credit) {
        net[t.currency] = (net[t.currency] ?? 0) + t.amountMinor;
      }
      if (t.type == TxnType.debit) {
        net[t.currency] = (net[t.currency] ?? 0) - t.amountMinor;
      }
    }
    if (net.isEmpty) return formatMoney(0, kDefaultCurrency, sign: true);
    final codes = net.keys.toList()..sort();
    return [for (final c in codes) formatMoney(net[c]!, c, sign: true)]
        .join(' · ');
  }
}

class _Filter<T> extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String label;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T?>(
      onSelected: onChanged,
      itemBuilder: (_) => [
        PopupMenuItem<T?>(
          value: null,
          child: Text('All ${label.toLowerCase()}s'),
        ),
        for (final e in options.entries)
          PopupMenuItem<T?>(value: e.key, child: Text(e.value)),
      ],
      child: Chip(
        label: Text(value == null ? label : options[value] ?? label),
        avatar: Icon(Icons.arrow_drop_down),
      ),
    );
  }
}
