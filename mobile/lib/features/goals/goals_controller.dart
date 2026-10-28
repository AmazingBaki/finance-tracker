import 'package:flutter/foundation.dart';

import '../../models/financial_goal.dart';
import 'goals_repository.dart';

class GoalsController extends ChangeNotifier {
  GoalsController(this._repository);

  final GoalsRepository _repository;

  List<FinancialGoal> _goals = [];
  List<FinancialGoal> get goals => _goals;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  double get totalTarget => _goals.fold(0.0, (sum, g) => sum + g.targetAmount);

  double get totalSaved => _goals.fold(0.0, (sum, g) => sum + g.currentAmount);

  double get totalRemaining =>
      _goals.fold(0.0, (sum, g) => sum + g.remainingAmount);

  double get overallPercentage => totalTarget > 0
      ? (totalSaved / totalTarget * 100).clamp(0.0, 100.0)
      : 0.0;

  Future<void> loadGoals({String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _goals = await _repository.getGoals(status: status);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<FinancialGoal> createGoal(Map<String, dynamic> data) async {
    final goal = await _repository.createGoal(data);
    await loadGoals();
    return goal;
  }

  Future<FinancialGoal> updateGoal(String id, Map<String, dynamic> data) async {
    final goal = await _repository.updateGoal(id, data);
    await loadGoals();
    return goal;
  }

  Future<void> deleteGoal(String id) async {
    await _repository.deleteGoal(id);
    _goals.removeWhere((g) => g.id == id);
    notifyListeners();
  }

  Future<Map<String, dynamic>> contribute(
    String id,
    Map<String, dynamic> data,
  ) async {
    final res = await _repository.contribute(id, data);
    final updated = res['goal'] as FinancialGoal;
    final idx = _goals.indexWhere((g) => g.id == id);
    if (idx != -1) {
      _goals[idx] = updated;
      notifyListeners();
    }
    return res;
  }

  Future<Map<String, dynamic>> getGoalDetails(String id) {
    return _repository.getGoal(id);
  }
}
