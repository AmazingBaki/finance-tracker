import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/state_views.dart';
import '../../models/investment.dart';
import '../goals/goals_controller.dart';
import '../goals/goals_screen.dart';
import 'investments_controller.dart';

class InvestmentsScreen extends StatefulWidget {
  const InvestmentsScreen({super.key});

  @override
  State<InvestmentsScreen> createState() => _InvestmentsScreenState();
}

class _InvestmentsScreenState extends State<InvestmentsScreen> {
  String _activeTab = 'all'; // all, deposit, bond, goals

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
    });
  }

  void _load() {
    context.read<InvestmentsController>().loadInvestments();
    context.read<GoalsController>().loadGoals();
  }

  void _showAddMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).cardColor,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Text(
                  'Добавить актив',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF00A389)
                      .withValues(alpha: 0.15),
                  child: const Icon(
                    PhosphorIconsRegular.bank,
                    color: Color(0xFF00A389),
                  ),
                ),
                title: const Text(
                  'Банковский депозит (вклад)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Начисление процентов и постоянный доход'),
                onTap: () async {
                  ctx.pop();
                  final res = await context.push('/investments/new/deposit');
                  if (res == true) _load();
                },
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF3B82F6)
                      .withValues(alpha: 0.15),
                  child: const Icon(
                    PhosphorIconsRegular.receipt,
                    color: Color(0xFF3B82F6),
                  ),
                ),
                title: const Text(
                  'Облигация',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Ценные бумаги и купонные выплаты'),
                onTap: () async {
                  ctx.pop();
                  final res = await context.push('/investments/new/bond');
                  if (res == true) _load();
                },
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF8B5CF6)
                      .withValues(alpha: 0.15),
                  child: const Icon(
                    PhosphorIconsRegular.flag,
                    color: Color(0xFF8B5CF6),
                  ),
                ),
                title: const Text(
                  'Финансовая цель (копилка)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Накопление средств на мечту или покупку'),
                onTap: () async {
                  ctx.pop();
                  final res = await context.push('/goals/new');
                  if (res == true) _load();
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterPill(
    BuildContext context,
    String label,
    bool isSelected,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final selectedBg = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final selectedText = isDark ? Colors.black : Colors.white;
    final unselectedBg = theme.cardColor;
    final unselectedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);
    final borderColor = isSelected
        ? selectedBg
        : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA));

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? selectedBg : unselectedBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [],
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected ? selectedText : unselectedText,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final controller = context.watch<InvestmentsController>();
    final goalsCtrl = context.watch<GoalsController>();
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );

    final summary = controller.summary;
    final items = _activeTab == 'all'
        ? controller.investments
        : (_activeTab == 'deposit' ? controller.deposits : controller.bonds);

    final dividerColor = isDark
        ? const Color(0xFF2C2C2E)
        : const Color(0xFFE5E5EA);
    final buttonBg = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final buttonFg = isDark ? Colors.black : Colors.white;
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Инвестиции'),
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
              icon: const Icon(PhosphorIconsRegular.arrowClockwise, size: 22),
              tooltip: 'Обновить',
              onPressed: controller.isLoading ? null : _load,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _load(),
        color: theme.colorScheme.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 132),
          children: [
            // Overall Portfolio Summary Card
            Container(
              padding: const EdgeInsets.all(20),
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
                        'Инвестиционный портфель',
                        style: TextStyle(
                          fontSize: 15,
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
                          color: const Color(0xFF34C759).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Ср. ставка: ${summary.averageInterestRate}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF34C759),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        formatter.format(summary.totalInvested),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'сом',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: subtitleColor,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Divider(height: 1, color: dividerColor),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Накоплен доход',
                              style: TextStyle(
                                fontSize: 13,
                                color: subtitleColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '+${formatter.format(summary.totalCurrentEarned)} сом',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF34C759),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 36, color: dividerColor),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ожидаемый доход',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: subtitleColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '+${formatter.format(summary.totalProjectedProfit)} сом',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF00A389),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Segmented Filter Tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _buildFilterPill(
                    context,
                    'Все (${controller.investments.length})',
                    _activeTab == 'all',
                    () => setState(() => _activeTab = 'all'),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterPill(
                    context,
                    'Депозиты (${controller.deposits.length})',
                    _activeTab == 'deposit',
                    () => setState(() => _activeTab = 'deposit'),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterPill(
                    context,
                    'Облигации (${controller.bonds.length})',
                    _activeTab == 'bond',
                    () => setState(() => _activeTab = 'bond'),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterPill(
                    context,
                    'Цели (${goalsCtrl.goals.length})',
                    _activeTab == 'goals',
                    () => setState(() => _activeTab = 'goals'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Goals vs Investments List
            if (_activeTab == 'goals') ...[
              if (goalsCtrl.goals.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: EmptyStateView(
                    title: 'Нет финансовых целей',
                    subtitle:
                        'Создайте первую цель, чтобы начать копить средства.',
                    icon: PhosphorIconsRegular.flag,
                    actionLabel: 'Создать цель',
                    onAction: () => context.push('/goals/new'),
                  ),
                )
              else
                ...goalsCtrl.goals.map(
                  (goal) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: GoalCard(goal: goal),
                  ),
                ),
            ] else ...[
              if (controller.isLoading && controller.investments.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: LoadingStateView(message: 'Загрузка портфеля...'),
                )
              else if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: EmptyStateView(
                    title: _activeTab == 'deposit'
                        ? 'Нет активных депозитов'
                        : (_activeTab == 'bond'
                              ? 'Нет активных облигаций'
                              : 'В портфеле пока нет активов'),
                    subtitle: 'Добавьте свой банковский вклад или облигацию для учёта доходности.',
                    icon: _activeTab == 'deposit'
                        ? PhosphorIconsRegular.bank
                        : (_activeTab == 'bond'
                              ? PhosphorIconsRegular.receipt
                              : PhosphorIconsRegular.piggyBank),
                    actionLabel: _activeTab == 'bond'
                        ? 'Добавить облигацию'
                        : 'Открыть депозит',
                    onAction: () {
                      if (_activeTab == 'bond') {
                        context.push('/investments/new/bond');
                      } else {
                        context.push('/investments/new/deposit');
                      }
                    },
                  ),
                )
              else
                ...items.map(
                  (inv) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _InvestmentCard(
                      investment: inv,
                      onTap: () async {
                        await context.push('/investments/detail', extra: inv);
                        _load();
                      },
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 112),
        child: FloatingActionButton.extended(
          backgroundColor: buttonBg,
          foregroundColor: buttonFg,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          onPressed: () => _showAddMenu(context),
          icon: const Icon(PhosphorIconsRegular.plus),
          label: const Text(
            'Добавить',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
        ),
      ),
    );
  }
}

class _InvestmentCard extends StatelessWidget {
  const _InvestmentCard({required this.investment, required this.onTap});

  final Investment investment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: '',
      decimalDigits: 0,
    );
    final currSymbol = investment.currency?.symbol ?? 'сом';
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);

    return Container(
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
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: investment.typeColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        investment.typeIcon,
                        color: investment.typeColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            investment.title,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                              color: theme.colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${investment.typeLabel} • ${investment.interestRate}% годовых',
                            style: TextStyle(
                              fontSize: 13,
                              color: investment.typeColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${formatter.format(investment.amount)} $currSymbol',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '+${formatter.format(investment.projectedProfit)} $currSymbol',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF34C759),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Progress Bar
                Container(
                  height: 10,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFF2F2F7),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (investment.progressPercentage / 100).clamp(
                      0.0,
                      1.0,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: investment.typeColor,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      investment.daysRemaining > 0
                          ? 'Осталось ${investment.daysRemaining} дн.'
                          : 'Срок завершён',
                      style: TextStyle(
                        fontSize: 13,
                        color: subtitleColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (investment.nextPayoutDate != null)
                      Text(
                        'Выплата: ${DateFormat('dd.MM.yyyy').format(investment.nextPayoutDate!)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: subtitleColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
