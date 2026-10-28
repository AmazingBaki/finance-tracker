import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/budget.dart';
import '../../models/category.dart';
import '../finance/finance_controller.dart';
import 'budgets_controller.dart';

class BudgetFormScreen extends StatefulWidget {
  const BudgetFormScreen({super.key, this.budget});

  final Budget? budget;

  @override
  State<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends State<BudgetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;

  String _periodType = 'monthly';
  late DateTime _startDate;
  late DateTime _endDate;
  String? _categoryId;
  bool _rolloverUnused = false;
  bool _notifyAt80 = true;
  bool _notifyAt100 = true;
  bool _isSubmitting = false;

  List<Category> _expenseCategories = [];

  bool get isEditing => widget.budget != null;

  @override
  void initState() {
    super.initState();
    final b = widget.budget;
    final now = DateTime.now();

    _nameController = TextEditingController(text: b?.name ?? '');
    _amountController = TextEditingController(
      text: b != null ? b.amount.toStringAsFixed(0) : '',
    );
    _periodType = b?.periodType ?? 'monthly';
    _startDate = b?.startDate ?? DateTime(now.year, now.month, 1);
    _endDate = b?.endDate ?? DateTime(now.year, now.month + 1, 0);
    _categoryId = b?.category?.id;
    _rolloverUnused = b?.rolloverUnused ?? false;
    _notifyAt80 = b?.notifyAt80 ?? true;
    _notifyAt100 = b?.notifyAt100 ?? true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final finance = context.read<FinanceController>();
      final categories = await finance.getCategories('expense');
      if (mounted) {
        setState(() => _expenseCategories = categories);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _onPeriodTypeChanged(String newType) {
    setState(() {
      _periodType = newType;
      final now = DateTime.now();
      if (newType == 'monthly') {
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = DateTime(now.year, now.month + 1, 0);
      } else if (newType == 'yearly') {
        _startDate = DateTime(now.year, 1, 1);
        _endDate = DateTime(now.year, 12, 31);
      }
    });
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      helpText: 'Выберите период действия бюджета',
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  Future<void> _showCategorySelector() async {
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
                'Категория бюджета',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF00A389),
                child: Icon(
                  PhosphorIconsRegular.infinity,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              title: const Text(
                'Все категории (Общий)',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: _categoryId == null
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
                itemCount: _expenseCategories.length,
                itemBuilder: (context, index) {
                  final cat = _expenseCategories[index];
                  final isSelected = cat.id == _categoryId;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFFF9500)
                          .withValues(alpha: 0.15),
                      child: const Icon(
                        PhosphorIconsRegular.shapes,
                        color: Color(0xFFFF9500),
                        size: 20,
                      ),
                    ),
                    title: Text(
                      cat.name,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            PhosphorIconsRegular.checkCircle,
                            color: Color(0xFFFF9500),
                          )
                        : null,
                    onTap: () => ctx.pop(cat.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    setState(() => _categoryId = selected);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите корректную сумму лимита')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final controller = context.read<BudgetsController>();
      final data = <String, dynamic>{
        'name': _nameController.text.trim(),
        'amount': amount,
        'category_id': _categoryId,
        'period_type': _periodType,
        'start_date': DateFormat('yyyy-MM-dd').format(_startDate),
        'end_date': DateFormat('yyyy-MM-dd').format(_endDate),
        'rollover_unused': _rolloverUnused,
        'notify_at_80': _notifyAt80,
        'notify_at_100': _notifyAt100,
      };

      if (isEditing) {
        await controller.updateBudget(widget.budget!.id, data);
      } else {
        await controller.createBudget(data);
      }

      if (mounted) {
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Ошибка сохранения: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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
    final dateFormatter = DateFormat('dd.MM.yyyy');

    final selectedCategory = _expenseCategories
        .where((c) => c.id == _categoryId)
        .firstOrNull;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isEditing ? 'Изменить бюджет' : 'Новый бюджет'),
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
                    // Amount Input
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Text(
                            'Лимит бюджета',
                            style: TextStyle(
                              fontSize: 15,
                              color: unselectedText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _amountController,
                            autofocus: !isEditing,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1C1C1E),
                              letterSpacing: -1.5,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: TextStyle(
                                color: const Color(0xFF1C1C1E)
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
                              if (v == null || v.trim().isEmpty)
                                return 'Введите сумму';
                              final val = double.tryParse(v);
                              if (val == null || val <= 0)
                                return 'Сумма должна быть больше 0';
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),

                    // Name Card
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
                            'Название плана',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: unselectedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _nameController,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Например: Продукты, Отпуск...',
                              hintStyle: TextStyle(
                                color: unselectedText.withValues(alpha: 0.5),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Введите название'
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Grouped Settings (Category & Period)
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
                            icon: PhosphorIconsRegular.shapes,
                            iconColor: const Color(0xFFFF9500),
                            title: 'Категория',
                            value: selectedCategory?.name ?? 'Общий бюджет',
                            onTap: _showCategorySelector,
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.calendarDots,
                            iconColor: const Color(0xFF00A389),
                            title: 'Период',
                            value: _periodType == 'monthly'
                                ? 'Месяц'
                                : (_periodType == 'yearly' ? 'Год' : 'Свой'),
                            onTap: () {
                              final next = _periodType == 'monthly'
                                  ? 'yearly'
                                  : (_periodType == 'yearly'
                                        ? 'custom'
                                        : 'monthly');
                              _onPeriodTypeChanged(next);
                            },
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.calendarBlank,
                            iconColor: const Color(0xFF5856D6),
                            title: 'Даты',
                            value:
                                '${dateFormatter.format(_startDate)} - ${dateFormatter.format(_endDate)}',
                            onTap: _pickDateRange,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Additional Switches Card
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
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            activeThumbColor: const Color(0xFF34C759),
                            title: const Text(
                              'Переносить остаток',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Переносит остаток на след. период',
                              style: TextStyle(
                                color: unselectedText,
                                fontSize: 13,
                              ),
                            ),
                            value: _rolloverUnused,
                            onChanged: (v) =>
                                setState(() => _rolloverUnused = v),
                          ),
                          const Divider(height: 1, indent: 16),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            activeThumbColor: const Color(0xFF34C759),
                            title: const Text(
                              'Уведомлять при 80%',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            value: _notifyAt80,
                            onChanged: (v) => setState(() => _notifyAt80 = v),
                          ),
                          const Divider(height: 1, indent: 16),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            activeThumbColor: const Color(0xFF34C759),
                            title: const Text(
                              'Уведомлять при 100%',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            value: _notifyAt100,
                            onChanged: (v) => setState(() => _notifyAt100 = v),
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
                  onPressed: _isSubmitting ? null : _save,
                  child: _isSubmitting
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isEditing ? 'Сохранить изменения' : 'Создать бюджет',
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
