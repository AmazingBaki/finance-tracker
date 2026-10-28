import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/state_views.dart';
import '../auth/auth_controller.dart';
import 'category_pie_chart.dart';
import 'monthly_bar_chart.dart';
import 'reports_controller.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportsController>().loadReports();
    });
  }

  Future<void> _pickDateRange(
    BuildContext context,
    ReportsController controller,
  ) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(
        start: controller.fromDate,
        end: controller.toDate,
      ),
      helpText: 'Выберите период отчёта',
      cancelText: 'Отмена',
      confirmText: 'Применить',
    );
    if (picked != null) {
      controller.setCustomRange(picked.start, picked.end);
    }
  }

  Widget _buildPresetPill(
    BuildContext context,
    PeriodPreset preset,
    ReportsController controller,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isSelected = controller.preset == preset;

    final selectedBg = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final selectedText = isDark ? Colors.black : Colors.white;
    final unselectedBg = theme.cardColor;
    final unselectedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);
    final borderColor = isSelected
        ? selectedBg
        : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA));

    return Semantics(
      button: true,
      selected: isSelected,
      label: preset.label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () {
            if (preset == PeriodPreset.custom) {
              _pickDateRange(context, controller);
            } else {
              controller.selectPreset(preset);
            }
          },
          borderRadius: BorderRadius.circular(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? selectedBg : unselectedBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [],
              ),
              child: Text(
                preset.label,
                style: TextStyle(
                  color: isSelected ? selectedText : unselectedText,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final auth = context.watch<AuthController>();
    final controller = context.watch<ReportsController>();

    final currencySymbol = auth.user?.baseCurrency?.symbol ?? 'сом';
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 2,
    );
    final dateFormatter = DateFormat('dd.MM.yyyy');
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Аналитика и отчёты'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              tooltip: 'Обновить',
              icon: const Icon(PhosphorIconsRegular.arrowClockwise, size: 22),
              onPressed: controller.isLoading ? null : controller.loadReports,
            ),
          ),
        ],
      ),
      body: controller.isLoading && controller.summary == null
          ? const LoadingStateView(message: 'Загрузка отчётов...')
          : RefreshIndicator(
              onRefresh: controller.loadReports,
              color: primaryColor,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  // Period selector chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: PeriodPreset.values.map((preset) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _buildPresetPill(context, preset, controller),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Current date interval label
                  Center(
                    child: Text(
                      '${dateFormatter.format(controller.fromDate)} — ${dateFormatter.format(controller.toDate)}',
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Net cash flow summary card
                  if (controller.summary != null)
                    _CashFlowCard(
                      summary: controller.summary!,
                      symbol: currencySymbol,
                      formatter: formatter,
                    ),

                  const SizedBox(height: 20),

                  // Month-over-month comparison card
                  if (controller.comparison != null)
                    _ComparisonCard(
                      comparison: controller.comparison!,
                      symbol: currencySymbol,
                      formatter: formatter,
                    ),

                  const SizedBox(height: 20),

                  // Expense category pie chart
                  if (controller.expenseCategories != null)
                    CategoryPieChart(
                      report: controller.expenseCategories!,
                      currencySymbol: currencySymbol,
                    ),

                  const SizedBox(height: 20),

                  // Monthly dynamic bar chart
                  MonthlyBarChart(
                    data: controller.monthlyData,
                    selectedYear: controller.selectedYear,
                    onYearChanged: controller.setSelectedYear,
                    currencySymbol: currencySymbol,
                  ),

                  const SizedBox(height: 20),

                  // Account and currency breakdown
                  if (controller.accounts.isNotEmpty)
                    _AccountsBreakdownCard(
                      accounts: controller.accounts,
                      formatter: formatter,
                    ),

                  const SizedBox(height: 20),

                  // Top largest operations
                  if (controller.topTransactions.isNotEmpty)
                    _TopTransactionsCard(
                      transactions: controller.topTransactions,
                      formatter: formatter,
                    ),
                ],
              ),
            ),
    );
  }
}

class _CashFlowCard extends StatelessWidget {
  const _CashFlowCard({
    required this.summary,
    required this.symbol,
    required this.formatter,
  });

