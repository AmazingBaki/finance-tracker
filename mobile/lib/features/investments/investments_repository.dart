import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/investment.dart';

class InvestmentsRepository {
  InvestmentsRepository(this._apiClient);

  final ApiClient _apiClient;

  Investment _parseInvestment(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      return Investment.fromJson(raw);
    }
    if (raw is Map) {
      return Investment.fromJson(Map<String, dynamic>.from(raw));
    }
    throw const ApiException('Некорректный формат данных инвестиции');
  }

  Future<({List<Investment> items, InvestmentSummary summary})> getInvestments({
    String? type,
    String? status,
    bool all = false,
  }) async {
    try {
      final query = <String, dynamic>{};
      if (type != null && type.isNotEmpty && type != 'all')
        query['type'] = type;
      if (status != null && status.isNotEmpty) query['status'] = status;
      if (all) query['all'] = 'true';

      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/investments',
        queryParameters: query,
      );

      final dataList = (res.data?['data'] as List?) ?? [];
      final items = dataList
          .whereType<Map>()
          .map((e) => Investment.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final summaryJson = res.data?['summary'] as Map<String, dynamic>?;
      final summary = summaryJson != null
          ? InvestmentSummary.fromJson(summaryJson)
          : InvestmentSummary.empty();

      return (items: items, summary: summary);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Investment> getInvestment(String id) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/investments/$id',
      );
      return _parseInvestment(res.data?['data']);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Investment> createInvestment(Map<String, dynamic> data) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/investments',
        data: data,
      );
      return _parseInvestment(res.data?['data']);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Investment> updateInvestment(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final res = await _apiClient.dio.put<Map<String, dynamic>>(
        '/investments/$id',
        data: data,
      );
      return _parseInvestment(res.data?['data']);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Investment> closeInvestment(String id) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/investments/$id/close',
      );
      return _parseInvestment(res.data?['data']);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Investment> topUpInvestment(
    String id, {
    required double amount,
    String? accountId,
    DateTime? date,
    String? notes,
  }) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/investments/$id/top-up',
        data: {
          'amount': amount,
          if (accountId != null && accountId.isNotEmpty)
            'account_id': accountId,
          if (date != null) 'date': date.toIso8601String().split('T').first,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
      );
      return _parseInvestment(res.data?['data']);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteInvestment(String id) async {
    try {
      await _apiClient.dio.delete<void>('/investments/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
