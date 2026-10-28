import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/notification_preference.dart';
import '../../models/user_notification.dart';

class NotificationsRepository {
  const NotificationsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<({List<UserNotification> items, int unreadCount})> fetchNotifications({
    bool unreadOnly = false,
    int page = 1,
  }) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/notifications',
        queryParameters: {if (unreadOnly) 'unread_only': 'true', 'page': page},
      );

      final data = response.data!;
      final list = (data['data'] as List<dynamic>? ?? [])
          .map(
            (e) =>
                UserNotification.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      final unreadCount =
          int.tryParse(data['unread_count']?.toString() ?? '0') ?? 0;

      return (items: list, unreadCount: unreadCount);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserNotification> markAsRead(String id) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/notifications/$id/read',
      );
      final data = response.data!;
      return UserNotification.fromJson(
        Map<String, dynamic>.from(data['data'] as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<int> markAllAsRead() async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/notifications/read-all',
      );
      final data = response.data!;
      return int.tryParse(data['updated_count']?.toString() ?? '0') ?? 0;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteNotification(String id) async {
    try {
      await _apiClient.dio.delete('/notifications/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<NotificationPreference> fetchPreferences() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/notifications/preferences',
      );
      final data = response.data!;
      return NotificationPreference.fromJson(
        Map<String, dynamic>.from(data['data'] as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<NotificationPreference> updatePreferences(
    NotificationPreference prefs,
  ) async {
    try {
      final response = await _apiClient.dio.put<Map<String, dynamic>>(
        '/notifications/preferences',
        data: prefs.toJson(),
      );
      final data = response.data!;
      return NotificationPreference.fromJson(
        Map<String, dynamic>.from(data['data'] as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> registerDeviceToken({
    required String token,
    String platform = 'android',
    String? deviceName,
  }) async {
    try {
      final payload = <String, dynamic>{'token': token, 'platform': platform};
      if (deviceName != null) {
        payload['device_name'] = deviceName;
      }
      await _apiClient.dio.post('/devices/token', data: payload);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> unregisterDeviceToken(String token) async {
    try {
      await _apiClient.dio.delete('/devices/token', data: {'token': token});
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserNotification> sendTestNotification() async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/notifications/test',
      );
      final data = response.data!;
      return UserNotification.fromJson(
        Map<String, dynamic>.from(data['data'] as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
