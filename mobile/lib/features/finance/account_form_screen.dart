import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/account.dart';
import '../../models/currency.dart';
import '../auth/auth_controller.dart';
import 'finance_controller.dart';

class AccountFormScreen extends StatefulWidget {
  const AccountFormScreen({super.key, this.account});

  final Account? account;

  bool get isEditing => account != null;

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;

  List<Currency> _currencies = [];
  late String _type;
  String? _currencyId;
  bool _saving = false;

  static const List<Map<String, dynamic>> _accountTypes = [
    {
      'type': 'bank_card',
      'label': 'Карта',
      'icon': PhosphorIconsRegular.creditCard,
    },
    {'type': 'cash', 'label': 'Наличные', 'icon': PhosphorIconsRegular.coins},
    {
      'type': 'bank_account',
      'label': 'Счёт в банке',
      'icon': PhosphorIconsRegular.bank,
    },
    {
      'type': 'deposit',
      'label': 'Депозит',
      'icon': PhosphorIconsRegular.piggyBank,
    },
    {
      'type': 'credit_card',
      'label': 'Кредитка',
      'icon': PhosphorIconsRegular.creditCard,
    },
    {
      'type': 'electronic_wallet',
      'label': 'Кошелёк',
      'icon': PhosphorIconsRegular.wallet,
    },
    {
      'type': 'investment',
      'label': 'Инвестиции',
      'icon': PhosphorIconsRegular.trendUp,
    },
  ];

  static const List<String> _quickNames = [
    'Наличные',
    'MBank',
    'Оптима Банк',
    'Демир Банк',
    'Bakai Bank',
    'Кошелёк',
    'Kaspi Gold',
  ];

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _nameController = TextEditingController(text: account?.name ?? '');
    _balanceController = TextEditingController(
      text: account != null ? _plainAmount(account.currentBalance) : '0',
    );
    _type = account?.type ?? 'bank_card';
    _currencyId = account?.currency.id;

