import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/account.dart';
import '../../models/finance_transaction.dart';
import '../investments/investments_controller.dart';
import 'finance_controller.dart';

class TransferFormScreen extends StatefulWidget {
  const TransferFormScreen({
    super.key,
    this.transaction,
    this.transfer,
    this.initialFromAccountId,
  });

  final FinanceTransaction? transaction;
  final TransferInfo? transfer;
  final String? initialFromAccountId;

  bool get isEditing => transfer != null || transaction?.transfer != null;

  @override
  State<TransferFormScreen> createState() => _TransferFormScreenState();
}

class _TransferFormScreenState extends State<TransferFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _sourceController;
  late final TextEditingController _destinationController;
  late final TextEditingController _descriptionController;
  String? _fromAccountId;
  String? _toAccountId;
  late DateTime _date;
  bool _saving = false;

  TransferInfo? get _effectiveTransfer =>
      widget.transfer ?? widget.transaction?.transfer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InvestmentsController>().loadInvestments();
    });

    final transfer = _effectiveTransfer;
    if (transfer != null) {
      _fromAccountId = transfer.fromAccountId;
      _toAccountId = transfer.toAccountId;
      _sourceController = TextEditingController(
        text: transfer.sourceAmount.toStringAsFixed(2),
      );
      _destinationController = TextEditingController(
        text: transfer.destinationAmount.toStringAsFixed(2),
      );
      _descriptionController = TextEditingController(
        text: transfer.description ?? '',
      );
      _date = transfer.transactionDate;
    } else {
      final accounts = context
          .read<FinanceController>()
          .accounts
          .where((item) => !item.isArchived)
          .toList();
      _fromAccountId = widget.initialFromAccountId ?? accounts.firstOrNull?.id;
      final remaining = accounts.where((a) => a.id != _fromAccountId).toList();
      _toAccountId = remaining.firstOrNull?.id;
      _sourceController = TextEditingController();
      _destinationController = TextEditingController();
      _descriptionController = TextEditingController();
      _date = DateTime.now();
      _sourceController.addListener(_copySameCurrencyAmount);
    }

    _sourceController.addListener(_updateState);
    _destinationController.addListener(_updateState);
  }

  void _updateState() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _sourceController
      ..removeListener(_copySameCurrencyAmount)
      ..removeListener(_updateState)
      ..dispose();
    _destinationController
      ..removeListener(_updateState)
      ..dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _copySameCurrencyAmount() {
    final accounts = context.read<FinanceController>().accounts;
    final investments = context.read<InvestmentsController>().investments;
    final from = accounts
        .where((item) => item.id == _fromAccountId)
        .firstOrNull;

    if (_toAccountId != null && _toAccountId!.startsWith('deposit_')) {
      final depId = _toAccountId!.replaceFirst('deposit_', '');
      final dep = investments.where((i) => i.id == depId).firstOrNull;
      if (from?.currency.id == dep?.currency?.id ||
          from?.currency.code == dep?.currency?.code) {
        _destinationController.text = _sourceController.text;
      }
    } else {
      final to = accounts.where((item) => item.id == _toAccountId).firstOrNull;
      if (from?.currency.id == to?.currency.id) {
        _destinationController.text = _sourceController.text;
      }
    }
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDate: _date,
    );
    if (selected != null) setState(() => _date = selected);
  }

  Future<void> _showFromAccountSelector(List<Account> accounts) async {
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
                'Со счёта',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: accounts.length,
                itemBuilder: (context, index) {
                  final acc = accounts[index];
                  final isSelected = acc.id == _fromAccountId;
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
                      '${acc.currentBalance.toStringAsFixed(2)} ${acc.currency.symbol}',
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

    if (selected != null) {
      setState(() {
        _fromAccountId = selected;
        _copySameCurrencyAmount();
      });
    }
  }

  Future<void> _showToAccountSelector(
    List<Account> accounts,
    List<dynamic> deposits,
  ) async {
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
                'На счёт / Депозит',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ...accounts.map((acc) {
                    final isSelected = acc.id == _toAccountId;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            (isSelected ? const Color(0xFF34C759) : Colors.grey)
                                .withValues(alpha: 0.15),
                        child: Icon(
                          PhosphorIconsRegular.wallet,
                          color: isSelected
                              ? const Color(0xFF34C759)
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
                        '${acc.currentBalance.toStringAsFixed(2)} ${acc.currency.symbol}',
                      ),
                      trailing: isSelected
                          ? const Icon(
                              PhosphorIconsRegular.checkCircle,
                              color: Color(0xFF34C759),
                            )
                          : null,
                      onTap: () => ctx.pop(acc.id),
                    );
                  }),
                  if (deposits.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(
                        'ДЕПОЗИТЫ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    ...deposits.map((dep) {
                      final depKey = 'deposit_${dep.id}';
                      final isSelected = depKey == _toAccountId;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF00A389)
                              .withValues(alpha: 0.15),
                          child: const Icon(
                            PhosphorIconsRegular.piggyBank,
                            color: Color(0xFF00A389),
                          ),
                        ),
                        title: Text(
                          dep.title,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(dep.currency?.code ?? 'KGS'),
                        trailing: isSelected
                            ? const Icon(
                                PhosphorIconsRegular.checkCircle,
                                color: Color(0xFF00A389),
                              )
                            : null,
                        onTap: () => ctx.pop(depKey),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (selected != null) {
      setState(() {
        _toAccountId = selected;
        _copySameCurrencyAmount();
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final isToDeposit =
          _toAccountId != null && _toAccountId!.startsWith('deposit_');
      if (isToDeposit) {
        final depId = _toAccountId!.replaceFirst('deposit_', '');
        final amount = double.parse(
          _sourceController.text.replaceAll(',', '.'),
        );
        await context.read<InvestmentsController>().topUpInvestment(
          depId,
          amount: amount,
          accountId: _fromAccountId!,
          date: _date,
          notes: _descriptionController.text.trim().isNotEmpty
              ? _descriptionController.text.trim()
              : 'Пополнение депозита переводом со счёта',
        );
        if (mounted) await context.read<FinanceController>().loadDashboard();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Средства зачислены на депозит!'),
              backgroundColor: Color(0xFF00A389),
            ),
          );
          context.pop(true);
        }
        return;
      }

      final controller = context.read<FinanceController>();
      final transfer = _effectiveTransfer;
      if (widget.isEditing && transfer != null) {
        await controller.updateTransfer(
          id: transfer.id,
          fromAccountId: _fromAccountId!,
          toAccountId: _toAccountId!,
          sourceAmount: _sourceController.text.replaceAll(',', '.'),
          destinationAmount: _destinationController.text.replaceAll(',', '.'),
          date: _date,
          description: _descriptionController.text,
        );
      } else {
        await controller.createTransfer(
          fromAccountId: _fromAccountId!,
          toAccountId: _toAccountId!,
          sourceAmount: _sourceController.text.replaceAll(',', '.'),
          destinationAmount: _destinationController.text.replaceAll(',', '.'),
          date: _date,
          description: _descriptionController.text,
        );
      }
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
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

    final accounts = context.watch<FinanceController>().accounts;
    final investments = context.watch<InvestmentsController>().investments;
    final deposits = investments
        .where((item) => item.isDeposit && item.isActive)
        .toList();

    final from = accounts
        .where((item) => item.id == _fromAccountId)
        .firstOrNull;
    final isToDeposit =
        _toAccountId != null && _toAccountId!.startsWith('deposit_');
    final toDeposit = isToDeposit
        ? deposits
              .where((d) => d.id == _toAccountId!.replaceFirst('deposit_', ''))
              .firstOrNull
        : null;
    final toAccount = !isToDeposit
        ? accounts.where((item) => item.id == _toAccountId).firstOrNull
        : null;

    final targetName = isToDeposit
        ? 'Депозит «${toDeposit?.title ?? "Депозит"}»'
        : (toAccount?.name ?? 'Выбрать');

    final isDifferentCurrency =
        from != null &&
        ((isToDeposit &&
                from.currency.code != (toDeposit?.currency?.code ?? 'KGS')) ||
            (!isToDeposit &&
                toAccount != null &&
                from.currency.id != toAccount.currency.id));

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Изменить перевод' : 'Перевод средств'),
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
                  children: [
                    // Amount Input
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Text(
                            'Сумма перевода',
                            style: TextStyle(
                              fontSize: 15,
                              color: unselectedText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _sourceController,
                            autofocus: !widget.isEditing,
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
                              suffixText: ' ${from?.currency.symbol ?? 'сом'}',
                              suffixStyle: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                            validator: (val) {
                              final amount = double.tryParse(
                                val?.replaceAll(',', '.') ?? '',
                              );
                              return amount == null || amount <= 0
                                  ? 'Введите сумму'
                                  : null;
                            },
                          ),
                        ],
                      ),
                    ),

                    // Direction Group Card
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
                            icon: PhosphorIconsRegular.upload,
                            iconColor: const Color(0xFFFF3B30),
                            title: 'Откуда',
                            value: from?.name ?? 'Выбрать',
                            onTap: () => _showFromAccountSelector(accounts),
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.download,
                            iconColor: const Color(0xFF34C759),
                            title: 'Куда',
                            value: targetName,
                            onTap: () =>
                                _showToAccountSelector(accounts, deposits),
                          ),
                          const Divider(height: 1, indent: 56),
                          _SettingsRow(
                            icon: PhosphorIconsRegular.calendar,
                            iconColor: const Color(0xFF5856D6),
                            title: 'Дата',
                            value: DateFormat('d MMMM y', 'ru').format(_date),
                            onTap: _selectDate,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Different Currency Amount Input
                    if (isDifferentCurrency) ...[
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
                              'Сумма зачисления на получатель',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: unselectedText,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _destinationController,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                hintText: '0',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.zero,
                              ),
                              validator: (val) {
                                final amount = double.tryParse(
                                  val?.replaceAll(',', '.') ?? '',
                                );
                                return amount == null || amount <= 0
                                    ? 'Введите сумму'
                                    : null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Comment Input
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

            // Bottom Save Button Area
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
                    backgroundColor: const Color(0xFF00A389),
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
                              : 'Перевести',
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
