// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../ui/theme.dart';
import 'account_form.dart';

/// "Linked Accounts": every account Arthiq matches alerts against.
class LinkedAccountsPage extends ConsumerWidget {
  const LinkedAccountsPage({super.key});

  Future<String?> _ask(BuildContext context, String current) {
    final c = TextEditingController(text: current);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Rename account'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider).value ?? <Account>[];
    final repo = ref.read(accountRepoProvider);
    return Scaffold(
      appBar: AppBar(title: Text('Linked accounts')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
              children: [
                Text(
                  'Arthiq matches payment alerts to these accounts using the '
                  'last 4 digits, and treats money moved between them as '
                  'transfers, not spending.',
                  style: TextStyle(color: mutedGreen, fontSize: 13.sp),
                ),
                SizedBox(height: 12.h),
                if (accounts.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(32.w),
                    child: Center(child: Text('No accounts yet')),
                  ),
                for (final (i, a) in accounts.indexed)
                  Container(
                    margin: EdgeInsets.symmetric(vertical: 6.h),
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: i.isOdd ? tealTint : cream,
                      borderRadius: BorderRadius.circular(22.r),
                      border: Border.all(color: i.isOdd ? tealTint : lineColor),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44.w,
                          height: 44.h,
                          decoration: BoxDecoration(
                            color: i.isOdd ? cream : tealTint,
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child: Icon(Icons.account_balance, color: forest),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.nickname,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16.sp,
                                  color: inkColor,
                                ),
                              ),
                              Text(
                                '${bankChoices[a.bank] ?? a.bank ?? 'Bank'} •••• ${a.last4}',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: mutedGreen,
                                ),
                              ),
                              if (a.isDefaultUpi)
                                Padding(
                                  padding: EdgeInsets.only(top: 6.h),
                                  child: Pill(
                                    'Default for UPI',
                                    bg: sunshine,
                                    fg: forest,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (v) async {
                            switch (v) {
                              case 'upi':
                                await repo.setDefaultUpi(a.id);
                              case 'rename':
                                final n = await _ask(context, a.nickname);
                                if (n != null && n.isNotEmpty) {
                                  await repo.rename(a.id, n);
                                }
                              case 'remove':
                                await repo.remove(a.id);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'upi',
                              child: Text('Make default for UPI'),
                            ),
                            PopupMenuItem(
                              value: 'rename',
                              child: Text('Rename'),
                            ),
                            PopupMenuItem(
                              value: 'remove',
                              child: Text(
                                'Remove (transactions move to Other)',
                              ),
                            ),
                          ],
                        ),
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
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: Icon(Icons.add),
                  label: Text('Add account'),
                  onPressed: () async {
                    final a = await showAccountForm(context);
                    if (a != null) await repo.add(a);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
