import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_icons.dart';
import '../../../models/account.dart';
import '../finance_controller.dart';

/// Shows the guided account deletion flow supporting:
/// 1. Safe deletion if no operations exist.
/// 2. Archiving (recommended when transaction history exists).
/// 3. Migrating transactions to another account before deletion.
/// 4. Complete cascading deletion of the account and all its operations.
Future<bool> showAccountDeletionFlow(
  BuildContext context,
  Account account,
) async {
  final finance = context.read<FinanceController>();
  final txCount = account.transactionsCount;

  // Case 1: Account has no transactions - Simple confirmation
  if (txCount == 0) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удаление счёта'),
        content: Text(
          'Вы действительно хотите удалить счёт «${account.name}»?\n\n'
          'На этом счёте нет операций.',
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

    if (confirmed != true || !context.mounted) return false;

    try {
      await finance.deleteAccount(account.id, cascade: true);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Счёт успешно удалён')),
        );
      }
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
      return false;
    }
  }

  // Case 2: Account has operations - Show rich options sheet
  final result = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _AccountDeletionSheet(account: account),
  );

  return result == 'archived' || result == 'migrated' || result == 'deleted';
}

class _AccountDeletionSheet extends StatelessWidget {
  const _AccountDeletionSheet({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final finance = context.read<FinanceController>();
    final otherAccounts =
        finance.accounts.where((a) => a.id != account.id).toList();

    final formatter = NumberFormat.currency(
      locale: 'ru_RU',
      symbol: account.currency.symbol,
      decimalDigits: 2,
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sheet Drag Handle
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Warning Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF9500).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    PhosphorIconsRegular.warningCircle,
                    color: Color(0xFFFF9500),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'У счёта есть операции',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '«${account.name}» • ${account.transactionsCount} операций (${formatter.format(account.currentBalance)})',
                        style: const TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Option 1: Archive (Recommended)
            _buildActionCard(
              context: context,
              icon: PhosphorIconsRegular.archive,
              iconColor: const Color(0xFF00A389),
              badgeText: 'Рекомендуется',
              title: 'Архивировать счёт',
              subtitle:
                  'Счёт будет скрыт из списков и баланса, но вся история расходов и доходов сохранится.',
              onTap: () async {
                Navigator.of(context).pop();
                try {
                  await finance.toggleArchiveAccount(account);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Счёт перемещён в архив')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          e.toString().replaceAll('Exception: ', ''),
                        ),
                      ),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 12),

            // Option 2: Migrate transactions to another account
            _buildActionCard(
              context: context,
              icon: PhosphorIconsRegular.arrowsLeftRight,
              iconColor: const Color(0xFF2563EB),
              title: 'Перенести операции на другой счёт',
              subtitle:
                  'Все ${account.transactionsCount} операций перейдут на другой счёт, после чего «${account.name}» будет удалён.',
              onTap: () async {
                if (otherAccounts.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Нет других счетов для переноса. Сначала создайте второй счёт или архивируйте этот.',
                      ),
                    ),
                  );
                  return;
                }
                _showMigrationAccountPicker(context, otherAccounts);
              },
            ),
            const SizedBox(height: 12),

            // Option 3: Full Cascade Deletion
            _buildActionCard(
              context: context,
              icon: PhosphorIconsRegular.trash,
              iconColor: const Color(0xFFFF3B30),
              title: 'Удалить счёт и все операции',
              subtitle:
                  'Безвозвратно удалить счёт и ${account.transactionsCount} связанных операций. Баланс и статистика изменятся.',
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Полное удаление'),
                    content: Text(
                      'Вы действительно хотите безвозвратно удалить счёт «${account.name}» и ВСЕ его ${account.transactionsCount} операций?\n\n'
                      'Это действие нельзя отменить.',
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
                        child: const Text('Удалить всё'),
                      ),
                    ],
                  ),
                );

                if (confirmed != true || !context.mounted) return;

                Navigator.of(context).pop('deleted');
                try {
                  await finance.deleteAccount(account.id, cascade: true);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Счёт и связанные операции удалены'),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          e.toString().replaceAll('Exception: ', ''),
                        ),
                      ),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 14),

            // Cancel Button
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Отмена', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMigrationAccountPicker(
    BuildContext context,
    List<Account> availableAccounts,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (pickerCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Куда перенести операции?',
                  style: Theme.of(pickerCtx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: availableAccounts.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final target = availableAccounts[i];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF2563EB).withValues(alpha: 0.12),
                        child: Icon(
                          AppIcons.accountIcon(target.type),
                          color: const Color(0xFF2563EB),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        target.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Баланс: ${target.currentBalance.toStringAsFixed(2)} ${target.currency.code}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(PhosphorIconsRegular.caretRight, size: 18),
                      onTap: () async {
                        Navigator.of(pickerCtx).pop(); // Close picker

                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogCtx) => AlertDialog(
                            title: const Text('Подтверждение переноса'),
                            content: Text(
                              'Перенести ${account.transactionsCount} операций со счёта «${account.name}» на счёт «${target.name}» и удалить счёт «${account.name}»?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(dialogCtx).pop(false),
                                child: const Text('Отмена'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(dialogCtx).pop(true),
                                child: const Text('Перенести и удалить'),
                              ),
                            ],
                          ),
                        );

                        if (confirmed != true || !context.mounted) return;

                        Navigator.of(context).pop('migrated'); // Close action sheet
                        try {
                          await context
                              .read<FinanceController>()
                              .migrateAndDeleteAccount(
                                sourceAccountId: account.id,
                                targetAccountId: target.id,
                              );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Операции успешно перенесены на счёт «${target.name}»',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  e.toString().replaceAll('Exception: ', ''),
                                ),
                              ),
                            );
                          }
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? badgeText,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF9F9FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.withValues(alpha: isDark ? 0.2 : 0.15),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (badgeText != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: iconColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  color: iconColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

