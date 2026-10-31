import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

import '../../core/api/api_exception.dart';
import '../../models/session.dart';
import 'security_repository.dart';

class SecurityController extends ChangeNotifier with WidgetsBindingObserver {
  SecurityController(
    this._repository, [
    FlutterSecureStorage? storage,
    LocalAuthentication? localAuth,
  ]) : _storage = storage ?? const FlutterSecureStorage(),
       _localAuth = localAuth ?? LocalAuthentication();

  final SecurityRepository _repository;
  final FlutterSecureStorage _storage;
  final LocalAuthentication _localAuth;

  static const String _keyPinHash = 'security_pin_hash';
  static const String _keyBiometrics = 'security_biometrics_enabled';
  static const String _keyAutoLock = 'security_auto_lock_seconds';
  static const String _keyFailedAttempts = 'security_failed_attempts';
  static const String _keyLockedUntil = 'security_locked_until';

  bool _isInitialized = false;
  bool _isPinSet = false;
  bool _isBiometricsEnabled = false;
  bool _isBiometricsAvailable = false;
  int _autoLockSeconds = 60; // Default 1 minute
  bool _isAppLocked = false;

  int _failedAttempts = 0;
  DateTime? _lockedUntil;
  DateTime? _lastPausedAt;

  List<UserSession> _sessions = [];
  bool _isLoading = false;
  String? _errorMessage;

  bool get isPinSet => _isPinSet;
  bool get isBiometricsEnabled => _isBiometricsEnabled;
  bool get isBiometricsAvailable => _isBiometricsAvailable;
  int get autoLockSeconds => _autoLockSeconds;
  bool get isAppLocked => _isAppLocked;
  int get failedAttempts => _failedAttempts;
  DateTime? get lockedUntil => _lockedUntil;
  List<UserSession> get sessions => _sessions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isLockedOut =>
      _lockedUntil != null && DateTime.now().isBefore(_lockedUntil!);

  int get lockoutSecondsRemaining =>
      isLockedOut ? _lockedUntil!.difference(DateTime.now()).inSeconds : 0;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;
    WidgetsBinding.instance.addObserver(this);

    // Read stored settings
    final storedHash = await _storage.read(key: _keyPinHash);
    _isPinSet = storedHash != null && storedHash.isNotEmpty;

    final storedBio = await _storage.read(key: _keyBiometrics);
    _isBiometricsEnabled = storedBio == 'true';

    final storedAutoLock = await _storage.read(key: _keyAutoLock);
    if (storedAutoLock != null) {
      _autoLockSeconds = int.tryParse(storedAutoLock) ?? 60;
    }

    _failedAttempts =
        int.tryParse(await _storage.read(key: _keyFailedAttempts) ?? '') ?? 0;
    final storedLockedUntil = await _storage.read(key: _keyLockedUntil);
    _lockedUntil = storedLockedUntil == null
        ? null
        : DateTime.tryParse(storedLockedUntil);
    if (_lockedUntil != null && !DateTime.now().isBefore(_lockedUntil!)) {
      await _clearFailedAttempts();
    }

