import 'package:finance_tracker_mobile/models/currency.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Currency Models Test', () {
    test('Currency parses from JSON', () {
      final json = {
        'id': 'curr-1',
        'code': 'USD',
        'name': 'US dollar',
        'symbol': '\$',
      };

      final c = Currency.fromJson(json);
      expect(c.id, 'curr-1');
      expect(c.code, 'USD');
      expect(c.name, 'US dollar');
      expect(c.symbol, '\$');
    });

    test('ExchangeRateItem parses from JSON', () {
      final json = {
        'currency_id': 'curr-usd',
        'code': 'USD',
        'name': 'US dollar',
        'symbol': '\$',
        'is_base': false,
        'rate_to_base': 87.5,
        'rate_from_base': 0.01142857,
        'is_custom': true,
        'source': 'manual',
      };

      final item = ExchangeRateItem.fromJson(json);
      expect(item.currencyId, 'curr-usd');
      expect(item.code, 'USD');
      expect(item.isBase, false);
      expect(item.rateToBase, 87.5);
      expect(item.rateFromBase, 0.01142857);
      expect(item.isCustom, true);
      expect(item.source, 'manual');
    });

    test('CurrencyRatesResponse parses from JSON', () {
      final json = {
        'base_currency': {
          'id': 'curr-kgs',
          'code': 'KGS',
          'name': 'Кыргызский сом',
          'symbol': 'сом',
        },
        'rates': [
          {
            'currency_id': 'curr-usd',
            'code': 'USD',
            'name': 'US dollar',
            'symbol': '\$',
            'is_base': false,
            'rate_to_base': 87.5,
            'rate_from_base': 0.01142857,
            'is_custom': false,
            'source': 'auto',
          },
        ],
      };

      final res = CurrencyRatesResponse.fromJson(json);
      expect(res.baseCurrency.code, 'KGS');
      expect(res.rates.length, 1);
      expect(res.rates.first.code, 'USD');
      expect(res.rates.first.rateToBase, 87.5);
    });
  });
}
