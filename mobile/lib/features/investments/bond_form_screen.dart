import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/account.dart';
import '../auth/auth_controller.dart';
import '../currencies/currencies_controller.dart';
import '../finance/finance_controller.dart';
import 'investments_controller.dart';

class BondFormScreen extends StatefulWidget {
  const BondFormScreen({super.key});

  @override
  State<BondFormScreen> createState() => _BondFormScreenState();
}

class _BondFormScreenState extends State<BondFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _rateController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime _startDate = DateTime.now();
  DateTime _maturityDate = DateTime.now().add(
    const Duration(days: 365 * 2),
  ); // 2 years default
  final String _payoutPeriod =
      'quarterly'; // quarterly, semi_annual, annual, at_maturity
  String? _currencyId;
  String? _accountId;
  bool _saving = false;

  final List<String> _bondSuggestions = [
    'Минфин КР (ГКВ)',
    'ОАО Кыргызтелеком',
    'ОАО МФК Салым Финанс',
    'ОАО ТД Дос-Кредобанк',
    'ОАО Бакай Банк',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      final baseCurr = auth.user?.baseCurrency;
      final currenciesCtrl = context.read<CurrenciesController>();
      currenciesCtrl.loadCurrenciesAndRates();

      if (mounted) {
        setState(() {
          _currencyId =
              baseCurr?.id ??
              currenciesCtrl.currencies
                  .where((c) => c.code == 'KGS')
                  .firstOrNull
                  ?.id;
        });
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _rateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_maturityDate.isBefore(_startDate)) {
          _maturityDate = _startDate.add(const Duration(days: 365));
        }
      });
    }
  }

  Future<void> _selectMaturityDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _maturityDate,
      firstDate: _startDate,
      lastDate: DateTime(2045),
    );
    if (picked != null) {
      setState(() => _maturityDate = picked);
    }
  }

  Future<void> _showCurrencySelector() async {
    final currenciesCtrl = context.read<CurrenciesController>();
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
                'Валюта облигации',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: currenciesCtrl.currencies.length,
                itemBuilder: (context, index) {
                  final c = currenciesCtrl.currencies[index];
                  final isSelected = c.id == _currencyId;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          (isSelected ? const Color(0xFF00A389) : Colors.grey)
                              .withValues(alpha: 0.15),
                      child: Text(
                        c.symbol,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? const Color(0xFF00A389)
                              : Colors.grey.shade600,
                        ),
                      ),
                    ),
                    title: Text(
                      '${c.code} — ${c.name}',
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            PhosphorIconsRegular.checkCircle,
                            color: Color(0xFF00A389),
                          )
                        : null,
                    onTap: () => ctx.pop(c.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (selected != null) setState(() => _currencyId = selected);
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
                'Списать со счёта',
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
                'Не привязывать к счёту',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: _accountId == null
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
                  final isSelected = acc.id == _accountId;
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
                      '${acc.currentBalance.toStringAsFixed(0)} ${acc.currency.symbol}',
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

    setState(() => _accountId = selected);
  }

  ({double totalCoupon, double periodicPayout, double totalReturn})
  _calculateCouponYield() {
    final amount =
        double.tryParse(
          _amountController.text.replaceAll(' ', '').replaceAll(',', '.'),
        ) ??
        0.0;
    final rate =
        double.tryParse(_rateController.text.replaceAll(',', '.')) ?? 0.0;
    if (amount <= 0 || rate <= 0) {
      return (totalCoupon: 0.0, periodicPayout: 0.0, totalReturn: amount);
    }

    final totalDays = max(1, _maturityDate.difference(_startDate).inDays);
    final years = totalDays / 365.0;
    final totalCoupon = amount * (rate / 100.0) * years;

    final periodicPayout = matchPeriodicPayout(amount, rate);
    return (
      totalCoupon: totalCoupon,
      periodicPayout: periodicPayout,
      totalReturn: amount + totalCoupon,
    );
  }

  double matchPeriodicPayout(double amount, double rate) {
    final annual = amount * (rate / 100.0);
    switch (_payoutPeriod) {
      case 'quarterly':
        return annual / 4;
      case 'semi_annual':
        return annual / 2;
      case 'annual':
        return annual;
      default:
        return annual;
    }
  }

  int max(int a, int b) => a > b ? a : b;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_currencyId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Выберите валюту')));
      return;
    }

    final amount = double.parse(
      _amountController.text.replaceAll(' ', '').replaceAll(',', '.'),
    );
    final rate = double.parse(_rateController.text.replaceAll(',', '.'));

    setState(() => _saving = true);
    try {
      await context.read<InvestmentsController>().createInvestment({
        'type': 'bond',
        'title': _titleController.text.trim(),
        'amount': amount,
        'interest_rate': rate,
        'currency_id': _currencyId,
        'account_id': _accountId,
        'start_date': DateFormat('yyyy-MM-dd').format(_startDate),
        'end_date': DateFormat('yyyy-MM-dd').format(_maturityDate),
        'payout_period': _payoutPeriod,
        'is_capitalized': false,
        'notes': _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Облигация «${_titleController.text.trim()}» добавлена!',
            ),
            backgroundColor: const Color(0xFF00A389),
          ),
        );
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка сохранения: $e'),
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = theme.cardColor;
    final unselectedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

    final currenciesCtrl = context.watch<CurrenciesController>();
    final financeCtrl = context.watch<FinanceController>();
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );

    final selectedCurrency = currenciesCtrl.currencies
        .where((c) => c.id == _currencyId)
        .firstOrNull;
    final selectedAccount = financeCtrl.accounts
        .where((a) => a.id == _accountId && !a.isArchived)
        .firstOrNull;

    final yieldCalc = _calculateCouponYield();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Новая облигация')),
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
                    // Amount Input
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Text(
                            'Номинал / Сумма вложения',
                            style: TextStyle(
                              fontSize: 15,
                              color: unselectedText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _amountController,
                            autofocus: true,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF00A389),
                              letterSpacing: -1.5,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: TextStyle(
                                color: const Color(0xFF00A389)
                                    .withValues(alpha: 0.3),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                              suffixText:
                                  ' ${selectedCurrency?.symbol ?? 'сом'}',
                              suffixStyle: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                            validator: (val) {
                              final parsed = double.tryParse(
                                val?.replaceAll(' ', '').replaceAll(',', '.') ??
                                    '',
                              );
                              if (parsed == null || parsed <= 0)
                                return 'Введите сумму';
                              return null;
                            },
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),

                    // Title Card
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
                            'Наименование бумаги / Эмитент',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: unselectedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _titleController,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Минфин КР (ГКВ)...',
                              hintStyle: TextStyle(
                                color: unselectedText.withValues(alpha: 0.5),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty
                                ? 'Введите наименование'
                                : null,
                            onChanged: (_) => setState(() {}),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(height: 1),
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: _bondSuggestions.map((item) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ActionChip(
                                    label: Text(item),
                                    labelStyle: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                    backgroundColor: isDark
                                        ? const Color(0xFF2C2C2E)
                                        : const Color(0xFFF2F2F7),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    onPressed: () {
                                      _titleController.text = item;
                                      setState(() {});
                                    },
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Grouped Settings Card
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
                                    color: const Color(0xFF00A389),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    PhosphorIconsRegular.percent,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                const Text(
                                  'Купонная ставка (%)',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const Spacer(),
                                SizedBox(
                                  width: 70,
                                  child: TextFormField(
                                    controller: _rateController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: '16.0',
                                      border: InputBorder.none,
                                      filled: false,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                    validator: (val) {
                                      final parsed = double.tryParse(
                                        val?.replaceAll(',', '.') ?? '',
                                      );
                                      if (parsed == null || parsed <= 0)
                                        return 'Укажите';
                                      return null;
                                    },
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.arrowsClockwise,
                            iconColor: const Color(0xFF34C759),
                            title: 'Валюта',
                            value: selectedCurrency != null
                                ? '${selectedCurrency.code} (${selectedCurrency.symbol})'
                                : 'Выбрать',
                            onTap: _showCurrencySelector,
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.calendar,
                            iconColor: const Color(0xFF5856D6),
                            title: 'Дата покупки',
                            value: DateFormat(
                              'd MMMM y',
                              'ru',
                            ).format(_startDate),
                            onTap: _selectStartDate,
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.calendarCheck,
                            iconColor: const Color(0xFFFF9500),
                            title: 'Дата погашения',
                            value: DateFormat(
                              'd MMMM y',
                              'ru',
                            ).format(_maturityDate),
                            onTap: _selectMaturityDate,
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.wallet,
                            iconColor: const Color(0xFF00A389),
                            title: 'Списать со счёта',
                            value: selectedAccount?.name ?? 'Не привязывать',
                            onTap: () => _showAccountSelector(
                              financeCtrl.accounts
                                  .where((a) => !a.isArchived)
                                  .toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Yield Forecast Card
                    if (yieldCalc.totalCoupon > 0)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00A389).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  PhosphorIconsRegular.coins,
                                  color: Color(0xFF00A389),
                                  size: 22,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Купонный доход',
                                  style: TextStyle(
                                    color: Color(0xFF00A389),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Купонная выплата:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF8E8E93),
                                  ),
                                ),
                                Text(
                                  '+${formatter.format(yieldCalc.periodicPayout)} сом',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF00A389),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Весь доход:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF8E8E93),
                                  ),
                                ),
                                Text(
                                  '+${formatter.format(yieldCalc.totalCoupon)} сом',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF34C759),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Добавить облигацию',
                          style: TextStyle(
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
