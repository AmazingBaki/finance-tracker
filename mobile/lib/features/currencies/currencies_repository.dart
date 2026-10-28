import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/currency.dart';

class CurrenciesRepository {
  CurrenciesRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Currency>> getCurrencies() async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>('/currencies');
      final list = res.data!['data'] as List<dynamic>? ?? [];
      return list
          .map((e) => Currency.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<CurrencyRatesResponse> getRates() async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/exchange-rates',
      );
      return CurrencyRatesResponse.fromJson(
        res.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> setManualRate({
    required String fromCurrencyId,
    required String toCurrencyId,
    required double rate,
    String? date,
  }) async {
    try {
      await _apiClient.dio.post<Map<String, dynamic>>(
        '/exchange-rates/manual',
        data: {
          'from_currency_id': fromCurrencyId,
          'to_currency_id': toCurrencyId,
          'rate': rate,
          'date': ?date,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<int> syncRates() async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/exchange-rates/sync',
      );
      return (res.data!['count'] as num?)?.toInt() ?? 0;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Currency> updateBaseCurrency(
    String currencyId, {
    bool recalculateHistory = true,
  }) async {
    try {
      final res = await _apiClient.dio.patch<Map<String, dynamic>>(
        '/user/base-currency',
        data: {
          'currency_id': currencyId,
          'recalculate_history': recalculateHistory,
        },
      );
      final data = res.data!['data'] as Map<String, dynamic>;
      return Currency.fromJson(data['base_currency'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
