import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/account.dart';
import '../../models/finance_transaction.dart';
import 'finance_controller.dart';
import 'widgets/account_deletion_sheet.dart';

class AccountDetailScreen extends StatefulWidget {
  const AccountDetailScreen({
    super.key,
    required this.accountId,
    this.initialAccount,
  });

  final String accountId;
  final Account? initialAccount;

  @override
  State<AccountDetailScreen> createState() => _AccountDetailScreenState();
}

class _AccountDetailScreenState extends State<AccountDetailScreen> {
  bool _loading = false;
  Account? _account;
  List<FinanceTransaction> _transactions = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _account = widget.initialAccount;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final controller = context.read<FinanceController>();
      final account = await controller.getAccount(widget.accountId);

      List<FinanceTransaction> transactions = const [];
      try {
        transactions = await controller.getAccountTransactions(
          widget.accountId,
        );
      } catch (txError) {
        // If account load succeeded but transactions endpoint had an issue,
        // we record error but still try to use local SQLite and controller.transactions
        _error = txError.toString();
        try {
          transactions = await controller.getLocalTransactions(
            accountId: widget.accountId,
          );
        } catch (_) {}
      }

      // Merge transactions from server with any in controller.transactions
      // for this account (case-insensitive UUID comparison)
      final existingIds = transactions.map((t) => t.id.toLowerCase()).toSet();
      final localOrDashboardMatches = controller.transactions
          .where((tx) =>
              tx.account.id.toLowerCase() == widget.accountId.toLowerCase() &&
              !existingIds.contains(tx.id.toLowerCase()))
          .toList();

      final allTransactions = [
        ...transactions,
        ...localOrDashboardMatches,
      ];
      allTransactions.sort(
        (a, b) => b.transactionDate.compareTo(a.transactionDate),
      );

