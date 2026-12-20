// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../ui/category_style.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import 'txn_editor.dart';

/// "Transaction Detail": amount, facts, and separate Edit and Delete actions.
class TxnDetailPage extends ConsumerWidget {
  const TxnDetailPage({super.key, required this.txn, this.accountName});
  final Txn txn;
  final String? accountName;

  String get _source => switch (txn.source) {
    TxnSource.manual => 'Cash entry (manual)',
    TxnSource.sms => 'Bank SMS',
    TxnSource.notification => 'Payment notification',
    _ => 'Auto-captured',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = txn;
    final isTransfer = t.type == TxnType.transfer;
    final color = switch (t.type) {
      TxnType.credit => creditColor(context),
      TxnType.debit => debitColor(context),
      TxnType.transfer => mutedGreen,
    };
    final cat = isTransfer ? Category.transfer : t.category;
    final rows = <(String, String)>[
      ('Account', accountName ?? 'Other account'),
      ('Date', formatDate(t.date)),
      ('Category', cat.name),
      ('Source', _source),
      if (t.refNo != null && t.refNo!.isNotEmpty) ('Reference', t.refNo!),
      if (t.note != null && t.note!.isNotEmpty) ('Note', t.note!),
    ];
    return Scaffold(
      appBar: AppBar(title: Text('Transaction')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
              children: [
                Container(
                  padding: EdgeInsets.symmetric(vertical: 24.h),
                  decoration: BoxDecoration(
                    color: forest,
                    borderRadius: BorderRadius.circular(28.r),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 56.w,
                        height: 56.h,
                        decoration: BoxDecoration(
                          color: cream.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        child: Icon(categoryIcon(cat), color: cream),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        t.merchant ?? (isTransfer ? 'Transfer' : 'Unknown'),
                        style: TextStyle(
                          color: cream,
                          fontWeight: FontWeight.w700,
                          fontSize: 16.sp,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        formatRupees(
                          t.type == TxnType.debit
                              ? -t.amountPaise
                              : t.amountPaise,
                          sign: t.type == TxnType.credit,
                        ),
                        style: TextStyle(
                          color: cream,
                          fontWeight: FontWeight.w800,
                          fontSize: 36.sp,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Pill(
                        isTransfer
                            ? 'Transfer · not counted'
                            : (t.type == TxnType.credit ? 'Credit' : 'Debit'),
                        bg: isTransfer
                            ? lineColor
                            : (t.type == TxnType.credit ? tealTint : redTint),
                        fg: isTransfer ? mutedGreen : color,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, r) in rows.indexed) ...[
                        if (i > 0) Divider(),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 14.h,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 96.w,
                                child: Text(
                                  r.$1,
                                  style: TextStyle(color: mutedGreen),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  r.$2,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: Key('delete-txn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: debitColor(context),
                      ),
                      icon: Icon(Icons.delete_outline),
                      label: Text('Delete'),
                      onPressed: () async {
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
                        if (ok != true || t.id == null) return;
                        await ref.read(txnRepoProvider).delete(t.id!);
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      key: Key('edit-txn'),
                      icon: Icon(Icons.edit_outlined),
                      label: Text('Edit'),
                      onPressed: () async {
                        await showTxnEditor(context, ref, existing: t);
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
