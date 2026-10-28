import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/financial_goal.dart';

class GoalsRepository {
  GoalsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<FinancialGoal>> getGoals({String? status}) async {
    try {
      final query = <String, dynamic>{};
      if (status != null) query['status'] = status;

      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/goals',
        queryParameters: query,
      );
      final list = (res.data!['data'] as List?) ?? [];
      return list
          .map((e) => FinancialGoal.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getGoal(String id) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>('/goals/$id');
      final data = res.data!;
      final goal = FinancialGoal.fromJson(data['data'] as Map<String, dynamic>);
      final contribList = (data['contributions'] as List?) ?? [];
      final contributions = contribList
          .map((e) => GoalContribution.fromJson(e as Map<String, dynamic>))
          .toList();

      return {'goal': goal, 'contributions': contributions};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<FinancialGoal> createGoal(Map<String, dynamic> data) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/goals',
        data: data,
      );
      return FinancialGoal.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<FinancialGoal> updateGoal(String id, Map<String, dynamic> data) async {
    try {
      final res = await _apiClient.dio.put<Map<String, dynamic>>(
        '/goals/$id',
        data: data,
      );
      return FinancialGoal.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteGoal(String id) async {
    try {
      await _apiClient.dio.delete<void>('/goals/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> contribute(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/goals/$id/contribute',
        data: data,
      );
      final responseData = res.data!;
      final goal = FinancialGoal.fromJson(
        responseData['data'] as Map<String, dynamic>,
      );
      final contribution = GoalContribution.fromJson(
        responseData['contribution'] as Map<String, dynamic>,
      );
      return {'goal': goal, 'contribution': contribution};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
