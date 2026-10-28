import 'package:flutter/material.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:provider/provider.dart';

import '../../models/notification_preference.dart';
import 'notifications_controller.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationsController>().loadPreferences();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final controller = context.watch<NotificationsController>();
    final prefs = controller.preferences ?? const NotificationPreference();
    final subtitleColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF8E8E93);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Настройки уведомлений')),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 8),
            child: Text(
              'КАТЕГОРИИ ОПОВЕЩЕНИЙ',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: subtitleColor,
              ),
            ),
          ),
          Container(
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
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  activeThumbColor: primaryColor,
                  title: const Text(
                    'Превышение лимита бюджета',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Оповещать при 80% и 100% расхода лимита',
                    style: TextStyle(color: subtitleColor, fontSize: 13),
                  ),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      PhosphorIconsRegular.chartPieSlice,
                      color: primaryColor,
                      size: 20,
                    ),
                  ),
                  value: prefs.budgetAlerts,
                  onChanged: (val) =>
                      _update(prefs.copyWith(budgetAlerts: val)),
                ),
                const Divider(height: 1, indent: 60),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  activeThumbColor: primaryColor,
                  title: const Text(
                    'Платежи по кредитам',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Напоминания перед наступлением даты платежа',
                    style: TextStyle(color: subtitleColor, fontSize: 13),
                  ),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF9500).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      PhosphorIconsRegular.bank,
                      color: Color(0xFFFF9500),
                      size: 20,
                    ),
                  ),
                  value: prefs.loanReminders,
                  onChanged: (val) =>
                      _update(prefs.copyWith(loanReminders: val)),
                ),
                const Divider(height: 1, indent: 60),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  activeThumbColor: primaryColor,
                  title: const Text(
                    'Сроки возврата долгов',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Оповещения о приближении и просроченных долгах',
                    style: TextStyle(color: subtitleColor, fontSize: 13),
                  ),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF3B30).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      PhosphorIconsRegular.handshake,
                      color: Color(0xFFFF3B30),
                      size: 20,
                    ),
                  ),
                  value: prefs.debtReminders,
                  onChanged: (val) =>
                      _update(prefs.copyWith(debtReminders: val)),
                ),
                const Divider(height: 1, indent: 60),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  activeThumbColor: primaryColor,
                  title: const Text(
                    'Достижение целей',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Уведомление при накоплении 100% финансовой цели',
                    style: TextStyle(color: subtitleColor, fontSize: 13),
                  ),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFAF52DE).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      PhosphorIconsRegular.trophy,
                      color: Color(0xFFAF52DE),
                      size: 20,
                    ),
                  ),
                  value: prefs.goalMilestones,
                  onChanged: (val) =>
                      _update(prefs.copyWith(goalMilestones: val)),
                ),
                const Divider(height: 1, indent: 60),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  activeThumbColor: primaryColor,
                  title: const Text(
                    'Ежемесячный отчёт',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Сводка финансов 1-го числа каждого месяца',
                    style: TextStyle(color: subtitleColor, fontSize: 13),
                  ),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      PhosphorIconsRegular.chartBar,
                      color: primaryColor,
                      size: 20,
                    ),
                  ),
                  value: prefs.monthlyReports,
                  onChanged: (val) =>
                      _update(prefs.copyWith(monthlyReports: val)),
                ),
                const Divider(height: 1, indent: 60),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  activeThumbColor: primaryColor,
                  title: const Text(
                    'Регулярные платежи',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Оповещения о подписках и обязательствах',
                    style: TextStyle(color: subtitleColor, fontSize: 13),
                  ),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF007AFF).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      PhosphorIconsRegular.calendarDots,
                      color: Color(0xFF007AFF),
                      size: 20,
                    ),
                  ),
                  value: prefs.recurringReminders,
                  onChanged: (val) =>
                      _update(prefs.copyWith(recurringReminders: val)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 8),
            child: Text(
              'СРОКИ НАПОМИНАНИЙ',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: subtitleColor,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  PhosphorIconsRegular.alarm,
                  color: primaryColor,
                  size: 20,
                ),
              ),
              title: const Text(
                'Напоминать за:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'За скольких дней до срока присылать пуш',
                style: TextStyle(color: subtitleColor, fontSize: 13),
              ),
              trailing: DropdownButton<int>(
                value: prefs.remindDaysBefore,
                dropdownColor: theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: 1,
                    child: Text(
                      '1 день',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 2,
                    child: Text(
                      '2 дня',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 3,
                    child: Text(
                      '3 дня',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 5,
                    child: Text(
                      '5 дней',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 7,
                    child: Text(
                      '7 дней',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    _update(prefs.copyWith(remindDaysBefore: val));
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              icon: Icon(
                PhosphorIconsRegular.paperPlaneTilt,
                color: primaryColor,
                size: 18,
              ),
              label: Text(
                'Отправить тестовое уведомление',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                side: BorderSide(color: primaryColor),
              ),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await context
                    .read<NotificationsController>()
                    .sendTestNotification();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Тестовое уведомление успешно отправлено!'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _update(NotificationPreference updated) {
    context.read<NotificationsController>().updatePreferences(updated);
  }
}
