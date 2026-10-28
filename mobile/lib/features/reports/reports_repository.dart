import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/report_models.dart';

class ReportsRepository {
  ReportsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<SummaryReport> getSummary(DateTime from, DateTime to) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/reports/summary',
        queryParameters: {'from': _formatDate(from), 'to': _formatDate(to)},
      );
      return SummaryReport.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<CategoryReport> getByCategory(
    DateTime from,
    DateTime to, {
    String type = 'expense',
  }) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/reports/by-category',
        queryParameters: {
          'from': _formatDate(from),
          'to': _formatDate(to),
          'type': type,
        },
      );
      return CategoryReport.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<AccountReportItem>> getByAccount(
    DateTime from,
    DateTime to,
  ) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/reports/by-account',
        queryParameters: {'from': _formatDate(from), 'to': _formatDate(to)},
      );
      final list = (res.data!['data']['accounts'] as List?) ?? [];
      return list
          .map((e) => AccountReportItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<MonthlyReportItem>> getMonthly(int year) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/reports/monthly',
        queryParameters: {'year': year},
      );
      final list = (res.data!['data']['months'] as List?) ?? [];
      return list
          .map((e) => MonthlyReportItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<TopTransactionItem>> getTopTransactions(
    DateTime from,
    DateTime to, {
    int limit = 10,
  }) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/reports/top-transactions',
        queryParameters: {
          'from': _formatDate(from),
          'to': _formatDate(to),
          'limit': limit,
        },
      );
      final list = (res.data!['data']['transactions'] as List?) ?? [];
      return list
          .map((e) => TopTransactionItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ComparisonReport> getComparison(int month, int year) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/reports/comparison',
        queryParameters: {'month': month, 'year': year},
      );
      return ComparisonReport.fromJson(
        res.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
