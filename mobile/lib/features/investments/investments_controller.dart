import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../../models/investment.dart';
import 'investments_repository.dart';

class InvestmentsController extends ChangeNotifier {
  InvestmentsController(this._repository);

  final InvestmentsRepository _repository;

  List<Investment> _investments = [];
  InvestmentSummary _summary = InvestmentSummary.empty();
  bool _isLoading = false;
  String? _errorMessage;
  String _activeType = 'all'; // all, deposit, bond

  List<Investment> get investments => _investments;
  InvestmentSummary get summary => _summary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get activeType => _activeType;

  List<Investment> get deposits =>
      _investments.where((item) => item.isDeposit).toList();
  List<Investment> get bonds =>
      _investments.where((item) => item.isBond).toList();

  Future<void> loadInvestments({String? type, String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _repository.getInvestments(
        type: type ?? (_activeType != 'all' ? _activeType : null),
        status: status,
      );
      _investments = res.items;
      _summary = res.summary;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setTypeFilter(String type) {
    if (_activeType == type) return;
    _activeType = type;
    notifyListeners();
  }

  Future<Investment> createInvestment(Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.createInvestment(data);
      await loadInvestments();
      return created;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Investment> updateInvestment(
    String id,
    Map<String, dynamic> data,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.updateInvestment(id, data);
      await loadInvestments();
      return updated;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> closeInvestment(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.closeInvestment(id);
      await loadInvestments();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Investment> topUpInvestment(
    String id, {
    required double amount,
    String? accountId,
    DateTime? date,
    String? notes,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.topUpInvestment(
        id,
        amount: amount,
        accountId: accountId,
        date: date,
        notes: notes,
      );
      final idx = _investments.indexWhere((e) => e.id == id);
      if (idx != -1) {
        _investments[idx] = updated;
      }
      await loadInvestments();
      return updated;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteInvestment(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteInvestment(id);
      _investments.removeWhere((item) => item.id == id);
      await loadInvestments();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
