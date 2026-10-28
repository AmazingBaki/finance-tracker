import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/category.dart' as finance_model;
import '../../models/statement_import.dart';
import '../finance/finance_controller.dart';
import 'imports_controller.dart';

class StatementImportScreen extends StatefulWidget {
  const StatementImportScreen({super.key, this.initialAccountId});

  final String? initialAccountId;

  @override
  State<StatementImportScreen> createState() => _StatementImportScreenState();
}

class _StatementImportScreenState extends State<StatementImportScreen> {
  int _currentStep = 0; // 0: Select File, 1: Preview & Edit, 2: Done
  String? _selectedAccountId;
  String _selectedBank = 'universal';
  List<finance_model.Category> _allCategories = [];

  final List<Map<String, String>> _bankOptions = const [
    {'id': 'universal', 'name': 'Универсальный CSV / Excel'},
    {'id': 'optima', 'name': 'Оптима Банк (Optima Bank)'},
    {'id': 'mbank', 'name': 'MBank (Коммерческий банк КЫРГЫЗСТАН)'},
    {'id': 'demir', 'name': 'Demir Bank (Демир Банк)'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedAccountId = widget.initialAccountId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final finance = context.read<FinanceController>();
    if (finance.accounts.isEmpty) {
      await finance.loadDashboard();
    }
    if (_selectedAccountId == null && finance.accounts.isNotEmpty) {
      setState(() {
        _selectedAccountId = finance.accounts.first.id;
      });
    }

    try {
      final expCats = await finance.getCategories('expense');
      final incCats = await finance.getCategories('income');
      if (mounted) {
        setState(() {
          _allCategories = [...expCats, ...incCats];
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final imports = context.watch<ImportsController>();
    final finance = context.watch<FinanceController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Импорт выписки'),
        actions: [
          IconButton(
            icon: const Icon(PhosphorIconsRegular.clockCounterClockwise),
            tooltip: 'История импортов',
            onPressed: () => context.push('/imports/history'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Stepper indicator header
            _buildStepperHeader(),
            const Divider(height: 1),

            // Main step content
            Expanded(child: _buildCurrentStepView(imports, finance)),
          ],
        ),
      ),
    );
  }

  Widget _buildStepperHeader() {
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: [
          _buildStepPill(0, '1. Файл', PhosphorIconsRegular.fileArrowUp),
          const Expanded(child: Divider(indent: 8, endIndent: 8)),
          _buildStepPill(1, '2. Просмотр', PhosphorIconsRegular.table),
          const Expanded(child: Divider(indent: 8, endIndent: 8)),
          _buildStepPill(2, '3. Готово', PhosphorIconsRegular.checkCircle),
        ],
      ),
    );
  }

  Widget _buildStepPill(int step, String title, IconData icon) {
    final isActive = _currentStep == step;
    final isDone = _currentStep > step;
    final color = isActive
        ? Theme.of(context).colorScheme.primary
        : (isDone ? Colors.green : Colors.grey);

    return Row(
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: color,
          child: Icon(
            isDone ? PhosphorIconsRegular.check : icon,
            size: 14,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive ? color : Colors.grey[700],
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildCurrentStepView(
    ImportsController imports,
    FinanceController finance,
  ) {
    if (imports.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Обработка выписки...'),
          ],
        ),
      );
    }

    switch (_currentStep) {
      case 0:
        return _buildStep1FileSelection(imports, finance);
      case 1:
        return _buildStep2Preview(imports, finance);
      case 2:
      default:
        return _buildStep3Done(imports, finance);
    }
  }

  // -------------------------------------------------------------
  // STEP 1: FILE & ACCOUNT SELECTION
  // -------------------------------------------------------------
  Widget _buildStep1FileSelection(
    ImportsController imports,
    FinanceController finance,
  ) {
    final accounts = finance.accounts;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (imports.errorMessage != null)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                const Icon(
                  PhosphorIconsRegular.warningCircle,
                  color: Colors.red,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    imports.errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ),

        // Select Account Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Куда импортировать операции?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (accounts.isEmpty)
                  const Text(
                    'Нет доступных счетов. Создайте счёт перед импортом.',
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: _selectedAccountId,
                    isExpanded: true,
                    dropdownColor: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    decoration: const InputDecoration(
                      labelText: 'Целевой счёт',
                      prefixIcon: Icon(PhosphorIconsRegular.wallet),
                      border: OutlineInputBorder(),
                    ),
                    items: accounts.map((acc) {
                      return DropdownMenuItem(
                        value: acc.id,
                        child: Text(
                          '${acc.name} (${NumberFormat.currency(symbol: acc.currency.code).format(acc.currentBalance)})',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedAccountId = val;
                      });
                    },
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Bank / Template Selection Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Шаблон банка',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Выберите банк для автоматического разбора формата столбцов и дат:',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedBank,
                  isExpanded: true,
                  dropdownColor: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(PhosphorIconsRegular.bank),
                    border: OutlineInputBorder(),
                  ),
                  items: _bankOptions.map((opt) {
                    return DropdownMenuItem(
                      value: opt['id'],
                      child: Text(
                        opt['name']!,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedBank = val;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Pick File Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Файл выписки',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Поддерживаются форматы Excel (.xlsx, .xls) и CSV (.csv, .txt)',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                if (imports.selectedFileName != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor
                          .withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Theme.of(context).primaryColor
                            .withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          imports.selectedFileName!.endsWith('.xlsx') ||
                                  imports.selectedFileName!.endsWith('.xls')
                              ? PhosphorIconsRegular.table
                              : PhosphorIconsRegular.fileText,
                          color: Theme.of(context).primaryColor,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                imports.selectedFileName!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (imports.selectedFileSize != null)
                                Text(
                                  '${(imports.selectedFileSize! / 1024).toStringAsFixed(1)} КБ',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            PhosphorIconsRegular.x,
                            color: Colors.red,
                          ),
                          onPressed: () => imports.clearFile(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => imports.pickFile(),
                    icon: const Icon(PhosphorIconsRegular.folderOpen),
                    label: const Text('Выбрать другой файл'),
                  ),
                ] else ...[
                  InkWell(
                    onTap: () => imports.pickFile(),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.grey.shade400,
                          style: BorderStyle.solid,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey.shade50,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            PhosphorIconsRegular.cloudArrowUp,
                            size: 48,
                            color: Theme.of(context).primaryColor,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Нажмите для выбора файла',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            '.xlsx, .xls или .csv',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Action Button: Analyze
        FilledButton.icon(
          onPressed:
              imports.selectedFileName == null || _selectedAccountId == null
              ? null
              : () async {
                  final ok = await imports.generatePreview(
                    accountId: _selectedAccountId!,
                    bank: _selectedBank,
                  );
                  if (ok && mounted) {
                    setState(() {
                      _currentStep = 1;
                    });
                  }
                },
          style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
          icon: const Icon(PhosphorIconsRegular.magnifyingGlass),
          label: const Text(
            'Анализировать выписку',
            style: TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // STEP 2: PREVIEW & CUSTOMIZATION
  // -------------------------------------------------------------
  Widget _buildStep2Preview(
    ImportsController imports,
    FinanceController finance,
  ) {
    final preview = imports.preview;
    if (preview == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Нет данных предварительного просмотра'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => setState(() => _currentStep = 0),
              child: const Text('Назад'),
            ),
          ],
        ),
      );
    }

    final currencyFmt = NumberFormat.currency(symbol: 'сом');

    return Column(
      children: [
        // Summary info card
        Container(
          color: Theme.of(context).cardColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      'Всего строк',
                      '${preview.summary.totalRows}',
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMetricTile(
                      'Дубликатов',
                      '${preview.summary.duplicateCount}',
                      preview.summary.duplicateCount > 0
                          ? Colors.orange
                          : Colors.grey,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMetricTile(
                      'Выбрано',
                      '${imports.selectedCount}',
                      Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Приход: +${currencyFmt.format(imports.selectedTotalIncome)}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'Расход: -${currencyFmt.format(imports.selectedTotalExpense)}',
                    style: const TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Filter / Selection Quick Actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => imports.selectAll(true),
                icon: const Icon(PhosphorIconsRegular.selectionAll, size: 16),
                label: const Text('Все', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => imports.selectOnlyNonDuplicates(),
                icon: const Icon(PhosphorIconsRegular.funnel, size: 16),
                label: const Text(
                  'Без дубликатов',
                  style: TextStyle(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => imports.selectAll(false),
                icon: const Icon(PhosphorIconsRegular.selectionSlash, size: 16),
                label: const Text('Снять все', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // List of Rows
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: preview.rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final row = preview.rows[index];
              return _buildPreviewRowCard(row, index, imports);
            },
          ),
        ),

        // Bottom Confirmation Bar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                offset: Offset(0, -2),
                blurRadius: 4,
              ),
            ],
          ),
          child: Row(
            children: [
              OutlinedButton(
                onPressed: () => setState(() => _currentStep = 0),
                child: const Text('Назад'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: imports.selectedCount == 0
                      ? null
                      : () async {
                          final ok = await imports.confirmImport(
                            accountId: _selectedAccountId!,
                            bank: _selectedBank,
                          );
                          if (ok && mounted) {
                            await finance.loadDashboard();
                            setState(() {
                              _currentStep = 2;
                            });
                          }
                        },
                  icon: const Icon(PhosphorIconsRegular.check),
                  label: Text(
                    'Импортировать (${imports.selectedCount})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewRowCard(
    ImportPreviewRow row,
    int index,
    ImportsController imports,
  ) {
    final isIncome = row.type == 'income';
    final amountColor = isIncome ? Colors.green : Colors.red;
    final currencyFmt = NumberFormat.currency(symbol: 'сом');

    return Card(
      elevation: row.selected ? 1.5 : 0.5,
      color: row.selected
          ? Theme.of(context).cardColor
          : Colors.grey.shade100.withValues(alpha: 0.8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: row.isDuplicate
              ? Colors.orange.shade300
              : (row.selected
                    ? Theme.of(context).primaryColor.withValues(alpha: 0.3)
                    : Colors.grey.shade300),
          width: row.isDuplicate ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(
                  value: row.selected,
                  onChanged: (_) => imports.toggleRow(index),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.merchant.isNotEmpty
                            ? row.merchant
                            : row.description,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          decoration: row.selected
                              ? null
                              : TextDecoration.lineThrough,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        row.date,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${isIncome ? '+' : '-'}${currencyFmt.format(row.amount)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: row.selected ? amountColor : Colors.grey,
                  ),
                ),
              ],
            ),

            // Duplicate warning badge if duplicate detected
            if (row.isDuplicate) ...[
              Container(
                margin: const EdgeInsets.only(left: 48, top: 2, bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.orange.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.warning,
                      size: 16,
                      color: Colors.orange,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        row.duplicateReason ?? 'Возможный дубликат',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.orange.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Category picker chip row
            Padding(
              padding: const EdgeInsets.only(left: 48, bottom: 4),
              child: Row(
                children: [
                  const Icon(
                    PhosphorIconsRegular.shapes,
                    size: 14,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () =>
                        _showCategoryPicker(context, row, index, imports),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _getCategoryName(row.categoryId) ??
                                row.suggestedCategoryName ??
                                'Без категории',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(PhosphorIconsRegular.caretDown, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _getCategoryName(String? categoryId) {
    if (categoryId == null) return null;
    final cat = _allCategories.firstWhere(
      (c) => c.id == categoryId,
      orElse: () => const finance_model.Category(id: '', name: '', type: ''),
    );
    return cat.name.isNotEmpty ? cat.name : null;
  }

  void _showCategoryPicker(
    BuildContext context,
    ImportPreviewRow row,
    int rowIndex,
    ImportsController imports,
  ) {
    final matchingCategories = _allCategories
        .where((c) => c.type == row.type)
        .toList();

    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Выберите категорию для "${row.merchant.isNotEmpty ? row.merchant : row.description}"',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: matchingCategories.length + 1,
                  itemBuilder: (c, i) {
                    if (i == 0) {
                      return ListTile(
                        leading: const Icon(PhosphorIconsRegular.x),
                        title: const Text('Без категории'),
                        onTap: () {
                          imports.updateRowCategory(rowIndex, null);
                          Navigator.pop(ctx);
                        },
                      );
                    }
                    final cat = matchingCategories[i - 1];
                    return ListTile(
                      leading: const Icon(PhosphorIconsRegular.tag),
                      title: Text(cat.name),
                      selected: row.categoryId == cat.id,
                      onTap: () {
                        imports.updateRowCategory(rowIndex, cat.id);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------
  // STEP 3: SUCCESS / DONE
  // -------------------------------------------------------------
  Widget _buildStep3Done(ImportsController imports, FinanceController finance) {
    final result = imports.lastResult;
    final currencyFmt = NumberFormat.currency(symbol: 'сом');

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                PhosphorIconsRegular.checkCircle,
                color: Colors.green,
                size: 64,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Импорт успешно завершён!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Операции успешно добавлены в ваш счёт.',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),

            if (result != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildSummaryRow(
                        'Импортировано операций:',
                        '${result.importedCount}',
                        Colors.black,
                      ),
                      const Divider(),
                      _buildSummaryRow(
                        'Пропущено (дубликаты):',
                        '${result.skippedCount}',
                        Colors.orange,
                      ),
                      const Divider(),
                      _buildSummaryRow(
                        'Общий приход:',
                        '+${currencyFmt.format(result.totalIncome)}',
                        Colors.green,
                      ),
                      const Divider(),
                      _buildSummaryRow(
                        'Общий расход:',
                        '-${currencyFmt.format(result.totalExpense)}',
                        Colors.red,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 32),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      imports.reset();
                      setState(() {
                        _currentStep = 0;
                      });
                    },
                    icon: const Icon(
                      PhosphorIconsRegular.arrowCounterClockwise,
                    ),
                    label: const Text('Импортировать ещё'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      context.go('/transactions');
                    },
                    icon: const Icon(PhosphorIconsRegular.arrowRight),
                    label: const Text('К операциям'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
