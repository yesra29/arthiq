import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../ui/format.dart';
import '../home/month_header.dart';

/// Pure aggregation, kept apart from widgets so it can be tested.
class Insights {
  Insights(Iterable<Txn> txns, DateTime month) {
    for (final t in txns) {
      if (t.excludedByStatement || t.type != TxnType.debit) continue;
      final inMonth = t.date.year == month.year && t.date.month == month.month;
      final key = t.date.year * 12 + t.date.month;
      trend[key] = (trend[key] ?? 0) + t.amountPaise;
      if (!inMonth) continue;
      byCategory[t.category.name] =
          (byCategory[t.category.name] ?? 0) + t.amountPaise;
      final m = t.merchant?.trim();
      if (m != null && m.isNotEmpty) {
        byMerchant[m] = (byMerchant[m] ?? 0) + t.amountPaise;
      }
    }
  }

  /// Spend per (year*12+month).
  final Map<int, int> trend = {};
  final Map<String, int> byCategory = {};
  final Map<String, int> byMerchant = {};

  List<MapEntry<String, int>> get categoriesSorted =>
      byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  List<MapEntry<String, int>> topMerchants([int n = 5]) =>
      (byMerchant.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
          .take(n)
          .toList();
}

class InsightsPage extends ConsumerWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final txns = ref.watch(trendTxnsProvider).value;
    final scheme = Theme.of(context).colorScheme;

    Widget body;
    if (txns == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final ins = Insights(txns, month);
      final cats = ins.categoriesSorted;
      final palette = [
        scheme.primary,
        scheme.tertiary,
        scheme.secondary,
        scheme.error,
        Colors.orange,
        Colors.indigo,
        Colors.brown,
        Colors.pink,
        Colors.blueGrey,
      ];
      final months = [
        for (var i = 5; i >= 0; i--) DateTime(month.year, month.month - i),
      ];
      final values = [
        for (final m in months) ins.trend[m.year * 12 + m.month] ?? 0,
      ];
      final maxV = values.fold<int>(0, (a, b) => a > b ? a : b);

      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Spending by category',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (cats.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No spending this month')),
            )
          else ...[
            SizedBox(
              height: 180,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: [
                    for (var i = 0; i < cats.length; i++)
                      PieChartSectionData(
                        value: cats[i].value.toDouble(),
                        color: palette[i % palette.length],
                        title: '',
                        radius: 36,
                      ),
                  ],
                ),
              ),
            ),
            for (var i = 0; i < cats.length; i++)
              ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 6,
                  backgroundColor: palette[i % palette.length],
                ),
                title: Text(cats[i].key),
                trailing: Text(formatRupees(cats[i].value)),
              ),
          ],
          const SizedBox(height: 16),
          Text('Last 6 months', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                maxY: maxV == 0 ? 1 : maxV * 1.15,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(),
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          monthShort(months[v.toInt()].month),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < values.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: values[i].toDouble(),
                          color: i == values.length - 1
                              ? scheme.primary
                              : scheme.primary.withValues(alpha: 0.4),
                          width: 18,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Top merchants', style: Theme.of(context).textTheme.titleMedium),
          for (final m in ins.topMerchants())
            ListTile(
              dense: true,
              title: Text(m.key),
              trailing: Text(formatRupees(m.value)),
            ),
          if (ins.byMerchant.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Nothing yet'),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: Column(
        children: [
          const MonthHeader(),
          Expanded(child: body),
        ],
      ),
    );
  }
}
