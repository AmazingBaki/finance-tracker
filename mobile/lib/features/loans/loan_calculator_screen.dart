import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/state_views.dart';
import '../../models/loan.dart';
import 'loans_controller.dart';

class LoanCalculatorScreen extends StatefulWidget {
  const LoanCalculatorScreen({super.key});

  @override
  State<LoanCalculatorScreen> createState() => _LoanCalculatorScreenState();
}

class _LoanCalculatorScreenState extends State<LoanCalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController(text: '1000000');
  final _downPaymentCtrl = TextEditingController(text: '200000');
  final _rateCtrl = TextEditingController(text: '14.5');
  final _termCtrl = TextEditingController(text: '60');

  String _paymentType = 'annuity';
  bool _termInYears = false;
  bool _isCalculating = false;
  String? _error;
  LoanCalculationResult? _result;

  final _currencyFmt = NumberFormat('#,##0.##', 'ru_RU');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calculate();
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _downPaymentCtrl.dispose();
    _rateCtrl.dispose();
    _termCtrl.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll(' ', '')) ?? 0;
    final down =
        double.tryParse(_downPaymentCtrl.text.replaceAll(' ', '')) ?? 0;
    final rate = double.tryParse(_rateCtrl.text.replaceAll(',', '.')) ?? 0;
    final rawTerm = int.tryParse(_termCtrl.text) ?? 1;
    final termMonths = _termInYears ? rawTerm * 12 : rawTerm;

    if (amount <= 0 || termMonths <= 0) return;

    setState(() {
      _isCalculating = true;
      _error = null;
    });

    try {
      final ctrl = context.read<LoansController>();
      final res = await ctrl.calculate(
        totalAmount: amount,
        downPayment: down,
        interestRate: rate,
        termMonths: termMonths,
        paymentType: _paymentType,
        startDate: DateTime.now().toIso8601String().substring(0, 10),
      );
      if (mounted) {
        setState(() {
          _result = res;
          _isCalculating = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isCalculating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);
    final buttonBg = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final buttonFg = isDark ? Colors.black : Colors.white;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Кредитный калькулятор')),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Inputs card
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Параметры кредита',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Стоимость / Сумма покупки
                    TextFormField(
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Общая сумма (стоимость)',
                        suffixText: 'сом',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onChanged: (_) => _calculate(),
                    ),
                    const SizedBox(height: 12),

                    // Первоначальный взнос
                    TextFormField(
                      controller: _downPaymentCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Первоначальный взнос',
                        suffixText: 'сом',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onChanged: (_) => _calculate(),
                    ),
                    const SizedBox(height: 12),

                    // Ставка и срок в 1 строке
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _rateCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Ставка',
                              suffixText: '%',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onChanged: (_) => _calculate(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _termCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Срок',
                              suffixText: _termInYears ? 'лет' : 'мес.',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onChanged: (_) => _calculate(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Переключатель Месяцы / Годы
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Срок в годах:',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Switch(
                          value: _termInYears,
                          activeThumbColor: primaryColor,
                          onChanged: (val) {
                            setState(() => _termInYears = val);
                            _calculate();
                          },
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),

                    // Тип платежа
                    const Text(
                      'Тип платежей',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'annuity',
                          label: Text('Аннуитетный'),
                          icon: Icon(PhosphorIconsRegular.rows, size: 18),
                        ),
                        ButtonSegment(
                          value: 'differentiated',
                          label: Text('Дифференцированный'),
                          icon: Icon(PhosphorIconsRegular.trendDown, size: 18),
                        ),
                      ],
                      selected: {_paymentType},
                      onSelectionChanged: (set) {
                        setState(() => _paymentType = set.first);
                        _calculate();
                      },
                    ),
                  ],
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFFF3B30)),
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 20),

              if (_isCalculating)
                const LoadingStateView(message: 'Расчёт платежей...')
              else if (_result != null) ...[
                // KPI Results
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        context,
                        title: _result!.paymentType == 'annuity'
                            ? 'Ежемесячно'
                            : 'Первый платёж',
                        value:
                            '${_currencyFmt.format(_result!.monthlyPayment)} сом',
                        subtitle: _result!.paymentType == 'differentiated'
                            ? 'посл: ${_currencyFmt.format(_result!.lastMonthPayment)} сом'
                            : 'фиксированный',
                        color: primaryColor,
                        icon: PhosphorIconsRegular.coins,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricCard(
                        context,
                        title: 'Переплата',
                        value:
                            '${_currencyFmt.format(_result!.totalInterest)} сом',
                        subtitle: 'проценты банка',
                        color: const Color(0xFFFF9500),
                        icon: PhosphorIconsRegular.percent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildMetricCard(
                  context,
                  title: 'Общая сумма выплат',
                  value: '${_currencyFmt.format(_result!.totalPayout)} сом',
                  subtitle:
                      'срок: ${_result!.termMonths} мес. (${(_result!.termMonths / 12).toStringAsFixed(1)} г.)',
                  color: primaryColor,
                  icon: PhosphorIconsRegular.wallet,
                ),

                const SizedBox(height: 20),

                // Button: Сохранить как мой кредит
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: buttonBg,
                      foregroundColor: buttonFg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () {
                      final rawTerm = int.tryParse(_termCtrl.text) ?? 1;
                      final termMonths = _termInYears ? rawTerm * 12 : rawTerm;

                      context.push(
                        '/loans/new',
                        extra: {
                          'total_amount': _result!.totalAmount,
                          'down_payment': _result!.downPayment,
                          'interest_rate': _result!.interestRate,
                          'term_months': termMonths,
                          'payment_type': _result!.paymentType,
                        },
                      );
                    },
                    icon: const Icon(
                      PhosphorIconsRegular.bookmarkSimple,
                      size: 20,
                    ),
                    label: const Text(
                      'Сохранить как мой кредит',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Amortization schedule section
                Text(
                  'График платежей (${_result!.schedule.length} мес.)',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),

                Container(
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
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _result!.schedule.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (ctx, i) {
                      final row = _result!.schedule[i];
                      return ListTile(
                        dense: true,
                        leading: Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${row.month}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: primaryColor,
                            ),
                          ),
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              row.date,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${_currencyFmt.format(row.payment)} сом',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Долг: ${_currencyFmt.format(row.principal)} • Проц: ${_currencyFmt.format(row.interest)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: subtitleColor,
                              ),
                            ),
                            Text(
                              'Ост: ${_currencyFmt.format(row.remainingBalance)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF8E8E93),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
