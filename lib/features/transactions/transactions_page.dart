import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
      ...(ref.watch(accountsProvider).value ?? const <Account>[]),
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
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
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
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => showTxnEditor(context, ref),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Cash'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search merchant, category, or note',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: scheme.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: scheme.outline),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => pickMonth(context, ref),
                    child: Chip(
                      backgroundColor: forest,
                      side: BorderSide.none,
                      label: Text(
                        '${monthShort(month.month)} ${month.year}',
                        style: const TextStyle(color: cream),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Filter<int>(
                    label: 'Account',
                    value: _account,
                    options: {for (final a in accounts) a.id: names[a.id]!},
                    onChanged: (v) => setState(() => _account = v),
                  ),
                  const SizedBox(width: 8),
                  _Filter<TxnType>(
                    label: 'Type',
                    value: _type,
                    options: const {
                      TxnType.debit: 'Spent',
                      TxnType.credit: 'Received',
                      TxnType.transfer: 'Transfer',
                    },
                    onChanged: (v) => setState(() => _type = v),
                  ),
                  const SizedBox(width: 8),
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
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) =>
                    const Center(child: Text('Could not load transactions')),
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
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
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
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      for (final e in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _dayLabel(e.key),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                _dayTotal(e.value),
                                style: TextStyle(
                                  fontSize: 12,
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
    var net = 0;
    for (final t in ts) {
      if (t.excludedByStatement) continue;
      if (t.type == TxnType.credit) net += t.amountPaise;
      if (t.type == TxnType.debit) net -= t.amountPaise;
    }
    return formatRupees(net, sign: true);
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
        avatar: const Icon(Icons.arrow_drop_down),
      ),
    );
  }
}