      if (mounted) {
        setState(() {
          _account = account;
          _transactions = allTransactions;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _toggleArchive() async {
    if (_account == null) return;
    try {
      await context.read<FinanceController>().toggleArchiveAccount(_account!);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _account!.isArchived
                  ? 'Счёт разархивирован'
                  : 'Счёт перемещён в архив',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _confirmDelete() async {
    if (_account == null) return;
    final deleted = await showAccountDeletionFlow(context, _account!);
    if (deleted && mounted) {
      context.pop();
    }
  }

  String _money(double value, String symbol) {
    final format = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: symbol,
      decimalDigits: 2,
    );
    return format.format(value);
  }

  IconData _accountIcon(String type) {
    switch (type) {
      case 'bank_card':
        return PhosphorIconsRegular.creditCard;
      case 'bank_account':
        return PhosphorIconsRegular.bank;
      case 'deposit':
        return PhosphorIconsRegular.piggyBank;
      case 'credit_card':
        return PhosphorIconsRegular.creditCard;
      case 'electronic_wallet':
        return PhosphorIconsRegular.wallet;
      case 'investment':
        return PhosphorIconsRegular.trendUp;
      default:
        return PhosphorIconsRegular.coins;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading && _account == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Счёт')),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF1C1C1E)),
        ),
      );
    }

    if (_error != null && _account == null) {
      final isNotFound =
          _error!.contains('No query results for model') ||
          _error!.contains('404') ||
          _error!.contains('не найден');

      return Scaffold(
        appBar: AppBar(
          title: const Text('Счёт'),
          leading: IconButton(
            icon: const Icon(PhosphorIconsRegular.caretLeft),
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isNotFound
                      ? PhosphorIconsRegular.warningCircle
                      : PhosphorIconsRegular.wifiSlash,
                  size: 56,
                  color: isNotFound
                      ? const Color(0xFFFF9500)
                      : const Color(0xFFFF3B30),
                ),
                const SizedBox(height: 16),
                Text(
                  isNotFound
                      ? 'Счёт не найден на сервере.\nВозможно, он был удалён или база данных была обновлена.'
                      : _error!.replaceAll('Exception: ', ''),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 24),
                if (isNotFound) ...[
                  FilledButton.icon(
                    icon: const Icon(PhosphorIconsRegular.trash, size: 18),
                    label: const Text('Удалить из приложения'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFF3B30),
                      minimumSize: const Size(double.infinity, 46),
                    ),
                    onPressed: () async {
                      await context.read<FinanceController>().deleteAccount(
                        widget.accountId,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Устаревший счёт удалён'),
                          ),
                        );
                        context.pop();
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 46),
                    ),
                    onPressed: () => context.pop(),
                    child: const Text('Вернуться назад'),
                  ),
                ] else ...[
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Повторить'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final account = _account!;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(account.name),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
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
              tooltip: 'Импорт выписки',
              icon: const Icon(PhosphorIconsRegular.fileArrowUp, size: 22),
              onPressed: () async {
                await context.push('/imports', extra: account.id);
                await _load();
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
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
              tooltip: 'Редактировать',
              icon: const Icon(PhosphorIconsRegular.pencilSimple, size: 22),
              onPressed: () async {
                await context.push('/accounts/edit', extra: account);
                await _load();
              },
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'archive') {
                _toggleArchive();
              } else if (value == 'delete') {
                _confirmDelete();
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'archive',
                child: Row(
                  children: [
                    Icon(
                      account.isArchived
                          ? PhosphorIconsRegular.trayArrowUp
                          : PhosphorIconsRegular.archive,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      account.isArchived ? 'Разархивировать' : 'Архивировать',
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: const Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.trash,
                      color: Color(0xFFFF3B30),
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Text('Удалить', style: TextStyle(color: Color(0xFFFF3B30))),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: const Color(0xFF1C1C1E),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
          children: [
            // Account Summary Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: Theme.of(context).brightness == Brightness.dark
                      ? [const Color(0xFF1B2230), const Color(0xFF131720)]
                      : [Colors.white, const Color(0xFFF8FAFC)],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF283144)
                      : const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF00C896).withValues(alpha: 0.1)
                        : const Color(0x0C0F172A),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00A389).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          _accountIcon(account.type),
                          color: const Color(0xFF00A389),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              account.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${account.typeLabel} • ${account.currency.code}',
                              style: const TextStyle(
                                color: Color(0xFF8E8E93),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (account.isArchived)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'В архиве',
                            style: TextStyle(
                              color: Colors.amber,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Текущий баланс',
                    style: TextStyle(
                      color: Color(0xFF8E8E93),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _money(account.currentBalance, account.currency.symbol),
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                      letterSpacing: -1,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(height: 1, color: Color(0xFFE5E5EA)),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Начальный остаток',
                        style: TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        _money(account.initialBalance, account.currency.symbol),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick actions
            Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    icon: PhosphorIconsRegular.arrowUp,
                    color: const Color(0xFFFF3B30),
                    label: 'Расход',
                    onTap: () async {
                      await context.push(
                        '/transactions/new/expense',
                        extra: account.id,
                      );
                      if (context.mounted) {
                        await context.read<FinanceController>().loadDashboard();
                      }
                      await _load();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ActionButton(
                    icon: PhosphorIconsRegular.arrowDown,
                    color: const Color(0xFF34C759),
                    label: 'Доход',
                    onTap: () async {
                      await context.push(
                        '/transactions/new/income',
                        extra: account.id,
                      );
                      if (context.mounted) {
                        await context.read<FinanceController>().loadDashboard();
                      }
                      await _load();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ActionButton(
                    icon: PhosphorIconsRegular.arrowsLeftRight,
                    color: const Color(0xFF00A389),
                    label: 'Перевод',
                    onTap: () async {
                      await context.push(
                        '/transfers/new',
                        extra: account.id,
                      );
                      if (context.mounted) {
                        await context.read<FinanceController>().loadDashboard();
                      }
                      await _load();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // History header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'История операций',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  'Всего: ${_transactions.length}',
                  style: const TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_error != null && _transactions.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3CD),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFFEEBA)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.cloudSlash,
                      size: 18,
                      color: Color(0xFF856404),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Показаны локальные данные (${_error!.replaceAll('Exception: ', '')})',
                        style: const TextStyle(
                          color: Color(0xFF856404),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        PhosphorIconsRegular.arrowClockwise,
                        size: 16,
                        color: Color(0xFF856404),
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: _load,
                    ),
                  ],
                ),
              ),

            if (_loading && _transactions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(
                    color: theme.colorScheme.primary,
                  ),
                ),
              )
            else if (_error != null && _transactions.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFE5E5EA)),
                ),
                child: Column(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.warningCircle,
                      size: 40,
                      color: Color(0xFFFF9500),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Не удалось загрузить операции',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _error!.replaceAll('Exception: ', ''),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF8E8E93),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      icon: const Icon(PhosphorIconsRegular.arrowClockwise, size: 16),
                      label: const Text('Повторить'),
                      onPressed: _load,
                    ),
                  ],
                ),
              )
            else if (_transactions.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFE5E5EA)),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF2F2F7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        PhosphorIconsRegular.receipt,
                        size: 48,
                        color: Color(0xFF8E8E93),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Нет операций',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'По этому счёту пока не зафиксировано транзакций.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF8E8E93), fontSize: 14),
                    ),
                  ],
                ),
              )
            else
              ..._transactions.map(
                (tx) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TransactionTile(
                    transaction: tx,
                    onTap: () async {
                      if (!tx.isTransfer) {
                        await context.push('/transactions/edit', extra: tx);
                        await _load();
                      }
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF222834) : const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withValues(alpha: 0.25) : const Color(0x0A0F172A),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          splashColor: color.withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.18 : 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.transaction, required this.onTap});

  final FinanceTransaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome =
        transaction.type == 'income' || transaction.type == 'transfer_in';
    final isTransfer = transaction.isTransfer;
    final color = isTransfer
        ? const Color(0xFF00A389)
        : (isIncome ? const Color(0xFF34C759) : const Color(0xFFFF3B30));

    final icon = isTransfer
        ? PhosphorIconsRegular.arrowsLeftRight
        : (isIncome
              ? PhosphorIconsRegular.arrowDown
              : PhosphorIconsRegular.arrowUp);

    final amountPrefix = isTransfer ? '' : (isIncome ? '+' : '-');
    final formattedAmount =
        '$amountPrefix${NumberFormat.currency(locale: 'ru_RU', symbol: transaction.account.currency.symbol, decimalDigits: 2).format(transaction.amount)}';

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
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Text(
            transaction.displayTitle,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${DateFormat('dd.MM.yyyy HH:mm').format(transaction.transactionDate)}'
            '${transaction.description != null ? ' • ${transaction.description}' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
          ),
          trailing: Text(
            formattedAmount,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
