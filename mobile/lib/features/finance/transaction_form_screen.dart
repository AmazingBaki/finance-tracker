import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/account.dart';
import '../../models/category.dart';
import '../../models/finance_transaction.dart';
import '../auth/auth_controller.dart';
import '../categories/category_constants.dart';
import '../categories/category_form_sheet.dart';
import 'finance_controller.dart';
import 'transaction_template.dart';

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.transaction,
    this.type = 'expense',
    this.template,
  });

  final FinanceTransaction? transaction;
  final String type;
  final TransactionTemplate? template;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _exchangeRateController = TextEditingController();
  final _templateStore = TransactionTemplateStore();

  late String _type;
  String? _accountId;
  String? _categoryId;
  DateTime _transactionDate = DateTime.now();
  TimeOfDay _transactionTime = TimeOfDay.now();

  bool _isSaving = false;
  bool _showExchangeRate = false;
  List<Category> _categories = [];
  List<Category> _recentCategories = [];

  bool get _isEditing => widget.transaction != null;
  bool get _isIncome => _type == 'income';

  final List<String> _quickNoteSuggestions = [
    'Продукты',
    'Обед',
    'Такси',
    'Кофе',
    'Зарплата',
    'Перевод',
    'Аптека',
    'Подарки',
  ];

  @override
  void initState() {
    super.initState();
    _type = widget.transaction?.type ?? widget.type;

    if (_isEditing) {
      final tx = widget.transaction!;
      _amountController.text = _plainAmount(tx.amount);
      _descriptionController.text = tx.description ?? '';
      _accountId = tx.account.id;
      _categoryId = tx.category?.id;
      _transactionDate = tx.transactionDate;
      _transactionTime = TimeOfDay.fromDateTime(tx.transactionDate);
      if (tx.exchangeRate != null) {
        _exchangeRateController.text = tx.exchangeRate!.toString();
        _showExchangeRate = true;
      }
    } else {
      final tpl = widget.template;
      if (tpl != null) {
        _type = tpl.type;
        _amountController.text = _plainAmount(tpl.amount);
        _descriptionController.text = tpl.description ?? '';
        _accountId = tpl.accountId;
        _categoryId = tpl.categoryId;
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _exchangeRateController.dispose();
    super.dispose();
  }

  String _plainAmount(double value) {
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.00$'), '');
  }

  Future<void> _loadCategories() async {
    final finance = context.read<FinanceController>();
    final categories = await finance.getCategories(_type);
    if (!mounted) return;
    setState(() {
      _categories = categories;
      if (_categoryId == null && _categories.isNotEmpty && !_isEditing) {
        _categoryId = _categories.first.id;
      }
    });
    await _loadRecentCategories();
  }

  Future<void> _loadRecentCategories() async {
    final userId = context.read<AuthController>().user?.id ?? 'local';
    final preferences = await SharedPreferences.getInstance();
    final key = 'recent_category_ids_${userId}_$_type';
    final ids = preferences.getStringList(key) ?? <String>[];
    if (!mounted) return;
    final map = {for (final item in _categories) item.id: item};
    setState(() {
      _recentCategories = ids
          .map((id) => map[id])
          .whereType<Category>()
          .toList();
    });
  }

  Future<void> _rememberCategory() async {
    final categoryId = _categoryId;
    if (categoryId == null) return;
    final userId = context.read<AuthController>().user?.id ?? 'local';
    final preferences = await SharedPreferences.getInstance();
    final key = 'recent_category_ids_${userId}_$_type';
    final values = preferences.getStringList(key) ?? <String>[];
    await preferences.setStringList(
      key,
      [categoryId, ...values.where((id) => id != categoryId)].take(6).toList(),
    );
  }

  Future<void> _saveAsTemplate() async {
    final amount = double.tryParse(
      _amountController.text.replaceAll(',', '.').trim(),
    );
    final accountId = _accountId;
    if (amount == null || amount <= 0 || accountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Укажите сумму и счёт для шаблона')),
      );
      return;
    }

    final selectedCategory = _categories
        .where((category) => category.id == _categoryId)
        .firstOrNull;
    final defaultName = _descriptionController.text.trim().isNotEmpty
        ? _descriptionController.text.trim()
        : selectedCategory?.name ?? (_isIncome ? 'Доход' : 'Расход');
    final nameController = TextEditingController(text: defaultName);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Сохранить шаблон'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Название шаблона'),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) dialogContext.pop(value.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final value = nameController.text.trim();
              if (value.isNotEmpty) dialogContext.pop(value);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    nameController.dispose();
    if (name == null || !mounted) return;

    final userId = context.read<AuthController>().user?.id ?? 'local';
    await _templateStore.save(
      userId: userId,
      name: name,
      type: _type,
      amount: amount,
      accountId: accountId,
      categoryId: _categoryId,
      description: _descriptionController.text,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Шаблон «$name» сохранён'),
        backgroundColor: const Color(0xFF00A389),
      ),
    );
  }

  Future<void> _showAccountSelector(List<Account> accounts) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filteredAccounts = accounts.where((acc) {
              if (searchQuery.trim().isEmpty) return true;
              return acc.name.toLowerCase().contains(
                searchQuery.trim().toLowerCase(),
              );
            }).toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Text(
                        'Выберите счёт списания',
                        style: Theme.of(ctx).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: TextField(
                        onChanged: (val) =>
                            setModalState(() => searchQuery = val),
                        decoration: InputDecoration(
                          hintText: 'Поиск счёта...',
                          prefixIcon: const Icon(
                            PhosphorIconsRegular.magnifyingGlass,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 0,
                            horizontal: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        itemCount: filteredAccounts.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final acc = filteredAccounts[index];
                          final isSelected = acc.id == _accountId;
                          return Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF00A389)
                                        .withValues(alpha: 0.1)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF00A389)
                                    : Theme.of(ctx).dividerColor,
                              ),
                            ),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color:
                                      (isSelected
                                              ? const Color(0xFF00A389)
                                              : Colors.grey)
                                          .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _accountIcon(acc.type),
                                  color: isSelected
                                      ? const Color(0xFF00A389)
                                      : Colors.grey.shade600,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                acc.name,
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${_plainAmount(acc.currentBalance)} ${acc.currency.symbol}',
                                style: TextStyle(
                                  color: isSelected
                                      ? const Color(0xFF00A389)
                                      : Colors.grey,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      PhosphorIconsRegular.checkCircle,
                                      color: Color(0xFF00A389),
                                    )
                                  : const Icon(
                                      PhosphorIconsRegular.caretRight,
                                      color: Colors.grey,
                                    ),
                              onTap: () => ctx.pop(acc.id),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: () => ctx.pop('NEW'),
                          icon: const Icon(
                            PhosphorIconsRegular.plusCircle,
                            color: Color(0xFF00A389),
                          ),
                          label: const Text(
                            'Добавить новый счёт',
                            style: TextStyle(
                              color: Color(0xFF00A389),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            side: const BorderSide(color: Color(0xFF00A389)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted) return;
    if (selected == 'NEW') {
      final ctrl = context.read<FinanceController>();
      final result = await context.push('/accounts/new');
      if (!mounted) return;
      await ctrl.loadDashboard();
      if (result == true) {
        final active = ctrl.accounts.where((a) => !a.isArchived).toList();
        if (active.isNotEmpty) setState(() => _accountId = active.last.id);
      }
    } else if (selected != null) {
      setState(() => _accountId = selected);
    }
  }

  Future<void> _showCategorySelector() async {
    final activeColor = _isIncome
        ? const Color(0xFF00A389)
        : const Color(0xFFFF3B30);

    final selected = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filteredCategories = _categories.where((cat) {
              if (searchQuery.trim().isEmpty) return true;
              return cat.name.toLowerCase().contains(
                searchQuery.trim().toLowerCase(),
              );
            }).toList();

            return SafeArea(
              child: DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.8,
                maxChildSize: 0.95,
                minChildSize: 0.5,
                builder: (_, controller) => Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(ctx).viewInsets.bottom,
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: Text(
                          'Выберите категорию',
                          style: Theme.of(ctx).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: TextField(
                          onChanged: (val) =>
                              setModalState(() => searchQuery = val),
                          decoration: InputDecoration(
                            hintText: 'Поиск категории...',
                            prefixIcon: const Icon(
                              PhosphorIconsRegular.magnifyingGlass,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                              horizontal: 16,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView.separated(
                          controller: controller,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          itemCount: filteredCategories.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final cat = filteredCategories[index];
                            final isSelected = cat.id == _categoryId;
                            final catColor = parseCategoryColor(
                              cat.color,
                              activeColor,
                            );
                            final catIcon = getCategoryIconData(
                              cat.icon,
                              _type,
                            );
                            return Container(
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? catColor.withValues(alpha: 0.1)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? catColor
                                      : Theme.of(ctx).dividerColor,
                                ),
                              ),
                              child: ListTile(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                leading: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: catColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    catIcon,
                                    color: catColor,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  cat.name,
                                  style: TextStyle(
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                                trailing: isSelected
                                    ? Icon(
                                        PhosphorIconsRegular.checkCircle,
                                        color: catColor,
                                      )
                                    : const Icon(
                                        PhosphorIconsRegular.caretRight,
                                        color: Colors.grey,
                                      ),
                                onTap: () => ctx.pop(cat.id),
                              ),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: () => ctx.pop('NEW'),
                            icon: Icon(
                              PhosphorIconsRegular.plusCircle,
                              color: activeColor,
                            ),
                            label: Text(
                              'Создать новую категорию',
                              style: TextStyle(
                                color: activeColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              side: BorderSide(color: activeColor),
                            ),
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
      },
    );

    if (!mounted) return;
    if (selected == 'NEW') {
      final newCat = await showCategoryFormSheet(context, initialType: _type);
      if (newCat != null && mounted) {
        await _loadCategories();
        if (!mounted) return;
        setState(() => _categoryId = newCat.id);
      }
    } else if (selected != null) {
      setState(() => _categoryId = selected);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_accountId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Выберите счёт')));
      return;
    }

    setState(() => _isSaving = true);
    final dt = DateTime(
      _transactionDate.year,
      _transactionDate.month,
      _transactionDate.day,
      _transactionTime.hour,
      _transactionTime.minute,
    );

    final finance = context.read<FinanceController>();
    try {
      await finance.saveTransaction(
        transactionId: widget.transaction?.id,
        accountId: _accountId!,
        type: _type,
        categoryId: _categoryId,
        amount: _amountController.text.replaceAll(',', '.').trim(),
        date: dt,
        description: _descriptionController.text.trim().isNotEmpty
            ? _descriptionController.text.trim()
            : null,
        exchangeRate:
            _showExchangeRate && _exchangeRateController.text.trim().isNotEmpty
            ? _exchangeRateController.text.replaceAll(',', '.').trim()
            : null,
      );
      await _rememberCategory();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing ? 'Операция изменена!' : 'Операция сохранена!',
            ),
            backgroundColor: const Color(0xFF00A389),
          ),
        );
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Ошибка сохранения: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
        return PhosphorIconsRegular.chartLineUp;
      default:
        return PhosphorIconsRegular.money;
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

    final finance = context.watch<FinanceController>();
    final activeAccounts = finance.accounts
        .where((a) => !a.isArchived)
        .toList();
    final selectedAccount = activeAccounts
        .where((a) => a.id == _accountId)
        .firstOrNull;
    final selectedCategory = _categories
        .where((c) => c.id == _categoryId)
        .firstOrNull;

    final activeColor = _isIncome
        ? const Color(0xFF00A389)
        : const Color(0xFFFF3B30);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _isEditing
              ? 'Редактирование'
              : (_isIncome ? 'Новый доход' : 'Новый расход'),
        ),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(PhosphorIconsRegular.bookmarkSimple),
              tooltip: 'Сохранить шаблон',
              onPressed: _saveAsTemplate,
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
                    // Type Switcher
                    if (!_isEditing) ...[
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
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  setState(() {
                                    _type = 'expense';
                                    _loadCategories();
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: !_isIncome
                                        ? const Color(0xFFFF3B30)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Расход',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: !_isIncome
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: !_isIncome
                                            ? Colors.white
                                            : unselectedText,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  setState(() {
                                    _type = 'income';
                                    _loadCategories();
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isIncome
                                        ? const Color(0xFF00A389)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Доход',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: _isIncome
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: _isIncome
                                            ? Colors.white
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

                    // Prominent Amount Input
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Text(
                            _isIncome ? 'Сумма дохода' : 'Сумма расхода',
                            style: TextStyle(
                              fontSize: 15,
                              color: unselectedText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _amountController,
                            autofocus: !_isEditing,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w800,
                              color: activeColor,
                              letterSpacing: -1.5,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: TextStyle(
                                color: activeColor.withValues(alpha: 0.3),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                              suffixText:
                                  ' ${selectedAccount?.currency.symbol ?? 'сом'}',
                              suffixStyle: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                            validator: (val) {
                              final parsed = double.tryParse(
                                val?.replaceAll(',', '.').trim() ?? '',
                              );
                              if (parsed == null || parsed <= 0)
                                return 'Введите сумму';
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),

                    // Quick Note Input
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
                            'Заметка / Описание',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: unselectedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _descriptionController,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              hintText: _isIncome
                                  ? 'Зарплата, перевод...'
                                  : 'Продукты, обед, такси...',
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
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(height: 1),
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: _quickNoteSuggestions.map((note) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ActionChip(
                                    label: Text(note),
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
                                      _descriptionController.text = note;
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
                          _SettingsRow(
                            icon: _accountIcon(
                              selectedAccount?.type ?? 'bank_account',
                            ),
                            iconColor: const Color(0xFF00A389),
                            title: 'Счёт',
                            value: selectedAccount != null
                                ? '${selectedAccount.name} (${selectedAccount.currentBalance.toStringAsFixed(0)} ${selectedAccount.currency.symbol})'
                                : 'Выбрать',
                            onTap: () => _showAccountSelector(activeAccounts),
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: getCategoryIconData(
                              selectedCategory?.icon,
                              _type,
                            ),
                            iconColor: parseCategoryColor(
                              selectedCategory?.color,
                              activeColor,
                            ),
                            title: 'Категория',
                            value: selectedCategory?.name ?? 'Выбрать',
                            onTap: _showCategorySelector,
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.calendar,
                            iconColor: const Color(0xFF2563EB),
                            title: 'Дата и время',
                            value: DateFormat('d MMMM, HH:mm', 'ru').format(
                              DateTime(
                                _transactionDate.year,
                                _transactionDate.month,
                                _transactionDate.day,
                                _transactionTime.hour,
                                _transactionTime.minute,
                              ),
                            ),
                            onTap: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: _transactionDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                              );
                              if (pickedDate != null && context.mounted) {
                                final pickedTime = await showTimePicker(
                                  context: context,
                                  initialTime: _transactionTime,
                                );
                                if (pickedTime != null) {
                                  setState(() {
                                    _transactionDate = pickedDate;
                                    _transactionTime = pickedTime;
                                  });
                                }
                              }
                            },
                          ),
                        ],
                      ),
                    ),

                    if (_recentCategories.isNotEmpty && !_isEditing) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Часто используемые категории',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: unselectedText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _recentCategories.map((cat) {
                          final isSelected = cat.id == _categoryId;
                          final color = parseCategoryColor(
                            cat.color,
                            activeColor,
                          );
                          return ChoiceChip(
                            avatar: Icon(
                              getCategoryIconData(cat.icon, _type),
                              size: 16,
                              color: isSelected ? Colors.white : color,
                            ),
                            label: Text(cat.name),
                            selected: isSelected,
                            selectedColor: color,
                            onSelected: (val) {
                              if (val) setState(() => _categoryId = cat.id);
                            },
                          );
                        }).toList(),
                      ),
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
                          _isEditing
                              ? 'Сохранить изменения'
                              : (_isIncome
                                    ? 'Добавить доход'
                                    : 'Добавить расход'),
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
            Expanded(
              flex: 2,
              child: Text(
                value,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF8E8E93),
                ),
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
