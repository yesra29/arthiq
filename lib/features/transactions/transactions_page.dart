import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../ui/category_style.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import '../home/month_header.dart';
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

  @override
  Widget build(BuildContext context) {
    final accounts = [
      ...(ref.watch(accountsProvider).value ?? const <Account>[]),
      Account.other,
    ];
    final names = {
      for (final a in accounts)
        a.id: a.isOther ? a.nickname : '${a.nickname} ••${a.last4}',
    };
    final txns = ref.watch(monthTxnsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add transaction',
        onPressed: () => showTxnEditor(context, ref),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          const MonthHeader(),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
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
                          (_category == null || t.category == _category),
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
                final rows = <Object>[];
                DateTime? day;
                for (final t in list) {
                  final d = DateTime(t.date.year, t.date.month, t.date.day);
                  if (day != d) {
                    day = d;
                    rows.add(d);
                  }
                  rows.add(t);
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final r = rows[i];
                    if (r is DateTime) {
                      return SectionTitle(formatDate(r));
                    }
                    final t = r as Txn;
                    final color = switch (t.type) {
                      TxnType.credit => creditColor(context),
                      TxnType.debit => debitColor(context),
                      TxnType.transfer => scheme.outline,
                    };
                    final cat = t.type == TxnType.transfer
                        ? Category.transfer
                        : t.category;
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: categoryColor(cat)
                              .withValues(alpha: 0.14),
                          child: Icon(
                            categoryIcon(cat),
                            color: categoryColor(cat),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          t.merchant ??
                              (t.type == TxnType.transfer
                                  ? 'Transfer'
                                  : 'Unknown'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${names[t.accountId] ?? ''}'
                          '${t.type == TxnType.transfer ? '' : ' · ${t.category.name}'}',
                        ),
                        trailing: Text(
                          formatRupees(
                            t.type == TxnType.debit
                                ? -t.amountPaise
                                : t.amountPaise,
                            sign: t.type == TxnType.credit,
                          ),
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        onTap: () => showTxnEditor(context, ref, existing: t),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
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
