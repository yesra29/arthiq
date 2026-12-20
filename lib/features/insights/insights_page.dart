// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
import '../../domain/exchange.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import '../home/month_header.dart';

/// Pure aggregation, kept apart from widgets so it can be tested.
class Insights {
  /// Spending in [reporting] minor units. A transaction in another currency
  /// counts through its stored conversion; without one it is left out and
  /// counted in [skipped] rather than added at face value.
  Insights(
    Iterable<Txn> txns,
    DateTime month, {
    this.reporting = kDefaultCurrency,
  }) {
    for (final t in txns) {
      if (t.excludedByStatement || t.type != TxnType.debit) continue;
      final amount = t.currencyUnconfirmed
          ? null
          : Conversions.inReporting(t, reporting);
      if (amount == null) {
        skipped++;
        continue;
      }
      final inMonth = t.date.year == month.year && t.date.month == month.month;
      final key = t.date.year * 12 + t.date.month;
      trend[key] = (trend[key] ?? 0) + amount;
      if (!inMonth) continue;
      byCategory[t.category.name] = (byCategory[t.category.name] ?? 0) + amount;
      final m = t.merchant?.trim();
      if (m != null && m.isNotEmpty) {
        byMerchant[m] = (byMerchant[m] ?? 0) + amount;
      }
    }
  }

  final String reporting;

  /// Debits left out for lack of a stored conversion.
  int skipped = 0;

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

    Widget body;
    if (txns == null) {
      body = Center(child: CircularProgressIndicator());
    } else {
      final reporting = ref.watch(reportingCurrencyProvider);
      final ins = Insights(txns, month, reporting: reporting);
      final cats = ins.categoriesSorted;
      const palette = [
        forest,
        sunshine,
        Color(0xFF4F9C80),
        Color(0xFFE08A6E),
        Color(0xFF8DBFA9),
        Color(0xFFB8A21B),
        Color(0xFF6B7D74),
        Color(0xFFC2457A),
        Color(0xFF2F6F8F),
      ];
      final months = [
        for (var i = 5; i >= 0; i--) DateTime(month.year, month.month - i),
      ];
      final values = [
        for (final m in months) ins.trend[m.year * 12 + m.month] ?? 0,
      ];
      final maxV = values.fold<int>(0, (a, b) => a > b ? a : b);

      body = ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          if (ins.skipped > 0)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: Text(
                key: Key('insights-partial'),
                '${ins.skipped} transactions without an exchange rate or '
                'confirmed currency are not included.',
                style: TextStyle(color: mutedGreen, fontSize: 12.sp),
              ),
            ),
          SectionTitle('Spending by category'),
          if (cats.isEmpty)
            Padding(
              padding: EdgeInsets.all(24.w),
              child: Center(child: Text('No spending this month')),
            )
          else ...[
            SizedBox(
              height: 180.h,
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
                trailing: Text(formatMoney(cats[i].value, reporting)),
              ),
          ],
          SizedBox(height: 16.h),
          SectionTitle('6-month spending trend'),
          SizedBox(
            height: 180.h,
            child: BarChart(
              BarChartData(
                maxY: maxV == 0 ? 1 : maxV * 1.15,
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(),
                  topTitles: AxisTitles(),
                  rightTitles: AxisTitles(),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Padding(
                        padding: EdgeInsets.only(top: 6.h),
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
                              ? forest
                              : forest.withValues(alpha: 0.35),
                          width: 18.w,
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16.h),
          SectionTitle('Top merchants'),
          for (final m in ins.topMerchants())
            ListTile(
              dense: true,
              title: Text(m.key),
              trailing: Text(formatMoney(m.value, reporting)),
            ),
          if (ins.byMerchant.isEmpty)
            Padding(padding: EdgeInsets.all(12.w), child: Text('Nothing yet')),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Insights'), toolbarHeight: 64),
      body: Column(
        children: [
          MonthHeader(),
          Expanded(child: body),
        ],
      ),
    );
  }
}
