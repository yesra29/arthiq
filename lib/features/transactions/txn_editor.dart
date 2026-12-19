import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../ui/format.dart';
import 'categories.dart';

/// Opens the editor for [existing], or a blank manual entry when null.
Future<void> showTxnEditor(
  BuildContext context,
  WidgetRef ref, {
  Txn? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _TxnEditor(existing: existing),
    ),
  );
}

class _TxnEditor extends ConsumerStatefulWidget {
  const _TxnEditor({this.existing});
  final Txn? existing;

  @override
  ConsumerState<_TxnEditor> createState() => _TxnEditorState();
}

class _TxnEditorState extends ConsumerState<_TxnEditor> {
  late TxnType _type = widget.existing?.type ?? TxnType.debit;
  late int _accountId = widget.existing?.accountId ?? kOtherAccountId;
  late Category _category = widget.existing?.category ?? Category.uncategorised;
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  late final _amount = TextEditingController(
    text: widget.existing == null
        ? ''
        : (widget.existing!.amountPaise / 100).toStringAsFixed(2),
  );
  late final _merchant = TextEditingController(
    text: widget.existing?.merchant ?? '',
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _merchant.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final paise = parseRupeesToPaise(_amount.text);
    if (paise == null || paise <= 0) {
      setState(() => _error = 'Enter a valid amount');
      return;
    }
    final repo = ref.read(txnRepoProvider);
    final merchant = _merchant.text.trim();
    final note = _note.text.trim();
    final e = widget.existing;
    if (e == null) {
      await repo.insert(
        Txn(
          accountId: _accountId,
          type: _type,
          amountPaise: paise,
          date: _date,
          category: _category,
          merchant: merchant.isEmpty ? null : merchant,
          note: note.isEmpty ? null : note,
          source: TxnSource.manual,
          editedByUser: true,
        ),
      );
    } else {
      await repo.update(
        Txn(
          id: e.id,
          accountId: _accountId,
          toAccountId: e.toAccountId,
          type: _type,
          amountPaise: paise,
          date: _date,
          category: _category,
          merchant: merchant.isEmpty ? null : merchant,
          note: note.isEmpty ? null : note,
          refNo: e.refNo,
          editedByUser: true,
          source: e.source,
          verified: e.verified,
          excludedByStatement: e.excludedByStatement,
          rawEventId: e.rawEventId,
        ),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete transaction?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(txnRepoProvider).delete(widget.existing!.id!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final accounts = [
      ...(ref.watch(accountsProvider).value ?? const <Account>[]),
      Account.other,
    ];
    final isTransfer = _type == TxnType.transfer;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.existing == null ? 'Add transaction' : 'Edit transaction',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          SegmentedButton<TxnType>(
            segments: const [
              ButtonSegment(value: TxnType.debit, label: Text('Spent')),
              ButtonSegment(value: TxnType.credit, label: Text('Received')),
              ButtonSegment(value: TxnType.transfer, label: Text('Transfer')),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('amount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('merchant'),
            controller: _merchant,
            decoration: const InputDecoration(labelText: 'Merchant / person'),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: accounts.any((a) => a.id == _accountId)
                ? _accountId
                : kOtherAccountId,
            decoration: const InputDecoration(labelText: 'Account'),
            items: [
              for (final a in accounts)
                DropdownMenuItem(
                  value: a.id,
                  child: Text(
                    a.isOther ? a.nickname : '${a.nickname} ••${a.last4}',
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _accountId = v ?? _accountId),
          ),
          if (!isTransfer) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<Category>(
              initialValue: allCategories.contains(_category)
                  ? _category
                  : Category.uncategorised,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in allCategories)
                  DropdownMenuItem(value: c, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
          ],
          const SizedBox(height: 8),
          TextField(
            controller: _note,
            decoration: const InputDecoration(labelText: 'Note'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(formatDate(_date)),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2015),
                lastDate: DateTime.now().add(const Duration(days: 1)),
              );
              if (d != null) {
                setState(
                  () => _date = DateTime(
                    d.year,
                    d.month,
                    d.day,
                    _date.hour,
                    _date.minute,
                  ),
                );
              }
            },
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.existing != null)
                TextButton(onPressed: _delete, child: const Text('Delete')),
              const Spacer(),
              FilledButton(
                key: const Key('save-txn'),
                onPressed: _save,
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
