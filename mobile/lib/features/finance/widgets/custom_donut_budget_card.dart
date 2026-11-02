import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_icons.dart';
import '../../../models/account.dart';
import '../../../models/finance_transaction.dart';
import '../../../models/report_models.dart';
import '../../budgets/budgets_controller.dart';
import '../../reports/reports_controller.dart';
import '../finance_controller.dart';

class CustomDonutBudgetCard extends StatefulWidget {
  const CustomDonutBudgetCard({
    super.key,
    required this.selectedTab, // 'expense', 'income', 'accounts', 'plan'
    required this.currencySymbol,
    this.onPeriodTap,
  });

  final String selectedTab;
  final String currencySymbol;
  final VoidCallback? onPeriodTap;

  @override
  State<CustomDonutBudgetCard> createState() => _CustomDonutBudgetCardState();
}

class _CustomDonutBudgetCardState extends State<CustomDonutBudgetCard> {
  int _touchedIndex = -1;

  static const List<Color> _palette = [
    Color(0xFF2DD4BF), // Mint / Teal
    Color(0xFFF97316), // Orange
    Color(0xFFEAB308), // Yellow
    Color(0xFFEC4899), // Pink
    Color(0xFF8B5CF6), // Purple
    Color(0xFF3B82F6), // Blue
    Color(0xFFEF4444), // Red
    Color(0xFF06B6D4), // Cyan
    Color(0xFF10B981), // Emerald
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

  void _showCategoryTransactionsSheet(
    BuildContext context,
    CategoryReportItem categoryItem,
    FinanceController finance,
    ReportsController reports,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _CategoryTransactionsSheet(
        categoryItem: categoryItem,
        baseCurrencySymbol: widget.currencySymbol,
        loadTransactions: () => finance.getCategoryTransactions(
          categoryId: categoryItem.categoryId,
          type: widget.selectedTab,
          from: reports.fromDate,
          to: reports.toDate,
        ),
        onEdit: (transaction) async {
          Navigator.pop(sheetContext);
          final changed = await context.push(
            '/transactions/edit',
            extra: transaction,
          );
          if (changed == true && context.mounted) {
            await Future.wait([finance.loadDashboard(), reports.loadReports()]);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceController>();
    final reports = context.watch<ReportsController>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.colorScheme.onSurface;
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final emptyRingColor = isDark
        ? const Color(0xFF262930)
        : const Color(0xFFE2E8F0);
    final cardBg = theme.cardColor;
    final borderColor = isDark
        ? const Color(0xFF2B2F36)
        : const Color(0xFFE2E8F0);
    final progressBg = isDark
        ? const Color(0xFF2B2F36)
        : const Color(0xFFE2E8F0);

    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );

    if (widget.selectedTab == 'accounts') {
      return _buildAccountsSection(finance, formatter, theme, isDark);
    }
    if (widget.selectedTab == 'plan') {
      return _buildPlanSection(context, formatter, theme, isDark);
    }

    final isExpense = widget.selectedTab == 'expense';
    final report = isExpense
        ? reports.expenseCategories
        : reports.incomeCategories;
    final categories = report?.categories ?? [];
    final grandTotal = report?.grandTotal ?? 0.0;

    final centerLabel = isExpense ? 'Потрачено:' : 'Получено:';

    // Get active category for icon badge display at the top of the donut
    final activeCategory = (_touchedIndex >= 0 && _touchedIndex < categories.length)
        ? categories[_touchedIndex]
        : (categories.isNotEmpty ? categories.first : null);

    final activeIcon = activeCategory != null
        ? AppIcons.categoryIcon(activeCategory.categoryName)
        : (isExpense ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded);

    final activeColor = activeCategory != null
        ? _getColor(
            _touchedIndex >= 0 ? _touchedIndex : 0,
            activeCategory.categoryColor,
          )
        : (isExpense ? const Color(0xFFFF3B30) : const Color(0xFF00A389));

    return Column(
      children: [
        // Larger Donut Ring Chart Container
        Container(
          height: 320,
          margin: const EdgeInsets.symmetric(vertical: 24),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(
                    touchCallback: (event, pieTouchResponse) {
                      setState(() {
                        if (pieTouchResponse == null ||
                            pieTouchResponse.touchedSection == null) {
                          // Ignore events that don't hit a specific section
                          return;
                        }

                        // We only want to process tap down events or hover events.
                        // We do NOT want to reset on touch up or pointer leave,
                        // so the selection stays visible until the user taps another section.
                        if (event is FlTapDownEvent || event is FlLongPressStart || event is FlPanStartEvent) {
                          _touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                        }
                      });
                    },
                  ),
                  sectionsSpace: 4,
                  centerSpaceRadius: 110,
                  startDegreeOffset: -90,
                  sections: categories.isEmpty
                      ? [
                          PieChartSectionData(
                            color: emptyRingColor,
                            value: 100,
                            title: '',
                            radius: 20,
                          ),
                        ]
                      : List.generate(categories.length, (i) {
                          final isTouched = i == _touchedIndex;
                          final item = categories[i];
                          final color = _getColor(i, item.categoryColor);
                          return PieChartSectionData(
                            color: color,
                            value: item.total,
                            title: '',
                            radius: isTouched ? 30.0 : 20.0,
                          );
                        }),
                ),
              ),
              Positioned(
                top: -30,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: activeColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    activeIcon,
                    color: activeColor,
                    size: 28,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _touchedIndex >= 0 && activeCategory != null
                        ? activeCategory.categoryName
                        : centerLabel,
                    style: TextStyle(
                      fontSize: 16,
                      color: subtitleColor,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _touchedIndex >= 0 && activeCategory != null
                        ? '${formatter.format(activeCategory.total)} ${widget.currencySymbol}'
                        : '${formatter.format(grandTotal)} ${widget.currencySymbol}',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (widget.onPeriodTap != null)
                    GestureDetector(
                      onTap: widget.onPeriodTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00A389)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              reports.preset == PeriodPreset.custom
                                  ? '${DateFormat('d MMM', 'ru').format(reports.fromDate)}—${DateFormat('d MMM', 'ru').format(reports.toDate)}'
                                  : reports.preset.label,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF00A389),
                                fontWeight: FontWeight.w700,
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
                    )
                  else
                    Text(
                      reports.preset == PeriodPreset.custom
                          ? '${DateFormat('d MMM', 'ru').format(reports.fromDate)} — ${DateFormat('d MMM', 'ru').format(reports.toDate)}'
                          : reports.preset.label,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF00A389),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Items List with Progress Bars
        if (categories.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.center,
            child: Text(
              'Записей за этот период пока нет',
              style: TextStyle(color: subtitleColor, fontSize: 14),
            ),
          )
        else
          ...List.generate(categories.length, (i) {
            final item = categories[i];
            final color = _getColor(i, item.categoryColor);
            final percent = (item.percentage / 100).clamp(0.0, 1.0);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showCategoryTransactionsSheet(
                    context,
                    item,
                    finance,
                    reports,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppIconBadge(
                              icon: AppIcons.categoryIcon(item.categoryName),
                              color: color,
                              badgeSize: 34,
                              size: 18,
                              borderRadius: 10,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.categoryName,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${item.percentage.toStringAsFixed(0)} %',
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              '${formatter.format(item.total)} ${widget.currencySymbol}',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: percent,
                            minHeight: 4,
                            backgroundColor: progressBg,
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context, Account acc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удаление счёта'),
        content: Text(
          'Вы действительно хотите удалить счёт «${acc.name}»?\n\n'
          'Все связанные с ним операции также будут удалены.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<FinanceController>().deleteAccount(acc.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Счёт успешно удалён')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  Widget _buildAccountsSection(
    FinanceController finance,
    NumberFormat formatter,
    ThemeData theme,
    bool isDark,
  ) {
    final active = finance.accounts.where((a) => !a.isArchived).toList();
    final includedInTotal = active
        .where((account) => account.includeInTotal)
        .toList();
    final positiveBalances = includedInTotal
        .where((account) => account.currentBalanceInBase > 0)
        .toList();
    final totalSum = includedInTotal.fold<double>(
      0,
      (sum, account) => sum + account.currentBalanceInBase,
    );
    final textColor = theme.colorScheme.onSurface;
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final emptyRingColor = isDark
        ? const Color(0xFF262930)
        : const Color(0xFFE2E8F0);
    final cardBg = theme.cardColor;
    final borderColor = isDark
        ? const Color(0xFF2B2F36)
        : const Color(0xFFE2E8F0);

    return Column(
      children: [
        // Larger Donut Ring for Accounts
        Container(
          height: 260,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 4,
                  centerSpaceRadius: 92,
                  startDegreeOffset: -90,
                  sections: positiveBalances.isEmpty
                      ? [
                          PieChartSectionData(
                            color: emptyRingColor,
                            value: 100,
                            title: '',
                            radius: 18,
                          ),
                        ]
                      : List.generate(positiveBalances.length, (i) {
                          final acc = positiveBalances[i];
                          final color = _palette[i % _palette.length];
                          return PieChartSectionData(
                            color: color,
                            value: acc.currentBalanceInBase,
                            title: '',
                            radius: 18,
                          );
                        }),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00A389).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      PhosphorIconsRegular.wallet,
                      color: Color(0xFF00A389),
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Общая сумма:',
                    style: TextStyle(
                      fontSize: 13,
                      color: subtitleColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatter.format(totalSum)} ${widget.currencySymbol}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      letterSpacing: -0.8,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Accounts List
        ...List.generate(active.length, (i) {
          final acc = active[i];
          final color = AppIcons.accountColor(acc.type);

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push('/accounts/${acc.id}', extra: acc),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      AppIconBadge(
                        icon: AppIcons.accountIcon(acc.type),
                        color: color,
                        badgeSize: 38,
                        size: 20,
                        borderRadius: 10,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              acc.name,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Сумма:',
                              style: TextStyle(color: subtitleColor, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${formatter.format(acc.currentBalance)} ${acc.currency.code}',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(
                          PhosphorIconsRegular.dotsThreeVertical,
                          size: 20,
                          color: Color(0xFF8E8E93),
                        ),
                        onSelected: (value) async {
                          if (value == 'open') {
                            await context.push('/accounts/${acc.id}', extra: acc);
                          } else if (value == 'edit') {
                            await context.push('/accounts/edit', extra: acc);
                          } else if (value == 'delete') {
                            _confirmDeleteAccount(context, acc);
                          }
                        },
                        itemBuilder: (ctx) => const [
                          PopupMenuItem(
                            value: 'open',
                            child: Row(
                              children: [
                                Icon(PhosphorIconsRegular.arrowSquareOut, size: 18),
                                SizedBox(width: 8),
                                Text('Открыть'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(PhosphorIconsRegular.pencilSimple, size: 18),
                                SizedBox(width: 8),
                                Text('Редактировать'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  PhosphorIconsRegular.trash,
                                  size: 18,
                                  color: Color(0xFFFF3B30),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Удалить',
                                  style: TextStyle(color: Color(0xFFFF3B30)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPlanSection(
    BuildContext context,
    NumberFormat formatter,
    ThemeData theme,
    bool isDark,
  ) {
    final controller = context.watch<BudgetsController>();
    final budgets = controller.budgets;
    final muted = theme.colorScheme.onSurfaceVariant;

    return Column(
      children: [
        const SizedBox(height: 12),
        Card(
          color: theme.colorScheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'План на период',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(
                      PhosphorIconsRegular.target,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${formatter.format(controller.totalRemaining)} ${widget.currencySymbol}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const Text(
                  'осталось по всем бюджетам',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: controller.totalPlanned <= 0
                        ? 0
                        : (controller.totalSpent / controller.totalPlanned)
                              .clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Потрачено ${formatter.format(controller.totalSpent)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'План ${formatter.format(controller.totalPlanned)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              'Категории бюджета',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => context.push('/budgets'),
              child: const Text('Все'),
            ),
          ],
        ),
        if (controller.isLoading && budgets.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          )
        else if (budgets.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  AppIconBadge(
                    icon: PhosphorIconsRegular.piggyBank,
                    color: theme.colorScheme.primary,
                    badgeSize: 52,
                    size: 25,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Планов пока нет',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Создайте лимит для категории и следите за прогрессом',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => context.push('/budgets/new'),
                    icon: const Icon(PhosphorIconsRegular.plus),
                    label: const Text('Создать план'),
                  ),
                ],
              ),
            ),
          )
        else
          ...budgets.take(4).map((budget) {
            final color = budget.statusColor;
            final progress = (budget.percentage / 100).clamp(0.0, 1.0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => context.push('/budgets/${budget.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            AppIconBadge(
                              icon: AppIcons.categoryIcon(
                                budget.category?.name ?? budget.name,
                              ),
                              color: color,
                              badgeSize: 42,
                              borderRadius: 13,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    budget.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${formatter.format(budget.spent)} из ${formatter.format(budget.effectiveAmount)} ${budget.currency?.symbol ?? widget.currencySymbol}',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${budget.percentage.toStringAsFixed(0)}%',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: color.withValues(alpha: 0.12),
                            valueColor: AlwaysStoppedAnimation(color),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _CategoryTransactionsSheet extends StatefulWidget {
  const _CategoryTransactionsSheet({
    required this.categoryItem,
    required this.baseCurrencySymbol,
    required this.loadTransactions,
    required this.onEdit,
  });

  final CategoryReportItem categoryItem;
  final String baseCurrencySymbol;
  final Future<List<FinanceTransaction>> Function() loadTransactions;
  final Future<void> Function(FinanceTransaction transaction) onEdit;

  @override
  State<_CategoryTransactionsSheet> createState() =>
      _CategoryTransactionsSheetState();
}

class _CategoryTransactionsSheetState
    extends State<_CategoryTransactionsSheet> {
  late Future<List<FinanceTransaction>> _transactions;

  @override
  void initState() {
    super.initState();
    _transactions = widget.loadTransactions();
  }

  void _retry() {
    setState(() => _transactions = widget.loadTransactions());
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (_, scrollController) {
          return FutureBuilder<List<FinanceTransaction>>(
            future: _transactions,
            builder: (context, snapshot) {
              final transactions =
                  snapshot.data ?? const <FinanceTransaction>[];

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.categoryItem.categoryName,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                snapshot.connectionState ==
                                        ConnectionState.waiting
                                    ? 'Загрузка операций…'
                                    : '${transactions.length} операций • ${formatter.format(widget.categoryItem.total)} ${widget.baseCurrencySymbol}',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: switch (snapshot.connectionState) {
                      ConnectionState.waiting => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      _ when snapshot.hasError => Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                PhosphorIconsRegular.cloudSlash,
                                size: 40,
                                color: Theme.of(context).colorScheme.error,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Не удалось загрузить операции',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _retry,
                                icon: const Icon(
                                  PhosphorIconsRegular.arrowClockwise,
                                ),
                                label: const Text('Повторить'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _ when transactions.isEmpty => Center(
                        child: Text(
                          'Нет операций за выбранный период',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ),
                      _ => ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          final transaction = transactions[index];
                          final isIncome = transaction.type == 'income';
                          final amountColor = isIncome
                              ? const Color(0xFF34C759)
                              : const Color(0xFFFF3B30);

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              onTap: () => widget.onEdit(transaction),
                              leading: CircleAvatar(
                                backgroundColor: amountColor.withValues(
                                  alpha: 0.1,
                                ),
                                child: Icon(
                                  isIncome
                                      ? PhosphorIconsRegular.arrowDown
                                      : PhosphorIconsRegular.arrowUp,
                                  color: amountColor,
                                  size: 18,
                                ),
                              ),
                              title: Text(
                                transaction.description?.isNotEmpty == true
                                    ? transaction.description!
                                    : widget.categoryItem.categoryName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                '${DateFormat('dd.MM.yyyy HH:mm').format(transaction.transactionDate)} • ${transaction.account.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text(
                                '${isIncome ? '+' : '−'}${formatter.format(transaction.amount)} ${transaction.account.currency.symbol}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: amountColor,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
