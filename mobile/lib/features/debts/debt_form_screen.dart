import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/account.dart';
import '../../models/debt.dart';
import '../finance/finance_controller.dart';
import 'debts_controller.dart';

class DebtFormScreen extends StatefulWidget {
  const DebtFormScreen({super.key, this.debt});

  final Debt? debt;

  @override
  State<DebtFormScreen> createState() => _DebtFormScreenState();
}

class _DebtFormScreenState extends State<DebtFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;

  String _type = 'they_owe';
  late DateTime _issueDate;
  DateTime? _dueDate;
  String? _selectedAccountId;
  bool _isSubmitting = false;

  bool get isEditing => widget.debt != null;

  @override
  void initState() {
    super.initState();
    final d = widget.debt;
    final now = DateTime.now();

    _type = d?.type ?? 'they_owe';
    _nameController = TextEditingController(text: d?.personName ?? '');
    _phoneController = TextEditingController(text: d?.personPhone ?? '');
    _amountController = TextEditingController(
      text: d != null ? d.amount.toStringAsFixed(0) : '',
    );
    _descriptionController = TextEditingController(text: d?.description ?? '');
    _issueDate = d?.issueDate ?? now;
    _dueDate = d?.dueDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickIssueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _issueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Дата выдачи долга',
    );
    if (picked != null) {
      setState(() => _issueDate = picked);
    }
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? _issueDate.add(const Duration(days: 30)),
      firstDate: _issueDate,
      lastDate: DateTime(2100),
      helpText: 'Срок возврата (до)',
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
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
                _type == 'they_owe'
                    ? 'Списать деньги со счёта'
                    : 'Зачислить деньги на счёт',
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Введите корректную сумму')));
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final ctrl = context.read<DebtsController>();
      final data = <String, dynamic>{
        'type': _type,
        'person_name': _nameController.text.trim(),
        'person_phone': _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        'amount': amount,
        'issue_date': DateFormat('yyyy-MM-dd').format(_issueDate),
        'due_date': _dueDate != null
            ? DateFormat('yyyy-MM-dd').format(_dueDate!)
            : null,
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'account_id': !isEditing ? _selectedAccountId : null,
      };

      if (isEditing) {
        await ctrl.updateDebt(widget.debt!.id, data);
      } else {
        await ctrl.createDebt(data);
        if (_selectedAccountId != null && mounted) {
          context.read<FinanceController>().loadDashboard();
        }
      }

      if (mounted) context.pop(true);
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

    final finance = context.watch<FinanceController>();
    final accounts = finance.accounts.where((a) => !a.isArchived).toList();
    final selectedAccount = accounts
        .where((a) => a.id == _selectedAccountId)
        .firstOrNull;

    final isTheyOwe = _type == 'they_owe';
    final activeColor = isTheyOwe
        ? const Color(0xFF34C759)
        : const Color(0xFFFF3B30);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text(isEditing ? 'Изменить долг' : 'Новый долг')),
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
                    if (!isEditing) ...[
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
                                onTap: () => setState(() => _type = 'they_owe'),
                                behavior: HitTestBehavior.opaque,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isTheyOwe
                                        ? cardBg
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: isTheyOwe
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
                                      'Мне должны',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: isTheyOwe
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isTheyOwe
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
                                onTap: () => setState(() => _type = 'i_owe'),
                                behavior: HitTestBehavior.opaque,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: !isTheyOwe
                                        ? cardBg
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: !isTheyOwe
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
                                      'Я должен',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: !isTheyOwe
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: !isTheyOwe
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
                      const SizedBox(height: 24),
                    ],

                    // Amount Input
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Text(
                            'Сумма долга',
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

                    // Person Card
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
                            isTheyOwe ? 'Кто вам должен?' : 'Кому вы должны?',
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
                              hintText: 'Имя человека или банка',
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
                                ? 'Введите имя'
                                : null,
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(height: 1),
                          ),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            style: const TextStyle(fontSize: 16),
                            decoration: InputDecoration(
                              hintText: 'Телефон (необязательно)',
                              hintStyle: TextStyle(
                                color: unselectedText,
                                fontSize: 16,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                              icon: Icon(
                                PhosphorIconsRegular.phone,
                                color: unselectedText,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Grouped Settings (Dates & Account)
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
                            icon: PhosphorIconsRegular.calendar,
                            iconColor: const Color(0xFF00A389),
                            title: 'Дата выдачи',
                            value: dateFormatter.format(_issueDate),
                            onTap: _pickIssueDate,
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.calendarBlank,
                            iconColor: const Color(0xFFFF9500),
                            title: 'Срок возврата',
                            value: _dueDate != null
                                ? dateFormatter.format(_dueDate!)
                                : 'Не указан',
                            onTap: _pickDueDate,
                          ),
                          if (!isEditing) ...[
                            const Divider(height: 1, indent: 56),
                            _SettingsRow(
                              icon: PhosphorIconsRegular.wallet,
                              iconColor: const Color(0xFF34C759),
                              title: 'Счёт',
                              value: selectedAccount?.name ?? 'Не привязывать',
                              onTap: () => _showAccountSelector(accounts),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Note Card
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
                        controller: _descriptionController,
                        style: const TextStyle(fontSize: 16),
                        decoration: InputDecoration(
                          hintText: 'Заметка (необязательно)',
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
                          isEditing
                              ? 'Сохранить изменения'
                              : 'Зафиксировать долг',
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
