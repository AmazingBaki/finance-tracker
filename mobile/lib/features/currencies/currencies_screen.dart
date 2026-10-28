import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/state_views.dart';
import '../../models/currency.dart';
import '../finance/finance_controller.dart';
import 'currencies_controller.dart';

class CurrenciesScreen extends StatefulWidget {
  const CurrenciesScreen({super.key});

  @override
  State<CurrenciesScreen> createState() => _CurrenciesScreenState();
}

class _CurrenciesScreenState extends State<CurrenciesScreen> {
  final _rateFmt = NumberFormat('#,##0.00##', 'ru_RU');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CurrenciesController>().loadCurrenciesAndRates();
    });
  }

  void _showChangeBaseCurrencyDialog() {
    final ctrl = context.read<CurrenciesController>();
    final currencies = ctrl.currencies;
    final currentBase = ctrl.baseCurrency;

    String? selectedCurrencyId = currentBase?.id;
    bool recalculateHistory = true;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Сменить базовую валюту'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Все отчёты и общий баланс будут пересчитываться в выбранную валюту:',
                    style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCurrencyId,
                    dropdownColor: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    decoration: InputDecoration(
                      labelText: 'Базовая валюта',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    items: currencies.map((c) {
                      return DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          '${c.code} — ${c.name} (${c.symbol})',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) =>
                        setDialogState(() => selectedCurrencyId = val),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: Theme.of(context).colorScheme.primary,
                    title: const Text(
                      'Пересчитать историю операций',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Обновит суммы в базовой валюте для всех прошлых транзакций',
                      style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
                    ),
                    value: recalculateHistory,
                    onChanged: (val) =>
                        setDialogState(() => recalculateHistory = val ?? true),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Отмена'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: selectedCurrencyId == null
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          try {
                            await ctrl.updateBaseCurrency(
                              selectedCurrencyId!,
                              recalculateHistory: recalculateHistory,
                            );
                            if (mounted) {
                              context.read<FinanceController>().loadDashboard();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Базовая валюта успешно изменена',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Ошибка: $e')),
                              );
                            }
                          }
                        },
                  child: const Text(
                    'Применить',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showEditRateDialog(ExchangeRateItem item) {
    final ctrl = context.read<CurrenciesController>();
    final base = ctrl.baseCurrency;
    if (base == null) return;

    final rateCtrl = TextEditingController(text: item.rateToBase.toString());

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Курс ${item.code} → ${base.code}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Укажите, сколько ${base.symbol} стоит 1 ${item.code}:',
                style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: rateCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: '1 ${item.code} =',
                  suffixText: base.symbol,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                final rate = double.tryParse(
                  rateCtrl.text.replaceAll(',', '.'),
                );
                if (rate == null || rate <= 0) return;

                Navigator.pop(ctx);
                try {
                  await ctrl.setManualRate(
                    fromCurrencyId: item.currencyId,
                    toCurrencyId: base.id,
                    rate: rate,
                  );
                  if (mounted) {
                    context.read<FinanceController>().loadDashboard();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Курс 1 ${item.code} = $rate ${base.symbol} сохранён',
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('Ошибка: $e')));
                  }
                }
              },
              child: const Text(
                'Сохранить',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);

    final ctrl = context.watch<CurrenciesController>();
    final base = ctrl.baseCurrency;
    final rates = ctrl.rates;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Валюты и курсы'),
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
            child: IconButton(
              tooltip: 'Обновить курсы онлайн',
              icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 22),
              onPressed: () async {
                try {
                  final count = await ctrl.syncRates();
                  if (context.mounted) {
                    context.read<FinanceController>().loadDashboard();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Обновлено $count курсов онлайн')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Ошибка обновления: $e')),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
      body: ctrl.isLoading && base == null
          ? const LoadingStateView(message: 'Загрузка курсов валют...')
          : RefreshIndicator(
              onRefresh: () => ctrl.loadCurrenciesAndRates(),
              color: primaryColor,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  // Base currency card
                  if (base != null) ...[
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
                              Text(
                                'Базовая валюта аккаунта',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: subtitleColor,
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
                                  'Основная',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    base.symbol,
                                    style: TextStyle(
                                      color: primaryColor,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${base.code} — ${base.name}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 18,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'В ней считаются общий баланс и все отчёты',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: subtitleColor,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _showChangeBaseCurrencyDialog,
                              icon: const Icon(
                                PhosphorIconsRegular.arrowsLeftRight,
                                size: 18,
                              ),
                              label: const Text(
                                'Сменить базовую валюту',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                side: BorderSide(
                                  color: isDark
                                      ? const Color(0xFF2C2C2E)
                                      : const Color(0xFFE5E5EA),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Exchange rates list
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Курсы валют к ${base?.code ?? ''}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => ctrl.syncRates(),
                        icon: const Icon(
                          PhosphorIconsRegular.arrowClockwise,
                          size: 16,
                        ),
                        label: const Text(
                          'Автообновление',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  ...rates.map((item) {
                    if (item.isBase) return const SizedBox.shrink();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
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
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              item.symbol,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: primaryColor,
                              ),
                            ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Text(
                              item.code,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: item.isCustom
                                    ? const Color(0xFFFF9500)
                                          .withValues(alpha: 0.15)
                                    : primaryColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.isCustom ? 'Ручной' : 'Авто',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: item.isCustom
                                      ? const Color(0xFFFF9500)
                                      : primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '1 ${item.code} = ${_rateFmt.format(item.rateToBase)} ${base?.symbol ?? ''}\n(1 ${base?.symbol ?? ''} = ${_rateFmt.format(item.rateFromBase)} ${item.code})',
                          style: TextStyle(fontSize: 13, color: subtitleColor),
                        ),
                        trailing: IconButton(
                          tooltip: 'Изменить курс',
                          icon: const Icon(
                            PhosphorIconsRegular.pencilSimple,
                            size: 20,
                          ),
                          onPressed: () => _showEditRateDialog(item),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }
}