    // Check hardware biometrics availability
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      _isBiometricsAvailable = canCheck || isSupported;
    } catch (_) {
      _isBiometricsAvailable = false;
    }

    // If PIN is configured, lock app on start
    if (_isPinSet) {
      _isAppLocked = true;
    }

    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isPinSet) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _lastPausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      if (_lastPausedAt != null && _autoLockSeconds >= 0) {
        final elapsedSeconds = DateTime.now()
            .difference(_lastPausedAt!)
            .inSeconds;
        if (elapsedSeconds >= _autoLockSeconds) {
          _isAppLocked = true;
          notifyListeners();
        }
      }
    }
  }

  String _hashPin(String pin) {
    return sha256.convert(utf8.encode(pin)).toString();
  }

  Future<bool> verifyPin(String pin) async {
    if (isLockedOut) {
      _errorMessage =
          'Слишком много попыток. Подождите $lockoutSecondsRemaining сек.';
      notifyListeners();
      return false;
    }

    final storedHash = await _storage.read(key: _keyPinHash);
    if (storedHash == null) {
      _isAppLocked = false;
      notifyListeners();
      return true;
    }

    final inputHash = _hashPin(pin);
    if (inputHash == storedHash) {
      await _clearFailedAttempts();
      _isAppLocked = false;
      _errorMessage = null;
      notifyListeners();
      return true;
    } else {
      _failedAttempts++;
      if (_failedAttempts >= 5) {
        _lockedUntil = DateTime.now().add(const Duration(seconds: 30));
        _errorMessage = '5 неверных попыток. Блокировка на 30 секунд.';
      } else {
        final left = 5 - _failedAttempts;
        _errorMessage = 'Неверный PIN-код. Осталось попыток: $left';
      }
      await _storage.write(
        key: _keyFailedAttempts,
        value: _failedAttempts.toString(),
      );
      if (_lockedUntil != null) {
        await _storage.write(
          key: _keyLockedUntil,
          value: _lockedUntil!.toIso8601String(),
        );
      }
      notifyListeners();
      return false;
    }
  }

  Future<void> setPin(String pin) async {
    final hash = _hashPin(pin);
    await _storage.write(key: _keyPinHash, value: hash);
    _isPinSet = true;
    await _clearFailedAttempts();
    notifyListeners();
  }

  Future<bool> removePin(String currentPin) async {
    final ok = await verifyPin(currentPin);
    if (!ok) return false;

    await _storage.delete(key: _keyPinHash);
    await _storage.delete(key: _keyBiometrics);
    await _clearFailedAttempts();
    _isPinSet = false;
    _isBiometricsEnabled = false;
    _isAppLocked = false;
    notifyListeners();
    return true;
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    _isBiometricsEnabled = enabled;
    await _storage.write(
      key: _keyBiometrics,
      value: enabled ? 'true' : 'false',
    );
    notifyListeners();
  }

  Future<void> setAutoLockSeconds(int seconds) async {
    _autoLockSeconds = seconds;
    await _storage.write(key: _keyAutoLock, value: seconds.toString());
    notifyListeners();
  }

  Future<bool> authenticateWithBiometrics() async {
    if (!_isBiometricsEnabled || !_isBiometricsAvailable) return false;

    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Подтвердите личность для входа в приложение',
        authMessages: const [
          AndroidAuthMessages(
            signInTitle: 'Аутентификация требуется',
            cancelButton: 'Отмена',
          ),
          IOSAuthMessages(
            cancelButton: 'Отмена',
          ),
        ],
      );

      if (authenticated) {
        await _clearFailedAttempts();
        _isAppLocked = false;
        _errorMessage = null;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Ошибка биометрии: $e';
      notifyListeners();
      return false;
    }
  }

  void lockNow() {
    if (_isPinSet) {
      _isAppLocked = true;
      notifyListeners();
    }
  }

  void unlock() {
    _isAppLocked = false;
    notifyListeners();
  }

  Future<void> _clearFailedAttempts() async {
    _failedAttempts = 0;
    _lockedUntil = null;
    await _storage.delete(key: _keyFailedAttempts);
    await _storage.delete(key: _keyLockedUntil);
  }

  // -------------------------------------------------------------
  // SESSIONS MANAGEMENT
  // -------------------------------------------------------------
  Future<void> loadSessions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sessions = await _repository.getSessions();
    } catch (_) {
      _sessions = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> revokeSession(String id) async {
    try {
      await _repository.revokeSession(id);
      _sessions.removeWhere((s) => s.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> logoutAll() async {
    try {
      await _repository.logoutAll();
      _sessions.clear();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        newPasswordConfirmation: newPasswordConfirmation,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e is ApiException ? e.message : e.toString();
      notifyListeners();
      return false;
    }
  }
}
