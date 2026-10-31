import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/config/api_config.dart';
import 'core/storage/token_storage.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_repository.dart';
import 'features/budgets/budgets_controller.dart';
import 'features/budgets/budgets_repository.dart';
import 'features/currencies/currencies_controller.dart';
import 'features/currencies/currencies_repository.dart';
import 'features/debts/debts_controller.dart';
import 'features/debts/debts_repository.dart';
import 'features/finance/finance_controller.dart';
import 'features/finance/finance_repository.dart';
import 'features/goals/goals_controller.dart';
import 'features/goals/goals_repository.dart';
import 'features/investments/investments_controller.dart';
import 'features/investments/investments_repository.dart';
import 'features/imports/imports_controller.dart';
import 'features/imports/imports_repository.dart';
import 'features/loans/loans_controller.dart';
import 'features/loans/loans_repository.dart';
import 'features/reports/reports_controller.dart';
import 'features/reports/reports_repository.dart';
import 'features/security/security_controller.dart';
import 'features/security/security_repository.dart';
import 'features/notifications/notifications_controller.dart';
import 'features/notifications/notifications_repository.dart';
import 'features/notifications/push_notification_service.dart';
import 'features/onboarding/onboarding_controller.dart';
import 'features/sync/sync_controller.dart';
import 'features/sync/sync_repository.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru', null);
  Intl.defaultLocale = 'ru_RU';
  await ApiConfig.initialize();

  const tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage);
  final authController = AuthController(
    AuthRepository(apiClient, tokenStorage),
    apiClient,
  );
  final syncController = SyncController(SyncRepository(apiClient));
  final financeController = FinanceController(
    FinanceRepository(apiClient),
    syncController,
  );
  final reportsController = ReportsController(ReportsRepository(apiClient));
  final budgetsController = BudgetsController(BudgetsRepository(apiClient));
  final goalsController = GoalsController(GoalsRepository(apiClient));
  final investmentsController = InvestmentsController(
    InvestmentsRepository(apiClient),
  );
  final debtsController = DebtsController(DebtsRepository(apiClient));
  final loansController = LoansController(LoansRepository(apiClient));
  final currenciesController = CurrenciesController(
    CurrenciesRepository(apiClient),
  );
  final importsController = ImportsController(ImportsRepository(apiClient));
  final securityController = SecurityController(SecurityRepository(apiClient));
  final notificationsRepository = NotificationsRepository(apiClient);
  final notificationsController = NotificationsController(
    notificationsRepository,
  );
  final pushNotificationService = PushNotificationService(
    notificationsRepository,
  );

  final themeController = ThemeController();
  final onboardingController = OnboardingController();
  await themeController.initialize();
  await onboardingController.initialize();

  await authController.initialize();
  await securityController.initialize();

  if (authController.isAuthenticated && !onboardingController.isCompleted) {
    await onboardingController.complete();
  }

  var wasAuthenticated = authController.isAuthenticated;
  authController.addListener(() {
    final isAuthenticated = authController.isAuthenticated;
    if (isAuthenticated && !wasAuthenticated) {
      unawaited(syncController.initialize());
      unawaited(
        pushNotificationService.initialize(
          onNotificationReceived: notificationsController.load,
        ),
      );
    } else if (!isAuthenticated && wasAuthenticated) {
      financeController.clear();
      unawaited(syncController.clearLocalData());
      unawaited(pushNotificationService.shutdown());
    }
    wasAuthenticated = isAuthenticated;
  });

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider.value(value: authController),
        ChangeNotifierProvider.value(value: financeController),
        ChangeNotifierProvider.value(value: reportsController),
        ChangeNotifierProvider.value(value: budgetsController),
        ChangeNotifierProvider.value(value: goalsController),
        ChangeNotifierProvider.value(value: investmentsController),
        ChangeNotifierProvider.value(value: debtsController),
        ChangeNotifierProvider.value(value: loansController),
        ChangeNotifierProvider.value(value: currenciesController),
        ChangeNotifierProvider.value(value: importsController),
        ChangeNotifierProvider.value(value: syncController),
        ChangeNotifierProvider.value(value: securityController),
        ChangeNotifierProvider.value(value: notificationsController),
        ChangeNotifierProvider.value(value: themeController),
        ChangeNotifierProvider.value(value: onboardingController),
      ],
      child: const FinanceTrackerApp(),
    ),
  );

  if (authController.isAuthenticated) {
    unawaited(syncController.initialize());
    unawaited(
      pushNotificationService.initialize(
        onNotificationReceived: notificationsController.load,
      ),
    );
  }
}
