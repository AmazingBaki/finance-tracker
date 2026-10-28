import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/state_views.dart';
import '../../models/category.dart';
import '../finance/finance_controller.dart';
import 'category_constants.dart';
import 'category_form_sheet.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  List<Category> _expenseCategories = [];
  List<Category> _incomeCategories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadCategories();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _loading = true);
    final finance = context.read<FinanceController>();
    try {
      final expenses = await finance.getCategories('expense');
      final incomes = await finance.getCategories('income');
      if (mounted) {
        setState(() {
          _expenseCategories = expenses;
          _incomeCategories = incomes;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateCategory() async {
    final currentType = _tabController.index == 0 ? 'expense' : 'income';
    final created = await showCategoryFormSheet(
      context,
      initialType: currentType,
    );
    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Категория «${created.name}» создана'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
      _loadCategories();
    }
  }

  Future<void> _openEditCategory(Category category) async {
    final updated = await showCategoryFormSheet(
      context,
      categoryToEdit: category,
    );
    if (updated != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Категория «${updated.name}» обновлена'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
      _loadCategories();
    }
  }

  Future<void> _deleteCategory(Category category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удаление категории'),
        content: Text(
          'Вы действительно хотите удалить категорию «${category.name}»?',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B30),
            ),
            onPressed: () => ctx.pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await context.read<FinanceController>().deleteCategory(category.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Категория «${category.name}» удалена'),
            backgroundColor: const Color(0xFFFF3B30),
          ),
        );
        _loadCategories();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка удаления: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final isExpenseTab = _tabController.index == 0;
    final activeTabColor = isExpenseTab
        ? const Color(0xFFFF3B30)
        : primaryColor;

    final buttonBg = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final buttonFg = isDark ? Colors.black : Colors.white;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Категории'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: activeTabColor,
          labelColor: activeTabColor,
          unselectedLabelColor: isDark
              ? const Color(0xFF94A3B8)
              : const Color(0xFF8E8E93),
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
          tabs: [
            Tab(
              icon: const Icon(PhosphorIconsRegular.arrowUp, size: 18),
              text: 'Расходы (${_expenseCategories.length})',
            ),
            Tab(
              icon: const Icon(PhosphorIconsRegular.arrowDown, size: 18),
              text: 'Доходы (${_incomeCategories.length})',
            ),
          ],
        ),
      ),
      body: _loading
          ? const LoadingStateView(message: 'Загрузка категорий...')
          : TabBarView(
              controller: _tabController,
              children: [
                _CategoryList(
                  categories: _expenseCategories,
                  type: 'expense',
                  onEdit: _openEditCategory,
                  onDelete: _deleteCategory,
                  onRefresh: _loadCategories,
                ),
                _CategoryList(
                  categories: _incomeCategories,
                  type: 'income',
                  onEdit: _openEditCategory,
                  onDelete: _deleteCategory,
                  onRefresh: _loadCategories,
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: buttonBg,
        foregroundColor: buttonFg,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(PhosphorIconsRegular.plus),
        label: Text(
          isExpenseTab ? 'Категория расхода' : 'Категория дохода',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        onPressed: _openCreateCategory,
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({
    required this.categories,
    required this.type,
    required this.onEdit,
    required this.onDelete,
    required this.onRefresh,
  });

  final List<Category> categories;
  final String type;
  final ValueChanged<Category> onEdit;
  final ValueChanged<Category> onDelete;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);

    if (categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: EmptyStateView(
          title: 'Нет категорий',
          subtitle: 'Создайте первую категорию для учёта операций.',
          icon: PhosphorIconsRegular.shapes,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: primaryColor,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final color = parseCategoryColor(
            cat.color,
            type == 'income' ? primaryColor : const Color(0xFFFF3B30),
          );
          final icon = getCategoryIconData(cat.icon, cat.type);

          return Container(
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
                vertical: 4,
              ),
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      cat.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (cat.isSystem)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2C2C2E)
                            : const Color(0xFFF2F2F7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Базовая',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: subtitleColor,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Своя',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                ],
              ),
              trailing: cat.isSystem
                  ? null
                  : PopupMenuButton<String>(
                      icon: const Icon(
                        PhosphorIconsRegular.dotsThreeVertical,
                        size: 20,
                        color: Color(0xFF8E8E93),
                      ),
                      onSelected: (val) {
                        if (val == 'edit') {
                          onEdit(cat);
                        } else if (val == 'delete') {
                          onDelete(cat);
                        }
                      },
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(PhosphorIconsRegular.pencilSimple, size: 18),
                              SizedBox(width: 8),
                              Text('Редактировать'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                PhosphorIconsRegular.trash,
                                size: 18,
                                color: Color(0xFFFF3B30),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Удалить',
                                style: TextStyle(color: Color(0xFFFF3B30)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
              onTap: cat.isSystem ? null : () => onEdit(cat),
            ),
          );
        },
      ),
    );
  }
}
