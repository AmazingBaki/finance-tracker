import 'package:flutter/material.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_tokens.dart';

class AppFeatureTip extends StatefulWidget {
  const AppFeatureTip({
    super.key,
    required this.id,
    required this.title,
    required this.message,
    required this.icon,
  });

  final String id;
  final String title;
  final String message;
  final IconData icon;

  @override
  State<AppFeatureTip> createState() => _AppFeatureTipState();
}

class _AppFeatureTipState extends State<AppFeatureTip> {
  bool _visible = false;

  String get _preferenceKey => 'feature_tip_${widget.id}_dismissed';

  @override
  void initState() {
    super.initState();
    _loadVisibility();
  }

  Future<void> _loadVisibility() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _visible = !(preferences.getBool(_preferenceKey) ?? false));
  }

  Future<void> _dismiss() async {
    setState(() => _visible = false);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_preferenceKey, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return AnimatedSwitcher(
      duration: AppMotion.normal,
      switchOutCurve: Curves.easeIn,
      switchInCurve: AppMotion.standard,
      child: !_visible
          ? const SizedBox.shrink()
          : Semantics(
              key: ValueKey(widget.id),
              container: true,
              label: '${widget.title}. ${widget.message}',
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.xs,
                  AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: primary.withValues(alpha: 0.18)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(widget.icon, color: primary, size: 22),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            widget.message,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Скрыть подсказку',
                      onPressed: _dismiss,
                      icon: const Icon(PhosphorIconsRegular.x, size: 18),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