  final dynamic summary;
  final String symbol;
  final NumberFormat formatter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final net = summary.netCashFlow;
    final isPositive = net >= 0;
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);
    final dividerColor = isDark
        ? const Color(0xFF2C2C2E)
        : const Color(0xFFE5E5EA);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Чистый денежный поток',
            style: TextStyle(
              color: subtitleColor,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${isPositive ? '+' : ''}${formatter.format(net)} $symbol',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: isPositive
                  ? const Color(0xFF34C759)
                  : const Color(0xFFFF3B30),
              letterSpacing: -1,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: dividerColor),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.arrowDown,
                          color: Color(0xFF34C759),
                          size: 16,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Доходы',
                          style: TextStyle(
                            color: Color(0xFF8E8E93),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '+${formatter.format(summary.totalIncome)} $symbol',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Color(0xFF34C759),
                      ),
                    ),
                    Text(
                      '${summary.incomeCount} опер.',
                      style: TextStyle(color: subtitleColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 40, color: dividerColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            PhosphorIconsRegular.arrowUp,
                            color: Color(0xFFFF3B30),
                            size: 16,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Расходы',
                            style: TextStyle(
                              color: Color(0xFF8E8E93),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '-${formatter.format(summary.totalExpense)} $symbol',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: Color(0xFFFF3B30),
                        ),
                      ),
                      Text(
                        '${summary.expenseCount} опер.',
                        style: TextStyle(color: subtitleColor, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({
    required this.comparison,
    required this.symbol,
    required this.formatter,
  });

  final dynamic comparison;
  final String symbol;
  final NumberFormat formatter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cur = comparison.current;
    final prev = comparison.previous;
    final incomePct = comparison.incomePercentChange;
    final expensePct = comparison.expensePercentChange;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Сравнение с прошлым месяцем',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _TrendBox(
                  label: 'Доход',
                  current: cur.income,
                  previous: prev.income,
                  percentChange: incomePct,
                  symbol: symbol,
                  formatter: formatter,
                  isIncome: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TrendBox(
                  label: 'Расход',
                  current: cur.expense,
                  previous: prev.expense,
                  percentChange: expensePct,
                  symbol: symbol,
                  formatter: formatter,
                  isIncome: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendBox extends StatelessWidget {
  const _TrendBox({
    required this.label,
    required this.current,
    required this.previous,
    required this.percentChange,
    required this.symbol,
    required this.formatter,
    required this.isIncome,
  });

  final String label;
  final double current;
  final double previous;
  final double percentChange;
  final String symbol;
  final NumberFormat formatter;
  final bool isIncome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isIncrease = percentChange > 0;
    final isGood = isIncome ? isIncrease : !isIncrease;
    final trendColor = percentChange == 0
        ? Colors.grey
        : (isGood ? const Color(0xFF34C759) : const Color(0xFFFF3B30));
    final icon = percentChange == 0
        ? PhosphorIconsRegular.minus
        : (isIncrease
              ? PhosphorIconsRegular.arrowUp
              : PhosphorIconsRegular.arrowDown);

    final boxBg = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7);
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: boxBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: trendColor),
                  Text(
                    '${percentChange.abs().toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: trendColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${formatter.format(current)} $symbol',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          Text(
            'Прошлый: ${formatter.format(previous)}',
            style: TextStyle(color: subtitleColor, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _AccountsBreakdownCard extends StatelessWidget {
  const _AccountsBreakdownCard({
    required this.accounts,
    required this.formatter,
  });

  final List<dynamic> accounts;
  final NumberFormat formatter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);
    final primaryColor = theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Разбивка по счетам и валютам',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          ...accounts.map((acc) {
            final net = acc.net;
            final isPositive = net >= 0;
            final cur = acc.currencyCode ?? '';

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      PhosphorIconsRegular.wallet,
                      size: 20,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          acc.accountName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          '+${formatter.format(acc.totalIncome)} / -${formatter.format(acc.totalExpense)} $cur',
                          style: TextStyle(color: subtitleColor, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${isPositive ? '+' : ''}${formatter.format(net)} $cur',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: isPositive
                              ? const Color(0xFF34C759)
                              : const Color(0xFFFF3B30),
                        ),
                      ),
                      Text(
                        'Остаток: ${formatter.format(acc.currentBalance)}',
                        style: TextStyle(color: subtitleColor, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _TopTransactionsCard extends StatelessWidget {
  const _TopTransactionsCard({
    required this.transactions,
    required this.formatter,
  });

  final List<dynamic> transactions;
  final NumberFormat formatter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);
    final primaryColor = theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Самые крупные операции',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          ...transactions.asMap().entries.map((entry) {
            final rank = entry.key + 1;
            final t = entry.value;
            final isIncome = t.type == 'income';
            final dateStr = t.transactionDate != null
                ? DateFormat('dd.MM.yyyy').format(t.transactionDate!)
                : '';
            final title = t.description?.isNotEmpty == true
                ? t.description!
                : (t.categoryName ?? (isIncome ? 'Доход' : 'Расход'));

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: rank <= 3
                          ? primaryColor.withValues(alpha: 0.15)
                          : (isDark
                                ? const Color(0xFF2C2C2E)
                                : const Color(0xFFF2F2F7)),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$rank',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: rank <= 3 ? primaryColor : subtitleColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          '${t.accountName ?? ''} • $dateStr',
                          style: TextStyle(color: subtitleColor, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${isIncome ? '+' : '-'}${formatter.format(t.amount)} ${t.currencyCode ?? ''}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: isIncome
                          ? const Color(0xFF34C759)
                          : const Color(0xFFFF3B30),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
