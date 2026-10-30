import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:finance_tracker_mobile/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Transaction Full CRUD E2E Test', () {
    testWidgets('Create, Read, Update, Delete Transaction', (tester) async {
      // 1. Запуск приложения
      app.main();

      // Ждем инициализации
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Если мы на экране WelcomeScreen, значит сессии нет. Пробуем войти.
      final welcomeText = find.text('Твои Деньги,\nТвоё Будущее');
      if (welcomeText.evaluate().isNotEmpty) {
        // Нажимаем кнопку "Войти"
        final loginButton = find.text('Войти');
        expect(loginButton, findsOneWidget);
        await tester.tap(loginButton);
        await tester.pumpAndSettle();

        // Находим поля по hint
        final emailField = find.widgetWithText(TextFormField, 'name@example.com');
        final passwordField = find.widgetWithText(TextFormField, 'Ваш пароль');

        // Вводим тестовые данные
        await tester.enterText(emailField, 'api-test@example.com');
        await tester.enterText(passwordField, 'secret123');
        await tester.pump();

        // Отправляем форму
        final submitButton = find.widgetWithText(FilledButton, 'Log in');
        if (submitButton.evaluate().isNotEmpty) {
           await tester.tap(submitButton);
        } else {
           await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
        }

        // Ждем выполнения сетевых запросов
        await tester.pumpAndSettle(const Duration(seconds: 5));
      }

      // Убеждаемся, что мы на главном экране (ищем кнопку "Расход")
      expect(find.text('Расход'), findsWidgets);

      // --- CREATE (Создание расхода) ---
      // Нажимаем на "Расход" (виджет _QuickActionButton)
      final expenseQuickAction = find.text('Расход').first;
      await tester.tap(expenseQuickAction);
      await tester.pumpAndSettle();

      // Мы должны быть на экране "Новый расход"
      expect(find.text('Новый расход'), findsOneWidget);

      // Вводим сумму (первый TextFormField без label)
      final amountField = find.descendant(
        of: find.byType(TextFormField),
        matching: find.byWidgetPredicate((w) => w is TextFormField && w.decoration?.hintText == '0'),
      );
      await tester.enterText(amountField, '999');

      // Вводим заметку
      final noteField = find.widgetWithText(TextFormField, 'Продукты, обед, такси...');
      await tester.enterText(noteField, 'E2E Test Note');
      await tester.pump();

      // Нажимаем "Добавить расход"
      final saveButton = find.widgetWithText(FilledButton, 'Добавить расход');
      await tester.scrollUntilVisible(saveButton, 100);
      await tester.tap(saveButton);

      // Ждем сохранения и возврата на Home
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // --- READ (Проверка в списке операций) ---
      // Переходим на вкладку "Операции" (через нижнюю навигацию)
      final operationsTab = find.text('Операции');
      await tester.tap(operationsTab);
      await tester.pumpAndSettle();

      expect(find.text('История операций'), findsOneWidget);

      // Ищем нашу созданную транзакцию
      final createdTx = find.text('E2E Test Note');
      await tester.scrollUntilVisible(createdTx, 200, scrollable: find.byType(Scrollable).first);
      expect(createdTx, findsOneWidget);

      // --- UPDATE (Редактирование) ---
      // Нажимаем на нее
      await tester.tap(createdTx);
      await tester.pumpAndSettle();

      expect(find.text('Редактирование'), findsOneWidget);

      // Изменяем сумму и заметку
      await tester.enterText(amountField, '888');
      await tester.enterText(noteField, 'E2E Test Note Edited');
      await tester.pump();

      // Нажимаем "Сохранить изменения"
      final updateButton = find.widgetWithText(FilledButton, 'Сохранить изменения');
      await tester.scrollUntilVisible(updateButton, 100);
      await tester.tap(updateButton);
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Убеждаемся, что изменения применились
      final updatedTx = find.text('E2E Test Note Edited');
      expect(updatedTx, findsOneWidget);

      // --- DELETE (Удаление) ---
      // Нажимаем на меню 3 точек (PopupMenuButton) рядом с транзакцией
      final popupMenuIcon = find.descendant(
        of: find.ancestor(of: updatedTx, matching: find.byType(ListTile)),
        matching: find.byIcon(Icons.more_vert_rounded), // fallback if needed
      );

      // Try by type if specific icon fails
      final popupMenu = find.descendant(
        of: find.ancestor(of: updatedTx, matching: find.byType(ListTile)),
        matching: find.byType(PopupMenuButton<String>),
      );

      await tester.tap(popupMenu);
      await tester.pumpAndSettle();

      // Нажимаем "Удалить" в меню
      final deleteMenuItem = find.text('Удалить');
      await tester.tap(deleteMenuItem);
      await tester.pumpAndSettle();

      // Подтверждаем удаление в диалоге
      final confirmDelete = find.widgetWithText(FilledButton, 'Удалить');
      await tester.tap(confirmDelete);
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Убеждаемся, что транзакция пропала
      expect(find.text('E2E Test Note Edited'), findsNothing);
    });
  });
}
