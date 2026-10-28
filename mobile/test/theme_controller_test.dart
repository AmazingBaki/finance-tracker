import 'package:finance_tracker_mobile/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeController', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'defaults to ThemeMode.system when no saved preference exists',
      () async {
        final controller = ThemeController();
        expect(controller.themeMode, equals(ThemeMode.system));
        await controller.initialize();
        expect(controller.themeMode, equals(ThemeMode.system));
        expect(controller.isInitialized, isTrue);
      },
    );

    test('restores ThemeMode.light from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'light'});
      final controller = ThemeController();
      await controller.initialize();
      expect(controller.themeMode, equals(ThemeMode.light));
    });

    test('restores ThemeMode.dark from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
      final controller = ThemeController();
      await controller.initialize();
      expect(controller.themeMode, equals(ThemeMode.dark));
    });

    test('setThemeMode updates state and persists preference', () async {
      final controller = ThemeController();
      await controller.initialize();

      var notified = false;
      controller.addListener(() => notified = true);

      await controller.setThemeMode(ThemeMode.dark);
      expect(controller.themeMode, equals(ThemeMode.dark));
      expect(notified, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_theme_mode'), equals('dark'));

      await controller.setThemeMode(ThemeMode.light);
      expect(controller.themeMode, equals(ThemeMode.light));
      expect(prefs.getString('app_theme_mode'), equals('light'));
    });
  });
}
