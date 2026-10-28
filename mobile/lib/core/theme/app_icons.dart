import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';

class AppIcons {
  AppIcons._();

  // Category Icon Resolver
  static IconData categoryIcon(String? name) {
    if (name == null || name.trim().isEmpty) {
      return PhosphorIconsRegular.receipt;
    }
    final lower = name.toLowerCase();

    // Food & Dining
    if (lower.contains('продукт') ||
        lower.contains('супермаркет') ||
        lower.contains('магазин')) {
      return PhosphorIconsRegular.shoppingCart;
    }
    if (lower.contains('еда') ||
        lower.contains('кафе') ||
        lower.contains('ресторан') ||
        lower.contains('обед') ||
        lower.contains('фастфуд')) {
      return PhosphorIconsRegular.forkKnife;
    }
    if (lower.contains('кофе') ||
        lower.contains('кофейня') ||
        lower.contains('чай')) {
      return PhosphorIconsRegular.coffee;
    }

    // Transport & Auto
    if (lower.contains('такси') ||
        lower.contains('яндекс') ||
        lower.contains('uber')) {
      return PhosphorIconsRegular.taxi;
    }
    if (lower.contains('транспорт') ||
        lower.contains('авто') ||
        lower.contains('бензин') ||
        lower.contains('заправка') ||
        lower.contains('машина')) {
      return PhosphorIconsRegular.car;
    }

    // Home & Utilities
    if (lower.contains('жилье') ||
        lower.contains('аренда') ||
        lower.contains('дом') ||
        lower.contains('коммунал') ||
        lower.contains('квартира')) {
      return PhosphorIconsRegular.house;
    }
    if (lower.contains('связь') ||
        lower.contains('интернет') ||
        lower.contains('телефон')) {
      return PhosphorIconsRegular.wifiHigh;
    }

    // Shopping & Personal Care
    if (lower.contains('покупки') ||
        lower.contains('одежда') ||
        lower.contains('обувь') ||
        lower.contains('шопинг')) {
      return PhosphorIconsRegular.shoppingBag;
    }
    if (lower.contains('красота') ||
        lower.contains('салон') ||
        lower.contains('стрижка') ||
        lower.contains('косметика')) {
      return PhosphorIconsRegular.scissors;
    }

    // Health & Wellness
    if (lower.contains('здоровье') ||
        lower.contains('аптека') ||
        lower.contains('врач') ||
        lower.contains('больница') ||
        lower.contains('лекарств')) {
      return PhosphorIconsRegular.firstAidKit;
    }
    if (lower.contains('спорт') ||
        lower.contains('фитнес') ||
        lower.contains('зал')) {
      return PhosphorIconsRegular.barbell;
    }

    // Education & Self Improvement
    if (lower.contains('образование') ||
        lower.contains('курсы') ||
        lower.contains('книги') ||
        lower.contains('учеба') ||
        lower.contains('школа')) {
      return PhosphorIconsRegular.bookOpen;
    }

    // Entertainment & Subscriptions
    if (lower.contains('развлечения') ||
        lower.contains('кино') ||
        lower.contains('подписка') ||
        lower.contains('игры') ||
        lower.contains('отдых')) {
      return PhosphorIconsRegular.filmSlate;
    }

    // Income
    if (lower.contains('зарплата') ||
        lower.contains('аванс') ||
        lower.contains('доход') ||
        lower.contains('премия') ||
        lower.contains('процент')) {
      return PhosphorIconsRegular.wallet;
    }
    if (lower.contains('подарок') || lower.contains('бонус')) {
      return PhosphorIconsRegular.gift;
    }
    if (lower.contains('инвестиции') || lower.contains('дивиденд')) {
      return PhosphorIconsRegular.chartLineUp;
    }
    if (lower.contains('кредит') || lower.contains('ипотек')) {
      return PhosphorIconsRegular.bank;
    }
    if (lower.contains('долг') || lower.contains('заём')) {
      return PhosphorIconsRegular.handCoins;
    }
    if (lower.contains('путешеств') || lower.contains('отпуск')) {
      return PhosphorIconsRegular.airplaneTilt;
    }
    if (lower.contains('ребен') ||
        lower.contains('ребён') ||
        lower.contains('дети')) {
      return PhosphorIconsRegular.baby;
    }
    if (lower.contains('питом') || lower.contains('животн')) {
      return PhosphorIconsRegular.pawPrint;
    }

    return PhosphorIconsRegular.shapes;
  }

  // Category Color Resolver
  static Color categoryColor(String? name) {
    if (name == null || name.trim().isEmpty) {
      return const Color(0xFF64748B);
    }
    final lower = name.toLowerCase();

    if (lower.contains('продукт') || lower.contains('супермаркет'))
      return const Color(0xFF10B981);
    if (lower.contains('еда') ||
        lower.contains('кафе') ||
        lower.contains('ресторан'))
      return const Color(0xFFF59E0B);
    if (lower.contains('кофе')) return const Color(0xFFD97706);
    if (lower.contains('транспорт') ||
        lower.contains('авто') ||
        lower.contains('такси') ||
        lower.contains('бензин'))
      return const Color(0xFF3B82F6);
    if (lower.contains('жилье') ||
        lower.contains('дом') ||
        lower.contains('коммунал'))
      return const Color(0xFF8B5CF6);
    if (lower.contains('покупки') || lower.contains('одежда'))
      return const Color(0xFFEC4899);
    if (lower.contains('здоровье') || lower.contains('аптека'))
      return const Color(0xFFEF4444);
    if (lower.contains('спорт') || lower.contains('фитнес'))
      return const Color(0xFF06B6D4);
    if (lower.contains('образование') || lower.contains('учеба'))
      return const Color(0xFF6366F1);
    if (lower.contains('развлечения') || lower.contains('кино'))
      return const Color(0xFFA855F7);
    if (lower.contains('зарплата') || lower.contains('доход'))
      return const Color(0xFF00A389);
    if (lower.contains('инвестиции')) return const Color(0xFF0284C7);
    if (lower.contains('кредит') || lower.contains('ипотек')) {
      return const Color(0xFFEF4444);
    }
    if (lower.contains('долг') || lower.contains('заём')) {
      return const Color(0xFFF97316);
    }

    return const Color(0xFF0F766E);
  }

  // Account Type Icon Resolver
  static IconData accountIcon(String type) => switch (type) {
    'bank_card' => PhosphorIconsRegular.creditCard,
    'cash' => PhosphorIconsRegular.coins,
    'bank_account' => PhosphorIconsRegular.bank,
    'deposit' => PhosphorIconsRegular.piggyBank,
    'credit_card' => PhosphorIconsRegular.creditCard,
    'electronic_wallet' => PhosphorIconsRegular.wallet,
    'investment' => PhosphorIconsRegular.chartLineUp,
    _ => PhosphorIconsRegular.wallet,
  };

  // Account Type Color Resolver
  static Color accountColor(String type) => switch (type) {
    'bank_card' => const Color(0xFF2563EB),
    'cash' => const Color(0xFF10B981),
    'bank_account' => const Color(0xFF0284C7),
    'deposit' => const Color(0xFF059669),
    'credit_card' => const Color(0xFFDC2626),
    'electronic_wallet' => const Color(0xFF7C3AED),
    'investment' => const Color(0xFFD97706),
    _ => const Color(0xFF00A389),
  };
}

class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 20,
    this.badgeSize = 44,
    this.borderRadius = 14,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double badgeSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: badgeSize,
      height: badgeSize,
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: color.withAlpha(40), width: 1),
      ),
      child: Center(
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}
