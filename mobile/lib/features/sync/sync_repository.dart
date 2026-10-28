import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/sync_models.dart';

class SyncRepository {
  SyncRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<SyncPullResult> pull({String? since}) async {
    try {
      final query = <String, dynamic>{};
      if (since != null && since.isNotEmpty) {
        query['since'] = since;
      }

      final res = await _apiClient.dio.get<Map<String, dynamic>>(
        '/sync/pull',
        queryParameters: query,
      );

      final data = res.data!['data'] as Map<String, dynamic>;
      return SyncPullResult.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<SyncPushResult> push(List<Map<String, dynamic>> mutations) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/sync/push',
        data: {'mutations': mutations},
      );

      final data = res.data!['data'] as Map<String, dynamic>;
      return SyncPushResult.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
