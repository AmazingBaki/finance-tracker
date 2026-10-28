import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class ApiConfig {
  static const _configuredUrl = String.fromEnvironment('API_BASE_URL');
  static const String _prefKeyCustomUrl = 'custom_api_base_url';

  static String? _runtimeCustomUrl;

  static const String productionUrl = 'https://api.myfinance.app/v1';
  static const String androidEmulatorUrl = 'http://10.0.2.2:8081/api/v1';
  static const String localhostUrl = 'http://127.0.0.1:8081/api/v1';

  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _runtimeCustomUrl = prefs.getString(_prefKeyCustomUrl);
    } catch (_) {
      // Ignore if SharedPreferences is unavailable during early bootstrap
    }
  }

  static Future<void> setCustomBaseUrl(String? url) async {
    _runtimeCustomUrl = url;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (url != null && url.isNotEmpty) {
        await prefs.setString(_prefKeyCustomUrl, url);
      } else {
        await prefs.remove(_prefKeyCustomUrl);
      }
    } catch (_) {}
  }

  static String get baseUrl {
    if (_runtimeCustomUrl != null && _runtimeCustomUrl!.isNotEmpty) {
      return _runtimeCustomUrl!;
    }

    if (_configuredUrl.isNotEmpty) return _configuredUrl;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return androidEmulatorUrl;
    }

    return localhostUrl;
  }
}
