import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quick_actions/quick_actions.dart';

import 'features/auth/auth_controller.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/auth/reset_password_screen.dart';
import 'features/auth/welcome_screen.dart';
import 'features/finance/account_detail_screen.dart';
import 'features/finance/account_form_screen.dart';
import 'features/finance/expense_calendar_screen.dart';
import 'features/finance/home_screen.dart';
import 'features/finance/transaction_form_screen.dart';
import 'features/finance/transaction_template.dart';
import 'features/finance/transactions_screen.dart';
import 'features/finance/transfer_form_screen.dart';
import 'features/budgets/budget_detail_screen.dart';
import 'features/budgets/budget_form_screen.dart';
import 'features/budgets/budgets_screen.dart';
import 'features/currencies/currencies_screen.dart';
import 'features/debts/debt_detail_screen.dart';
import 'features/debts/debt_form_screen.dart';
import 'features/debts/debts_screen.dart';
import 'features/goals/goal_detail_screen.dart';
import 'features/goals/goal_form_screen.dart';
import 'features/goals/goals_screen.dart';
import 'features/investments/bond_form_screen.dart';
import 'features/investments/deposit_form_screen.dart';
import 'features/investments/investment_detail_screen.dart';
import 'features/investments/investments_screen.dart';
import 'features/imports/statement_history_screen.dart';
import 'features/imports/statement_import_screen.dart';
import 'features/loans/loan_calculator_screen.dart';
import 'features/loans/loan_detail_screen.dart';
import 'features/loans/loan_form_screen.dart';
import 'features/loans/loans_screen.dart';
import 'features/reports/reports_screen.dart';
import 'features/security/app_lock_screen.dart';
import 'features/security/security_controller.dart';
import 'features/security/security_settings_screen.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/notifications/notification_settings_screen.dart';
import 'features/navigation/main_shell_screen.dart';
import 'features/onboarding/onboarding_controller.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/categories/categories_screen.dart';
import 'core/theme/app_themes.dart';
import 'core/theme/theme_controller.dart';
import 'core/theme/app_tokens.dart';
import 'models/account.dart';
import 'models/budget.dart';
import 'models/debt.dart';
import 'models/financial_goal.dart';
import 'models/investment.dart';
import 'models/loan.dart';
import 'models/finance_transaction.dart';

class FinanceTrackerApp extends StatefulWidget {
  const FinanceTrackerApp({super.key});

  @override
  State<FinanceTrackerApp> createState() => _FinanceTrackerAppState();
}

class _FinanceTrackerAppState extends State<FinanceTrackerApp> {
  GoRouter? _router;
  AuthController? _authController;
  String? _pendingQuickActionRoute;
  bool _quickActionsInitialized = false;

