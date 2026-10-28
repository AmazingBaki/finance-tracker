class Currency {
  const Currency({
    required this.id,
    required this.code,
    required this.name,
    required this.symbol,
  });

  final String id;
  final String code;
  final String name;
  final String symbol;

  factory Currency.fromJson(Map<String, dynamic> json) => Currency(
    id: json['id']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    symbol: json['symbol']?.toString() ?? '',
  );
}

class ExchangeRateItem {
  final String currencyId;
  final String code;
  final String name;
  final String symbol;
  final bool isBase;
  final double rateToBase;
  final double rateFromBase;
  final bool isCustom;
  final String source; // 'auto', 'manual', 'system'

  const ExchangeRateItem({
    required this.currencyId,
    required this.code,
    required this.name,
    required this.symbol,
    required this.isBase,
    required this.rateToBase,
    required this.rateFromBase,
    required this.isCustom,
    required this.source,
  });

  factory ExchangeRateItem.fromJson(Map<String, dynamic> json) =>
      ExchangeRateItem(
        currencyId: json['currency_id']?.toString() ?? '',
        code: json['code']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        symbol: json['symbol']?.toString() ?? '',
        isBase: json['is_base'] == true,
        rateToBase: (json['rate_to_base'] as num?)?.toDouble() ?? 1.0,
        rateFromBase: (json['rate_from_base'] as num?)?.toDouble() ?? 1.0,
        isCustom: json['is_custom'] == true,
        source: json['source']?.toString() ?? 'auto',
      );
}

class CurrencyRatesResponse {
  final Currency baseCurrency;
  final List<ExchangeRateItem> rates;

  const CurrencyRatesResponse({
    required this.baseCurrency,
    required this.rates,
  });

  factory CurrencyRatesResponse.fromJson(Map<String, dynamic> json) {
    final baseJson = json['base_currency'] as Map<String, dynamic>? ?? {};
    final list = json['rates'] as List<dynamic>? ?? [];

    return CurrencyRatesResponse(
      baseCurrency: Currency.fromJson(baseJson),
      rates: list
          .map((e) => ExchangeRateItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
