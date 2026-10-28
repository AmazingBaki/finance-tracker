import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/statement_import.dart';

class ImportsRepository {
  ImportsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ImportPreviewResponse> preview({
    required String accountId,
    required String filePath,
    required String fileName,
    String? bank,
    Map<String, int>? columnMapping,
  }) async {
    try {
      final map = <String, dynamic>{
        'account_id': accountId,
        'bank': bank ?? 'universal',
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
      };

      if (columnMapping != null) {
        columnMapping.forEach((k, v) {
          map[k] = v;
        });
      }

      final formData = FormData.fromMap(map);

      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/imports/preview',
        data: formData,
      );

      final data = res.data!['data'] as Map<String, dynamic>;
      return ImportPreviewResponse.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ImportConfirmResult> confirm({
    required String accountId,
    required String bank,
    required String fileName,
    required List<ImportPreviewRow> rows,
  }) async {
    try {
      final payload = {
        'account_id': accountId,
        'bank': bank,
        'file_name': fileName,
        'rows': rows.map((r) => r.toConfirmJson()).toList(),
      };

      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/imports/confirm',
        data: payload,
      );

      final data = res.data!['data'] as Map<String, dynamic>;
      return ImportConfirmResult.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<StatementImportHistoryItem>> getHistory() async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>('/imports');
      final list = (res.data!['data'] as List?) ?? [];
      return list
          .map(
            (e) =>
                StatementImportHistoryItem.fromJson(e as Map<String, dynamic>),
          )
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