  static const _quickActions = QuickActions();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthController>();
    final onboarding = context.read<OnboardingController>();
    _router ??= _createRouter(auth, onboarding);
    if (!_quickActionsInitialized) {
      _quickActionsInitialized = true;
      _authController = auth..addListener(_openPendingQuickAction);
      _quickActions.initialize(_handleQuickAction);
      _quickActions.setShortcutItems(const [
        ShortcutItem(type: 'new_expense', localizedTitle: 'Новый расход'),
        ShortcutItem(type: 'new_income', localizedTitle: 'Новый доход'),
        ShortcutItem(type: 'new_transfer', localizedTitle: 'Перевод'),
      ]);
    }
  }

  void _handleQuickAction(String actionType) {
    final route = switch (actionType) {
      'new_income' => '/transactions/new/income',
      'new_transfer' => '/transfers/new',
      _ => '/transactions/new/expense',
    };
    if (_authController?.isAuthenticated == true) {
      _router?.push(route);
    } else {
      _pendingQuickActionRoute = route;
      _router?.go('/login');
    }
  }

  void _openPendingQuickAction() {
    final route = _pendingQuickActionRoute;
    if (route == null || _authController?.isAuthenticated != true) return;
    _pendingQuickActionRoute = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _router?.push(route));
  }

  @override
  void dispose() {
    _authController?.removeListener(_openPendingQuickAction);
    _router?.dispose();
    super.dispose();
  }

  GoRouter _createRouter(
    AuthController auth,
    OnboardingController onboarding,
  ) => GoRouter(
    initialLocation: '/home',
    refreshListenable: Listenable.merge([auth, onboarding]),
    redirect: (context, state) {
      final isAuthenticated = auth.status == AuthStatus.authenticated;
      final isOnboarding = state.matchedLocation == '/onboarding';
      final isAuthPage =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (auth.status == AuthStatus.loading || !onboarding.isInitialized) {
        return null;
      }
      if (!isAuthenticated && !onboarding.isCompleted) {
        return isOnboarding ? null : '/onboarding';
      }
      if (isOnboarding && (isAuthenticated || onboarding.isCompleted)) {
        return isAuthenticated ? '/home' : '/login';
      }
      if (!isAuthenticated && !isAuthPage) return '/login';
      if (isAuthenticated && isAuthPage) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) => ResetPasswordScreen(email: state.extra as String? ?? ''),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Бюджет / Home
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ],
          ),
          // Branch 1: Долги и кредиты
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/debts', builder: (_, _) => const DebtsScreen()),
              GoRoute(path: '/loans', builder: (_, _) => const LoansScreen()),
            ],
          ),
          // Branch 2: Активы, инвестиции и цели
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/investments',
                builder: (_, _) => const InvestmentsScreen(),
              ),
              GoRoute(path: '/goals', builder: (_, _) => const GoalsScreen()),
              GoRoute(
                path: '/budgets',
                builder: (_, _) => const BudgetsScreen(),
              ),
            ],
          ),
          // Branch 3: Операции
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (_, _) => const TransactionsScreen(),
              ),
            ],
          ),
          // Branch 4: Профиль
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/categories', builder: (_, _) => const CategoriesScreen()),
      GoRoute(
        path: '/investments/new/deposit',
        builder: (_, _) => const DepositFormScreen(),
      ),
      GoRoute(
        path: '/investments/new/bond',
        builder: (_, _) => const BondFormScreen(),
      ),
      GoRoute(
        path: '/investments/detail',
        builder: (_, state) =>
            InvestmentDetailScreen(investment: state.extra as Investment),
      ),
      GoRoute(
        path: '/accounts/new',
        builder: (_, _) => const AccountFormScreen(),
      ),
      GoRoute(
        path: '/accounts/edit',
        builder: (_, state) =>
            AccountFormScreen(account: state.extra as Account?),
      ),
      GoRoute(
        path: '/accounts/:id',
        builder: (_, state) =>
            AccountDetailScreen(accountId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/transactions/new/:type',
        builder: (_, state) => TransactionFormScreen(
          type: state.pathParameters['type'] ?? 'expense',
          template: state.extra is TransactionTemplate
              ? state.extra as TransactionTemplate
              : null,
        ),
      ),
      GoRoute(
        path: '/transactions/edit',
        builder: (_, state) => TransactionFormScreen(
          transaction: state.extra! as FinanceTransaction,
        ),
      ),
      GoRoute(
        path: '/transfers/new',
        builder: (_, _) => const TransferFormScreen(),
      ),
      GoRoute(
        path: '/transfers/edit',
        builder: (_, state) => TransferFormScreen(
          transaction: state.extra is FinanceTransaction
              ? state.extra as FinanceTransaction
              : null,
          transfer: state.extra is TransferInfo
              ? state.extra as TransferInfo
              : null,
        ),
      ),
      GoRoute(path: '/reports', builder: (_, _) => const ReportsScreen()),
      GoRoute(
        path: '/expense-calendar',
        builder: (_, _) => const ExpenseCalendarScreen(),
      ),
      GoRoute(
        path: '/budgets/new',
        builder: (_, _) => const BudgetFormScreen(),
      ),
      GoRoute(
        path: '/budgets/edit',
        builder: (_, state) => BudgetFormScreen(budget: state.extra as Budget?),
      ),
      GoRoute(
        path: '/budgets/:id',
        builder: (_, state) =>
            BudgetDetailScreen(budgetId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/goals/new', builder: (_, _) => const GoalFormScreen()),
      GoRoute(
        path: '/goals/edit',
        builder: (_, state) =>
            GoalFormScreen(goal: state.extra as FinancialGoal?),
      ),
      GoRoute(
        path: '/goals/:id',
        builder: (_, state) =>
            GoalDetailScreen(goalId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/debts/new', builder: (_, _) => const DebtFormScreen()),
      GoRoute(
        path: '/debts/edit',
        builder: (_, state) => DebtFormScreen(debt: state.extra as Debt?),
      ),
      GoRoute(
        path: '/debts/:id',
        builder: (_, state) =>
            DebtDetailScreen(debtId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/loans/calculator',
        builder: (_, _) => const LoanCalculatorScreen(),
      ),
      GoRoute(
        path: '/loans/new',
        builder: (_, state) =>
            LoanFormScreen(initialData: state.extra as Map<String, dynamic>?),
      ),
      GoRoute(
        path: '/loans/:id/edit',
        builder: (_, state) => LoanFormScreen(loan: state.extra as Loan?),
      ),
      GoRoute(
        path: '/loans/:id',
        builder: (_, state) =>
            LoanDetailScreen(loanId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/currencies', builder: (_, _) => const CurrenciesScreen()),
      GoRoute(
        path: '/imports',
        builder: (_, state) =>
            StatementImportScreen(initialAccountId: state.extra as String?),
      ),
      GoRoute(
        path: '/imports/history',
        builder: (_, _) => const StatementHistoryScreen(),
      ),
      GoRoute(
        path: '/security',
        builder: (_, _) => const SecuritySettingsScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/notifications/settings',
        builder: (_, _) => const NotificationSettingsScreen(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final themeCtrl = context.watch<ThemeController>();

    return MaterialApp.router(
      title: 'Мои финансы',
      debugShowCheckedModeBanner: false,
      routerConfig: _router!,
      theme: AppThemes.lightTheme,
      darkTheme: AppThemes.darkTheme,
      themeMode: themeCtrl.themeMode,
      themeAnimationDuration: AppMotion.slow,
      themeAnimationCurve: AppMotion.standard,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ru', 'RU'),
      ],
      locale: const Locale('ru', 'RU'),
      builder: (context, child) {
        final security = context.watch<SecurityController>();
        final auth = context.watch<AuthController>();

        if (auth.isAuthenticated && security.isAppLocked) {
          return const AppLockScreen();
        }
        return child ?? const SizedBox();
      },
    );
  }
}
