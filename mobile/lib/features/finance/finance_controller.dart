import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_exception.dart';
import '../../core/database/app_database.dart';
import '../../models/account.dart';
import '../../models/category.dart' as finance_model;
import '../../models/currency.dart';
import '../../models/finance_transaction.dart';
import '../sync/sync_controller.dart';
import 'finance_repository.dart';

class FinanceController extends ChangeNotifier {
  FinanceController(
    this._repository,
    this._syncController, [
    AppDatabase? database,
  ]) : _database = database ?? AppDatabase.instance;

  final FinanceRepository _repository;
  final SyncController _syncController;
  final AppDatabase _database;

  List<Account> accounts = [];
  List<FinanceTransaction> transactions = [];
  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasMoreTransactions = true;
  int _transactionPage = 1;
  bool isOfflineData = false;
  String? errorMessage;

  Future<void> loadDashboard() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    List<Account> remoteAccounts = [];
    List<FinanceTransaction> remoteTransactions = [];
    bool remoteSuccess = false;

    try {
      final results = await Future.wait([
        _repository.getAccounts(),
        _repository.getTransactions(),
      ]);
      remoteAccounts = results[0] as List<Account>;
      remoteTransactions = results[1] as List<FinanceTransaction>;
      remoteSuccess = true;
      isOfflineData = false;
      _syncController.synchronize();
    } catch (_) {
      remoteSuccess = false;
      isOfflineData = true;
    }

    // Always load local accounts from SQLite database
    final localRows = await _database.getLocalAccounts();
    final localAccounts = localRows.map(_accountFromLocalRow).toList();

    if (remoteSuccess) {
      // Find accounts created offline that haven't been synced to server yet
      final pendingQueue = await _database.getPendingMutations();
      final pendingAccountIds = pendingQueue
          .where(
            (item) =>
                item['entity_type'] == 'account' && item['action'] == 'create',
          )
          .map((item) => item['entity_id'] as String)
          .toSet();

      final remoteIds = remoteAccounts.map((a) => a.id).toSet();

      // Clean up local accounts that are not on the server AND not pending creation
      for (final local in localAccounts) {
        if (!remoteIds.contains(local.id) &&
            !pendingAccountIds.contains(local.id)) {
          await _database.deleteLocalAccount(local.id);
        }
      }

      // Merge remote accounts with pending offline accounts
      final accMap = <String, Account>{};
      for (final r in remoteAccounts) {
        accMap[r.id] = r;
      }
      for (final l in localAccounts) {
        if (pendingAccountIds.contains(l.id)) {
          accMap[l.id] = l;
        }
      }
      accounts = accMap.values.toList();

      // Update local SQLite cache
      final accData = remoteAccounts
          .map(
            (a) => {
              'id': a.id,
              'name': a.name,
              'type': a.type,
              'currency_id': a.currency.id,
              'currency_code': a.currency.code,
              'currency_symbol': a.currency.symbol,
              'initial_balance': a.initialBalance,
              'current_balance': a.currentBalance,
              'current_balance_in_base': a.currentBalanceInBase,
              'exchange_rate_to_base': a.exchangeRateToBase,
              'is_archived': a.isArchived,
              'include_in_total': a.includeInTotal,
            },
          )
          .toList();
      await _database.mergeAccounts(accData);

      transactions = remoteTransactions;
    } else {
      // If remote fetch failed or offline, rely on local SQLite data
      accounts = localAccounts;
      transactions = await _readLocalTransactions();
    }

