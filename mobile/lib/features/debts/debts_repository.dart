import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/debt.dart';

class DebtsRepository {
  DebtsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> getDebts({String? type, String? status}) async {
    try {
      final query = <String, dynamic>{};
      if (type != null && type != 'all') query['type'] = type;
      if (status != null && status != 'all') query['status'] = status;

      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/debts',
        queryParameters: query,
      );

      final dataList = (res.data!['data'] as List?) ?? [];
      final debts = dataList
          .map((e) => Debt.fromJson(e as Map<String, dynamic>))
          .toList();
      final summary = DebtSummary.fromJson(
        res.data!['summary'] as Map<String, dynamic>,
      );

      return {'debts': debts, 'summary': summary};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getDebt(String id) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>('/debts/$id');
      final data = res.data!;
      final debt = Debt.fromJson(data['data'] as Map<String, dynamic>);
      final paymentsList = (data['payments'] as List?) ?? [];
      final payments = paymentsList
          .map((e) => DebtPayment.fromJson(e as Map<String, dynamic>))
          .toList();

      return {'debt': debt, 'payments': payments};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Debt> createDebt(Map<String, dynamic> data) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/debts',
        data: data,
      );
      return Debt.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Debt> updateDebt(String id, Map<String, dynamic> data) async {
    try {
      final res = await _apiClient.dio.put<Map<String, dynamic>>(
        '/debts/$id',
        data: data,
      );
      return Debt.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteDebt(String id) async {
    try {
      await _apiClient.dio.delete<void>('/debts/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> addPayment(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/debts/$id/payments',
        data: data,
      );
      final responseData = res.data!;
      final debt = Debt.fromJson(responseData['data'] as Map<String, dynamic>);
      final payment = DebtPayment.fromJson(
        responseData['payment'] as Map<String, dynamic>,
      );
      return {'debt': debt, 'payment': payment};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
