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
