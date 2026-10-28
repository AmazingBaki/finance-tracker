import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  const TokenStorage();

  static const _storage = FlutterSecureStorage();
  static final _webStorage = SharedPreferencesAsync();
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';

  Future<String?> readAccessToken() => kIsWeb
      ? _webStorage.getString(_accessTokenKey)
      : _storage.read(key: _accessTokenKey);

  Future<String?> readRefreshToken() => kIsWeb
      ? _webStorage.getString(_refreshTokenKey)
      : _storage.read(key: _refreshTokenKey);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    if (kIsWeb) {
      await Future.wait([
        _webStorage.setString(_accessTokenKey, accessToken),
        _webStorage.setString(_refreshTokenKey, refreshToken),
      ]);
    } else {
      await Future.wait([
        _storage.write(key: _accessTokenKey, value: accessToken),
        _storage.write(key: _refreshTokenKey, value: refreshToken),
      ]);
    }
  }

  Future<void> clear() async {
    if (kIsWeb) {
      await Future.wait([
        _webStorage.remove(_accessTokenKey),
        _webStorage.remove(_refreshTokenKey),
      ]);
    } else {
      await Future.wait([
        _storage.delete(key: _accessTokenKey),
        _storage.delete(key: _refreshTokenKey),
      ]);
    }
  }
}
