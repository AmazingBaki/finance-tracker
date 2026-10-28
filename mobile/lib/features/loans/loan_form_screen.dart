import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/account.dart';
import '../../models/loan.dart';
import '../finance/finance_controller.dart';
import 'loans_controller.dart';

class LoanFormScreen extends StatefulWidget {
  const LoanFormScreen({super.key, this.loan, this.initialData});

  final Loan? loan;
  final Map<String, dynamic>? initialData;

  @override
  State<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends State<LoanFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _bankNameCtrl;
  late TextEditingController _totalAmountCtrl;
  late TextEditingController _downPaymentCtrl;
  late TextEditingController _interestRateCtrl;
  late TextEditingController _termMonthsCtrl;
  late TextEditingController _paymentDayCtrl;
  late TextEditingController _notesCtrl;

  String _paymentType = 'annuity';
  DateTime _startDate = DateTime.now();
  String? _selectedAccountId;
  bool _isSaving = false;
  String? _error;

  final _dateFmt = DateFormat('dd.MM.yyyy');

  @override
  void initState() {
    super.initState();

    final l = widget.loan;
    final init = widget.initialData;

    _nameCtrl = TextEditingController(text: l?.name ?? '');
    _bankNameCtrl = TextEditingController(text: l?.bankName ?? '');
    _totalAmountCtrl = TextEditingController(
      text: l != null
          ? l.totalAmount.toStringAsFixed(0)
          : init?['total_amount']?.toString() ?? '',
    );
    _downPaymentCtrl = TextEditingController(
      text: l != null
          ? l.downPayment.toStringAsFixed(0)
          : init?['down_payment']?.toString() ?? '0',
    );
    _interestRateCtrl = TextEditingController(
      text: l != null
          ? l.interestRate.toString()
          : init?['interest_rate']?.toString() ?? '14.5',
    );
    _termMonthsCtrl = TextEditingController(
      text: l != null
          ? l.termMonths.toString()
          : init?['term_months']?.toString() ?? '60',
    );
    _paymentDayCtrl = TextEditingController(
      text: l != null ? l.paymentDay.toString() : '1',
    );
    _notesCtrl = TextEditingController(text: l?.notes ?? '');

    _paymentType =
        l?.paymentType ?? init?['payment_type']?.toString() ?? 'annuity';
    _selectedAccountId = l?.accountId;
    if (l != null && l.startDate.isNotEmpty) {
      _startDate = DateTime.tryParse(l.startDate) ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bankNameCtrl.dispose();
    _totalAmountCtrl.dispose();
    _downPaymentCtrl.dispose();
    _interestRateCtrl.dispose();
    _termMonthsCtrl.dispose();
    _paymentDayCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _showAccountSelector(List<Account> accounts) async {
    final selected = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).cardColor,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                'Счёт списания по умолчанию',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.grey,
                child: Icon(
                  PhosphorIconsRegular.currencyDollarSimple,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              title: const Text(
                'Не привязывать',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: _selectedAccountId == null
                  ? const Icon(
                      PhosphorIconsRegular.checkCircle,
                      color: Color(0xFF00A389),
                    )
                  : null,
              onTap: () => ctx.pop(null),
            ),
            const Divider(),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: accounts.length,
                itemBuilder: (context, index) {
                  final acc = accounts[index];
                  final isSelected = acc.id == _selectedAccountId;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          (isSelected ? const Color(0xFF00A389) : Colors.grey)
                              .withValues(alpha: 0.15),
                      child: Icon(
                        PhosphorIconsRegular.wallet,
                        color: isSelected
                            ? const Color(0xFF00A389)
                            : Colors.grey.shade600,
                      ),
                    ),
                    title: Text(
                      acc.name,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      '${acc.currentBalance.toStringAsFixed(0)} сом',
                    ),
                    trailing: isSelected
                        ? const Icon(
                            PhosphorIconsRegular.checkCircle,
                            color: Color(0xFF00A389),
                          )
                        : null,
                    onTap: () => ctx.pop(acc.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    setState(() => _selectedAccountId = selected);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final ctrl = context.read<LoansController>();

      if (widget.loan != null) {
        await ctrl.updateLoan(
          widget.loan!.id,
          name: _nameCtrl.text.trim(),
          bankName: _bankNameCtrl.text.trim(),
          accountId: _selectedAccountId,
          paymentDay: int.tryParse(_paymentDayCtrl.text) ?? 1,
          notes: _notesCtrl.text.trim(),
        );
      } else {
        final totalAmount = double.parse(
          _totalAmountCtrl.text.replaceAll(' ', ''),
        );
        final downPayment =
            double.tryParse(_downPaymentCtrl.text.replaceAll(' ', '')) ?? 0.0;
        final interestRate = double.parse(
          _interestRateCtrl.text.replaceAll(',', '.'),
        );
        final termMonths = int.parse(_termMonthsCtrl.text);
        final paymentDay = int.tryParse(_paymentDayCtrl.text) ?? 1;

        await ctrl.createLoan(
          name: _nameCtrl.text.trim(),
          bankName: _bankNameCtrl.text.trim(),
          accountId: _selectedAccountId,
          totalAmount: totalAmount,
          downPayment: downPayment,
          interestRate: interestRate,
          termMonths: termMonths,
          paymentType: _paymentType,
          startDate: DateFormat('yyyy-MM-dd').format(_startDate),
          paymentDay: paymentDay,
          notes: _notesCtrl.text.trim(),
        );
      }

      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final unselectedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

    final isEditing = widget.loan != null;
    final financeCtrl = context.watch<FinanceController>();
    final accounts = financeCtrl.accounts.where((a) => !a.isArchived).toList();
    final selectedAccount = accounts
        .where((a) => a.id == _selectedAccountId)
        .firstOrNull;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isEditing ? 'Изменить кредит' : 'Новый кредит'),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Amount Input (Only when creating)
                    if (!isEditing) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          children: [
                            Text(
                              'Сумма кредита',
                              style: TextStyle(
                                fontSize: 15,
                                color: unselectedText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _totalAmountCtrl,
                              autofocus: true,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFFF3B30),
                                letterSpacing: -1.5,
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                hintText: '0',
                                hintStyle: TextStyle(
                                  color: const Color(0xFFFF3B30)
                                      .withValues(alpha: 0.3),
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.zero,
                                suffixText: ' сом',
                                suffixStyle: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                              validator: (v) {
                                final n = double.tryParse(
                                  v?.replaceAll(' ', '') ?? '',
                                );
                                if (n == null || n <= 0) return 'Введите сумму';
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Title & Bank Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: cardBg,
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
                          Text(
                            'Название кредита',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: unselectedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _nameCtrl,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Ипотека, Автокредит...',
                              hintStyle: TextStyle(
                                color: unselectedText.withValues(alpha: 0.5),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Введите название'
                                : null,
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(height: 1),
                          ),
                          Text(
                            'Банк или кредитор',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: unselectedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _bankNameCtrl,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Оптима Банк, MBank...',
                              hintStyle: TextStyle(
                                color: unselectedText.withValues(alpha: 0.5),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Parameters Group (Down Payment, Interest, Term, Payment Type)
                    if (!isEditing) ...[
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardBg,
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
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Ставка %',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: unselectedText,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      TextFormField(
                                        controller: _interestRateCtrl,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        decoration: const InputDecoration(
                                          hintText: '14.5',
                                          suffixText: '%',
                                          border: InputBorder.none,
                                          filled: false,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                        validator: (v) {
                                          final n = double.tryParse(
                                            v?.replaceAll(',', '.') ?? '',
                                          );
                                          if (n == null || n < 0)
                                            return 'Укажите ставку';
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 40,
                                  color: const Color(0xFFE5E5EA),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Срок (мес.)',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: unselectedText,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      TextFormField(
                                        controller: _termMonthsCtrl,
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        decoration: const InputDecoration(
                                          hintText: '60',
                                          suffixText: 'мес.',
                                          border: InputBorder.none,
                                          filled: false,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                        validator: (v) {
                                          final n = int.tryParse(v ?? '');
                                          if (n == null || n <= 0)
                                            return 'Укажите срок';
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Divider(height: 1),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Первоначальный взнос',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: unselectedText,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                TextFormField(
                                  controller: _downPaymentCtrl,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: '0',
                                    suffixText: 'сом',
                                    border: InputBorder.none,
                                    filled: false,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Payment Type Toggler
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1C1C1E)
                              : const Color(0xFFE5E5EA),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _paymentType = 'annuity'),
                                behavior: HitTestBehavior.opaque,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _paymentType == 'annuity'
                                        ? cardBg
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: _paymentType == 'annuity'
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.1,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 1),
                                            ),
                                          ]
                                        : [],
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Аннуитетный',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: _paymentType == 'annuity'
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: _paymentType == 'annuity'
                                            ? (isDark
                                                  ? Colors.white
                                                  : Colors.black)
                                            : unselectedText,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(
                                  () => _paymentType = 'differentiated',
                                ),
                                behavior: HitTestBehavior.opaque,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _paymentType == 'differentiated'
                                        ? cardBg
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: _paymentType == 'differentiated'
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.1,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 1),
                                            ),
                                          ]
                                        : [],
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Дифференцир.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight:
                                            _paymentType == 'differentiated'
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: _paymentType == 'differentiated'
                                            ? (isDark
                                                  ? Colors.white
                                                  : Colors.black)
                                            : unselectedText,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Settings Group (Start Date, Payment Day, Repayment Account)
                    Container(
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          if (!isEditing) ...[
                            _SettingsRow(
                              icon: PhosphorIconsRegular.calendar,
                              iconColor: const Color(0xFF00A389),
                              title: 'Дата начала',
                              value: _dateFmt.format(_startDate),
                              onTap: _pickDate,
                            ),
                            const Divider(height: 1, indent: 56),
                          ],
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF9500),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    PhosphorIconsRegular.alarm,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                const Text(
                                  'День платежа',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const Spacer(),
                                SizedBox(
                                  width: 60,
                                  child: TextFormField(
                                    controller: _paymentDayCtrl,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      filled: false,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                    validator: (v) {
                                      final n = int.tryParse(v ?? '');
                                      if (n == null || n < 1 || n > 31)
                                        return '1-31';
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.wallet,
                            iconColor: const Color(0xFF34C759),
                            title: 'Счёт списания',
                            value: selectedAccount?.name ?? 'Не привязывать',
                            onTap: () => _showAccountSelector(accounts),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Notes Input
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: TextFormField(
                        controller: _notesCtrl,
                        style: const TextStyle(fontSize: 16),
                        decoration: InputDecoration(
                          hintText: 'Заметки (номер договора и т.д.)',
                          hintStyle: TextStyle(
                            color: unselectedText,
                            fontSize: 16,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          icon: Icon(
                            PhosphorIconsRegular.note,
                            color: unselectedText,
                            size: 22,
                          ),
                        ),
                      ),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                    ],

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Submit Button
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1C1C1E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isEditing ? 'Сохранить изменения' : 'Создать кредит',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: iconColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF8E8E93),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              PhosphorIconsRegular.caretRight,
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF64748B)
                  : const Color(0xFFC7C7CC),
            ),
          ],
        ),
      ),
    );
  }
}
