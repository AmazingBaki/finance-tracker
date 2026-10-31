import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/storage/token_storage.dart';
import '../../models/user.dart';

class AuthRepository {
  AuthRepository(this._apiClient, this._tokenStorage);

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  Future<bool> hasSession() async =>
      await _tokenStorage.readRefreshToken() != null;

  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': password,
          'base_currency': 'KGS',
          'timezone': 'Asia/Bishkek',
          'device_name': 'Flutter app',
        },
      );
      return await _saveSession(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<User> login({required String email, required String password}) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
          'device_name': 'Flutter app',
        },
      );
      return await _saveSession(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<User> loginWithGoogle({
    required String idToken,
    String? serverAuthCode,
    String? email,
    String? name,
    String? googleId,
  }) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/google',
        data: {
          'id_token': idToken,
          'server_auth_code': ?serverAuthCode,
          'email': ?email,
          'name': ?name,
          'google_id': ?googleId,
          'device_name': 'Flutter app',
        },
      );
      return await _saveSession(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<User> me() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/auth/me',
      );
      return User.fromJson(response.data!['data'] as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/forgot-password',
        data: {'email': email},
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    try {
      await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/reset-password',
        data: {
          'email': email,
          'token': code,
          'password': password,
          'password_confirmation': password,
        },
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> logout() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    try {
      if (refreshToken != null) {
        await _apiClient.dio.post<void>(
          '/auth/logout',
          data: {'refresh_token': refreshToken},
        );
      }
    } finally {
      await _tokenStorage.clear();
    }
  }

  Future<Map<String, dynamic>> exportData() async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        '/auth/export-data',
      );
      final raw = response.data;
      final Map<String, dynamic> body;
      if (raw is String) {
        body = jsonDecode(raw) as Map<String, dynamic>;
      } else if (raw is Map<String, dynamic>) {
        body = raw;
      } else if (raw is Map) {
        body = Map<String, dynamic>.from(raw);
      } else {
        throw Exception('Неверный формат ответа от сервера');
      }
      return body['data'] as Map<String, dynamic>;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> deleteAccount({String? password, String? confirmation}) async {
    try {
      await _apiClient.dio.delete<Map<String, dynamic>>(
        '/auth/delete-account',
        data: {
          'password': ?password,
          'confirmation': ?confirmation,
        },
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    } finally {
      await _tokenStorage.clear();
    }
  }

  Future<User> _saveSession(Map<String, dynamic> response) async {
    final data = response['data'] as Map<String, dynamic>;
    await _tokenStorage.saveTokens(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
    );
    return User.fromJson(data['user'] as Map<String, dynamic>);
  }
}
