import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_icons.dart';
import '../../models/finance_transaction.dart';
import '../auth/auth_controller.dart';
import 'finance_controller.dart';

class ExpenseCalendarScreen extends StatefulWidget {
  const ExpenseCalendarScreen({super.key});

  @override
  State<ExpenseCalendarScreen> createState() => _ExpenseCalendarScreenState();
}

class _ExpenseCalendarScreenState extends State<ExpenseCalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  List<FinanceTransaction> _transactions = const [];
  bool _isLoading = true;
  bool _usingCachedData = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMonth());
  }

  Future<void> _loadMonth() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _usingCachedData = false;
      _error = null;
    });

    final from = DateTime(_visibleMonth.year, _visibleMonth.month);
    final to = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0);
    try {
      final items = await context
          .read<FinanceController>()
          .getTransactionsForPeriod(from: from, to: to);
      if (!mounted) return;
      setState(() => _transactions = items);
    } catch (error) {
      if (!mounted) return;
      final cached = context.read<FinanceController>().transactions.where((
        item,
      ) {
        final date = item.transactionDate;
        return !date.isBefore(from) &&
            date.isBefore(DateTime(to.year, to.month, to.day + 1));
      }).toList();
      debugPrint('Expense calendar load error: $error');
      setState(() {
        if (cached.isNotEmpty) {
          _transactions = cached;
          _usingCachedData = true;
        } else {
          _error = 'Не удалось загрузить операции за месяц';
        }
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _changeMonth(int offset) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + offset);
    final now = DateTime.now();
    setState(() {
      _visibleMonth = next;
      _selectedDate = next.year == now.year && next.month == now.month
          ? DateTime(now.year, now.month, now.day)
          : next;
    });
    _loadMonth();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  double _baseAmount(FinanceTransaction transaction) =>
      transaction.amountInBaseCurrency ?? transaction.amount;

  List<FinanceTransaction> get _selectedTransactions =>
      _transactions
          .where((item) => _isSameDay(item.transactionDate, _selectedDate))
          .toList()
        ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));

  Map<int, double> get _dailyExpenses {
    final result = <int, double>{};
    for (final transaction in _transactions) {
      if (transaction.type != 'expense' || transaction.isTransfer) continue;
      result.update(
        transaction.transactionDate.day,
        (value) => value + _baseAmount(transaction),
        ifAbsent: () => _baseAmount(transaction),
      );
    }
    return result;
  }

  Set<int> get _incomeDays => _transactions
      .where((item) => item.type == 'income' && !item.isTransfer)
      .map((item) => item.transactionDate.day)
      .toSet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currency =
        context.watch<AuthController>().user?.baseCurrency?.symbol ?? 'сом';
    final expenses = _dailyExpenses;
    final incomeDays = _incomeDays;
    final maxExpense = expenses.values.fold<double>(
      0,
      (maximum, value) => value > maximum ? value : maximum,
    );
    final monthlyExpense = expenses.values.fold<double>(0, (a, b) => a + b);
    final monthlyIncome = _transactions
        .where((item) => item.type == 'income' && !item.isTransfer)
        .fold<double>(0, (sum, item) => sum + _baseAmount(item));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Календарь расходов'),
        actions: [
          IconButton(
            tooltip: 'Текущий месяц',
            onPressed: () {
              final now = DateTime.now();
              setState(() {
                _visibleMonth = DateTime(now.year, now.month);
                _selectedDate = DateTime(now.year, now.month, now.day);
              });
              _loadMonth();
            },
            icon: const Icon(PhosphorIconsRegular.calendar),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadMonth,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _MonthSummary(
              month: _visibleMonth,
              expense: monthlyExpense,
              income: monthlyIncome,
              currency: currency,
              onPrevious: () => _changeMonth(-1),
              onNext: () => _changeMonth(1),
            ),
            if (_usingCachedData) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.lightning,
                      size: 18,
                      color: Color(0xFFB77900),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Показаны сохранённые данные',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB77900),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF2C2C2E)
                      : const Color(0xFFE5E5EA),
                ),
              ),
              child: Column(
                children: [
                  const _WeekdayHeader(),
                  const SizedBox(height: 8),
                  if (_isLoading)
                    const SizedBox(
                      height: 284,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null)
                    SizedBox(
                      height: 284,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              PhosphorIconsRegular.cloudSlash,
                              size: 32,
                            ),
                            const SizedBox(height: 8),
                            Text(_error!, textAlign: TextAlign.center),
                            TextButton(
                              onPressed: _loadMonth,
                              child: const Text('Повторить'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    _CalendarGrid(
                      month: _visibleMonth,
                      selectedDate: _selectedDate,
                      expenses: expenses,
                      incomeDays: incomeDays,
                      maxExpense: maxExpense,
                      onSelected: (date) =>
                          setState(() => _selectedDate = date),
                    ),
                  const SizedBox(height: 14),
                  const _CalendarLegend(),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SelectedDaySection(
              date: _selectedDate,
              transactions: _selectedTransactions,
              baseAmount: _baseAmount,
              baseCurrency: currency,
              onTransactionTap: (transaction) async {
                await context.push('/transactions/edit', extra: transaction);
                if (mounted) await _loadMonth();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthSummary extends StatelessWidget {
  const _MonthSummary({
    required this.month,
    required this.expense,
    required this.income,
    required this.currency,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final double expense;
  final double income;
  final String currency;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );
    final monthName = DateFormat('LLLL y', 'ru').format(month);
    final title = monthName[0].toUpperCase() + monthName.substring(1);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton.filledTonal(
                tooltip: 'Предыдущий месяц',
                onPressed: onPrevious,
                icon: const Icon(PhosphorIconsRegular.caretLeft),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Следующий месяц',
                onPressed: onNext,
                icon: const Icon(PhosphorIconsRegular.caretRight),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SummaryValue(
                  label: 'Расходы',
                  value: '${formatter.format(expense)} $currency',
                  color: const Color(0xFFFF3B30),
                ),
              ),
              Container(width: 1, height: 42, color: theme.dividerColor),
              Expanded(
                child: _SummaryValue(
                  label: 'Доходы',
                  value: '${formatter.format(income)} $currency',
                  color: const Color(0xFF34C759),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  @override
  Widget build(BuildContext context) => Row(
    children: const ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС']
        .map(
          (day) => Expanded(
            child: Text(
              day,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF8E8E93),
              ),
            ),
          ),
        )
        .toList(),
  );
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.month,
    required this.selectedDate,
    required this.expenses,
    required this.incomeDays,
    required this.maxExpense,
    required this.onSelected,
  });

  final DateTime month;
  final DateTime selectedDate;
  final Map<int, double> expenses;
  final Set<int> incomeDays;
  final double maxExpense;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(month.year, month.month).weekday;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final cells = firstWeekday - 1 + daysInMonth;
    final rowCount = (cells / 7).ceil();
    final itemCount = rowCount * 7;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
        childAspectRatio: 0.88,
      ),
      itemBuilder: (context, index) {
        final day = index - (firstWeekday - 1) + 1;
        if (day < 1 || day > daysInMonth) return const SizedBox();
        final date = DateTime(month.year, month.month, day);
        final amount = expenses[day] ?? 0.0;
        final ratio = maxExpense == 0
            ? 0.0
            : (amount / maxExpense).clamp(0.0, 1.0).toDouble();
        final selected = DateUtils.isSameDay(date, selectedDate);
        final today = DateUtils.isSameDay(date, DateTime.now());
        final fill = _fillColor(context, amount, ratio);
        final textColor = amount == 0
            ? Theme.of(context).colorScheme.onSurface
            : _levelColor(ratio);

        return Semantics(
          button: true,
          selected: selected,
          label: '$day, расходы ${amount.toStringAsFixed(0)}',
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onSelected(date),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : today
                      ? Theme.of(context).colorScheme.primary
                            .withValues(alpha: 0.4)
                      : Colors.transparent,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    '$day',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: selected || amount > 0
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                  if (incomeDays.contains(day))
                    Positioned(
                      bottom: 5,
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: Color(0xFF00A389),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Color _levelColor(double ratio) {
    if (ratio <= 0.34) return const Color(0xFF16835B);
    if (ratio <= 0.67) return const Color(0xFFB77900);
    return const Color(0xFFC93434);
  }

  Color _fillColor(BuildContext context, double amount, double ratio) {
    if (amount == 0) return Colors.transparent;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _levelColor(ratio).withValues(alpha: isDark ? 0.28 : 0.16);
  }
}

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend();

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 14,
    runSpacing: 8,
    children: const [
      _LegendItem(color: Color(0xFF16835B), label: 'Низкие'),
      _LegendItem(color: Color(0xFFB77900), label: 'Средние'),
      _LegendItem(color: Color(0xFFC93434), label: 'Высокие'),
      _LegendItem(color: Color(0xFF00A389), label: 'Есть доход', dot: true),
    ],
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.dot = false,
  });

  final Color color;
  final String label;
  final bool dot;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: dot ? 7 : 12,
        height: dot ? 7 : 12,
        decoration: BoxDecoration(
          color: dot ? color : color.withValues(alpha: 0.2),
          shape: dot ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: dot ? null : BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(
          color: Color(0xFF8E8E93),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _SelectedDaySection extends StatelessWidget {
  const _SelectedDaySection({
    required this.date,
    required this.transactions,
    required this.baseAmount,
    required this.baseCurrency,
    required this.onTransactionTap,
  });

  final DateTime date;
  final List<FinanceTransaction> transactions;
  final double Function(FinanceTransaction transaction) baseAmount;
  final String baseCurrency;
  final ValueChanged<FinanceTransaction> onTransactionTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );
    final expense = transactions
        .where((item) => item.type == 'expense' && !item.isTransfer)
        .fold<double>(0, (sum, item) => sum + baseAmount(item));
    final income = transactions
        .where((item) => item.type == 'income' && !item.isTransfer)
        .fold<double>(0, (sum, item) => sum + baseAmount(item));
    var dateTitle = DateFormat('EEEE, d MMMM', 'ru').format(date);
    dateTitle = dateTitle[0].toUpperCase() + dateTitle.substring(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                dateTitle,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '${expense > 0 ? '−' : ''}${formatter.format(expense)} $baseCurrency',
              style: const TextStyle(
                color: Color(0xFFFF3B30),
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        if (income > 0) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '+${formatter.format(income)} $baseCurrency дохода',
              style: const TextStyle(
                color: Color(0xFF34C759),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (transactions.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              children: [
                Icon(
                  PhosphorIconsRegular.calendarCheck,
                  color: Color(0xFF8E8E93),
                ),
                SizedBox(height: 8),
                Text(
                  'В этот день операций не было',
                  style: TextStyle(color: Color(0xFF8E8E93)),
                ),
              ],
            ),
          )
        else
          ...transactions.map((transaction) {
            final isIncome = transaction.type == 'income';
            final color = isIncome
                ? const Color(0xFF34C759)
                : transaction.isTransfer
                ? const Color(0xFF3B82F6)
                : AppIcons.categoryColor(transaction.category?.name);
            final symbol = transaction.account.currency.symbol;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onTransactionTap(transaction),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        AppIconBadge(
                          icon: transaction.isTransfer
                              ? PhosphorIconsRegular.arrowsLeftRight
                              : AppIcons.categoryIcon(
                                  transaction.category?.name,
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
                                transaction.displayTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${transaction.account.name} • ${DateFormat('HH:mm').format(transaction.transactionDate)}',
                                style: const TextStyle(
                                  color: Color(0xFF8E8E93),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${isIncome
                              ? '+'
                              : transaction.isTransfer
                              ? ''
                              : '−'}${formatter.format(transaction.amount)} $symbol',
                          style: TextStyle(
                            color: color,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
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
