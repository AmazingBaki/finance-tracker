import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/loan.dart';
import '../finance/finance_controller.dart';
import 'loans_controller.dart';

class LoanDetailScreen extends StatefulWidget {
  const LoanDetailScreen({super.key, required this.loanId});

  final String loanId;

  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String? _error;
  Loan? _loan;

  final _currencyFmt = NumberFormat('#,##0.##', 'ru_RU');
  final _dateFmt = DateFormat('dd.MM.yyyy');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final ctrl = context.read<LoansController>();
      final loan = await ctrl.getLoan(widget.loanId);
      if (mounted) {
        setState(() {
          _loan = loan;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить кредит?'),
        content: Text('Удалить «${_loan?.name}»?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<LoansController>().deleteLoan(widget.loanId);
        if (mounted) context.pop();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Ошибка удаления: $e')));
        }
      }
    }
  }

  void _showPaymentModal({bool isEarly = false}) {
    final loan = _loan;
    if (loan == null) return;

    final financeCtrl = context.read<FinanceController>();
    final accounts = financeCtrl.accounts;

    final defaultAmount = isEarly ? '' : loan.monthlyPayment.toStringAsFixed(0);
    final amountCtrl = TextEditingController(text: defaultAmount);
    final notesCtrl = TextEditingController();
    String? selectedAccountId =
        loan.accountId ?? (accounts.isNotEmpty ? accounts.first.id : null);
    String earlyType = 'reduce_term';
    bool isSubmitting = false;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isEarly
                        ? 'Досрочное погашение'
                        : 'Внести платёж по кредиту',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Amount
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      labelText: isEarly
                          ? 'Сумма досрочного погашения'
                          : 'Сумма платежа',
                      suffixText: 'сом',
                      helperText: isEarly
                          ? 'Остаток: ${_currencyFmt.format(loan.remainingPrincipal)} сом'
                          : 'Платёж: ${_currencyFmt.format(loan.monthlyPayment)} сом',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (isEarly) ...[
                    const Text(
                      'Что уменьшить:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'reduce_term',
                          label: Text('Срок'),
                        ),
                        ButtonSegment(
                          value: 'reduce_payment',
                          label: Text('Платёж'),
                        ),
                      ],
                      selected: {earlyType},
                      onSelectionChanged: (s) =>
                          setModalState(() => earlyType = s.first),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Account
                  DropdownButtonFormField<String?>(
                    initialValue: selectedAccountId,
                    dropdownColor: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    decoration: InputDecoration(
                      labelText: 'Списать со счёта',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text(
                          'Не списывать со счёта',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      ...accounts.map(
                        (a) => DropdownMenuItem<String?>(
                          value: a.id,
                          child: Text(
                            '${a.name} (${_currencyFmt.format(a.currentBalance)} сом)',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) =>
                        setModalState(() => selectedAccountId = val),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: notesCtrl,
                    decoration: InputDecoration(
                      labelText: 'Примечание (необязательно)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1C1C1E),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              final amt = double.tryParse(
                                amountCtrl.text.replaceAll(' ', ''),
                              );
                              if (amt == null || amt <= 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Введите корректную сумму'),
                                  ),
                                );
                                return;
                              }

                              if (!isEarly && amt > loan.monthlyPayment + 1) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Для суммы больше планового платежа используйте «Досрочно» — так график будет пересчитан корректно.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (isEarly &&
                                  amt > loan.remainingPrincipal + 0.01) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Сумма не может превышать остаток основного долга.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setModalState(() => isSubmitting = true);

                              try {
                                final ctrl = context.read<LoansController>();
                                await ctrl.addPayment(
                                  loan.id,
                                  amount: amt,
                                  accountId: selectedAccountId,
                                  isEarly: isEarly,
                                  earlyType: isEarly ? earlyType : null,
                                  notes: notesCtrl.text.trim().isNotEmpty
                                      ? notesCtrl.text.trim()
                                      : null,
                                );

                                if (mounted) {
                                  context
                                      .read<FinanceController>()
                                      .loadDashboard();
                                }

                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                }

                                await _load();
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEarly
                                            ? 'Досрочное погашение учтено. График пересчитан.'
                                            : 'Платёж успешно добавлен.',
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                setModalState(() => isSubmitting = false);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Ошибка: $e')),
                                  );
                                }
                              }
                            },
                      child: isSubmitting
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isEarly
                                  ? 'Внести досрочно'
                                  : 'Подтвердить платёж',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showLegacyPaymentRecalculation(LoanPayment payment) async {
    String earlyType = 'reduce_term';
    bool isSubmitting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Пересчитать крупный платёж?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Платёж ${_currencyFmt.format(payment.amount)} сом был внесён как обычный. Выберите, как пересчитать будущий график.',
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'reduce_term', label: Text('Срок')),
                  ButtonSegment(value: 'reduce_payment', label: Text('Платёж')),
                ],
                selected: {earlyType},
                onSelectionChanged: isSubmitting
                    ? null
                    : (selection) =>
                          setDialogState(() => earlyType = selection.first),
              ),
              const SizedBox(height: 10),
              Text(
                earlyType == 'reduce_term'
                    ? 'Ежемесячный платёж останется примерно прежним, кредит закончится раньше.'
                    : 'Срок останется прежним, ежемесячный платёж уменьшится.',
                style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting
                  ? null
                  : () => Navigator.pop(dialogContext),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      setDialogState(() => isSubmitting = true);
                      try {
                        await context
                            .read<LoansController>()
                            .convertPaymentToEarly(
                              widget.loanId,
                              payment.id,
                              earlyType: earlyType,
                            );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                        await _load();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('График кредита пересчитан.'),
                            ),
                          );
                        }
                      } catch (error) {
                        setDialogState(() => isSubmitting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Ошибка: $error')),
                          );
                        }
                      }
                    },
              child: isSubmitting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Пересчитать'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loan = _loan;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Кредит')),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF1C1C1E)),
        ),
      );
    }

    if (_error != null || loan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Кредит')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error ?? 'Кредит не найден',
                style: const TextStyle(color: Color(0xFFFF3B30)),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(loan.name),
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
              tooltip: 'Редактировать',
              icon: const Icon(PhosphorIconsRegular.pencilSimple, size: 22),
              onPressed: () async {
                await context.push('/loans/${loan.id}/edit', extra: loan);
                _load();
              },
            ),
          ),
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
              tooltip: 'Удалить',
              icon: const Icon(
                PhosphorIconsRegular.trash,
                color: Color(0xFFFF3B30),
                size: 22,
              ),
              onPressed: _delete,
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
          indicatorColor: const Color(0xFF1C1C1E),
          labelColor: const Color(0xFF1C1C1E),
          unselectedLabelColor: const Color(0xFF8E8E93),
          tabs: [
            Tab(text: 'График (${loan.remainingTermMonths} ост.)'),
            Tab(text: 'История (${loan.paymentsCount})'),
          ],
        ),
      ),
      body: NestedScrollView(
        headerSliverBuilder: (ctx, innerBoxIsScrolled) {
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Main Overview Card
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      loan.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 20,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    if (loan.bankName != null &&
                                        loan.bankName!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        loan.bankName!,
                                        style: const TextStyle(
                                          color: Color(0xFF8E8E93),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: loan.statusColor.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  loan.statusLabel,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: loan.statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          const Text(
                            'Остаток долга',
                            style: TextStyle(
                              fontSize: 15,
                              color: Color(0xFF8E8E93),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${_currencyFmt.format(loan.remainingPrincipal)} сом',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: loan.isPaidOff
                                  ? const Color(0xFF34C759)
                                  : const Color(0xFFFF3B30),
                              letterSpacing: -1,
                            ),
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
                              widthFactor: (loan.progressPercentage / 100)
                                  .clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: loan.isPaidOff
                                      ? const Color(0xFF34C759)
                                      : const Color(0xFF00A389),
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
                                'Выплачено: ${loan.progressPercentage.toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF8E8E93),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Всего: ${_currencyFmt.format(loan.principalAmount)} сом',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (loan.oversizedRegularPayment case final payment?) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF9500)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFFF9500)
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  PhosphorIconsRegular.warning,
                                  color: Color(0xFFFF9500),
                                  size: 22,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Крупный платёж требует перерасчёта',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${_currencyFmt.format(payment.amount)} сом отмечены как обычный платёж. Выберите уменьшение срока или ежемесячного платежа.',
                              style: const TextStyle(
                                color: Color(0xFF8E8E93),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton.tonalIcon(
                                onPressed: () =>
                                    _showLegacyPaymentRecalculation(payment),
                                icon: const Icon(
                                  PhosphorIconsRegular.calculator,
                                  size: 18,
                                ),
                                label: const Text('Пересчитать'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Next payment alert card
                    if (loan.isActive && loan.nextPaymentDate != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF9500).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF9500),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                PhosphorIconsRegular.alarm,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'След. платёж: ${loan.nextPaymentDate}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    'Платёж: ${_currencyFmt.format(loan.monthlyPayment)} сом${loan.daysUntilNextPayment == null
                                        ? ''
                                        : loan.daysUntilNextPayment! < 0
                                        ? ' (просрочен на ${loan.daysUntilNextPayment!.abs()} дн.)'
                                        : ' (через ${loan.daysUntilNextPayment} дн.)'}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF8E8E93),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Action buttons
                    if (loan.isActive) ...[
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF1C1C1E),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: () =>
                                    _showPaymentModal(isEarly: false),
                                icon: const Icon(
                                  PhosphorIconsRegular.creditCard,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Внести платёж',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  side: const BorderSide(
                                    color: Color(0xFFE5E5EA),
                                  ),
                                ),
                                onPressed: () =>
                                    _showPaymentModal(isEarly: true),
                                icon: const Icon(
                                  PhosphorIconsRegular.lightning,
                                  size: 18,
                                  color: Color(0xFF00A389),
                                ),
                                label: const Text(
                                  'Досрочно',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: Color(0xFF00A389),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Parameters Card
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
                        children: [
                          _buildParamRow(
                            'Ставка',
                            '${loan.interestRate}% годовых',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: Color(0xFFE5E5EA)),
                          ),
                          _buildParamRow(
                            'Срок кредита',
                            '${loan.termMonths} месяцев',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: Color(0xFFE5E5EA)),
                          ),
                          _buildParamRow(
                            'Осталось платежей',
                            '${loan.remainingTermMonths}',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: Color(0xFFE5E5EA)),
                          ),
                          _buildParamRow(
                            'Тип платежей',
                            loan.paymentType == 'annuity'
                                ? 'Аннуитетный'
                                : 'Дифференцированный',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: Color(0xFFE5E5EA)),
                          ),
                          _buildParamRow(
                            'День платежа',
                            '${loan.paymentDay}-е число месяца',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: Color(0xFFE5E5EA)),
                          ),
                          _buildParamRow(
                            'Переплата (проценты)',
                            '${_currencyFmt.format(loan.totalInterest)} сом',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: Color(0xFFE5E5EA)),
                          ),
                          _buildParamRow(
                            'Всего к возврату',
                            '${_currencyFmt.format(loan.totalPayout)} сом',
                          ),
                          if (loan.accountName != null) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(
                                height: 1,
                                color: Color(0xFFE5E5EA),
                              ),
                            ),
                            _buildParamRow('Счёт списания', loan.accountName!),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildScheduleTab(context, loan),
            _buildPaymentsTab(context, loan),
          ],
        ),
      ),
    );
  }

  Widget _buildParamRow(String label, String value) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8E8E93),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleTab(BuildContext context, Loan loan) {
    final schedule = loan.schedule ?? [];
    if (schedule.isEmpty) {
      return const Center(
        child: Text(
          'График недоступен',
          style: TextStyle(color: Color(0xFF8E8E93)),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: schedule.length,
      itemBuilder: (ctx, i) {
        final row = schedule[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 14,
              backgroundColor: row.isPaid
                  ? const Color(0xFF34C759).withValues(alpha: 0.15)
                  : Colors.grey.withValues(alpha: 0.15),
              child: Icon(
                row.isPaid
                    ? PhosphorIconsRegular.check
                    : PhosphorIconsRegular.circle,
                size: 14,
                color: row.isPaid ? const Color(0xFF34C759) : Colors.grey,
              ),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '№${row.month} • ${row.date}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    decoration: row.isPaid ? TextDecoration.lineThrough : null,
                    color: row.isPaid ? const Color(0xFF8E8E93) : null,
                  ),
                ),
                Text(
                  '${_currencyFmt.format(row.payment)} сом',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: row.isPaid ? const Color(0xFF8E8E93) : null,
                  ),
                ),
              ],
            ),
            subtitle: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Долг: ${_currencyFmt.format(row.principal)} • Проц: ${_currencyFmt.format(row.interest)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8E8E93),
                  ),
                ),
                Text(
                  'Ост: ${_currencyFmt.format(row.remainingBalance)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8E8E93),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaymentsTab(BuildContext context, Loan loan) {
    final payments = loan.payments ?? [];
    if (payments.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFFF2F2F7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                PhosphorIconsRegular.clockCounterClockwise,
                size: 48,
                color: Color(0xFF8E8E93),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Платежей пока нет',
              style: TextStyle(
                color: Color(0xFF8E8E93),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: payments.length,
      itemBuilder: (ctx, i) {
        final p = payments[i];
        final dateStr = p.paymentDate != null
            ? _dateFmt.format(p.paymentDate!)
            : '';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.isEarly
                    ? const Color(0xFF5856D6).withValues(alpha: 0.1)
                    : const Color(0xFF00A389).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                p.isEarly
                    ? PhosphorIconsRegular.lightning
                    : PhosphorIconsRegular.creditCard,
                color: p.isEarly
                    ? const Color(0xFF5856D6)
                    : const Color(0xFF00A389),
                size: 20,
              ),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_currencyFmt.format(p.amount)} сом',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                if (p.isEarly)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5856D6).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      p.earlyType == 'reduce_payment'
                          ? 'Уменьшен платёж'
                          : 'Уменьшен срок',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF5856D6),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Долг: ${_currencyFmt.format(p.principalPart)} • Проценты: ${_currencyFmt.format(p.interestPart)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8E8E93),
                  ),
                ),
                if (dateStr.isNotEmpty)
                  Text(
                    dateStr +
                        (p.accountName != null ? ' • ${p.accountName}' : ''),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF8E8E93),
                    ),
                  ),
                if (p.notes != null && p.notes!.isNotEmpty)
                  Text(
                    p.notes!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: Color(0xFF8E8E93),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
