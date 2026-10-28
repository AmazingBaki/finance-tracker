import 'package:flutter/material.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_tokens.dart';
import 'onboarding_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  static const _pages = [
    _OnboardingPageData(
      icon: PhosphorIconsDuotone.wallet,
      title: 'Все деньги — в одном месте',
      description:
          'Счета, расходы, доходы и переводы с понятным общим балансом.',
      accent: Color(0xFF00A389),
    ),
    _OnboardingPageData(
      icon: PhosphorIconsDuotone.chartDonut,
      title: 'Понимайте свои расходы',
      description: 'Бюджеты, календарь и отчёты покажут, куда уходят деньги.',
      accent: Color(0xFF5856D6),
    ),
    _OnboardingPageData(
      icon: PhosphorIconsDuotone.shieldCheck,
      title: 'Планы без финансового стресса',
      description: 'Контролируйте долги, кредиты, накопления и важные платежи.',
      accent: Color(0xFFFF9500),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_page == _pages.length - 1) {
      await context.read<OnboardingController>().complete();
      return;
    }
    await _pageController.nextPage(
      duration: AppMotion.slow,
      curve: AppMotion.standard,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compact = MediaQuery.sizeOf(context).height < 700;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () =>
                      context.read<OnboardingController>().complete(),
                  child: const Text('Пропустить'),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (context, index) {
                    final item = _pages[index];
                    return Semantics(
                      label: '${item.title}. ${item.description}',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TweenAnimationBuilder<double>(
                            key: ValueKey(index == _page),
                            tween: Tween(begin: 0.88, end: 1),
                            duration: AppMotion.slow,
                            curve: AppMotion.standard,
                            builder: (context, value, child) =>
                                Transform.scale(scale: value, child: child),
                            child: Container(
                              width: compact ? 148 : 184,
                              height: compact ? 148 : 184,
                              decoration: BoxDecoration(
                                color: item.accent.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: item.accent.withValues(alpha: 0.22),
                                ),
                              ),
                              child: Icon(
                                item.icon,
                                size: compact ? 72 : 88,
                                color: item.accent,
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? AppSpacing.xl : 40),
                          Text(
                            item.title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.8,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: Text(
                              item.description,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pages.length,
                  (index) => AnimatedContainer(
                    duration: AppMotion.fast,
                    curve: AppMotion.standard,
                    width: index == _page ? 24 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: index == _page
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _next,
                  icon: Icon(
                    _page == _pages.length - 1
                        ? PhosphorIconsRegular.check
                        : PhosphorIconsRegular.arrowRight,
                  ),
                  label: Text(
                    _page == _pages.length - 1 ? 'Начать' : 'Продолжить',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.icon,
    required this.title,
    required this.description,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color accent;
}
