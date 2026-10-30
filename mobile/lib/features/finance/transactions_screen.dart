import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/state_views.dart';
import '../../models/finance_transaction.dart';
import '../auth/auth_controller.dart';
import 'finance_controller.dart';
import 'transaction_template.dart';

enum _OperationFilter { all, expense, income, transfer }

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  _OperationFilter _filter = _OperationFilter.all;
  String? _accountId;
  DateTimeRange? _period;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() => context.read<FinanceController>().loadTransactions(
    type: switch (_filter) {
      _OperationFilter.expense => 'expense',
      _OperationFilter.income => 'income',
      _ => null,
    },
    accountId: _accountId,
    from: _period?.start,
    to: _period?.end,
  );

  void _resetFilters() {
    setState(() {
      _filter = _OperationFilter.all;
      _accountId = null;
      _period = null;
      _searchQuery = '';
      _searchController.clear();
    });
    _load();
  }

  Future<void> _selectPeriod() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: _period,
      helpText: 'Выберите период',
    );
    if (selected != null) {
      setState(() => _period = selected);
      await _load();
    }
  }

  Future<void> _delete(FinanceTransaction transaction) async {
    final isTransfer = transaction.isTransfer;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isTransfer ? 'Отменить перевод?' : 'Удалить операцию?'),
        content: Text(
          isTransfer
              ? 'Средства будут возвращены на исходный счёт.'
              : 'Баланс счёта будет автоматически пересчитан.',
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => context.pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(isTransfer ? 'Отменить перевод' : 'Удалить', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      if (isTransfer) {
        await context.read<FinanceController>().deleteTransfer(
          transaction.transferId!,
        );
      } else {
        await context.read<FinanceController>().deleteTransaction(
          transaction.id,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isTransfer ? 'Перевод отменён' : 'Операция удалена'),
            backgroundColor: const Color(0xFF34C759), // Success
          ),
        );
        await _load();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString()),
            backgroundColor: const Color(0xFFFF3B30), // Error
          )
        );
      }
    }
  }

  Map<String, List<FinanceTransaction>> _groupTransactionsByDate(
    List<FinanceTransaction> list,
  ) {
    final Map<String, List<FinanceTransaction>> grouped = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final tx in list) {
      final txDate = DateTime(
        tx.transactionDate.year,
        tx.transactionDate.month,
        tx.transactionDate.day,
      );

      String dateHeader;
      if (txDate == today) {
        dateHeader = 'Сегодня, ${DateFormat('d MMMM', 'ru').format(txDate)}';
      } else if (txDate == yesterday) {
        dateHeader = 'Вчера, ${DateFormat('d MMMM', 'ru').format(txDate)}';
      } else {
        dateHeader = DateFormat('EEEE, d MMMM y', 'ru').format(txDate);
        dateHeader = dateHeader[0].toUpperCase() + dateHeader.substring(1);
      }

      grouped.putIfAbsent(dateHeader, () => []).add(tx);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final unselectedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final primaryColor = theme.colorScheme.primary;

    final finance = context.watch<FinanceController>();
    var visible = _filter == _OperationFilter.transfer
        ? finance.transactions.where((item) => item.isTransfer).toList()
        : finance.transactions;

    if (_searchQuery.trim().isNotEmpty) {
      final query = _searchQuery.trim().toLowerCase();
      visible = visible.where((t) {
        final titleMatch = t.displayTitle.toLowerCase().contains(query);
        final descMatch = t.description?.toLowerCase().contains(query) ?? false;
        final accMatch = t.account.name.toLowerCase().contains(query);
        return titleMatch || descMatch || accMatch;
      }).toList();
    }

    final groupedMap = _groupTransactionsByDate(visible);
    final bool hasActiveFilters =
        _filter != _OperationFilter.all ||
        _accountId != null ||
        _period != null ||
        _searchQuery.isNotEmpty;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('История операций')),
      body: RefreshIndicator(
        onRefresh: _load,
        color: primaryColor,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 132),
          children: [
            // Search Input Field
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'Поиск по категории, заметке...',
                  hintStyle: TextStyle(
                    color: unselectedText.withValues(alpha: 0.6),
                    fontSize: 15,
                  ),
                  prefixIcon: const Icon(
                    PhosphorIconsRegular.magnifyingGlass,
                    size: 22,
                    color: Color(0xFF8E8E93),
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(PhosphorIconsRegular.x, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Segmented Type Switcher
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF16191E)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  _TypePill(
                    title: 'Все',
                    isSelected: _filter == _OperationFilter.all,
                    onTap: () {
                      setState(() => _filter = _OperationFilter.all);
                      _load();
                    },
                  ),
                  _TypePill(
                    title: 'Расходы',
                    isSelected: _filter == _OperationFilter.expense,
                    onTap: () {
                      setState(() => _filter = _OperationFilter.expense);
                      _load();
                    },
                  ),
                  _TypePill(
                    title: 'Доходы',
                    isSelected: _filter == _OperationFilter.income,
                    onTap: () {
                      setState(() => _filter = _OperationFilter.income);
                      _load();
                    },
                  ),
                  _TypePill(
                    title: 'Переводы',
                    isSelected: _filter == _OperationFilter.transfer,
                    onTap: () {
                      setState(() => _filter = _OperationFilter.transfer);
                      _load();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Filter Chips (Account & Period) with 48px touch targets
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      setState(() => _accountId = value.isEmpty ? null : value);
                      _load();
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: '', child: Text('Все счета')),
                      ...finance.accounts
                          .where((item) => !item.isArchived)
                          .map(
                            (account) => PopupMenuItem(
                              value: account.id,
                              child: Text(account.name),
                            ),
                          ),
                    ],
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _accountId != null
                              ? primaryColor.withValues(alpha: 0.15)
                              : cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _accountId != null
                                ? primaryColor
                                : const Color(0xFFE5E5EA),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              PhosphorIconsRegular.wallet,
                              size: 18,
                              color: _accountId != null
                                  ? primaryColor
                                  : const Color(0xFF8E8E93),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _accountId == null
                                  ? 'Все счета'
                                  : finance.accounts
                                            .where(
                                              (item) => item.id == _accountId,
                                            )
                                            .firstOrNull
                                            ?.name ??
                                        'Счёт',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _accountId != null ? primaryColor : null,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              PhosphorIconsRegular.caretDown,
                              size: 20,
                              color: _accountId != null
                                  ? primaryColor
                                  : const Color(0xFF8E8E93),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: _selectPeriod,
                      borderRadius: BorderRadius.circular(16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _period != null
                                ? primaryColor.withValues(alpha: 0.15)
                                : cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _period != null
                                  ? primaryColor
                                  : const Color(0xFFE5E5EA),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                PhosphorIconsRegular.calendar,
                                size: 18,
                                color: _period != null
                                    ? primaryColor
                                    : const Color(0xFF8E8E93),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _period == null
                                    ? 'За всё время'
                                    : '${DateFormat('dd.MM.yy').format(_period!.start)} – ${DateFormat('dd.MM.yy').format(_period!.end)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _period != null ? primaryColor : null,
                                ),
                              ),
                              if (_period != null) ...[
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () {
                                    setState(() => _period = null);
                                    _load();
                                  },
                                  child: Icon(
                                    PhosphorIconsRegular.x,
                                    size: 18,
                                    color: primaryColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (finance.isLoading && visible.isEmpty)
              const Padding(
                padding: EdgeInsets.all(40),
                child: LoadingStateView(message: 'Загрузка операций...'),
              )
            else if (finance.errorMessage != null)
              ErrorStateView(message: finance.errorMessage!, onRetry: _load)
            else if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: EmptyStateView(
                  title: 'Операции не найдены',
                  subtitle: hasActiveFilters
                      ? 'Попробуйте изменить параметры поиска или сбросить активные фильтры.'
                      : 'У вас пока нет зафиксированных операций.',
                  icon: PhosphorIconsRegular.receipt,
                  actionLabel: hasActiveFilters
                      ? 'Сбросить фильтры'
                      : 'Добавить расход',
                  onAction: hasActiveFilters
                      ? _resetFilters
                      : () => context.push('/transactions/new/expense'),
                ),
              )
            else
              AnimatedSize(
                duration: AppMotion.normal,
                curve: AppMotion.standard,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: AppMotion.normal,
                  switchInCurve: AppMotion.standard,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                  ),
                  child: Column(
                    key: ValueKey(visible.map((item) => item.id).join(',')),
                    children: groupedMap.entries.map((entry) {
                      final dateTitle = entry.key;
                      final items = entry.value;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                            child: Text(
                              dateTitle,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: unselectedText,
                              ),
                            ),
                          ),
                          ...items.map(
                            (transaction) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _OperationTile(
                                transaction: transaction,
                                onEdit: () async {
                                  if (transaction.isTransfer) {
                                    await context.push(
                                      '/transfers/edit',
                                      extra: transaction,
                                    );
                                  } else {
                                    await context.push(
                                      '/transactions/edit',
                                      extra: transaction,
                                    );
                                  }
                                  if (mounted) await _load();
                                },
                                onDelete: () => _delete(transaction),
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
          ],
        ),
      ),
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
}

class _TypePill extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypePill({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Expanded(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? primaryColor : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : const Color(0xFF8E8E93),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showAddMenu(BuildContext context) async {
  final primaryColor = Theme.of(context).colorScheme.primary;
  const templateStore = TransactionTemplateStore();
  final userId = context.read<AuthController>().user?.id ?? 'local';
  final templates = await templateStore.load(userId);
  if (!context.mounted) return;

  final result = await showModalBottomSheet<Object>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Добавить операцию',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          if (templates.isNotEmpty) ...[
            ...templates
                .take(3)
                .map(
                  (template) => ListTile(
                    leading: Icon(
                      PhosphorIconsRegular.bookmark,
                      color: template.type == 'income'
                          ? const Color(0xFF34C759)
                          : const Color(0xFFFF3B30),
                    ),
                    title: Text(
                      template.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      template.amount
                          .toStringAsFixed(2)
                          .replaceFirst(RegExp(r'\.00$'), ''),
                    ),
                    trailing: const Icon(PhosphorIconsRegular.caretRight),
                    onTap: () => context.pop(template),
                  ),
                ),
            const Divider(),
          ],
          ListTile(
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
              'Расход',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Покупка, услуга или выплата'),
            trailing: const Icon(PhosphorIconsRegular.caretRight),
            onTap: () => context.pop('/transactions/new/expense'),
          ),
          ListTile(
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
              'Доход',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Зарплата, поступление, перевод'),
            trailing: const Icon(PhosphorIconsRegular.caretRight),
            onTap: () => context.pop('/transactions/new/income'),
          ),
          ListTile(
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
            subtitle: const Text('Обмен валюты, перевод себе'),
            trailing: const Icon(PhosphorIconsRegular.caretRight),
            onTap: () => context.pop('/transfers/new'),
          ),
          const SizedBox(height: 12),
        ],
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
      await context.read<FinanceController>().loadDashboard();
    }
  }
}

