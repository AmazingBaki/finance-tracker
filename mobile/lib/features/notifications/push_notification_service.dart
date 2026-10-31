import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'notifications_repository.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Native Firebase configuration is supplied per deployment.
  }
}

class PushNotificationService {
  PushNotificationService(this._repository);

  final NotificationsRepository _repository;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  String? _registeredToken;
  bool _initialized = false;

  bool get isInitialized => _initialized;
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  Future<bool> initialize({
    required Future<void> Function() onNotificationReceived,
  }) async {
    if (_initialized) return true;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return false;
      }

      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      _tokenSubscription = _messaging.onTokenRefresh.listen((token) async {
        try {
          await _registerToken(token);
        } catch (error) {
          debugPrint('Не удалось обновить FCM-токен: $error');
        }
      });
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerToken(token);
      }
      _messageSubscription = FirebaseMessaging.onMessage.listen((_) {
        unawaited(onNotificationReceived());
      });
      _initialized = true;
      return true;
    } catch (error) {
      debugPrint(
        'Firebase не инициализирован. Добавьте конфигурацию проекта: $error',
      );
      return false;
    }
  }

  Future<void> shutdown() async {
    await _tokenSubscription?.cancel();
    await _messageSubscription?.cancel();
    _tokenSubscription = null;
    _messageSubscription = null;

    final token = _registeredToken;
    if (token != null) {
      try {
        await _repository.unregisterDeviceToken(token);
      } catch (error) {
        debugPrint('Не удалось удалить FCM-токен: $error');
      }
    }

    try {
      await _messaging.deleteToken();
    } catch (error) {
      debugPrint('Не удалось отключить Firebase Messaging: $error');
    }

    _registeredToken = null;
    _initialized = false;
  }

  Future<void> _registerToken(String token) async {
    await _repository.registerDeviceToken(
      token: token,
      platform: Platform.isIOS ? 'ios' : 'android',
      deviceName: await _deviceName(),
    );
    _registeredToken = token;
  }

  Future<String> _deviceName() async {
    if (Platform.isAndroid) {
      final info = await _deviceInfo.androidInfo;
      return '${info.manufacturer} ${info.model}'.trim();
    }
    if (Platform.isIOS) {
      final info = await _deviceInfo.iosInfo;
      return info.name;
    }
    return Platform.localHostname;
  }
}