    _loadCurrencies();
  }

  Future<void> _loadCurrencies() async {
    try {
      final finance = context.read<FinanceController>();
      final auth = context.read<AuthController>();
      var list = await finance.getCurrencies();
      if (list.isEmpty) {
        list = FinanceController.defaultCurrencies;
      }

      if (mounted) {
        setState(() {
          _currencies = list;

          if (_currencyId == null) {
            final baseId = auth.user?.baseCurrency?.id;
            if (baseId != null && list.any((c) => c.id == baseId)) {
              _currencyId = baseId;
            } else {
              final kgs = list
                  .where((c) => c.code.toUpperCase() == 'KGS')
                  .firstOrNull;
              if (kgs != null) {
                _currencyId = kgs.id;
              } else if (list.isNotEmpty) {
                _currencyId = list.first.id;
              }
            }
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _currencies = FinanceController.defaultCurrencies;
          _currencyId ??= _currencies.first.id;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _setName(String name) {
    _nameController.text = name;
    setState(() {});
  }

  void _setBalance(double balance) {
    _balanceController.text = _plainAmount(balance);
    setState(() {});
  }

  Future<void> _showTypeSelector() async {
    final selected = await showModalBottomSheet<String>(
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
                'Тип счёта',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            ..._accountTypes.map((t) {
              final typeKey = t['type'] as String;
              final label = t['label'] as String;
              final icon = t['icon'] as IconData;
              final isSelected = _type == typeKey;

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      (isSelected ? const Color(0xFF00A389) : Colors.grey)
                          .withValues(alpha: 0.15),
                  child: Icon(
                    icon,
                    color: isSelected
                        ? const Color(0xFF00A389)
                        : Colors.grey.shade600,
                  ),
                ),
                title: Text(
                  label,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                trailing: isSelected
                    ? const Icon(
                        PhosphorIconsRegular.checkCircle,
                        color: Color(0xFF00A389),
                      )
                    : null,
                onTap: () => ctx.pop(typeKey),
              );
            }),
          ],
        ),
      ),
    );

    if (selected != null) {
      setState(() => _type = selected);
    }
  }

  Future<void> _showCurrencySelector() async {
    if (widget.isEditing) return;

    final selected = await showModalBottomSheet<String>(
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
                'Валюта счёта',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _currencies.length,
                itemBuilder: (context, index) {
                  final c = _currencies[index];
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

    if (selected != null) {
      setState(() => _currencyId = selected);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_currencyId == null && !widget.isEditing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Пожалуйста, выберите валюту счёта'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final controller = context.read<FinanceController>();
      final balanceRaw = _balanceController.text
          .replaceAll(' ', '')
          .replaceAll(',', '.')
          .trim();
      final cleanBalance = balanceRaw.isEmpty ? '0' : balanceRaw;

      if (widget.isEditing) {
        final targetCurrentBalance = double.tryParse(cleanBalance) ?? 0.0;
        final netTransactions =
            widget.account!.currentBalance - widget.account!.initialBalance;
        final calculatedInitialBalance =
            targetCurrentBalance - netTransactions;

        await controller.updateAccount(
          id: widget.account!.id,
          name: _nameController.text.trim(),
          type: _type,
          initialBalance: _plainAmount(calculatedInitialBalance),
        );
      } else {
        Currency? selectedCurrency = _currencies
            .where((c) => c.id == _currencyId)
            .firstOrNull;
        if (selectedCurrency == null) {
          final auth = context.read<AuthController>();
          if (auth.user?.baseCurrency?.id == _currencyId) {
            final bc = auth.user!.baseCurrency!;
            selectedCurrency = Currency(
              id: bc.id,
              code: bc.code,
              name: bc.name,
              symbol: bc.symbol,
            );
          } else if (_currencies.isNotEmpty) {
            selectedCurrency = _currencies.first;
            _currencyId = selectedCurrency.id;
          }
        }

        await controller.createAccount(
          name: _nameController.text.trim(),
          type: _type,
          currencyId: _currencyId!,
          initialBalance: cleanBalance,
          currency: selectedCurrency,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isEditing
                  ? 'Счёт «${_nameController.text.trim()}» обновлён'
                  : 'Счёт «${_nameController.text.trim()}» успешно создан',
            ),
            backgroundColor: const Color(0xFF00A389),
          ),
        );
        context.pop(true);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    if (widget.account == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удаление счёта'),
        content: Text(
          'Вы действительно хотите удалить счёт «${widget.account!.name}»?\n\n'
          'Все связанные с ним операции также будут удалены.',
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
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await context.read<FinanceController>().deleteAccount(widget.account!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Счёт успешно удалён')),
        );
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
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

    final selectedType = _accountTypes
        .where((t) => t['type'] == _type)
        .firstOrNull;
    final selectedCurrency = _currencies
        .where((c) => c.id == _currencyId)
        .firstOrNull;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Редактировать счёт' : 'Новый счёт'),
        actions: [
          if (widget.isEditing)
            IconButton(
              icon: const Icon(PhosphorIconsRegular.trash, color: Color(0xFFFF3B30)),
              onPressed: _saving ? null : _confirmDelete,
              tooltip: 'Удалить счёт',
            ),
        ],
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
                    // Account Name Input Card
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
                            'Название счёта',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: unselectedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _nameController,
                            autofocus: !widget.isEditing,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Например: Карта, Наличные...',
                              hintStyle: TextStyle(
                                color: unselectedText.withValues(alpha: 0.5),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Введите название'
                                : null,
                            onChanged: (_) => setState(() {}),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1),
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: _quickNames.map((name) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ActionChip(
                                    label: Text(name),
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
                                    onPressed: () => _setName(name),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Grouped Settings (Type & Currency)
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
                          _SettingsRow(
                            icon:
                                (selectedType?['icon'] as IconData?) ??
                                PhosphorIconsRegular.creditCard,
                            iconColor: const Color(0xFF00A389),
                            title: 'Тип счёта',
                            value:
                                (selectedType?['label'] as String?) ??
                                'Выбрать',
                            onTap: _showTypeSelector,
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.arrowsClockwise,
                            iconColor: const Color(0xFF34C759),
                            title: 'Валюта',
                            value: widget.isEditing
                                ? widget.account!.currency.code
                                : (selectedCurrency != null
                                      ? '${selectedCurrency.code} (${selectedCurrency.symbol})'
                                      : 'Выбрать'),
                            onTap: widget.isEditing
                                ? () {}
                                : _showCurrencySelector,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Initial Balance Card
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
                            widget.isEditing
                                ? 'Текущий остаток'
                                : 'Начальный остаток',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: unselectedText,
                            ),
                          ),
                          if (widget.isEditing &&
                              widget.account!.transactionsCount > 0) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Начальный остаток при создании: ${_plainAmount(widget.account!.initialBalance)} ${widget.account!.currency.symbol}',
                              style: TextStyle(
                                fontSize: 11,
                                color: unselectedText.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _balanceController,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: InputDecoration(
                              hintText: '0',
                              suffixText: widget.isEditing
                                  ? widget.account!.currency.symbol
                                  : (selectedCurrency?.symbol ?? 'сом'),
                              suffixStyle: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (value) {
                              final clean =
                                  value
                                      ?.replaceAll(' ', '')
                                      .replaceAll(',', '.')
                                      .trim() ??
                                  '';
                              if (clean.isNotEmpty &&
                                  double.tryParse(clean) == null) {
                                return 'Введите число';
                              }
                              return null;
                            },
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1),
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _QuickBalanceChip(
                                  label: '0',
                                  onTap: () => _setBalance(0),
                                ),
                                _QuickBalanceChip(
                                  label: '1 000',
                                  onTap: () => _setBalance(1000),
                                ),
                                _QuickBalanceChip(
                                  label: '5 000',
                                  onTap: () => _setBalance(5000),
                                ),
                                _QuickBalanceChip(
                                  label: '10 000',
                                  onTap: () => _setBalance(10000),
                                ),
                                _QuickBalanceChip(
                                  label: '50 000',
                                  onTap: () => _setBalance(50000),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Submit Button Area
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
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
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              widget.isEditing
                                  ? 'Сохранить изменения'
                                  : 'Создать счёт',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  if (widget.isEditing) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFFF3B30),
                        ),
                        onPressed: _saving ? null : _confirmDelete,
                        icon: const Icon(PhosphorIconsRegular.trash, size: 20),
                        label: const Text(
                          'Удалить счёт',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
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

class _QuickBalanceChip extends StatelessWidget {
  const _QuickBalanceChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: Text(label),
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isDark ? Colors.white : Colors.black87,
        ),
        backgroundColor: isDark
            ? const Color(0xFF2C2C2E)
            : const Color(0xFFF2F2F7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        onPressed: onTap,
      ),
    );
  }
}

String _plainAmount(double value) =>
    value.toStringAsFixed(2).replaceFirst(RegExp(r'\.00$'), '');
