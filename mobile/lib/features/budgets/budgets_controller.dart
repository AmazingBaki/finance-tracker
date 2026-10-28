import 'package:flutter/foundation.dart';

import '../../models/budget.dart';
import 'budgets_repository.dart';

class BudgetsController extends ChangeNotifier {
  BudgetsController(this._repository);

  final BudgetsRepository _repository;

  List<Budget> _budgets = [];
  List<Budget> get budgets => _budgets;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  double get totalPlanned =>
      _budgets.fold(0.0, (sum, b) => sum + b.effectiveAmount);

  double get totalSpent => _budgets.fold(0.0, (sum, b) => sum + b.spent);

  double get totalRemaining =>
      _budgets.fold(0.0, (sum, b) => sum + b.remaining);

  Future<void> loadBudgets({bool? activeOnly, String? periodType}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _budgets = await _repository.getBudgets(
        activeOnly: activeOnly,
        periodType: periodType,
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Budget> createBudget(Map<String, dynamic> data) async {
    final budget = await _repository.createBudget(data);
    await loadBudgets();
    return budget;
  }

  Future<Budget> updateBudget(String id, Map<String, dynamic> data) async {
    final budget = await _repository.updateBudget(id, data);
    await loadBudgets();
    return budget;
  }

  Future<void> deleteBudget(String id) async {
    await _repository.deleteBudget(id);
    _budgets.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  Future<Map<String, dynamic>> getBudgetDetails(String id) {
    return _repository.getBudget(id);
  }
}
