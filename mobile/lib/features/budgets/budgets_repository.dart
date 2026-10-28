import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/budget.dart';
import '../../models/finance_transaction.dart';

class BudgetsRepository {
  BudgetsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Budget>> getBudgets({
    bool? activeOnly,
    String? periodType,
  }) async {
    try {
      final query = <String, dynamic>{};
      if (activeOnly == true) query['active_only'] = true;
      if (periodType != null) query['period_type'] = periodType;

      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/budgets',
        queryParameters: query,
      );
      final list = (res.data!['data'] as List?) ?? [];
      return list
          .map((e) => Budget.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getBudget(String id) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/budgets/$id',
      );
      final data = res.data!;
      final budget = Budget.fromJson(data['data'] as Map<String, dynamic>);
      final txList = (data['transactions'] as List?) ?? [];
      final transactions = txList
          .map((e) => FinanceTransaction.fromJson(e as Map<String, dynamic>))
          .toList();

      return {'budget': budget, 'transactions': transactions};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Budget> createBudget(Map<String, dynamic> data) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/budgets',
        data: data,
      );
      return Budget.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Budget> updateBudget(String id, Map<String, dynamic> data) async {
    try {
      final res = await _apiClient.dio.put<Map<String, dynamic>>(
        '/budgets/$id',
        data: data,
      );
      return Budget.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteBudget(String id) async {
    try {
      await _apiClient.dio.delete<void>('/budgets/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