class _OperationTile extends StatelessWidget {
  const _OperationTile({required this.transaction, this.onEdit, this.onDelete});

  final FinanceTransaction transaction;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    final isIncome =
        transaction.type == 'income' || transaction.type == 'transfer_in';
    final isTransfer = transaction.isTransfer;
    final color = isTransfer
        ? primaryColor
        : (isIncome ? const Color(0xFF34C759) : const Color(0xFFFF3B30));

    final icon = isTransfer
        ? PhosphorIconsRegular.arrowsLeftRight
        : AppIcons.categoryIcon(transaction.category?.name);

    final timeStr = DateFormat('HH:mm').format(transaction.transactionDate);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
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
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: onEdit,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: AppIconBadge(
            icon: icon,
            color: color,
            badgeSize: 42,
            borderRadius: 14,
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  transaction.displayTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (transaction.isPendingSync) ...[
                const SizedBox(width: 6),
                const Tooltip(
                  message: 'Ожидает синхронизации',
                  child: Icon(
                    PhosphorIconsRegular.arrowsClockwise,
                    size: 16,
                    color: Colors.amber,
                  ),
                ),
              ],
            ],
          ),
          subtitle: Text(
            isTransfer
                ? '$timeStr • ${transaction.description ?? 'Перевод'}'
                : '$timeStr • ${transaction.account.name}${transaction.description != null && transaction.description!.isNotEmpty ? ' (${transaction.description})' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${isTransfer ? '' : (isIncome ? '+' : '-')}${_money(transaction.amount, transaction.account.currency.symbol)}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              if (onEdit != null || onDelete != null)
                PopupMenuButton<String>(
                  icon: const Icon(
                    PhosphorIconsRegular.dotsThreeVertical,
                    size: 20,
                    color: Color(0xFF8E8E93),
                  ),
                  onSelected: (value) =>
                      value == 'edit' ? onEdit?.call() : onDelete?.call(),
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
      ),
    );
  }
}

String _money(double amount, String symbol) =>
    '${NumberFormat('#,##0.00', 'ru_RU').format(amount)} $symbol';
