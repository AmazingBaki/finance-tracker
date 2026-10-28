import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_icons.dart';
import '../../reports/reports_controller.dart';

class BudgetDonutCard extends StatefulWidget {
  const BudgetDonutCard({
    super.key,
    required this.currencySymbol,
    this.hideBalances = false,
  });

  final String currencySymbol;
  final bool hideBalances;

  @override
  State<BudgetDonutCard> createState() => _BudgetDonutCardState();
}

class _BudgetDonutCardState extends State<BudgetDonutCard> {
  int _touchedIndex = -1;
  String _type = 'expense'; // 'expense' or 'income'

  static const List<Color> _palette = [
    Color(0xFF00A389),
    Color(0xFF3B82F6),
    Color(0xFFEC4899),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFF10B981),
    Color(0xFFEF4444),
    Color(0xFF06B6D4),
    Color(0xFF6366F1),
    Color(0xFFD97706),
  ];

  Color _getColor(int index, String? hex) {
    if (hex != null && hex.isNotEmpty) {
      final clean = hex.replaceAll('#', '');
      if (clean.length == 6) {
        final parsed = int.tryParse('FF$clean', radix: 16);
        if (parsed != null) return Color(parsed);
      }
    }
    return _palette[index % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsController>();
    final report = _type == 'expense'
        ? reports.expenseCategories
        : reports.incomeCategories;
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );

    final categories = report?.categories ?? [];
    final grandTotal = report?.grandTotal ?? 0.0;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: Colors.grey.withAlpha(25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Top Toggle: Expenses / Income
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'expense',
                      label: Text('Расходы'),
                      icon: Icon(PhosphorIconsRegular.arrowUpRight, size: 16),
                    ),
                    ButtonSegment(
                      value: 'income',
                      label: Text('Доходы'),
                      icon: Icon(PhosphorIconsRegular.arrowDownLeft, size: 16),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (set) {
                    setState(() {
                      _type = set.first;
                    });
                  },
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    shape: WidgetStateProperty.all(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Donut Ring Chart with Center Text
            SizedBox(
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      pieTouchData: PieTouchData(
                        touchCallback: (event, pieTouchResponse) {
                          setState(() {
                            if (!event.isInterestedForInteractions ||
                                pieTouchResponse == null ||
                                pieTouchResponse.touchedSection == null) {
                              _touchedIndex = -1;
                              return;
                            }
                            _touchedIndex = pieTouchResponse
                                .touchedSection!
                                .touchedSectionIndex;
                          });
                        },
                      ),
                      sectionsSpace: 4,
                      centerSpaceRadius: 72,
                      startDegreeOffset: -90,
                      sections: categories.isEmpty
                          ? [
                              PieChartSectionData(
                                color: Colors.grey.shade200,
                                value: 100,
                                title: '',
                                radius: 18,
                              ),
                            ]
                          : List.generate(categories.length, (i) {
                              final isTouched = i == _touchedIndex;
                              final item = categories[i];
                              final color = _getColor(i, item.categoryColor);
                              final radius = isTouched ? 24.0 : 18.0;

                              return PieChartSectionData(
                                color: color,
                                value: item.total,
                                title: '',
                                radius: radius,
                              );
                            }),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Общая сумма',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.hideBalances
                            ? '••••••'
                            : '${formatter.format(grandTotal)} ${widget.currencySymbol}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF00A389),
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Section Header: Categories + Period Selector Dropdown
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Категории',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                PopupMenuButton<PeriodPreset>(
                  initialValue: reports.preset,
                  onSelected: (preset) {
                    reports.selectPreset(preset);
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00A389).withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          reports.preset.label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF00A389),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          PhosphorIconsRegular.caretDown,
                          size: 18,
                          color: Color(0xFF00A389),
                        ),
                      ],
                    ),
                  ),
                  itemBuilder: (ctx) => PeriodPreset.values.map((p) {
                    return PopupMenuItem(value: p, child: Text(p.label));
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Category List with Percentage Badge & Amount
            if (categories.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Нет операций за данный период',
                    style: TextStyle(color: Colors.grey.shade500),
                  ),
                ),
              )
            else
              ...List.generate(categories.length, (i) {
                final item = categories[i];
                final color = _getColor(i, item.categoryColor);
                final isTouched = i == _touchedIndex;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isTouched
                        ? color.withAlpha(25)
                        : const Color(0xFF1E2228),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isTouched
                          ? color.withAlpha(60)
                          : const Color(0xFF2E323A),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Percentage Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: color.withAlpha(30),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${item.percentage.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Category Icon
                      AppIconBadge(
                        icon: AppIcons.categoryIcon(item.categoryName),
                        color: color,
                        badgeSize: 38,
                        size: 18,
                      ),
                      const SizedBox(width: 12),

                      // Category Name
                      Expanded(
                        child: Text(
                          item.categoryName,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      // Amount
                      Text(
                        widget.hideBalances
                            ? '••••••'
                            : '${_type == 'expense' ? '−' : '+'}${formatter.format(item.total)} ${widget.currencySymbol}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: _type == 'expense'
                              ? Colors.red.shade700
                              : Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
