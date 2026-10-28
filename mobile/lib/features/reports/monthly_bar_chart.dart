import 'package:phosphor_icons/phosphor_icons.dart';

import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/report_models.dart';

class MonthlyBarChart extends StatelessWidget {
  const MonthlyBarChart({
    super.key,
    required this.data,
    required this.selectedYear,
    required this.onYearChanged,
    required this.currencySymbol,
  });

  final List<MonthlyReportItem> data;
  final int selectedYear;
  final ValueChanged<int> onYearChanged;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );

    double maxY = 0;
    for (final m in data) {
      maxY = max(maxY, max(m.income, m.expense));
    }
    if (maxY == 0) maxY = 1000;
    maxY = maxY * 1.2;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Доходы и расходы по месяцам',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(PhosphorIconsRegular.caretLeft),
                      onPressed: () => onYearChanged(selectedYear - 1),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$selectedYear',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(PhosphorIconsRegular.caretRight),
                      onPressed: () => onYearChanged(selectedYear + 1),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Legend(color: Colors.green, label: 'Доходы'),
                const SizedBox(width: 16),
                _Legend(color: Colors.red, label: 'Расходы'),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 220,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final monthItem = data.firstWhere(
                          (m) => m.month == group.x + 1,
                          orElse: () => MonthlyReportItem(
                            month: group.x + 1,
                            income: 0,
                            expense: 0,
                            net: 0,
                            incomeCount: 0,
                            expenseCount: 0,
                          ),
                        );
                        final isIncome = rodIndex == 0;
                        final label = isIncome ? 'Доход' : 'Расход';
                        final val = isIncome
                            ? monthItem.income
                            : monthItem.expense;
                        return BarTooltipItem(
                          '${monthItem.monthName}\n$label: ${formatter.format(val)} $currencySymbol',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          const names = [
                            'Я',
                            'Ф',
                            'М',
                            'А',
                            'М',
                            'И',
                            'И',
                            'А',
                            'С',
                            'О',
                            'Н',
                            'Д',
                          ];
                          final idx = value.toInt();
                          if (idx >= 0 && idx < names.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                names[idx],
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(12, (index) {
                    final monthNum = index + 1;
                    final item = data.firstWhere(
                      (m) => m.month == monthNum,
                      orElse: () => MonthlyReportItem(
                        month: monthNum,
                        income: 0,
                        expense: 0,
                        net: 0,
                        incomeCount: 0,
                        expenseCount: 0,
                      ),
                    );

                    return BarChartGroupData(
                      x: index,
                      barsSpace: 2,
                      barRods: [
                        BarChartRodData(
                          toY: item.income,
                          color: Colors.green,
                          width: 8,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3),
                          ),
                        ),
                        BarChartRodData(
                          toY: item.expense,
                          color: Colors.red,
                          width: 8,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
