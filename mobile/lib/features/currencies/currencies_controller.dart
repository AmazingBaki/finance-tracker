import 'package:flutter/foundation.dart';

import '../../models/currency.dart';
import 'currencies_repository.dart';

class CurrenciesController extends ChangeNotifier {
  CurrenciesController(this._repository);

  final CurrenciesRepository _repository;

  List<Currency> _currencies = [];
  List<Currency> get currencies => _currencies;

  CurrencyRatesResponse? _ratesResponse;
  CurrencyRatesResponse? get ratesResponse => _ratesResponse;

  Currency? get baseCurrency => _ratesResponse?.baseCurrency;
  List<ExchangeRateItem> get rates => _ratesResponse?.rates ?? [];

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> loadCurrenciesAndRates() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currs = await _repository.getCurrencies();
      final rates = await _repository.getRates();
      _currencies = currs;
      _ratesResponse = rates;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setManualRate({
    required String fromCurrencyId,
    required String toCurrencyId,
    required double rate,
  }) async {
    await _repository.setManualRate(
      fromCurrencyId: fromCurrencyId,
      toCurrencyId: toCurrencyId,
      rate: rate,
    );
    await loadCurrenciesAndRates();
  }

  Future<int> syncRates() async {
    final count = await _repository.syncRates();
    await loadCurrenciesAndRates();
    return count;
  }

  Future<Currency> updateBaseCurrency(
    String currencyId, {
    bool recalculateHistory = true,
  }) async {
    final newBase = await _repository.updateBaseCurrency(
      currencyId,
      recalculateHistory: recalculateHistory,
    );
    await loadCurrenciesAndRates();
    return newBase;
  }
}
