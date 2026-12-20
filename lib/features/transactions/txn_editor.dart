// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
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
  late String _currency =
      widget.existing?.currency ?? ref.read(reportingCurrencyProvider);
  late final _amount = TextEditingController(
    text: widget.existing == null
        ? ''
        : minorToInput(widget.existing!.amountMinor, widget.existing!.currency),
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
    final paise = parseMoneyInput(_amount.text, _currency);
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
          amountMinor: paise,
          currency: _currency,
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
          amountMinor: paise,
          currency: _currency,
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
    // An edit drops any stored conversion; it is recomputed from the rates.
    await ref.read(conversionServiceProvider).apply();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete transaction?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Delete'),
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
      ...(ref.watch(accountsProvider).value ?? <Account>[]),
      Account.other,
    ];
    final isTransfer = _type == TxnType.transfer;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16.w, 0.h, 16.w, 16.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.existing == null
                ? 'Add cash transaction'
                : 'Edit transaction',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SizedBox(height: 12.h),
          SegmentedButton<TxnType>(
            segments: [
              ButtonSegment(value: TxnType.debit, label: Text('Spent')),
              ButtonSegment(value: TxnType.credit, label: Text('Received')),
              ButtonSegment(value: TxnType.transfer, label: Text('Transfer')),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          SizedBox(height: 12.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 120.w,
                child: DropdownButtonFormField<String>(
                  key: Key('currency'),
                  isExpanded: true,
                  initialValue: _currency,
                  decoration: InputDecoration(labelText: 'Currency'),
                  items: [
                    if (_currency == kUnknownCurrency)
                      DropdownMenuItem(
                        value: kUnknownCurrency,
                        child: Text('Not set'),
                      ),
                    for (final c in Currency.all)
                      DropdownMenuItem(value: c.code, child: Text(c.code)),
                  ],
                  onChanged: (v) => setState(() => _currency = v ?? _currency),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: TextField(
                  key: Key('amount'),
                  controller: _amount,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    prefixText: '${Currency.find(_currency)?.symbol ?? ''} ',
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          TextField(
            key: Key('merchant'),
            controller: _merchant,
            decoration: InputDecoration(labelText: 'Merchant / person'),
          ),
          SizedBox(height: 8.h),
          DropdownButtonFormField<int>(
            initialValue: accounts.any((a) => a.id == _accountId)
                ? _accountId
                : kOtherAccountId,
            decoration: InputDecoration(labelText: 'Account'),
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
            SizedBox(height: 8.h),
            DropdownButtonFormField<Category>(
              initialValue: allCategories.contains(_category)
                  ? _category
                  : Category.uncategorised,
              decoration: InputDecoration(labelText: 'Category'),
              items: [
                for (final c in allCategories)
                  DropdownMenuItem(value: c, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
          ],
          SizedBox(height: 8.h),
          TextField(
            controller: _note,
            decoration: InputDecoration(labelText: 'Note'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(formatDate(_date)),
            trailing: Icon(Icons.calendar_today),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2015),
                lastDate: DateTime.now().add(Duration(days: 1)),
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
          SizedBox(height: 8.h),
          Row(
            children: [
              if (widget.existing != null)
                TextButton(onPressed: _delete, child: Text('Delete')),
              Spacer(),
              FilledButton(
                key: Key('save-txn'),
                onPressed: _save,
                child: Text(
                  widget.existing == null ? 'Save Transaction' : 'Save changes',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
