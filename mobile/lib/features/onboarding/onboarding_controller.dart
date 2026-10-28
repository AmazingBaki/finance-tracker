import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingController extends ChangeNotifier {
  static const _completedKey = 'onboarding_v1_completed';

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  bool _isCompleted = false;
  bool get isCompleted => _isCompleted;

  Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    _isCompleted = preferences.getBool(_completedKey) ?? false;
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> complete() async {
    if (_isCompleted) return;
    _isCompleted = true;
    notifyListeners();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_completedKey, true);
  }
}
