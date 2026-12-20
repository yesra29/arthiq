// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/providers.dart';
import '../../ui/format.dart';

Future<void> pickMonth(BuildContext context, WidgetRef ref) async {
  final m = ref.read(selectedMonthProvider);
  final now = DateTime.now();
  final picked = await showDatePicker(
    context: context,
    initialDate: m,
    firstDate: DateTime(2015),
    lastDate: DateTime(now.year, now.month + 1, 0),
    helpText: 'Pick any day in the month',
  );
  if (picked != null) ref.read(selectedMonthProvider.notifier).set(picked);
}

/// Month picker shared by Transactions and Insights.
class MonthHeader extends ConsumerWidget {
  const MonthHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(selectedMonthProvider);
    final now = DateTime.now();
    final atCurrent = m.year == now.year && m.month == now.month;
    final notifier = ref.read(selectedMonthProvider.notifier);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Previous month',
          icon: Icon(Icons.chevron_left),
          onPressed: notifier.previous,
        ),
        TextButton(
          onPressed: () => pickMonth(context, ref),
          child: Text(
            monthLabel(m),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          icon: Icon(Icons.chevron_right),
          onPressed: atCurrent ? null : notifier.next,
        ),
      ],
    );
  }
}
