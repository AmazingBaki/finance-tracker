import 'package:flutter/foundation.dart';

import '../../models/debt.dart';
import 'debts_repository.dart';

class DebtsController extends ChangeNotifier {
  DebtsController(this._repository);

  final DebtsRepository _repository;

  List<Debt> _debts = [];
  List<Debt> get debts => _debts;

  DebtSummary? _summary;
  DebtSummary? get summary => _summary;

  String _filterType = 'all'; // 'all', 'they_owe', 'i_owe'
  String get filterType => _filterType;

  String _filterStatus = 'active'; // 'active', 'all', 'overdue', 'settled'
  String get filterStatus => _filterStatus;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void setFilterType(String type) {
    _filterType = type;
    loadDebts();
  }

  void setFilterStatus(String status) {
    _filterStatus = status;
    loadDebts();
  }

  Future<void> loadDebts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _repository.getDebts(
        type: _filterType,
        status: _filterStatus,
      );
      _debts = res['debts'] as List<Debt>;
      _summary = res['summary'] as DebtSummary;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Debt> createDebt(Map<String, dynamic> data) async {
    final debt = await _repository.createDebt(data);
    await loadDebts();
    return debt;
  }

  Future<Debt> updateDebt(String id, Map<String, dynamic> data) async {
    final debt = await _repository.updateDebt(id, data);
    await loadDebts();
    return debt;
  }

  Future<void> deleteDebt(String id) async {
    await _repository.deleteDebt(id);
    _debts.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  Future<Map<String, dynamic>> addPayment(
    String id,
    Map<String, dynamic> data,
  ) async {
    final res = await _repository.addPayment(id, data);
    final updated = res['debt'] as Debt;
    final idx = _debts.indexWhere((d) => d.id == id);
    if (idx != -1) {
      _debts[idx] = updated;
      notifyListeners();
    }
    await loadDebts();
    return res;
  }

  Future<Map<String, dynamic>> getDebtDetails(String id) {
    return _repository.getDebt(id);
  }
}
