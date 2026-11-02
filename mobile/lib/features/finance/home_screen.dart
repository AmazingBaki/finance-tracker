import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/theme_controller.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_feature_tip.dart';
import '../auth/auth_controller.dart';
import '../budgets/budgets_controller.dart';
import '../debts/debts_controller.dart';
import '../goals/goals_controller.dart';
import '../loans/loans_controller.dart';
import '../notifications/notifications_controller.dart';
import '../reports/reports_controller.dart';
import '../sync/sync_status_badge.dart';
import 'widgets/custom_donut_budget_card.dart';
import '../../models/finance_transaction.dart';
import 'finance_controller.dart';
import 'transaction_template.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _subTab = 'expense'; // 'expense', 'income', 'accounts', 'plan'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAll();
    });
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<FinanceController>().loadDashboard(),
      context.read<NotificationsController>().load(),
      context.read<ReportsController>().loadReports(),
      context.read<BudgetsController>().loadBudgets(),
      context.read<LoansController>().loadLoans(),
      context.read<DebtsController>().loadDebts(),
      context.read<GoalsController>().loadGoals(),
    ]);
  }

  Future<void> _pickCustomDateRange(BuildContext context) async {
    final reports = context.read<ReportsController>();
    final initialRange = DateTimeRange(
      start: reports.fromDate,
      end: reports.toDate.isBefore(reports.fromDate)
          ? reports.fromDate
          : reports.toDate,
    );

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: initialRange,
      helpText: 'Выберите период',
      cancelText: 'Отмена',
      confirmText: 'Применить',
      saveText: 'Применить',
    );

    if (picked != null) {
      reports.setCustomRange(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final themeCtrl = context.watch<ThemeController>();
    final auth = context.watch<AuthController>();
    final finance = context.watch<FinanceController>();
    final reports = context.watch<ReportsController>();
    final loansCtrl = context.watch<LoansController>();
    final debtsCtrl = context.watch<DebtsController>();
    final goalsCtrl = context.watch<GoalsController>();

    final user = auth.user;
    final baseSymbol = user?.baseCurrency?.symbol ?? 'сом';
    final cardBg = theme.cardColor;

    final activeAccounts = finance.accounts
        .where((a) => !a.isArchived)
        .toList();
    final totalNetWorth = activeAccounts.fold<double>(
      0,
      (sum, account) =>
          account.includeInTotal ? sum + account.currentBalanceInBase : sum,
    );

    final monthExpense = reports.expenseCategories?.grandTotal ?? 0.0;
    final monthIncome = reports.incomeCategories?.grandTotal ?? 0.0;

    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Привет, ${user?.name.split(' ').first ?? 'Пользователь'} 👋',
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF8E8E93),
                fontWeight: FontWeight.w500,
              ),
            ),
            const Text(
              'Мои финансы',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: cardBg,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const SyncStatusBadge(),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: cardBg,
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
              icon: Icon(
                themeCtrl.isDark(context)
                    ? PhosphorIconsRegular.sun
                    : PhosphorIconsRegular.moon,
                size: 20,
              ),
              tooltip: 'Тема',
              onPressed: () => themeCtrl.toggleTheme(context),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: cardBg,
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
              icon: const Icon(PhosphorIconsRegular.bell, size: 20),
              tooltip: 'Уведомления',
              onPressed: () => context.push('/notifications'),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        color: primaryColor,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            // Net Worth Summary Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: cardBg,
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Общий баланс',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF8E8E93),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${activeAccounts.length} счетов',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${formatter.format(totalNetWorth)} $baseSymbol',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFE5E5EA)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF3B30)
                                    .withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                PhosphorIconsRegular.arrowUp,
                                color: Color(0xFFFF3B30),
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Расходы за месяц',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF8E8E93),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${formatter.format(monthExpense)} $baseSymbol',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFFF3B30),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 32,
                        color: const Color(0xFFE5E5EA),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF34C759)
                                    .withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                PhosphorIconsRegular.arrowDown,
                                color: Color(0xFF34C759),
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Доходы за месяц',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF8E8E93),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${formatter.format(monthIncome)} $baseSymbol',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF34C759),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Month-over-Month Comparison Card
            _buildMonthComparisonCard(
              context: context,
              theme: theme,
              isDark: isDark,
              cardBg: cardBg,
              baseSymbol: baseSymbol,
              formatter: formatter,
              reports: reports,
              currentMonthExpense: monthExpense,
              currentMonthIncome: monthIncome,
            ),
            const SizedBox(height: 16),

            // Upcoming Payments Section (Loans, Debts, Goals)
            _buildUpcomingPaymentsSection(
              context: context,
              theme: theme,
              isDark: isDark,
              cardBg: cardBg,
              baseSymbol: baseSymbol,
              formatter: formatter,
              loansCtrl: loansCtrl,
              debtsCtrl: debtsCtrl,
              goalsCtrl: goalsCtrl,
            ),
            const SizedBox(height: 16),

            // Quick actions become a 2x2 grid when the width or text scale
            // would make four labels difficult to read.
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final columns = constraints.maxWidth >= 390 && textScale <= 1.2
                    ? 4
                    : 2;
                final width =
                    (constraints.maxWidth - (columns - 1) * AppSpacing.xs) /
                    columns;
                final actions = [
                  _QuickActionButton(
                    icon: PhosphorIconsRegular.plus,
                    label: 'Расход',
                    color: const Color(0xFFFF3B30),
                    onTap: () => context.push('/transactions/new/expense'),
                  ),
                  _QuickActionButton(
                    icon: PhosphorIconsRegular.arrowDownLeft,
                    label: 'Доход',
                    color: const Color(0xFF34C759),
                    onTap: () => context.push('/transactions/new/income'),
                  ),
                  _QuickActionButton(
                    icon: PhosphorIconsRegular.arrowsLeftRight,
                    label: 'Перевод',
                    color: primaryColor,
                    onTap: () => context.push('/transfers/new'),
                  ),
                  _QuickActionButton(
                    icon: PhosphorIconsRegular.calendarDots,
                    label: 'Календарь',
                    color: const Color(0xFFAF52DE),
                    onTap: () => context.push('/expense-calendar'),
                  ),
                ];

                return Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final action in actions)
                      SizedBox(width: width, child: action),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            const AppFeatureTip(
              id: 'quick_actions',
              icon: PhosphorIconsRegular.lightbulb,
              title: 'Добавляйте быстрее',
              message: 'Удерживайте значок приложения на домашнем экране телефона, чтобы мгновенно добавлять новые операции без входа в приложение.',
            ),
            const SizedBox(height: AppSpacing.lg),

            // Analytics Section Switcher
            _HomeSectionSwitcher(
              value: _subTab,
              onChanged: (value) => setState(() => _subTab = value),
            ),
            const SizedBox(height: 8),

            // Donut Chart & Content Body
            CustomDonutBudgetCard(
              selectedTab: _subTab,
              currencySymbol: baseSymbol,
              onPeriodTap: (_subTab == 'expense' || _subTab == 'income')
                  ? () => _showPeriodSelector(context, isDark)
                  : null,
            ),

            // Recent Transactions Section
            const SizedBox(height: 24),
            _RecentTransactionsSection(),
          ],
        ),
      ),
      // The page is nested inside MainShellScreen, so its Scaffold does not
      // account for the shell's floating navigation dock automatically.
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 112),
        child: FloatingActionButton(
          onPressed: () => _showAddMenu(context),
          backgroundColor: isDark ? Colors.white : const Color(0xFF1C1C1E),
          foregroundColor: isDark ? Colors.black : Colors.white,
          child: const Icon(PhosphorIconsRegular.plus, size: 28),
        ),
      ),
    );
  }

  Future<void> _showPeriodSelector(BuildContext context, bool isDark) async {
    final theme = Theme.of(context);

    await showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Выберите период',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                _PeriodFilterList(
                  isDark: isDark,
                  onPickCustomRange: () {
                    context.pop();
                    _pickCustomDateRange(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddMenu(BuildContext context) async {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    const templateStore = TransactionTemplateStore();
    final userId = context.read<AuthController>().user?.id ?? 'local';
    final templates = await templateStore.load(userId);
    if (!context.mounted) return;

    final result = await showModalBottomSheet<Object>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'Быстрое действие',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              if (templates.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    'Шаблоны',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                ...templates
                    .take(4)
                    .map(
                      (template) => ListTile(
                        minTileHeight: 58,
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color:
                                (template.type == 'income'
                                        ? const Color(0xFF34C759)
                                        : const Color(0xFFFF3B30))
                                    .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            template.type == 'income'
                                ? PhosphorIconsRegular.arrowDownLeft
                                : PhosphorIconsRegular.arrowUpRight,
                            color: template.type == 'income'
                                ? const Color(0xFF34C759)
                                : const Color(0xFFFF3B30),
                          ),
                        ),
                        title: Text(
                          template.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(_plainTemplateAmount(template.amount)),
                        trailing: IconButton(
                          tooltip: 'Удалить шаблон',
                          icon: const Icon(PhosphorIconsRegular.x, size: 19),
                          onPressed: () async {
                            await templateStore.delete(userId, template.id);
                            templates.removeWhere(
                              (item) => item.id == template.id,
                            );
                            setSheetState(() {});
                          },
                        ),
                        onTap: () => context.pop(template),
                      ),
                    ),
                const Divider(height: 20),
              ],
              ListTile(
                minTileHeight: 60,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF3B30).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    PhosphorIconsRegular.arrowUp,
                    color: Color(0xFFFF3B30),
                  ),
                ),
                title: const Text(
                  'Новый расход',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Покупка, услуга или обязательный платёж'),
                trailing: const Icon(PhosphorIconsRegular.caretRight),
                onTap: () => context.pop('/transactions/new/expense'),
              ),
              ListTile(
                minTileHeight: 60,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF34C759).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    PhosphorIconsRegular.arrowDown,
                    color: Color(0xFF34C759),
                  ),
                ),
                title: const Text(
                  'Новый доход',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Зарплата или другое поступление'),
                trailing: const Icon(PhosphorIconsRegular.caretRight),
                onTap: () => context.pop('/transactions/new/income'),
              ),
              ListTile(
                minTileHeight: 60,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    PhosphorIconsRegular.arrowsLeftRight,
                    color: primaryColor,
                  ),
                ),
                title: const Text(
                  'Перевод между счетами',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Перемещение денег или обмен валюты'),
                trailing: const Icon(PhosphorIconsRegular.caretRight),
                onTap: () => context.pop('/transfers/new'),
              ),
              ListTile(
                minTileHeight: 60,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFAF52DE).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    PhosphorIconsRegular.creditCard,
                    color: Color(0xFFAF52DE),
                  ),
                ),
                title: const Text(
                  'Создать новый счёт',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Карта, наличные, вклад или кошелёк'),
                trailing: const Icon(PhosphorIconsRegular.caretRight),
                onTap: () => context.pop('/accounts/new'),
              ),
            ],
          ),
        ),
      ),
    );

    if (result != null && context.mounted) {
      if (result is TransactionTemplate) {
        await context.push('/transactions/new/${result.type}', extra: result);
      } else if (result is String) {
        await context.push(result);
      }
      if (context.mounted) {
        await _refreshAll();
      }
    }
  }

  Widget _buildMonthComparisonCard({
    required BuildContext context,
    required ThemeData theme,
    required bool isDark,
    required Color cardBg,
    required String baseSymbol,
    required NumberFormat formatter,
    required ReportsController reports,
    required double currentMonthExpense,
    required double currentMonthIncome,
  }) {
    final comparison = reports.comparison;
    final curExpense = comparison?.current.expense ?? currentMonthExpense;
    final prevExpense = comparison?.previous.expense ?? 0.0;
    final expenseDiffPct = comparison?.expensePercentChange ??
        (prevExpense > 0 ? ((curExpense - prevExpense) / prevExpense * 100) : 0.0);

    final curIncome = comparison?.current.income ?? currentMonthIncome;
    final prevIncome = comparison?.previous.income ?? 0.0;
    final incomeDiffPct = comparison?.incomePercentChange ??
        (prevIncome > 0 ? ((curIncome - prevIncome) / prevIncome * 100) : 0.0);

    final curNet = curIncome - curExpense;
    final prevNet = prevIncome - prevExpense;
    final netDiff = curNet - prevNet;

    final unselectedText = isDark ? const Color(0xFF94A3B8) : const Color(0xFF8E8E93);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      PhosphorIconsRegular.chartLineUp,
                      size: 18,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Сравнение с прошлым месяцем',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => context.push('/reports'),
                child: Icon(
                  PhosphorIconsRegular.caretRight,
                  size: 18,
                  color: unselectedText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              // 1. Расходы
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Расходы',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: unselectedText),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatter.format(curExpense)} $baseSymbol',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          expenseDiffPct <= 0 ? PhosphorIconsRegular.arrowDownRight : PhosphorIconsRegular.arrowUpRight,
                          size: 12,
                          color: expenseDiffPct <= 0 ? const Color(0xFF34C759) : const Color(0xFFFF3B30),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${expenseDiffPct.abs().toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: expenseDiffPct <= 0 ? const Color(0xFF34C759) : const Color(0xFFFF3B30),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 44, color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA)),
              const SizedBox(width: 12),
              // 2. Доходы
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Доходы',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: unselectedText),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatter.format(curIncome)} $baseSymbol',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          incomeDiffPct >= 0 ? PhosphorIconsRegular.arrowUpRight : PhosphorIconsRegular.arrowDownRight,
                          size: 12,
                          color: incomeDiffPct >= 0 ? const Color(0xFF34C759) : const Color(0xFFFF3B30),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${incomeDiffPct.abs().toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: incomeDiffPct >= 0 ? const Color(0xFF34C759) : const Color(0xFFFF3B30),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 44, color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA)),
              const SizedBox(width: 12),
              // 3. Свободный остаток
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Свободный остаток',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: unselectedText),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatter.format(curNet)} $baseSymbol',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: curNet >= 0 ? const Color(0xFF34C759) : const Color(0xFFFF3B30),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          netDiff >= 0 ? PhosphorIconsRegular.trendUp : PhosphorIconsRegular.trendDown,
                          size: 12,
                          color: netDiff >= 0 ? const Color(0xFF34C759) : const Color(0xFFFF3B30),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            '${netDiff >= 0 ? '+' : ''}${formatter.format(netDiff)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: netDiff >= 0 ? const Color(0xFF34C759) : const Color(0xFFFF3B30),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingPaymentsSection({
    required BuildContext context,
    required ThemeData theme,
    required bool isDark,
    required Color cardBg,
    required String baseSymbol,
    required NumberFormat formatter,
    required LoansController loansCtrl,
    required DebtsController debtsCtrl,
    required GoalsController goalsCtrl,
  }) {
    final unselectedText = isDark ? const Color(0xFF94A3B8) : const Color(0xFF8E8E93);

    final items = <_UpcomingPaymentItem>[];

    // 1. Loans
    for (final loan in loansCtrl.loans.where((l) => l.status == 'active' && l.remainingPrincipal > 0)) {
      items.add(
        _UpcomingPaymentItem(
          category: 'Кредит',
          title: loan.name,
          subtitle: loan.bankName ?? 'Банк',
          amountText: '${formatter.format(loan.monthlyPayment)} ${loan.currencySymbol}',
          dateLabel: loan.nextPaymentDate != null ? 'до ${loan.nextPaymentDate}' : 'ежемесячно',
          badgeText: loan.daysUntilNextPayment != null ? 'через ${loan.daysUntilNextPayment} дн.' : null,
          color: const Color(0xFFE11D48),
          icon: PhosphorIconsRegular.bank,
          onTap: () => context.push('/loans/${loan.id}'),
        ),
      );
    }

    // 2. Debts (I owe)
    for (final debt in debtsCtrl.debts.where((d) => !d.isSettled && d.type == 'i_owe')) {
      final days = debt.daysUntilDue;
      items.add(
        _UpcomingPaymentItem(
          category: 'Долг',
          title: debt.personName,
          subtitle: 'К возврату',
          amountText: '${formatter.format(debt.remainingAmount)} ${debt.currency?.symbol ?? baseSymbol}',
          dateLabel: debt.dueDate != null ? 'до ${DateFormat('dd.MM').format(debt.dueDate!)}' : 'без срока',
          badgeText: days != null ? (days < 0 ? 'просрочено' : 'через $days дн.') : null,
          color: const Color(0xFF8B5CF6),
          icon: PhosphorIconsRegular.handshake,
          onTap: () => context.push('/debts/${debt.id}'),
        ),
      );
    }

    // 3. Goals
    for (final goal in goalsCtrl.goals.where((g) => g.status == 'active' && g.monthlyRequired > 0)) {
      items.add(
        _UpcomingPaymentItem(
          category: 'Цель',
          title: goal.name,
          subtitle: 'Взнос за месяц',
          amountText: '${formatter.format(goal.monthlyRequired)} ${goal.currency?.symbol ?? baseSymbol}',
          dateLabel: 'до ${DateFormat('dd.MM.yyyy').format(goal.targetDate)}',
          badgeText: goal.daysRemaining > 0 ? '${goal.daysRemaining} дн.' : null,
          color: const Color(0xFF00A389),
          icon: PhosphorIconsRegular.flag,
          onTap: () => context.push('/investments'),
        ),
      );
    }

    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                PhosphorIconsRegular.checkCircle,
                size: 18,
                color: Color(0xFF10B981),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ближайшие платежи',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Все кредиты, долги и цели под контролем — обязательств нет.',
                    style: TextStyle(fontSize: 12, color: unselectedText),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(PhosphorIconsRegular.calendarCheck, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Ближайшие платежи',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE11D48).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${items.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFE11D48),
                    ),
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () => context.push('/loans'),
              child: Text(
                'Все',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 122,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: item.onTap,
                child: Container(
                  width: 220,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
                      width: 0.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: item.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(item.icon, size: 12, color: item.color),
                                const SizedBox(width: 4),
                                Text(
                                  item.category,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: item.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (item.badgeText != null)
                            Text(
                              item.badgeText!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: unselectedText,
                              ),
                            ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.amountText,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      Text(
                        item.dateLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: unselectedText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _UpcomingPaymentItem {
  final String category;
  final String title;
  final String subtitle;
  final String amountText;
  final String dateLabel;
  final String? badgeText;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _UpcomingPaymentItem({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.dateLabel,
    this.badgeText,
    required this.color,
    required this.icon,
    required this.onTap,
  });
}

String _plainTemplateAmount(double value) =>
    value.toStringAsFixed(2).replaceFirst(RegExp(r'\.00$'), '');

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        onLongPress:
            onTap, // Срабатывает и при удержании, чтобы не путать пользователя
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppLayout.minimumTouchTarget + 34,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentTransactionsSection extends StatelessWidget {
  const _RecentTransactionsSection();

  Future<void> _deleteTransaction(
    BuildContext context,
    FinanceTransaction transaction,
  ) async {
    final isTransfer = transaction.isTransfer;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isTransfer ? 'Отменить перевод?' : 'Удалить операцию?'),
        content: Text(
          isTransfer
              ? 'Средства будут возвращены на исходный счёт.'
              : 'Баланс счёта будет автоматически пересчитан.',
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
            child: Text(isTransfer ? 'Отменить перевод' : 'Удалить'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      if (isTransfer) {
        await context.read<FinanceController>().deleteTransfer(
          transaction.transferId ?? transaction.transfer!.id,
        );
      } else {
        await context.read<FinanceController>().deleteTransaction(
          transaction.id,
        );
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isTransfer ? 'Перевод отменён' : 'Операция удалена',
            ),
          ),
        );
        context.read<FinanceController>().loadDashboard();
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceAll('Exception: ', '')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceController>();
    final primaryColor = Theme.of(context).colorScheme.primary;
    final transactions = finance.transactions.take(5).toList();
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );

    if (transactions.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Последние операции',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            TextButton(
              onPressed: () => context.push('/transactions'),
              child: const Text(
                'Все',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...transactions.map((tx) {
          final isIncome = tx.type == 'income';
          final isTransfer = tx.isTransfer;
          final color = isTransfer
              ? primaryColor
              : (isIncome ? const Color(0xFF34C759) : const Color(0xFFFF3B30));

          final icon = isTransfer
              ? PhosphorIconsRegular.arrowsLeftRight
              : (isIncome
                    ? PhosphorIconsRegular.arrowDown
                    : PhosphorIconsRegular.arrowUp);

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () async {
                if (tx.isTransfer) {
                  await context.push('/transfers/edit', extra: tx);
                } else {
                  await context.push('/transactions/edit', extra: tx);
                }
                if (context.mounted) finance.loadDashboard();
              },
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              title: Text(
                tx.displayTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${DateFormat('dd.MM.yyyy HH:mm').format(tx.transactionDate)} • ${tx.account.name}'
                '${tx.description != null && tx.description!.isNotEmpty ? ' (${tx.description})' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${isTransfer ? '' : (isIncome ? '+' : '-')}${formatter.format(tx.amount)} ${tx.account.currency.symbol}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: color,
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      PhosphorIconsRegular.dotsThreeVertical,
                      size: 20,
                      color: Color(0xFF8E8E93),
                    ),
                    onSelected: (value) async {
                      if (value == 'edit') {
                        if (tx.isTransfer) {
                          await context.push('/transfers/edit', extra: tx);
                        } else {
                          await context.push('/transactions/edit', extra: tx);
                        }
                        if (context.mounted) finance.loadDashboard();
                      } else if (value == 'delete') {
                        _deleteTransaction(context, tx);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Изменить')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Удалить',
                          style: TextStyle(color: Color(0xFFFF3B30)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _HomeSectionSwitcher extends StatelessWidget {
  const _HomeSectionSwitcher({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF16191E) : const Color(0xFFF1F5F9);

    final items = const [
      ('expense', 'Расходы'),
      ('income', 'Доходы'),
      ('accounts', 'Счета'),
      ('plan', 'План'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = value == item.$1;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(item.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.3,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : (isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B)),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PeriodFilterList extends StatelessWidget {
  const _PeriodFilterList({
    required this.isDark,
    required this.onPickCustomRange,
  });

  final bool isDark;
  final VoidCallback onPickCustomRange;

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsController>();
    final activePreset = reports.preset;
    final primaryColor = Theme.of(context).colorScheme.primary;

    final presets = const [
      PeriodPreset.thisWeek,
      PeriodPreset.thisMonth,
      PeriodPreset.threeMonths,
      PeriodPreset.thisYear,
      PeriodPreset.custom,
    ];

    final customLabel = activePreset == PeriodPreset.custom
        ? '${DateFormat('d MMM', 'ru').format(reports.fromDate)} — ${DateFormat('d MMM', 'ru').format(reports.toDate)}'
        : 'Произвольно';

    return Column(
      children: presets.map((preset) {
        final isSelected = activePreset == preset;
        final label = preset == PeriodPreset.custom
            ? customLabel
            : preset.label;

        return ListTile(
          onTap: () {
            if (preset == PeriodPreset.custom) {
              onPickCustomRange();
            } else {
              reports.selectPreset(preset);
              Navigator.pop(context);
            }
          },
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          tileColor: isSelected
              ? primaryColor.withValues(alpha: 0.1)
              : Colors.transparent,
          title: Text(
            label,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? primaryColor
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
          trailing: isSelected
              ? Icon(PhosphorIconsRegular.checkCircle, color: primaryColor)
              : null,
          leading: preset == PeriodPreset.custom
              ? Icon(
                  PhosphorIconsRegular.calendar,
                  color: isSelected ? primaryColor : Colors.grey,
                )
              : null,
        );
      }).toList(),
    );
  }
}
