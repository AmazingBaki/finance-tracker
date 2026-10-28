import 'dart:async';

import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';

class ApiClient {
  ApiClient(this._tokenStorage) {
    final options = BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    );
    dio = Dio(options);
    _refreshDio = Dio(options.copyWith());
    dio.interceptors.add(
      InterceptorsWrapper(onRequest: _onRequest, onError: _onError),
    );
  }

  final TokenStorage _tokenStorage;
  final StreamController<void> _unauthorizedController =
      StreamController<void>.broadcast();
  late final Dio dio;
  late final Dio _refreshDio;
  Future<String?>? _refreshing;

  void updateBaseUrl(String newUrl) {
    dio.options.baseUrl = newUrl;
    _refreshDio.options.baseUrl = newUrl;
  }

  Stream<void> get unauthorized => _unauthorizedController.stream;

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenStorage.readAccessToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final request = error.requestOptions;
    final canRefresh =
        error.response?.statusCode == 401 &&
        request.extra['retried'] != true &&
        !request.path.contains('/auth/refresh') &&
        !request.path.contains('/auth/login') &&
        !request.path.contains('/auth/register');

    if (!canRefresh) {
      handler.next(error);
      return;
    }

    try {
      final accessToken = await (_refreshing ??= _refreshAccessToken());
      _refreshing = null;
      if (accessToken == null) throw StateError('Session expired');

      request.extra['retried'] = true;
      request.headers['Authorization'] = 'Bearer $accessToken';
      handler.resolve(await dio.fetch<dynamic>(request));
    } catch (_) {
      _refreshing = null;
      await _tokenStorage.clear();
      _unauthorizedController.add(null);
      handler.next(error);
    }
  }

  Future<String?> _refreshAccessToken() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null) return null;

    final response = await _refreshDio.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refresh_token': refreshToken},
    );
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) return null;

    final accessToken = data['access_token'] as String;
    final newRefreshToken = data['refresh_token'] as String;
    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: newRefreshToken,
    );
    return accessToken;
  }
}
