import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/api/api_client.dart';
import '../../core/database/app_database.dart';
import '../../models/user.dart';
import 'auth_repository.dart';

enum AuthStatus { loading, authenticated, unauthenticated }

class AuthController extends ChangeNotifier {
  AuthController(this._repository, ApiClient apiClient) {
    _unauthorizedSubscription = apiClient.unauthorized.listen((_) async {
      try {
        await AppDatabase.instance.clearAll();
      } catch (_) {}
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
  GoogleSignIn? _initializedGoogleSignIn;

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

  Future<bool> signInWithGoogle({GoogleSignIn? customGoogleSignIn}) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final googleSignIn = customGoogleSignIn ?? GoogleSignIn.instance;

      if (!identical(_initializedGoogleSignIn, googleSignIn)) {
        await googleSignIn.initialize(
          serverClientId: '104473444092-5hqu4o63arq918hssc1nqnci2l6mrnqc.apps.googleusercontent.com',
        );
        _initializedGoogleSignIn = googleSignIn;
      }

      try {
        await googleSignIn.signOut();
      } catch (_) {}

      final account = await googleSignIn.authenticate(
        scopeHint: const ['email', 'profile'],
      );

      final googleAuth = account.authentication;
      final idToken = googleAuth.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw Exception('Не удалось получить токен авторизации Google');
      }

      user = await _repository.loginWithGoogle(
        idToken: idToken,
        serverAuthCode: null,
        email: account.email,
        name: account.displayName,
        googleId: account.id,
      );
      status = AuthStatus.authenticated;
      return true;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return false;
      }
      errorMessage = error.toString();
      return false;
    } catch (error) {
      errorMessage = error.toString();
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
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
    try {
      await _initializedGoogleSignIn?.signOut();
    } catch (_) {}
    try {
      await _repository.logout();
    } catch (_) {}
    try {
      await AppDatabase.instance.clearAll();
    } catch (_) {}
    user = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> exportData() async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      return await _repository.exportData();
    } catch (e) {
      errorMessage = e.toString();
      return null;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteAccount({String? password, String? confirmation}) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteAccount(
        password: password,
        confirmation: confirmation,
      );
      try {
        await _initializedGoogleSignIn?.signOut();
      } catch (_) {}
      user = null;
      status = AuthStatus.unauthenticated;
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _unauthorizedSubscription.cancel();
    super.dispose();
  }
}
