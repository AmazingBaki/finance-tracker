import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/theme_controller.dart';
import '../auth/auth_controller.dart';
import '../finance/finance_controller.dart';
import '../security/security_controller.dart';
import '../security/widgets/change_password_sheet.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Widget _buildExportRow(String label, String value, Color textCol, Color subCol) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: subCol, fontSize: 13, fontWeight: FontWeight.w500)),
          Text(value, style: TextStyle(color: textCol, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Future<void> _handleExportData(BuildContext context) async {
    final auth = context.read<AuthController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final subtitleColor = const Color(0xFF8E8E93);

    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: Color(0xFF00A389)),
                const SizedBox(height: 16),
                Text(
                  'Сбор данных...',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final data = await auth.exportData();
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    if (data == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(auth.errorMessage ?? 'Не удалось выгрузить данные'),
            backgroundColor: const Color(0xFFFF3B30),
          ),
        );
      }
      return;
    }

    if (!context.mounted) return;

    final accountsCount = (data['accounts'] as List?)?.length ?? 0;
    final transactionsCount = (data['transactions'] as List?)?.length ?? 0;
    final budgetsCount = (data['budgets'] as List?)?.length ?? 0;
    final goalsCount = (data['goals'] as List?)?.length ?? 0;
    final debtsCount = (data['debts'] as List?)?.length ?? 0;
    final jsonString = const JsonEncoder.withIndent('  ').convert(data);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardBgColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(PhosphorIconsRegular.fileCode, color: Color(0xFF00A389)),
            const SizedBox(width: 8),
            Text(
              'Архив готов',
              style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Все ваши финансовые данные успешно собраны в формате JSON:',
              style: TextStyle(color: subtitleColor, fontSize: 14),
            ),
            const SizedBox(height: 12),
            _buildExportRow('Счетов:', '$accountsCount', textColor, subtitleColor),
            _buildExportRow('Транзакций:', '$transactionsCount', textColor, subtitleColor),
            _buildExportRow('Бюджетов:', '$budgetsCount', textColor, subtitleColor),
            _buildExportRow('Целей:', '$goalsCount', textColor, subtitleColor),
            _buildExportRow('Долгов:', '$debtsCount', textColor, subtitleColor),
            const SizedBox(height: 12),
            Text(
              'Размер архива: ${(jsonString.length / 1024).toStringAsFixed(1)} КБ',
              style: TextStyle(color: subtitleColor, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx, rootNavigator: true).pop(),
            child: Text('Закрыть', style: TextStyle(color: textColor)),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF00A389),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(PhosphorIconsRegular.copy, size: 16),
            label: const Text('Скопировать JSON'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonString));
              Navigator.of(ctx, rootNavigator: true).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Данные скопированы в буфер обмена'),
                  backgroundColor: Color(0xFF00A389),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _handleDeleteAccount(BuildContext context) async {
    final auth = context.read<AuthController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final subtitleColor = const Color(0xFF8E8E93);

    final passwordCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            backgroundColor: cardBgColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Row(
              children: [
                Icon(PhosphorIconsRegular.warningOctagon, color: Color(0xFFFF3B30), size: 28),
                SizedBox(width: 8),
                Text(
                  'Удаление аккаунта',
                  style: TextStyle(
                    color: Color(0xFFFF3B30),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Это действие необратимо. Все ваши счета, транзакции, бюджеты, кредиты и прикреплённые чеки будут безвозвратно удалены с сервера.',
                    style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Для подтверждения введите пароль или слово УДАЛИТЬ:',
                    style: TextStyle(color: subtitleColor, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: passwordCtrl,
                    obscureText: true,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Пароль (если есть)',
                      hintStyle: TextStyle(color: subtitleColor.withValues(alpha: 0.6)),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: confirmCtrl,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'или слово УДАЛИТЬ',
                      hintStyle: TextStyle(color: subtitleColor.withValues(alpha: 0.6)),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => ctx.pop(false),
                child: Text('Отмена', style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF3B30),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => ctx.pop(true),
                child: const Text('Удалить навсегда', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed == true && context.mounted) {
      final pwd = passwordCtrl.text.trim();
      final conf = confirmCtrl.text.trim();

      showDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              decoration: BoxDecoration(
                color: cardBgColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Color(0xFFFF3B30)),
                  const SizedBox(height: 16),
                  Text(
                    'Удаление аккаунта...',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final success = await auth.deleteAccount(
        password: pwd.isNotEmpty ? pwd : null,
        confirmation: conf.isNotEmpty ? conf : null,
      );

      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (success && context.mounted) {
        context.read<FinanceController>().clear();
        context.go('/welcome');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Аккаунт и все данные успешно удалены.'),
            backgroundColor: Color(0xFF00A389),
          ),
        );
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(auth.errorMessage ?? 'Не удалось удалить аккаунт'),
            backgroundColor: const Color(0xFFFF3B30),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.user;
    final security = context.watch<SecurityController>();
    final themeCtrl = context.watch<ThemeController>();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;

    final scaffoldBgColor = isDark ? Colors.black : const Color(0xFFF2F2F7);
    final cardBgColor = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final subtitleColor = const Color(0xFF8E8E93);

    return Scaffold(
      backgroundColor: scaffoldBgColor,
      appBar: AppBar(
        backgroundColor: scaffoldBgColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Профиль',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: textColor,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: cardBgColor,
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
              icon: Icon(PhosphorIconsRegular.bell, color: textColor, size: 22),
              tooltip: 'Уведомления',
              onPressed: () => context.push('/notifications'),
            ),
          ),
        ],
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
        children: [
          // User Profile Header Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        primaryColor,
                        primaryColor.withValues(alpha: 0.75),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      (user?.name.isNotEmpty == true)
                          ? user!.name[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Пользователь',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: textColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(
                          fontSize: 14,
                          color: subtitleColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (user?.baseCurrency != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Базовая валюта: ${user!.baseCurrency!.code} (${user.baseCurrency!.symbol})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Finance and Tools Section
          _SectionTitle(title: 'ФИНАНСЫ И ИНСТРУМЕНТЫ', color: subtitleColor),
          const SizedBox(height: 8),
          _ProfileMenuGroup(
            cardBgColor: cardBgColor,
            children: [
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.wallet,
                iconColor: primaryColor,
                title: 'Управление счетами',
                subtitle: 'Карты, наличные, вклады и валюты',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () async {
                  await context.push('/accounts/new');
                  if (context.mounted) {
                    context.read<FinanceController>().loadDashboard();
                  }
                },
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.shapes,
                iconColor: const Color(0xFF8B5CF6),
                title: 'Категории',
                subtitle: 'Создание иконок и цветов',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => context.push('/categories'),
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.arrowsClockwise,
                iconColor: primaryColor,
                title: 'Курсы валют',
                subtitle: 'Мониторинг и настройка курсов',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => context.push('/currencies'),
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.fileArrowUp,
                iconColor: const Color(0xFF7C3AED),
                title: 'Импорт выписок',
                subtitle: 'Загрузка PDF / Excel из банков',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => context.push('/imports'),
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.bank,
                iconColor: const Color(0xFFE11D48),
                title: 'Кредиты и ипотека',
                subtitle: 'Остаток долга, график платежей и учёт',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => context.push('/loans'),
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.calculator,
                iconColor: const Color(0xFFD97706),
                title: 'Кредитный калькулятор',
                subtitle: 'Расчёт аннуитета и графиков',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => context.push('/loans/calculator'),
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.trendUp,
                iconColor: primaryColor,
                title: 'Инвестиции и вклады',
                subtitle: 'Депозиты и расчёт доходности',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => context.push('/investments'),
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.flag,
                iconColor: const Color(0xFFEC4899),
                title: 'Финансовые цели',
                subtitle: 'Накопления на мечту',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => context.push('/goals'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Appearance Section
          _SectionTitle(title: 'ВНЕШНИЙ ВИД', color: subtitleColor),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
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
                          color: primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          isDark
                              ? PhosphorIconsRegular.moon
                              : PhosphorIconsRegular.sun,
                          color: primaryColor,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Тема оформления',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              themeCtrl.themeMode == ThemeMode.system
                                  ? 'Системная (авто)'
                                  : (themeCtrl.themeMode == ThemeMode.dark
                                        ? 'Тёмная'
                                        : 'Светлая'),
                              style: TextStyle(
                                fontSize: 13,
                                color: subtitleColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _CustomThemeToggle(
                    currentMode: themeCtrl.themeMode,
                    onChanged: (mode) => themeCtrl.setThemeMode(mode),
                    isDark: isDark,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Security Section
          _SectionTitle(
            title: 'БЕЗОПАСНОСТЬ И УВЕДОМЛЕНИЯ',
            color: subtitleColor,
          ),
          const SizedBox(height: 8),
          _ProfileMenuGroup(
            cardBgColor: cardBgColor,
            children: [
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.shieldCheck,
                iconColor: primaryColor,
                title: 'Безопасность',
                subtitle: security.isPinSet
                    ? 'PIN-код активен'
                    : 'Защитите вход',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => context.push('/security'),
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.lockKeyOpen,
                iconColor: const Color(0xFF8B5CF6),
                title: 'Сменить пароль',
                subtitle: 'Обновление пароля аккаунта',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => ChangePasswordSheet.show(context),
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.bellRinging,
                iconColor: const Color(0xFFEA580C),
                title: 'Уведомления',
                subtitle: 'Напоминания о платежах',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => context.push('/notifications/settings'),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Data & Privacy Section
          _SectionTitle(
            title: 'ДАННЫЕ И КОНФИДЕНЦИАЛЬНОСТЬ',
            color: subtitleColor,
          ),
          const SizedBox(height: 8),
          _ProfileMenuGroup(
            cardBgColor: cardBgColor,
            children: [
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.downloadSimple,
                iconColor: const Color(0xFF00A389),
                title: 'Выгрузить все данные',
                subtitle: 'Экспорт истории в формате JSON',
                textColor: textColor,
                subtitleColor: subtitleColor,
                onTap: () => _handleExportData(context),
              ),
              _ProfileMenuTile(
                icon: PhosphorIconsRegular.trashSimple,
                iconColor: const Color(0xFFFF3B30),
                title: 'Удалить аккаунт',
                subtitle: 'Безвозвратное удаление всех записей',
                textColor: const Color(0xFFFF3B30),
                subtitleColor: subtitleColor,
                onTap: () => _handleDeleteAccount(context),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Logout Button
          GestureDetector(
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: cardBgColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  title: Text(
                    'Выход из аккаунта',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  content: Text(
                    'Вы действительно хотите выйти из приложения?',
                    style: TextStyle(color: subtitleColor, fontSize: 16),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => ctx.pop(false),
                      child: Text(
                        'Отмена',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF3B30),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => ctx.pop(true),
                      child: const Text(
                        'Выйти',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                context.read<FinanceController>().clear();
                await auth.logout();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                color: cardBgColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    PhosphorIconsRegular.signOut,
                    color: Color(0xFFFF3B30),
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Выйти из аккаунта',
                    style: TextStyle(
                      color: Color(0xFFFF3B30),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),
          Center(
            child: Text(
              'Finance Tracker v1.2.0 • PROD',
              style: TextStyle(
                color: subtitleColor.withValues(alpha: 0.6),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.color});
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: color,
        ),
      ),
    );
  }
}

class _ProfileMenuGroup extends StatelessWidget {
  const _ProfileMenuGroup({required this.children, required this.cardBgColor});

  final List<Widget> children;
  final Color cardBgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardBgColor,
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
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index != children.length - 1)
              const Divider(
                height: 1,
                indent: 64,
                endIndent: 16,
                color: Color(0xFFE5E5EA),
              ),
          ],
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.textColor,
    required this.subtitleColor,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color textColor;
  final Color subtitleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: subtitleColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
                color: subtitleColor.withValues(alpha: 0.5),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomThemeToggle extends StatelessWidget {
  final ThemeMode currentMode;
  final ValueChanged<ThemeMode> onChanged;
  final bool isDark;

  const _CustomThemeToggle({
    required this.currentMode,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildSegment(
            context,
            ThemeMode.light,
            'Светлая',
            PhosphorIconsRegular.sun,
          ),
          _buildSegment(
            context,
            ThemeMode.dark,
            'Тёмная',
            PhosphorIconsRegular.moon,
          ),
          _buildSegment(
            context,
            ThemeMode.system,
            'Авто',
            PhosphorIconsRegular.sunHorizon,
          ),
        ],
      ),
    );
  }

  Widget _buildSegment(
    BuildContext context,
    ThemeMode mode,
    String label,
    IconData icon,
  ) {
    final isSelected = currentMode == mode;
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(mode),
        behavior: HitTestBehavior.opaque,
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: isSelected
              ? BoxDecoration(
                  color: isDark ? const Color(0xFF3A3A3C) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                )
              : null,
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isSelected ? primaryColor : const Color(0xFF8E8E93),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? primaryColor : const Color(0xFF8E8E93),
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
