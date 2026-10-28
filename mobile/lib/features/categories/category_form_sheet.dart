import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/category.dart';
import '../finance/finance_controller.dart';
import 'category_constants.dart';

Future<Category?> showCategoryFormSheet(
  BuildContext context, {
  String? initialType,
  Category? categoryToEdit,
}) {
  return showModalBottomSheet<Category>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => CategoryFormSheet(
      initialType: initialType,
      categoryToEdit: categoryToEdit,
    ),
  );
}

class CategoryFormSheet extends StatefulWidget {
  const CategoryFormSheet({super.key, this.initialType, this.categoryToEdit});

  final String? initialType;
  final Category? categoryToEdit;

  @override
  State<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  late String _type;
  late String _selectedIcon;
  late String _selectedColorHex;
  bool _saving = false;

  bool get _isEditing => widget.categoryToEdit != null;
  bool get _isIncome => _type == 'income';

  final List<String> _expenseSuggestions = [
    'Кафе и рестораны',
    'Продукты',
    'Такси',
    'Бензин',
    'Одежда',
    'Аренда',
    'ЖКХ и интернет',
    'Спортзал',
    'Аптека',
    'Кино и досуг',
    'Подписки',
  ];

  final List<String> _incomeSuggestions = [
    'Зарплата',
    'Аванс',
    'Фриланс',
    'Премия',
    'Инвестиции',
    'Подарок',
    'Кэшбэк',
    'Возврат долга',
    'Аренда жилья',
  ];

  @override
  void initState() {
    super.initState();
    final edit = widget.categoryToEdit;
    _type = edit?.type ?? widget.initialType ?? 'expense';
    _nameController = TextEditingController(text: edit?.name ?? '');
    _selectedIcon = edit?.icon ?? (_isIncome ? 'payments' : 'shopping_cart');
    _selectedColorHex = edit?.color ?? (_isIncome ? '#00A389' : '#EF4444');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _switchType(String newType) {
    if (_type == newType) return;
    setState(() {
      _type = newType;
      if (!_isEditing) {
        _selectedIcon = _isIncome ? 'payments' : 'shopping_cart';
        _selectedColorHex = _isIncome ? '#00A389' : '#EF4444';
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final finance = context.read<FinanceController>();
    final name = _nameController.text.trim();

    try {
      Category result;
      if (_isEditing) {
        result = await finance.updateCategory(
          widget.categoryToEdit!.id,
          name: name,
          type: _type,
          icon: _selectedIcon,
          color: _selectedColorHex,
        );
      } else {
        result = await finance.createCategory(
          name: name,
          type: _type,
          icon: _selectedIcon,
          color: _selectedColorHex,
        );
      }

      if (mounted) {
        context.pop(result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка сохранения категории: $e'),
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
    final currentColor = parseCategoryColor(_selectedColorHex);
    final currentIcon = getCategoryIconData(_selectedIcon, _type);
    final suggestions = _isIncome ? _incomeSuggestions : _expenseSuggestions;

    // Filter icons by suggested type or show all
    final filteredIcons = kCategoryIcons;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final unselectedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final chipBg = isDark ? const Color(0xFF262930) : Colors.grey.shade100;
    final iconBoxBg = isDark ? const Color(0xFF1C1F24) : Colors.grey.shade100;
    final iconBoxBorder = isDark
        ? const Color(0xFF2B2F36)
        : Colors.grey.shade200;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16181C) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF333842) : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isEditing ? 'Изменить категорию' : 'Новая категория',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(PhosphorIconsRegular.x),
                  style: IconButton.styleFrom(backgroundColor: chipBg),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Type Switcher
                    if (!_isEditing) ...[
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1C1F24)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _switchType('expense'),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: !_isIncome
                                        ? const Color(0xFFDC2626)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Расход',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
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
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _switchType('income'),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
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
                                        fontWeight: FontWeight.bold,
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
                      const SizedBox(height: 20),
                    ],

                    // 2. Live Preview Badge
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: currentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: currentColor.withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: currentColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: currentColor.withValues(alpha: 0.35),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                currentIcon,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _nameController.text.trim().isEmpty
                                  ? 'Название категории'
                                  : _nameController.text.trim(),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: currentColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 3. Name Input Field
                    const Text(
                      'Название',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Например, Рестораны или Зарплата',
                        prefixIcon: Icon(currentIcon, color: currentColor),
                        suffixIcon: _nameController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  PhosphorIconsRegular.x,
                                  size: 18,
                                ),
                                onPressed: () {
                                  _nameController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Введите название категории';
                        }
                        if (value.trim().length > 50) {
                          return 'Не более 50 символов';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),

                    // Quick suggestions
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: suggestions.map((sug) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              label: Text(
                                sug,
                                style: const TextStyle(fontSize: 12),
                              ),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: chipBg,
                              onPressed: () {
                                _nameController.text = sug;
                                setState(() {});
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 4. Color Picker
                    const Text(
                      'Цвет категории',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: kCategoryColors.map((colorOpt) {
                          final isSelected =
                              _selectedColorHex.toLowerCase() ==
                              colorOpt.hex.toLowerCase();
                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: () {
                                setState(() {
                                  _selectedColorHex = colorOpt.hex;
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: colorOpt.color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.transparent,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    if (isSelected)
                                      BoxShadow(
                                        color: colorOpt.color.withValues(
                                          alpha: 0.5,
                                        ),
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                      )
                                    else
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.08,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                  ],
                                ),
                                child: isSelected
                                    ? const Icon(
                                        PhosphorIconsRegular.check,
                                        color: Colors.white,
                                        size: 20,
                                      )
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 5. Icon Picker
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Выберите иконку',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${filteredIcons.length} иконок',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Grid of icons
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 6,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.0,
                          ),
                      itemCount: filteredIcons.length,
                      itemBuilder: (context, index) {
                        final item = filteredIcons[index];
                        final isSelected = item.name == _selectedIcon;

                        return Tooltip(
                          message: item.label,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              setState(() {
                                _selectedIcon = item.name;
                                if (_nameController.text.trim().isEmpty) {
                                  _nameController.text = item.label;
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? currentColor.withValues(alpha: 0.15)
                                    : iconBoxBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? currentColor
                                      : iconBoxBorder,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Icon(
                                item.icon,
                                color: isSelected
                                    ? currentColor
                                    : unselectedText,
                                size: 24,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Action Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: currentColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isEditing
                                ? PhosphorIconsRegular.check
                                : PhosphorIconsRegular.plusCircle,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isEditing
                                ? 'Сохранить изменения'
                                : 'Создать категорию',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
