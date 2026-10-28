import 'currency.dart';

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.currentBalance,
    required this.currency,
    required this.isArchived,
    this.currentBalanceInBase = 0.0,
    this.exchangeRateToBase = 1.0,
    this.transactionsCount = 0,
    this.color,
    this.icon,
    this.includeInTotal = true,
  });

  final String id;
  final String name;
  final String type;
  final double initialBalance;
  final double currentBalance;
  final double currentBalanceInBase;
  final double exchangeRateToBase;
  final Currency currency;
  final bool isArchived;
  final int transactionsCount;
  final String? color;
  final String? icon;
  final bool includeInTotal;

  String get typeLabel {
    switch (type) {
      case 'cash':
        return 'Наличные';
      case 'bank_card':
        return 'Банковская карта';
      case 'bank_account':
        return 'Банковский счёт';
      case 'deposit':
        return 'Депозит / Вклад';
      case 'credit_card':
        return 'Кредитная карта';
      case 'electronic_wallet':
        return 'Электронный кошелёк';
      case 'investment':
        return 'Инвестиции';
      default:
        return 'Счёт';
    }
  }

  factory Account.fromJson(Map<String, dynamic> json) {
    final curBal =
        double.tryParse(json['current_balance']?.toString() ?? '') ?? 0.0;
    final initBal =
        double.tryParse(json['initial_balance']?.toString() ?? '') ?? 0.0;
    final baseBal = (json['current_balance_in_base'] is num)
        ? (json['current_balance_in_base'] as num).toDouble()
        : double.tryParse(json['current_balance_in_base']?.toString() ?? '') ??
              curBal;
    final rate = (json['exchange_rate_to_base'] is num)
        ? (json['exchange_rate_to_base'] as num).toDouble()
        : double.tryParse(json['exchange_rate_to_base']?.toString() ?? '') ??
              1.0;

    Currency parsedCurrency;
    if (json['currency'] is Map<String, dynamic>) {
      parsedCurrency = Currency.fromJson(
        json['currency'] as Map<String, dynamic>,
      );
    } else {
      parsedCurrency = Currency(
        id: json['currency_id']?.toString() ?? '',
        code: 'KGS',
        name: 'Сом',
        symbol: 'сом',
      );
    }

    return Account(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? 'bank_account',
      initialBalance: initBal,
      currentBalance: curBal,
      currentBalanceInBase: baseBal,
      exchangeRateToBase: rate,
      currency: parsedCurrency,
      isArchived: json['is_archived'] as bool? ?? false,
      transactionsCount: (json['transactions_count'] is num)
          ? (json['transactions_count'] as num).toInt()
          : int.tryParse(json['transactions_count']?.toString() ?? '') ?? 0,
      color: json['color'] as String?,
      icon: json['icon'] as String?,
      includeInTotal: json['include_in_total'] as bool? ?? true,
    );
  }
}
