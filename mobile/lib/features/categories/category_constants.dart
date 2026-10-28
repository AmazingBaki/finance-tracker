import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';

class CategoryIconOption {
  const CategoryIconOption({
    required this.name,
    required this.icon,
    required this.label,
    this.suggestedType = 'expense',
  });

  final String name;
  final IconData icon;
  final String label;
  final String suggestedType;
}

class CategoryColorOption {
  const CategoryColorOption({
    required this.hex,
    required this.label,
    required this.color,
  });

  final String hex;
  final String label;
  final Color color;
}

const List<CategoryColorOption> kCategoryColors = [
  CategoryColorOption(
    hex: '#00A389',
    label: 'Изумруд',
    color: Color(0xFF00A389),
  ),
  CategoryColorOption(hex: '#10B981', label: 'Мята', color: Color(0xFF10B981)),
  CategoryColorOption(
    hex: '#06B6D4',
    label: 'Бирюза',
    color: Color(0xFF06B6D4),
  ),
  CategoryColorOption(hex: '#2563EB', label: 'Синий', color: Color(0xFF2563EB)),
  CategoryColorOption(
    hex: '#6366F1',
    label: 'Индиго',
    color: Color(0xFF6366F1),
  ),
  CategoryColorOption(
    hex: '#8B5CF6',
    label: 'Фиолетовый',
    color: Color(0xFF8B5CF6),
  ),
  CategoryColorOption(
    hex: '#EC4899',
    label: 'Розовый',
    color: Color(0xFFEC4899),
  ),
  CategoryColorOption(
    hex: '#EF4444',
    label: 'Красный',
    color: Color(0xFFEF4444),
  ),
  CategoryColorOption(
    hex: '#F97316',
    label: 'Оранжевый',
    color: Color(0xFFF97316),
  ),
  CategoryColorOption(
    hex: '#F59E0B',
    label: 'Золотой',
    color: Color(0xFFF59E0B),
  ),
  CategoryColorOption(hex: '#84CC16', label: 'Лайм', color: Color(0xFF84CC16)),
  CategoryColorOption(hex: '#64748B', label: 'Серый', color: Color(0xFF64748B)),
];

const List<CategoryIconOption> kCategoryIcons = [
  // Еда и покупки
  CategoryIconOption(
    name: 'shopping_cart',
    icon: PhosphorIconsRegular.shoppingCart,
    label: 'Супермаркет',
  ),
  CategoryIconOption(
    name: 'restaurant',
    icon: PhosphorIconsRegular.forkKnife,
    label: 'Ресторан',
  ),
  CategoryIconOption(
    name: 'local_cafe',
    icon: PhosphorIconsRegular.coffee,
    label: 'Кафе и кофе',
  ),
  CategoryIconOption(
    name: 'fastfood',
    icon: PhosphorIconsRegular.hamburger,
    label: 'Фастфуд',
  ),
  CategoryIconOption(
    name: 'local_bar',
    icon: PhosphorIconsRegular.martini,
    label: 'Бар и напитки',
  ),

  // Транспорт
  CategoryIconOption(
    name: 'directions_car',
    icon: PhosphorIconsRegular.car,
    label: 'Автомобиль',
  ),
  CategoryIconOption(
    name: 'local_taxi',
    icon: PhosphorIconsRegular.taxi,
    label: 'Такси',
  ),
  CategoryIconOption(
    name: 'directions_bus',
    icon: PhosphorIconsRegular.bus,
    label: 'Транспорт',
  ),
  CategoryIconOption(
    name: 'local_gas_station',
    icon: PhosphorIconsRegular.gasPump,
    label: 'Заправка',
  ),
  CategoryIconOption(
    name: 'flight',
    icon: PhosphorIconsRegular.airplaneTilt,
    label: 'Путешествия',
  ),

  // Жильё и быт
  CategoryIconOption(
    name: 'home',
    icon: PhosphorIconsRegular.house,
    label: 'Дом и аренда',
  ),
  CategoryIconOption(
    name: 'receipt_long',
    icon: PhosphorIconsRegular.receipt,
    label: 'ЖКХ и счета',
  ),
  CategoryIconOption(
    name: 'wifi',
    icon: PhosphorIconsRegular.wifiHigh,
    label: 'Интернет и связь',
  ),
  CategoryIconOption(
    name: 'weekend',
    icon: PhosphorIconsRegular.couch,
    label: 'Мебель и уют',
  ),
  CategoryIconOption(
    name: 'build',
    icon: PhosphorIconsRegular.wrench,
    label: 'Ремонт',
  ),

  // Личные покупки и здоровье
  CategoryIconOption(
    name: 'shopping_bag',
    icon: PhosphorIconsRegular.shoppingBag,
    label: 'Одежда и обувь',
  ),
  CategoryIconOption(
    name: 'devices',
    icon: PhosphorIconsRegular.devices,
    label: 'Электроника',
  ),
  CategoryIconOption(
    name: 'medical_services',
    icon: PhosphorIconsRegular.firstAidKit,
    label: 'Медицина',
  ),
  CategoryIconOption(
    name: 'local_pharmacy',
    icon: PhosphorIconsRegular.firstAidKit,
    label: 'Аптека',
  ),
  CategoryIconOption(
    name: 'fitness_center',
    icon: PhosphorIconsRegular.barbell,
    label: 'Спорт и зал',
  ),
  CategoryIconOption(
    name: 'spa',
    icon: PhosphorIconsRegular.flowerLotus,
    label: 'Красота и уход',
  ),
  CategoryIconOption(
    name: 'pets',
    icon: PhosphorIconsRegular.pawPrint,
    label: 'Питомцы',
  ),
  CategoryIconOption(
    name: 'child_care',
    icon: PhosphorIconsRegular.baby,
    label: 'Дети и семья',
  ),

  // Развлечения и образование
  CategoryIconOption(
    name: 'movie',
    icon: PhosphorIconsRegular.filmSlate,
    label: 'Кино и досуг',
  ),
  CategoryIconOption(
    name: 'sports_esports',
    icon: PhosphorIconsRegular.gameController,
    label: 'Игры и подписки',
  ),
  CategoryIconOption(
    name: 'school',
    icon: PhosphorIconsRegular.student,
    label: 'Образование',
  ),
  CategoryIconOption(
    name: 'book',
    icon: PhosphorIconsRegular.book,
    label: 'Книги',
  ),
  CategoryIconOption(
    name: 'palette',
    icon: PhosphorIconsRegular.palette,
    label: 'Хобби',
  ),

  // Доходы
  CategoryIconOption(
    name: 'payments',
    icon: PhosphorIconsRegular.coins,
    label: 'Зарплата',
    suggestedType: 'income',
  ),
  CategoryIconOption(
    name: 'work',
    icon: PhosphorIconsRegular.laptop,
    label: 'Фриланс / Работа',
    suggestedType: 'income',
  ),
  CategoryIconOption(
    name: 'trending_up',
    icon: PhosphorIconsRegular.trendUp,
    label: 'Инвестиции',
    suggestedType: 'income',
  ),
  CategoryIconOption(
    name: 'store',
    icon: PhosphorIconsRegular.storefront,
    label: 'Бизнес',
    suggestedType: 'income',
  ),
  CategoryIconOption(
    name: 'redeem',
    icon: PhosphorIconsRegular.gift,
    label: 'Подарок',
    suggestedType: 'income',
  ),
  CategoryIconOption(
    name: 'currency_exchange',
    icon: PhosphorIconsRegular.arrowsClockwise,
    label: 'Кэшбэк и бонусы',
    suggestedType: 'income',
  ),
  CategoryIconOption(
    name: 'savings',
    icon: PhosphorIconsRegular.piggyBank,
    label: 'Накопления / Вклады',
    suggestedType: 'income',
  ),
  CategoryIconOption(
    name: 'handshake',
    icon: PhosphorIconsRegular.handshake,
    label: 'Возврат долга',
    suggestedType: 'income',
  ),

  // Прочее
  CategoryIconOption(
    name: 'favorite',
    icon: PhosphorIconsRegular.heart,
    label: 'Благотворительность',
  ),
  CategoryIconOption(
    name: 'star',
    icon: PhosphorIconsRegular.star,
    label: 'Важное',
  ),
  CategoryIconOption(
    name: 'more_horiz',
    icon: PhosphorIconsRegular.dotsThree,
    label: 'Другое',
  ),
];