    isLoading = false;
    notifyListeners();
  }

  static const List<Currency> defaultCurrencies = [
    Currency(id: 'kgs', code: 'KGS', name: 'Кыргызский сом', symbol: 'сом'),
    Currency(id: 'usd', code: 'USD', name: 'Доллар США', symbol: '\$'),
    Currency(id: 'eur', code: 'EUR', name: 'Евро', symbol: '€'),
    Currency(id: 'rub', code: 'RUB', name: 'Российский рубль', symbol: '₽'),
    Currency(id: 'kzt', code: 'KZT', name: 'Казахстанский тенге', symbol: '₸'),
  ];

  Future<List<Currency>> getCurrencies() async {
    final Map<String, Currency> currencies = {};
    for (final c in defaultCurrencies) {
      currencies[c.id] = c;
    }

    try {
      final list = await _repository.getCurrencies();
      for (final c in list) {
        currencies[c.id] = c;
      }
    } catch (_) {
      try {
        final localAccounts = await _database.getLocalAccounts();
        for (final row in localAccounts) {
          final id = row['currency_id'].toString();
          currencies[id] = Currency(
            id: id,
            code: row['currency_code'].toString(),
            name: row['currency_code'].toString(),
            symbol: row['currency_symbol'].toString(),
          );
        }
      } catch (_) {}
    }
    return currencies.values.toList();
  }

  Future<List<finance_model.Category>> getCategories(String type) async {
    try {
      return await _repository.getCategories(type);
    } on ApiException catch (error) {
      if (!error.isConnectionError) rethrow;
      final rows = await _database.getLocalCategories(type);
      return rows
          .map(
            (row) => finance_model.Category(
              id: row['id'].toString(),
              name: row['name'].toString(),
              type: row['type'].toString(),
              icon: row['icon']?.toString(),
              color: row['color']?.toString(),
            ),
          )
          .toList();
    }
  }

  Future<finance_model.Category> createCategory({
    required String name,
    required String type,
    String? icon,
    String? color,
  }) async {
    final cat = await _repository.createCategory(
      name: name,
      type: type,
      icon: icon,
      color: color,
    );
    notifyListeners();
    return cat;
  }

  Future<finance_model.Category> updateCategory(
    String id, {
    String? name,
    String? type,
    String? icon,
    String? color,
  }) async {
    final cat = await _repository.updateCategory(
      id,
      name: name,
      type: type,
      icon: icon,
      color: color,
    );
    notifyListeners();
    return cat;
  }

  Future<void> deleteCategory(String id) async {
    await _repository.deleteCategory(id);
    notifyListeners();
  }

  Future<void> loadTransactions({
    String? type,
    String? accountId,
    DateTime? from,
    DateTime? to,
    String? search,
    bool isRefresh = true,
  }) async {
    if (isRefresh) {
      _transactionPage = 1;
      hasMoreTransactions = true;
      isLoading = true;
      errorMessage = null;
      notifyListeners();
    } else {
      if (!hasMoreTransactions || isLoadingMore) return;
      isLoadingMore = true;
      notifyListeners();
    }

    try {
      final items = await _repository.getTransactions(
        type: type,
        accountId: accountId,
        from: from,
        to: to,
        search: search,
        page: _transactionPage,
        perPage: 30,
      );
      if (items.length < 30) {
        hasMoreTransactions = false;
      }
      if (isRefresh) {
        transactions = items;
      } else {
        transactions = [...transactions, ...items];
      }
      _transactionPage++;
      isOfflineData = false;
    } catch (error) {
      if (isRefresh) {
        await _loadOfflineTransactions(accountId: accountId);
        isOfflineData = true;
      }
    } finally {
      isLoading = false;
      isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<List<FinanceTransaction>> getCategoryTransactions({
    required String categoryId,
    required String type,
    required DateTime from,
    required DateTime to,
  }) {
    return _repository.getTransactions(
      categoryId: categoryId,
      type: type,
      from: from,
      to: to,
      fetchAllPages: true,
    );
  }

  Future<List<FinanceTransaction>> getTransactionsForPeriod({
    required DateTime from,
    required DateTime to,
  }) {
    return _repository.getTransactions(from: from, to: to, fetchAllPages: true);
  }

  Future<void> createAccount({
    required String name,
    required String type,
    required String currencyId,
    required String initialBalance,
    Currency? currency,
  }) async {
    try {
      await _repository.createAccount(
        name: name,
        type: type,
        currencyId: currencyId,
        initialBalance: initialBalance,
      );
      await loadDashboard();
    } catch (error) {
      final targetCurrency =
          currency ??
          defaultCurrencies.firstWhere(
            (c) => c.id == currencyId || c.code == currencyId,
            orElse: () => defaultCurrencies.first,
          );

      final accountId = const Uuid().v4();
      await _syncController.recordOfflineAccountCreate({
        'id': accountId,
        'name': name,
        'type': type,
        'currency_id': targetCurrency.id,
        'currency_code': targetCurrency.code,
        'currency_symbol': targetCurrency.symbol,
        'initial_balance': initialBalance,
      });
      await _loadOfflineDashboard();
      isOfflineData = true;
      notifyListeners();
    }
  }

  Future<void> updateAccount({
    required String id,
    required String name,
    required String type,
    String? initialBalance,
    bool? isArchived,
  }) async {
    try {
      await _repository.updateAccount(
        id: id,
        name: name,
        type: type,
        initialBalance: initialBalance,
        isArchived: isArchived,
      );
      await loadDashboard();
    } on ApiException catch (error) {
      if (!error.isConnectionError) rethrow;
      final current = accounts.where((item) => item.id == id).firstOrNull;
      if (current == null) rethrow;
      final newInitialBalance = initialBalance == null
          ? current.initialBalance
          : double.parse(initialBalance);
      final newCurrentBalance =
          current.currentBalance + newInitialBalance - current.initialBalance;
      final newCurrentBalanceInBase =
          newCurrentBalance * current.exchangeRateToBase;
      await _syncController.recordOfflineAccountUpdate(id, {
        'name': name,
        'type': type,
        'currency_id': current.currency.id,
        'currency_code': current.currency.code,
        'currency_symbol': current.currency.symbol,
        'initial_balance': newInitialBalance,
        'current_balance': newCurrentBalance,
        'current_balance_in_base': newCurrentBalanceInBase,
        'exchange_rate_to_base': current.exchangeRateToBase,
        'is_archived': isArchived ?? current.isArchived,
        'include_in_total': current.includeInTotal,
        'color': current.color,
        'icon': current.icon,
      });
      await _loadOfflineDashboard();
      isOfflineData = true;
      notifyListeners();
    }
  }

  Future<void> deleteAccount(String id, {bool cascade = true}) async {
    accounts.removeWhere((item) => item.id == id);
    transactions.removeWhere((item) => item.account.id == id);
    await _database.deleteLocalAccount(id);
    await _database.deleteLocalTransactionsForAccount(id);
    notifyListeners();

    try {
      await _repository.deleteAccount(id, cascade: cascade);
      await loadDashboard();
    } on ApiException catch (error) {
      if (error.statusCode == 404 ||
          error.type == ApiErrorType.notFound ||
          error.message.contains('No query results for model')) {
        // Already gone on server
        return;
      }
      if (!error.isConnectionError) {
        // The optimistic removal must be rolled back when the server rejects
        // the delete, otherwise the account disappears from the UI while it
        // still exists on the server.
        await loadDashboard();
        rethrow;
      }
      await _syncController.recordOfflineAccountDelete(id);
      await _loadOfflineDashboard();
      isOfflineData = true;
      notifyListeners();
    }
  }

  Future<void> migrateAndDeleteAccount({
    required String sourceAccountId,
    required String targetAccountId,
  }) async {
    accounts.removeWhere((item) => item.id == sourceAccountId);
    await _database.deleteLocalAccount(sourceAccountId);
    notifyListeners();

    try {
      await _repository.migrateAccountTransactions(
        sourceAccountId: sourceAccountId,
        targetAccountId: targetAccountId,
      );
      await loadDashboard();
    } on ApiException catch (error) {
      if (!error.isConnectionError) {
        await loadDashboard();
        rethrow;
      }
      await deleteAccount(sourceAccountId, cascade: true);
    }
  }

  Future<void> toggleArchiveAccount(Account account) async {
    try {
      await _repository.archiveAccount(account.id, !account.isArchived);
      await loadDashboard();
    } on ApiException catch (error) {
      if (!error.isConnectionError) rethrow;
      await updateAccount(
        id: account.id,
        name: account.name,
        type: account.type,
        initialBalance: account.initialBalance.toString(),
        isArchived: !account.isArchived,
      );
    }
  }

  Future<Account> getAccount(String id) async {
    try {
      return await _repository.getAccount(id);
    } on ApiException catch (error) {
      final isNotFound =
          error.statusCode == 404 ||
          error.type == ApiErrorType.notFound ||
          error.message.contains('No query results for model');
      if (isNotFound) {
        await _database.deleteLocalAccount(id);
        accounts.removeWhere((item) => item.id == id);
        notifyListeners();
        throw const ApiException(
          'Счёт не найден на сервере (возможно, был удалён).',
          statusCode: 404,
          type: ApiErrorType.notFound,
        );
      }
      if (!error.isConnectionError) rethrow;
      if (accounts.isEmpty) await _loadOfflineDashboard();
      final local = accounts.where((item) => item.id == id).firstOrNull;
      if (local != null) return local;
      final localRows = await _database.getLocalAccounts();
      final fromDb = localRows
          .where((r) => r['id'] == id)
          .map(_accountFromLocalRow)
          .firstOrNull;
      if (fromDb != null) return fromDb;
      rethrow;
    }
  }

  Future<List<FinanceTransaction>> getAccountTransactions(
    String accountId,
  ) async {
    try {
      return await _repository.getTransactions(
        accountId: accountId,
        fetchAllPages: true,
      );
    } on ApiException {
      // Offline-first: if remote request fails (network, 500, 404, timeout),
      // return local cached transactions from SQLite if available.
      final local = await _readLocalTransactions(accountId: accountId);
      if (local.isNotEmpty) {
        return local;
      }
      rethrow;
    }
  }

  Future<List<FinanceTransaction>> getLocalTransactions({
    String? accountId,
  }) async {
    return _readLocalTransactions(accountId: accountId);
  }

  Future<String> saveTransaction({
    String? transactionId,
    required String accountId,
    required String type,
    String? categoryId,
    String? categoryName,
    required String amount,
    required DateTime date,
    String? description,
    String? exchangeRate,
  }) async {
    final id = transactionId ?? const Uuid().v4();
    try {
      await _repository.saveTransaction(
        transactionId: transactionId,
        clientTransactionId: id,
        accountId: accountId,
        categoryId: categoryId,
        categoryName: categoryName,
        type: type,
        amount: amount,
        date: date,
        description: description,
        exchangeRate: exchangeRate,
      );
      await loadDashboard();
      return id;
    } on ApiException catch (error) {
      if (!error.isConnectionError) rethrow;
      final current = transactions.where((item) => item.id == id).firstOrNull;
      final payload = <String, dynamic>{
        'id': id,
        'account_id': accountId,
        'category_id': categoryId,
        'category_name': categoryName ?? current?.category?.name,
        'type': type,
        'amount': amount,
        'exchange_rate': exchangeRate,
        'amount_in_base_currency': exchangeRate == null
            ? null
            : double.parse(amount) * double.parse(exchangeRate),
        'transaction_date': date.toIso8601String(),
        'description': description?.trim().isEmpty == true ? null : description,
        'transfer_id': current?.transferId,
        'created_at': DateTime.now().toIso8601String(),
      };
      if (transactionId == null) {
        await _syncController.recordOfflineTransactionCreate(payload);
      } else {
        await _syncController.recordOfflineTransactionUpdate(id, payload);
      }
      await _loadOfflineDashboard();
      isOfflineData = true;
      notifyListeners();
      return id;
    }
  }

  Future<TransactionAttachment> uploadTransactionAttachment({
    required String transactionId,
    required String filePath,
    required String fileName,
  }) {
    return _repository.uploadTransactionAttachment(
      transactionId: transactionId,
      filePath: filePath,
      fileName: fileName,
    );
  }

  Future<void> deleteTransactionAttachment(String id) {
    return _repository.deleteTransactionAttachment(id);
  }

  Future<void> deleteTransaction(String id) async {
    transactions.removeWhere((item) => item.id == id);
    notifyListeners();

    try {
      await _repository.deleteTransaction(id);
      await loadDashboard();
    } on ApiException catch (error) {
      if (!error.isConnectionError) rethrow;
      await _syncController.recordOfflineTransactionDelete(id);
      await _loadOfflineDashboard();
      isOfflineData = true;
      notifyListeners();
    }
  }

  Future<void> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required String sourceAmount,
    required String destinationAmount,
    required DateTime date,
    String? description,
  }) async {
    await _repository.createTransfer(
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      sourceAmount: sourceAmount,
      destinationAmount: destinationAmount,
      date: date,
      description: description,
    );
    await loadDashboard();
  }

  Future<void> updateTransfer({
    required String id,
    required String fromAccountId,
    required String toAccountId,
    required String sourceAmount,
    required String destinationAmount,
    required DateTime date,
    String? description,
  }) async {
    await _repository.updateTransfer(
      id: id,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      sourceAmount: sourceAmount,
      destinationAmount: destinationAmount,
      date: date,
      description: description,
    );
    await loadDashboard();
  }

  Future<void> deleteTransfer(String id) async {
    transactions.removeWhere(
      (item) => item.transferId == id || item.transfer?.id == id,
    );
    notifyListeners();
    await _repository.deleteTransfer(id);
    await loadDashboard();
  }

  Future<void> _loadOfflineDashboard() async {
    final rows = await _database.getLocalAccounts();
    accounts = rows.map(_accountFromLocalRow).toList();
    transactions = await _readLocalTransactions();
  }

  Future<void> _loadOfflineTransactions({String? accountId}) async {
    if (accounts.isEmpty) {
      final rows = await _database.getLocalAccounts();
      accounts = rows.map(_accountFromLocalRow).toList();
    }
    transactions = await _readLocalTransactions(accountId: accountId);
  }

  Future<List<FinanceTransaction>> _readLocalTransactions({
    String? accountId,
  }) async {
    final rows = await _database.getLocalTransactions(accountId: accountId);
    final categories = <String, finance_model.Category>{};
    for (final type in ['expense', 'income']) {
      for (final row in await _database.getLocalCategories(type)) {
        final category = finance_model.Category(
          id: row['id'].toString(),
          name: row['name'].toString(),
          type: row['type'].toString(),
        );
        categories[category.id] = category;
      }
    }

    final accountsById = {for (final account in accounts) account.id: account};
    final result = <FinanceTransaction>[];
    for (final row in rows) {
      final account = accountsById[row['account_id'].toString()];
      if (account == null) continue;
      final categoryId = row['category_id']?.toString();
      var category = categoryId == null ? null : categories[categoryId];
      final cachedCategoryName = row['category_name']?.toString();
      if (category == null &&
          categoryId != null &&
          cachedCategoryName != null &&
          cachedCategoryName.isNotEmpty) {
        category = finance_model.Category(
          id: categoryId,
          name: cachedCategoryName,
          type: row['type'].toString(),
        );
      }
      result.add(
        FinanceTransaction(
          id: row['id'].toString(),
          type: row['type'].toString(),
          amount: _asDouble(row['amount']),
          transactionDate: DateTime.parse(row['transaction_date'].toString()),
          account: account,
          category: category,
          description: row['description']?.toString(),
          transferId: row['transfer_id']?.toString(),
          exchangeRate: _asNullableDouble(row['exchange_rate']),
          amountInBaseCurrency: _asNullableDouble(
            row['amount_in_base_currency'],
          ),
        ),
      );
    }
    return result;
  }

  Account _accountFromLocalRow(Map<String, dynamic> row) {
    final currencyCode = row['currency_code'].toString();
    return Account(
      id: row['id'].toString(),
      name: row['name'].toString(),
      type: row['type'].toString(),
      initialBalance: _asDouble(row['initial_balance']),
      currentBalance: _asDouble(row['current_balance']),
      currentBalanceInBase: _asDouble(
        row['current_balance_in_base'] ?? row['current_balance'],
      ),
      exchangeRateToBase: _asDouble(row['exchange_rate_to_base'] ?? 1),
      currency: Currency(
        id: row['currency_id'].toString(),
        code: currencyCode,
        name: currencyCode,
        symbol: row['currency_symbol'].toString(),
      ),
      isArchived: row['is_archived'] == 1,
      includeInTotal: row['include_in_total'] == 1,
      color: row['color']?.toString(),
      icon: row['icon']?.toString(),
    );
  }

  double _asDouble(dynamic value) =>
      value is num ? value.toDouble() : double.parse(value.toString());

  double? _asNullableDouble(dynamic value) =>
      value == null ? null : _asDouble(value);

  void clear() {
    accounts = [];
    transactions = [];
    isOfflineData = false;
    errorMessage = null;
    notifyListeners();
  }
}
