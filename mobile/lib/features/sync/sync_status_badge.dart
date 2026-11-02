import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/sync_models.dart';
import '../finance/finance_controller.dart';
import 'sync_controller.dart';

class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncController>();

    Widget iconWidget;
    Color color;
    String tooltip;

    switch (sync.status) {
      case SyncStatus.syncing:
        color = const Color(0xFF2563EB);
        tooltip = 'Сохранение в облако...';
        iconWidget = const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        );
        break;

      case SyncStatus.offline:
        color = const Color(0xFFF59E0B);
        tooltip = 'Офлайн-режим';
        iconWidget = const Icon(
          PhosphorIconsRegular.cloudSlash,
          color: Colors.white,
          size: 18,
        );
        break;

      case SyncStatus.error:
        color = const Color(0xFFEF4444);
        tooltip = 'Нет связи с сервером';
        iconWidget = const Icon(
          PhosphorIconsRegular.cloudSlash,
          color: Colors.white,
          size: 18,
        );
        break;

      case SyncStatus.synced:
      case SyncStatus.idle:
        color = const Color(0xFF10B981);
        tooltip = 'Данные в безопасности';
        iconWidget = const Icon(
          PhosphorIconsRegular.cloudCheck,
          color: Colors.white,
          size: 18,
        );
        break;
    }

    return IconButton(
      tooltip: tooltip,
      onPressed: () => _showSyncBottomSheet(context),
      icon: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withAlpha(25),
          shape: BoxShape.circle,
          border: Border.all(color: color.withAlpha(50), width: 1),
        ),
        child: iconWidget,
      ),
    );
  }

  void _showSyncBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer2<SyncController, FinanceController>(
          builder: (context, sync, finance, _) {
            String statusTitle;
            String statusSubtitle;
            Color statusColor;
            IconData statusIcon;

            switch (sync.status) {
              case SyncStatus.syncing:
                statusTitle = 'Обновление данных';
                statusSubtitle = 'Синхронизируем записи с облаком...';
                statusColor = const Color(0xFF2563EB);
                statusIcon = PhosphorIconsRegular.arrowsClockwise;
                break;
              case SyncStatus.offline:
                statusTitle = 'Офлайн-режим';
                statusSubtitle = 'Все ваши операции надёжно сохранены на телефоне. Они автоматически отправятся в облако при появлении интернета.';
                statusColor = const Color(0xFFF59E0B);
                statusIcon = PhosphorIconsRegular.cloudSlash;
                break;
              case SyncStatus.error:
                statusTitle = 'Нет связи с сервером';
                statusSubtitle = sync.lastError ?? 'Сервер временно недоступен. Ваши данные сохранены на устройстве.';
                statusColor = const Color(0xFFEF4444);
                statusIcon = PhosphorIconsRegular.warningCircle;
                break;
              case SyncStatus.synced:
              case SyncStatus.idle:
                statusTitle = 'Все данные сохранены';
                statusSubtitle =
                    'Ваши записи синхронизированы и в полной безопасности';
                statusColor = const Color(0xFF10B981);
                statusIcon = PhosphorIconsRegular.checkCircle;
                break;
            }

            String lastSyncText = 'Только что';
            if (sync.lastSyncedAt != null) {
              try {
                final dt = DateTime.parse(sync.lastSyncedAt!).toLocal();
                lastSyncText = DateFormat('d MMMM, HH:mm', 'ru').format(dt);
              } catch (_) {}
            }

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
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Main Status Header Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: statusColor.withAlpha(15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: statusColor.withAlpha(30)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: statusColor.withAlpha(30),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              statusIcon,
                              color: statusColor,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  statusTitle,
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  statusSubtitle,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade800,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Simple Info Card
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.grey.shade200),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _buildSimpleRow(
                              icon: PhosphorIconsRegular.clock,
                              label: 'Время обновления',
                              value: lastSyncText,
                            ),
                            if (sync.pendingCount > 0) ...[
                              const Divider(height: 20),
                              _buildSimpleRow(
                                icon: PhosphorIconsRegular.clipboardText,
                                label: 'Ожидают отправки',
                                value: '${sync.pendingCount} записи',
                                valueColor: const Color(0xFFF59E0B),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF00A389),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: sync.isSyncing
                            ? null
                            : () async {
                                final messenger = ScaffoldMessenger.of(context);
                                Navigator.pop(context);
                                final ok = await sync.synchronize(forceFull: true);
                                if (ok) {
                                  await finance.loadDashboard();
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text('Данные синхронизированы'),
                                      backgroundColor: Color(0xFF00A389),
                                    ),
                                  );
                                } else {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        sync.lastError ??
                                            'Сервер временно недоступен',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              },
                        icon: sync.isSyncing
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(PhosphorIconsRegular.arrowClockwise),
                        label: Text(
                          sync.isSyncing ? 'Загрузка...' : 'Обновить данные',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (sync.failedCount > 0) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: () async {
                            await sync.clearFailedQueue();
                            await finance.loadDashboard();
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Ошибки очереди очищены')),
                              );
                            }
                          },
                          icon: const Icon(PhosphorIconsRegular.trash, size: 16),
                          label: const Text('Очистить ошибки очереди'),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFEF4444),
                          ),
                        ),
                      ),
                    ],
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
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
  }

  Widget _buildSimpleRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: valueColor ?? Colors.black87,
          ),
        ),
      ],
    );
  }
}
