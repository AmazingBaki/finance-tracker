import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onItemTapped(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: _FloatingBottomDock(
        selectedIndex: navigationShell.currentIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}

class _FloatingBottomDock extends StatelessWidget {
  const _FloatingBottomDock({
    required this.selectedIndex,
    required this.onItemTapped,
  });

  final int selectedIndex;
  final ValueChanged<int> onItemTapped;

  static const List<({IconData icon, IconData activeIcon, String label})>
  _items = [
    (
      icon: PhosphorIconsRegular.chartDonut,
      activeIcon: PhosphorIconsFill.chartDonut,
      label: 'Бюджет',
    ),
    (
      icon: PhosphorIconsRegular.handCoins,
      activeIcon: PhosphorIconsFill.handCoins,
      label: 'Долги',
    ),
    (
      icon: PhosphorIconsRegular.chartLineUp,
      activeIcon: PhosphorIconsFill.chartLineUp,
      label: 'Активы',
    ),
    (
      icon: PhosphorIconsRegular.listBullets,
      activeIcon: PhosphorIconsFill.listBullets,
      label: 'Операции',
    ),
    (
      icon: PhosphorIconsRegular.user,
      activeIcon: PhosphorIconsFill.user,
      label: 'Профиль',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final compact = MediaQuery.sizeOf(context).width < AppLayout.compactWidth;
    final dockHeight = (68 + ((textScale - 1) * 28)).clamp(68.0, 94.0);

    final navBg = isDark ? const Color(0xFF121620) : Colors.white;
    final activeColor = theme.colorScheme.primary;
    final inactiveColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final borderColor = isDark
        ? const Color(0xFF262D3D)
        : const Color(0xFFE2E8F0);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          height: dockHeight,
          decoration: BoxDecoration(
            color: navBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_items.length, (index) {
              final isSelected = selectedIndex == index;
              final item = _items[index];

              return Expanded(
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: item.label,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onItemTapped(index);
                      },
                      splashColor: activeColor.withValues(alpha: 0.1),
                      highlightColor: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? activeColor.withValues(alpha: isDark ? 0.15 : 0.1)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                                border: isSelected
                                    ? Border.all(color: activeColor.withValues(alpha: 0.25), width: 1)
                                    : null,
                              ),
                              child: AnimatedSwitcher(
                                duration: AppMotion.fast,
                                transitionBuilder: (child, animation) =>
                                    ScaleTransition(
                                      scale: animation,
                                      child: FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      ),
                                    ),
                                child: Icon(
                                  isSelected ? item.activeIcon : item.icon,
                                  key: ValueKey(isSelected),
                                  color: isSelected
                                      ? activeColor
                                      : inactiveColor,
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: compact ? 10 : 11,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected ? activeColor : inactiveColor,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