/// Helper to get IconData from string identifier or category name
IconData getCategoryIconData(String? iconName, [String? fallbackType]) {
  if (iconName != null && iconName.isNotEmpty) {
    final lower = iconName.toLowerCase();
    for (final opt in kCategoryIcons) {
      if (opt.name == lower) return opt.icon;
    }

    // Common synonyms
    switch (lower) {
      case 'cafe':
        return PhosphorIconsRegular.coffee;
      case 'taxi':
        return PhosphorIconsRegular.taxi;
      case 'car':
        return PhosphorIconsRegular.car;
      case 'transport':
        return PhosphorIconsRegular.bus;
      case 'medical':
      case 'health_and_safety':
        return PhosphorIconsRegular.firstAidKit;
      case 'entertainment':
        return PhosphorIconsRegular.filmSlate;
      case 'education':
        return PhosphorIconsRegular.student;
      case 'salary':
        return PhosphorIconsRegular.coins;
      case 'gift':
        return PhosphorIconsRegular.gift;
      case 'add_circle':
        return PhosphorIconsRegular.plusCircle;
      case 'business':
        return PhosphorIconsRegular.storefront;
      case 'investment':
        return PhosphorIconsRegular.chartLineUp;
      case 'account_balance':
        return PhosphorIconsRegular.bank;
      case 'credit':
      case 'loan':
      case 'mortgage':
        return PhosphorIconsRegular.bank;
      case 'debt':
        return PhosphorIconsRegular.handCoins;
    }
  }

  return fallbackType == 'income'
      ? PhosphorIconsRegular.arrowDown
      : PhosphorIconsRegular.arrowUp;
}

/// Helper to parse Hex color string (#RRGGBB)
Color parseCategoryColor(String? colorHex, [Color? defaultColor]) {
  if (colorHex == null || colorHex.isEmpty) {
    return defaultColor ?? const Color(0xFF00A389);
  }
  var hex = colorHex.replaceFirst('#', '');
  if (hex.length == 6) {
    hex = 'FF$hex';
  }
  final value = int.tryParse(hex, radix: 16);
  if (value == null) return defaultColor ?? const Color(0xFF00A389);
  return Color(value);
}
