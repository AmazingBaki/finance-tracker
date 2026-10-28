import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/investment.dart';
import '../finance/finance_controller.dart';
import 'investments_controller.dart';

class InvestmentDetailScreen extends StatelessWidget {
  const InvestmentDetailScreen({super.key, required this.investment});

  final Investment investment;

  Future<void> _closeInvestment(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Завершить инвестицию?'),
        content: Text(
          'Вы действительно хотите отметить ${investment.isDeposit ? 'депозит' : 'облигацию'} «${investment.title}» как закрытую?',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1C1C1E),
            ),
            onPressed: () => ctx.pop(true),
            child: const Text('Завершить'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await context.read<InvestmentsController>().closeInvestment(
        investment.id,
      );
      if (context.mounted) {
        context.pop();
      }
    }
  }

  Future<void> _deleteInvestment(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить инвестицию?'),
        content: Text(
          'Вы действительно хотите удалить ${investment.isDeposit ? 'депозит' : 'облигацию'} «${investment.title}» из портфеля?',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
            ),
            onPressed: () => ctx.pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await context.read<InvestmentsController>().deleteInvestment(
        investment.id,
      );
      if (context.mounted) {
        context.pop();
      }
    }
  }

  void _showTopUpSheet(BuildContext context, Investment inv) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _TopUpDepositSheet(investment: inv),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 2,
    );

    final investments = context.watch<InvestmentsController>().investments;
    final currentInv =
        investments.where((e) => e.id == investment.id).firstOrNull ??
        investment;

    final currSymbol = currentInv.currency?.symbol ?? 'сом';
    final unselectedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(currentInv.title),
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
            child: PopupMenuButton<String>(
              icon: const Icon(
                PhosphorIconsRegular.dotsThreeVertical,
                size: 22,
              ),
              onSelected: (val) {
                if (val == 'close') {
                  _closeInvestment(context);
                } else if (val == 'delete') {
                  _deleteInvestment(context);
                }
              },
              itemBuilder: (ctx) => [
                if (currentInv.isActive)
                  const PopupMenuItem(
                    value: 'close',
                    child: Row(
                      children: [
                        Icon(PhosphorIconsRegular.checkCircle, size: 20),
                        SizedBox(width: 10),
                        Text('Завершить / Закрыть'),
                      ],
                    ),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.trash,
                        color: Color(0xFFFF3B30),
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Удалить',
                        style: TextStyle(color: Color(0xFFFF3B30)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async =>
            context.read<InvestmentsController>().loadInvestments(),
        color: const Color(0xFF1C1C1E),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            // Header Card
            Container(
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
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: currentInv.typeColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      currentInv.typeIcon,
                      size: 36,
                      color: currentInv.typeColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    currentInv.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: currentInv.typeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          currentInv.typeLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: currentInv.typeColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: currentInv.isActive
                              ? const Color(0xFF34C759).withValues(alpha: 0.1)
                              : Colors.grey.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          currentInv.isActive ? 'Активен' : 'Закрыт',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: currentInv.isActive
                                ? const Color(0xFF34C759)
                                : Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '${formatter.format(currentInv.amount)} $currSymbol',
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ставка ${currentInv.interestRate}% годовых',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: currentInv.typeColor,
                    ),
                  ),
                  if (currentInv.isActive) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: () => _showTopUpSheet(context, currentInv),
                        icon: const Icon(
                          PhosphorIconsRegular.plusCircle,
                          size: 20,
                        ),
                        label: Text(
                          currentInv.isDeposit
                              ? 'Пополнить депозит'
                              : 'Пополнить баланс',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1C1C1E),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Yield / Earnings Card
            Container(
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
                    'Доходность и выплаты',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(
                    label: 'Накоплено сегодня:',
                    value:
                        '+${formatter.format(investment.currentEarned)} $currSymbol',
                    valueColor: const Color(0xFF34C759),
                    bold: true,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),
                  _DetailRow(
                    label: 'Ожидаемый доход:',
                    value:
                        '+${formatter.format(investment.projectedProfit)} $currSymbol',
                    valueColor: const Color(0xFF00A389),
                    bold: true,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),
                  _DetailRow(
                    label: 'Итого к получению:',
                    value:
                        '${formatter.format(investment.totalProjectedAmount)} $currSymbol',
                    bold: true,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),
                  _DetailRow(
                    label: 'Выплаты:',
                    value: investment.payoutPeriodLabel,
                  ),
                  if (investment.periodicPayout > 0 &&
                      investment.payoutPeriod != 'at_maturity') ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    _DetailRow(
                      label: 'Выплата за период:',
                      value:
                          '≈ ${formatter.format(investment.periodicPayout)} $currSymbol',
                    ),
                  ],
                  if (investment.nextPayoutDate != null) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    _DetailRow(
                      label: 'След. выплата:',
                      value: DateFormat(
                        'd MMMM yyyy',
                        'ru',
                      ).format(investment.nextPayoutDate!),
                      valueColor: currentInv.typeColor,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Term and Progress
            Container(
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
                    'Срок и даты',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Открытие: ${DateFormat('dd.MM.yyyy').format(investment.startDate)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: unselectedText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (investment.endDate != null)
                        Text(
                          'Окончание: ${DateFormat('dd.MM.yyyy').format(investment.endDate!)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: unselectedText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 10,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: (investment.progressPercentage / 100).clamp(
                        0.0,
                        1.0,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: currentInv.typeColor,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Прошло ${investment.daysPassed} дн.',
                        style: TextStyle(fontSize: 13, color: unselectedText),
                      ),
                      Text(
                        investment.daysRemaining > 0
                            ? 'Осталось ${investment.daysRemaining} дн.'
                            : 'Завершён',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: investment.daysRemaining > 0
                              ? currentInv.typeColor
                              : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (investment.notes != null && investment.notes!.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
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
                      'Заметки',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      investment.notes!,
                      style: TextStyle(color: unselectedText, fontSize: 15),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF8E8E93),
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? const Color(0xFF1C1C1E),
          ),
        ),
      ],
    );
  }
}

class _TopUpDepositSheet extends StatefulWidget {
  const _TopUpDepositSheet({required this.investment});

  final Investment investment;

  @override
  State<_TopUpDepositSheet> createState() => _TopUpDepositSheetState();
}

class _TopUpDepositSheetState extends State<_TopUpDepositSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String? _selectedAccountId;
  final DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final accounts = context.read<FinanceController>().accounts;
    if (widget.investment.account != null) {
      _selectedAccountId = widget.investment.account!.id;
    } else if (accounts.isNotEmpty) {
      _selectedAccountId = accounts.first.id;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addQuickAmount(double val) {
    final current =
        double.tryParse(_amountController.text.replaceAll(',', '.')) ?? 0.0;
    final total = current + val;
    _amountController.text = total.toStringAsFixed(0);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) return;

    setState(() => _saving = true);
    try {
      await context.read<InvestmentsController>().topUpInvestment(
        widget.investment.id,
        amount: amount,
        accountId: _selectedAccountId,
        date: _date,
        notes: _notesController.text.trim(),
      );
      if (mounted) {
        await context.read<FinanceController>().loadDashboard();
      }
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${widget.investment.isDeposit ? 'Депозит' : 'Актив'} пополнен на ${amount.toStringAsFixed(0)} ${widget.investment.currency?.symbol ?? 'сом'}!',
            ),
            backgroundColor: const Color(0xFF34C759),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка пополнения: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<FinanceController>().accounts;
    final currSymbol = widget.investment.currency?.symbol ?? 'сом';

    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.investment.isDeposit
                    ? 'Пополнить депозит'
                    : 'Пополнить актив',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),

              // Amount input
              TextFormField(
                controller: _amountController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  labelText: 'Сумма пополнения',
                  suffixText: currSymbol,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Введите сумму';
                  final parsed = double.tryParse(val.replaceAll(',', '.'));
                  if (parsed == null || parsed <= 0) return 'Укажите сумму';
                  return null;
                },
              ),
              const SizedBox(height: 10),

              // Quick amount pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [1000.0, 5000.0, 10000.0, 50000.0].map((quick) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text('+${formatter.format(quick)} $currSymbol'),
                        onPressed: () => _addQuickAmount(quick),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              if (accounts.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: _selectedAccountId,
                  dropdownColor: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  decoration: InputDecoration(
                    labelText: 'Списать со счёта (опционально)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text(
                        'Не списывать со счёта',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    ...accounts.map(
                      (acc) => DropdownMenuItem(
                        value: acc.id,
                        child: Text(
                          '${acc.name} (${formatter.format(acc.currentBalance)} ${acc.currency.code})',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedAccountId = val),
                ),
                const SizedBox(height: 16),
              ],

              // Notes
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: 'Примечание (необязательно)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1C1C1E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Пополнить',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
