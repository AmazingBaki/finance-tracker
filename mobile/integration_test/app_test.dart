import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:finance_tracker_mobile/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-End App Test', () {
    testWidgets('Пользователь может войти, проверить баланс и выйти', (tester) async {
      // Запускаем приложение
      app.main();

      // Даем время на инициализацию провайдеров, Dio и загрузку из SharedPreferences
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Если мы на экране WelcomeScreen, значит сессии нет. Пробуем войти.
      final welcomeText = find.text('Твои Деньги,\nТвоё Будущее');
      if (welcomeText.evaluate().isNotEmpty) {
        // Нажимаем кнопку "Войти"
        final loginButton = find.text('Войти');
        expect(loginButton, findsOneWidget);
        await tester.tap(loginButton);
        await tester.pumpAndSettle();

        // Проверяем, что попали на экран логина
        expect(find.text('Вход в аккаунт'), findsOneWidget);

        // Находим поля по label (hint)
        final emailField = find.widgetWithText(TextFormField, 'api-test@example.com');
        final passwordField = find.widgetWithText(TextFormField, 'secret123');

        expect(emailField, findsOneWidget);
        expect(passwordField, findsOneWidget);

        // Вводим тестовые данные (замените на реальные тестовые креды)
        await tester.enterText(emailField, 'api-test@example.com');
        await tester.enterText(passwordField, 'secret123');
        await tester.pump();

        // Отправляем форму (ищем кнопку логина - в новом дизайне текст "Войти" внутри FilledButton)
        final submitButton = find.widgetWithText(FilledButton, 'Войти');
        await tester.tap(submitButton);

        // Ждем выполнения сетевых запросов
        await tester.pumpAndSettle(const Duration(seconds: 5));
      }

      // Проверяем, что оказались на главном экране (Home)
      // Ищем текст "Мои финансы" или "Общий баланс"
      expect(find.text('Мои финансы'), findsWidgets);

      // Открываем профиль
      final profileTab = find.text('Профиль');
      expect(profileTab, findsOneWidget);
      await tester.tap(profileTab);
      await tester.pumpAndSettle();

      // Проверяем, что оказались в профиле
      expect(find.text('ФИНАНСЫ И ИНСТРУМЕНТЫ'), findsOneWidget);

      // Ищем кнопку выхода
      final logoutButton = find.text('Выйти из аккаунта');
      // Scroll until the logout button is visible
      await tester.scrollUntilVisible(
        logoutButton,
        150.0,
        scrollable: find.byType(Scrollable).last,
      );
      expect(logoutButton, findsOneWidget);
      await tester.tap(logoutButton);
      await tester.pumpAndSettle();

      // Подтверждаем выход в диалоговом окне
      final confirmLogoutButton = find.widgetWithText(FilledButton, 'Выйти');
      expect(confirmLogoutButton, findsOneWidget);
      await tester.tap(confirmLogoutButton);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Проверяем, что вернулись на экран входа (или приветствия)
      final welcomeScreenOrLogin = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data == 'Твои Деньги,\nТвоё Будущее' || widget.data == 'Вход в аккаунт')
      );
      expect(welcomeScreenOrLogin, findsWidgets);
    });
  });
}
