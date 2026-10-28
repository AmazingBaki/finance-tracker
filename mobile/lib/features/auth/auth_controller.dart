import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api/api_client.dart';
import '../../models/user.dart';
import 'auth_repository.dart';

enum AuthStatus { loading, authenticated, unauthenticated }

class AuthController extends ChangeNotifier {
  AuthController(this._repository, ApiClient apiClient) {
    _unauthorizedSubscription = apiClient.unauthorized.listen((_) {
      user = null;
      status = AuthStatus.unauthenticated;
      notifyListeners();
    });
  }

  final AuthRepository _repository;
  late final StreamSubscription<void> _unauthorizedSubscription;

  AuthStatus status = AuthStatus.loading;
  bool get isAuthenticated => status == AuthStatus.authenticated;
  User? user;
  bool isSubmitting = false;
  String? errorMessage;

  Future<void> initialize() async {
    if (!await _repository.hasSession()) {
      status = AuthStatus.unauthenticated;
      return;
    }

    try {
      user = await _repository.me();
      status = AuthStatus.authenticated;
    } catch (_) {
      status = AuthStatus.unauthenticated;
    }
  }

  Future<bool> login(String email, String password) async {
    return _submit(() => _repository.login(email: email, password: password));
  }

  Future<bool> register(String name, String email, String password) async {
    return _submit(
      () => _repository.register(name: name, email: email, password: password),
    );
  }

  Future<bool> forgotPassword(String email) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repository.forgotPassword(email);
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _repository.resetPassword(
        email: email,
        code: code,
        password: password,
      );
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> _submit(Future<User> Function() action) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      user = await action();
      status = AuthStatus.authenticated;
      return true;
    } catch (error) {
      errorMessage = error.toString();
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    user = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  @override
  void dispose() {
    _unauthorizedSubscription.cancel();
    super.dispose();
  }
}
