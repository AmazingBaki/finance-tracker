import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/database/app_database.dart';
import '../../models/account.dart';
import '../../models/category.dart';
import '../../models/currency.dart';
import '../../models/finance_transaction.dart';

class FinanceRepository {
  FinanceRepository(this._apiClient, [AppDatabase? database])
    : _database = database ?? AppDatabase.instance;

  final ApiClient _apiClient;
  final AppDatabase _database;

  Future<List<Account>> getAccounts() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/accounts',
      );
      final accounts = _list(response.data!['data'], Account.fromJson);

      // Cache to local SQLite for offline access
      try {
        final accountsJson = (response.data!['data'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (accountsJson != null) {
          await _database.mergeAccounts(accountsJson);
        }
      } catch (_) {}

      return accounts;
    } on DioException catch (error) {
      // Offline fallback: load from local SQLite
      try {
        final local = await _database.getLocalAccounts();
        if (local.isNotEmpty) {
          return local.map((row) {
            return Account(
              id: row['id'] as String,
              name: row['name'] as String,
              type: row['type'] as String,
              currency: Currency(
                id: row['currency_id'] as String,
                code: row['currency_code'] as String,
                name: row['currency_code'] as String,
                symbol: row['currency_symbol'] as String,
              ),
              initialBalance: (row['initial_balance'] as num).toDouble(),
              currentBalance: (row['current_balance'] as num).toDouble(),
              currentBalanceInBase:
                  (row['current_balance_in_base'] as num?)?.toDouble() ??
                  (row['current_balance'] as num).toDouble(),
              exchangeRateToBase:
                  (row['exchange_rate_to_base'] as num?)?.toDouble() ?? 1,
              isArchived: (row['is_archived'] as int) == 1,
              includeInTotal: (row['include_in_total'] as int) == 1,
              color: row['color'] as String?,
              icon: row['icon'] as String?,
            );
          }).toList();
        }
      } catch (_) {}

      throw ApiException.fromDio(error);
    }
  }

  Future<List<Currency>> getCurrencies() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/currencies',
      );
      return _list(response.data!['data'], Currency.fromJson);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<Category>> getCategories(String type) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/categories',
        queryParameters: {'type': type},
      );
      final categories = _list(response.data!['data'], Category.fromJson)
          .where((category) => category.type == type && !category.isArchived)
          .toList();

      try {
        final categoriesJson = (response.data!['data'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (categoriesJson != null) {
          await _database.mergeCategories(categoriesJson);
        }
      } catch (_) {}

      return categories;
    } on DioException catch (error) {
      try {
        final local = await _database.getLocalCategories(type);
        if (local.isNotEmpty) {
          return local.map((row) {
            return Category(
              id: row['id'] as String,
              name: row['name'] as String,
              type: row['type'] as String,
              icon: row['icon'] as String?,
              color: row['color'] as String?,
            );
          }).toList();
        }
      } catch (_) {}

      throw ApiException.fromDio(error);
    }
  }

  Future<Category> createCategory({
    required String name,
    required String type,
    String? icon,
    String? color,
  }) async {
    final clientCatId = const Uuid().v4();
    final data = <String, dynamic>{
      'id': clientCatId,
      'name': name.trim(),
      'type': type,
      if (icon != null && icon.isNotEmpty) 'icon': icon,
      if (color != null && color.isNotEmpty) 'color': color,
    };

    try {
      await _database.saveLocalCategory(data);
    } catch (_) {}

    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/categories',
        data: data,
      );
      final created = Category.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
      try {
        await _database.saveLocalCategory(created.toJson());
      } catch (_) {}
      return created;
    } on DioException catch (error) {
      if (ApiException.fromDio(error).isConnectionError) {
        return Category(
          id: clientCatId,
          name: name.trim(),
          type: type,
          icon: icon,
          color: color,
        );
      }
      throw ApiException.fromDio(error);
    }
  }

  Future<Category> updateCategory(
    String id, {
    String? name,
    String? type,
    String? icon,
    String? color,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name.trim();
    if (type != null) data['type'] = type;
    if (icon != null) data['icon'] = icon;
    if (color != null) data['color'] = color;

    try {
      await _database.saveLocalCategory({'id': id, ...data});
    } catch (_) {}

    try {
      final response = await _apiClient.dio.put<Map<String, dynamic>>(
        '/categories/$id',
        data: data,
      );
      final updated = Category.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
      try {
        await _database.saveLocalCategory(updated.toJson());
      } catch (_) {}
      return updated;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> deleteCategory(String id) async {
    try {
      await _database.deleteLocalCategory(id);
    } catch (_) {}

    try {
      await _apiClient.dio.delete<void>('/categories/$id');
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<FinanceTransaction>> getTransactions({
    String? type,
    String? accountId,
    String? categoryId,
    DateTime? from,
    DateTime? to,
    String? search,
    int? page,
    int? perPage,
    bool fetchAllPages = false,
  }) async {
    final pendingIds = await _database.getPendingTransactionIds().catchError(
      (_) => <String>{},
    );

    try {
      final query = <String, dynamic>{'per_page': perPage ?? 100};
      if (type != null) query['type'] = type;
      if (accountId != null) query['account_id'] = accountId;
      if (categoryId != null && categoryId.isNotEmpty) {
        query['category_id'] = categoryId;
      } else if (categoryId != null) {
        query['uncategorized'] = true;
      }
      if (from != null) query['from'] = _date(from);
      if (to != null) query['to'] = _date(to);
      if (search != null && search.isNotEmpty) query['search'] = search;

      final txList = <FinanceTransaction>[];
      final rawTransactions = <Map<String, dynamic>>[];
      var currentPage = page ?? 1;
      var lastPage = 1;

      do {
        query['page'] = currentPage;
        final response = await _apiClient.dio.get<Map<String, dynamic>>(
          '/transactions',
          queryParameters: query,
        );
        final responseData = response.data!;
        txList.addAll(_list(responseData['data'], FinanceTransaction.fromJson));
        rawTransactions.addAll(
          (responseData['data'] as List<dynamic>? ?? const []).map(
            (item) => Map<String, dynamic>.from(item as Map),
          ),
        );

        final meta = responseData['meta'];
        lastPage = meta is Map
            ? int.tryParse(meta['last_page']?.toString() ?? '') ?? 1
            : 1;
        currentPage++;
      } while (fetchAllPages && currentPage <= lastPage);

      // Cache to local SQLite for offline access
      try {
        if (rawTransactions.isNotEmpty) {
          await _database.mergeTransactions(rawTransactions);
        }
      } catch (_) {}

      // Merge local transactions from SQLite that are pending or newly created
      try {
        final existingIds = txList.map((t) => t.id.toLowerCase()).toSet();
        final localRows = await _database.getLocalTransactions(accountId: accountId);
        final accountRows = await _database.getLocalAccounts();
        final accountsById = {
          for (final row in accountRows) row['id'].toString().toLowerCase(): row,
        };

        for (final row in localRows) {
          final id = row['id'].toString();
          if (!existingIds.contains(id.toLowerCase())) {
            final txType = row['type'] as String? ?? 'expense';
            final catName = row['category_name'] as String?;
            final catId = row['category_id'] as String?;
            final rowAccountId = row['account_id']?.toString().toLowerCase();
            final accountRow = accountsById[rowAccountId];

            txList.add(
              FinanceTransaction(
                id: id,
                type: txType,
                amount: (row['amount'] as num?)?.toDouble() ?? 0.0,
                transactionDate:
                    DateTime.tryParse(row['transaction_date']?.toString() ?? '') ??
                    DateTime.now(),
                account: Account(
                  id: row['account_id']?.toString() ?? accountId ?? '',
                  name: accountRow?['name']?.toString() ?? 'Счёт',
                  type: accountRow?['type']?.toString() ?? 'bank_card',
                  currency: Currency(
                    id: accountRow?['currency_id']?.toString() ?? '',
                    code: accountRow?['currency_code']?.toString() ?? 'KGS',
                    name: accountRow?['currency_code']?.toString() ?? 'KGS',
                    symbol: accountRow?['currency_symbol']?.toString() ?? 'сом',
                  ),
                  initialBalance: 0,
                  currentBalance: 0,
                  isArchived: false,
                ),
                category: catId != null
                    ? Category(id: catId, name: catName ?? '', type: txType)
                    : null,
                description: row['description'] as String?,
                transferId: row['transfer_id'] as String?,
                exchangeRate: (row['exchange_rate'] as num?)?.toDouble(),
                amountInBaseCurrency: (row['amount_in_base_currency'] as num?)?.toDouble(),
                isPendingSync: true,
              ),
            );
          }
        }
        txList.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
      } catch (_) {}

      return txList
          .map((t) => t.copyWith(isPendingSync: pendingIds.contains(t.id)))
          .toList();
    } on DioException catch (error) {
      // Offline fallback: load from local SQLite
      try {
        final local = await _database.getLocalTransactions(
          accountId: accountId,
        );
        final accountRows = await _database.getLocalAccounts();
        final accountsById = {
          for (final row in accountRows) row['id'].toString(): row,
        };
        final filtered = local.where((row) {
          if (type != null && row['type'] != type) return false;
          if (categoryId != null) {
            if (categoryId.isEmpty && row['category_id'] != null) return false;
            if (categoryId.isNotEmpty && row['category_id'] != categoryId) {
              return false;
            }
          }
          final date = DateTime.tryParse(
            row['transaction_date']?.toString() ?? '',
          );
          if (date == null) return false;
          if (from != null &&
              date.isBefore(DateTime(from.year, from.month, from.day))) {
            return false;
          }
          if (to != null &&
              date.isAfter(
                DateTime(to.year, to.month, to.day, 23, 59, 59, 999),
              )) {
            return false;
          }
          return true;
        }).toList();

        if (local.isNotEmpty) {
          return filtered.map((row) {
            final txType = row['type'] as String;
            final catName = row['category_name'] as String?;
            final catId = row['category_id'] as String?;
            final accountRow = accountsById[row['account_id'].toString()];

            return FinanceTransaction(
              id: row['id'] as String,
              type: txType,
              amount: (row['amount'] as num).toDouble(),
              transactionDate:
                  DateTime.tryParse(
                    row['transaction_date']?.toString() ?? '',
                  ) ??
                  DateTime.now(),
              account: Account(
                id: row['account_id'] as String,
                name: accountRow?['name']?.toString() ?? 'Счёт',
                type: accountRow?['type']?.toString() ?? 'bank_card',
                currency: Currency(
                  id: accountRow?['currency_id']?.toString() ?? '',
                  code: accountRow?['currency_code']?.toString() ?? 'KGS',
                  name: accountRow?['currency_code']?.toString() ?? 'KGS',
                  symbol: accountRow?['currency_symbol']?.toString() ?? 'сом',
                ),
                initialBalance: 0,
                currentBalance: 0,
                isArchived: false,
              ),
              category: catId != null
                  ? Category(id: catId, name: catName ?? '', type: txType)
                  : null,
              description: row['description'] as String?,
              transferId: row['transfer_id'] as String?,
              exchangeRate: (row['exchange_rate'] as num?)?.toDouble(),
              amountInBaseCurrency: (row['amount_in_base_currency'] as num?)
                  ?.toDouble(),
              isPendingSync: pendingIds.contains(row['id']),
            );
          }).toList();
        }
      } catch (_) {}

      throw ApiException.fromDio(error);
    }
  }

  Future<Account> getAccount(String id) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/accounts/$id',
      );
      return Account.fromJson(response.data!['data'] as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> createAccount({
    required String name,
    required String type,
    required String currencyId,
    required String initialBalance,
  }) async {
    try {
      await _apiClient.dio.post<void>(
        '/accounts',
        data: {
          'name': name,
          'type': type,
          'currency_id': currencyId,
          'initial_balance': initialBalance,
        },
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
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
      final data = <String, dynamic>{'name': name, 'type': type};
      if (initialBalance != null) {
        data['initial_balance'] = initialBalance;
      }
      if (isArchived != null) {
        data['is_archived'] = isArchived;
      }
      await _apiClient.dio.put<void>('/accounts/$id', data: data);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> deleteAccount(
    String id, {
    bool cascade = false,
    String? targetAccountId,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (cascade) queryParams['cascade'] = '1';
      if (targetAccountId != null) {
        queryParams['target_account_id'] = targetAccountId;
      }

      await _apiClient.dio.delete<void>(
        '/accounts/$id',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );
      await _database.deleteLocalAccount(id).catchError((_) {});
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> migrateAccountTransactions({
    required String sourceAccountId,
    required String targetAccountId,
  }) async {
    try {
      await _apiClient.dio.post<void>(
        '/accounts/$sourceAccountId/migrate-and-delete',
        data: {'target_account_id': targetAccountId},
      );
      await _database.deleteLocalAccount(sourceAccountId).catchError((_) {});
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> archiveAccount(String id, bool archive) async {
    try {
      final action = archive ? 'archive' : 'unarchive';
      await _apiClient.dio.patch<void>('/accounts/$id/$action');
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> saveTransaction({
    String? transactionId,
    String? clientTransactionId,
    required String accountId,
    required String type,
    String? categoryId,
    String? categoryName,
    required String amount,
    required DateTime date,
    String? description,
    String? exchangeRate,
  }) async {
    // Keep the client id for offline storage, but use transactionId only to
    // decide whether this is an update. A newly-created transaction may have
    // a client UUID, but it must still be sent to POST /transactions.
    final clientTxId =
        clientTransactionId ?? transactionId ?? const Uuid().v4();
    final parsedAmount = double.tryParse(amount) ?? 0.0;
    final parsedRate = exchangeRate != null && exchangeRate.isNotEmpty
        ? double.tryParse(exchangeRate)
        : null;

    // 1. Immediately persist to local SQLite and update balance (Offline-first!)
    try {
      await _database.saveLocalTransactionRecord(
        id: clientTxId,
        accountId: accountId,
        categoryId: categoryId,
        categoryName: categoryName,
        type: type,
        amount: parsedAmount,
        transactionDate: date.toIso8601String(),
        description: description?.trim().isEmpty == true ? null : description,
        exchangeRate: parsedRate,
        amountInBaseCurrency: parsedRate != null
            ? parsedAmount * parsedRate
            : parsedAmount,
      );
    } catch (_) {}

    // 2. Enqueue mutation in sync_queue
    String? mutationId;
    try {
      mutationId = await _database.enqueueMutation(
        entityType: 'transaction',
        action: transactionId == null ? 'create' : 'update',
        entityId: clientTxId,
        payload: {
          'id': clientTxId,
          'account_id': accountId,
          'category_id': categoryId,
          'type': type,
          'amount': parsedAmount,
          'transaction_date': date.toIso8601String(),
          'description': description?.trim().isEmpty == true
              ? null
              : description,
          if (exchangeRate != null && exchangeRate.isNotEmpty)
            'exchange_rate': exchangeRate,
        },
      );
    } catch (_) {}

    // 3. Try to push to backend if online
    try {
      final data = <String, dynamic>{
        'id': clientTxId,
        'account_id': accountId,
        'category_id': categoryId,
        'type': type,
        'amount': amount,
        'transaction_date': date.toIso8601String(),
        'description': description?.trim().isEmpty == true ? null : description,
        if (exchangeRate != null && exchangeRate.isNotEmpty)
          'exchange_rate': exchangeRate,
      };

      if (transactionId == null) {
        await _apiClient.dio.post<void>('/transactions', data: data);
      } else {
        try {
          final putData = Map<String, dynamic>.from(data)..remove('id');
          await _apiClient.dio.put<void>(
            '/transactions/$transactionId',
            data: putData,
          );
        } on DioException catch (putError) {
          final isNotFound = putError.response?.statusCode == 404 ||
              putError.response?.data.toString().contains('No query results for model') == true;
          if (isNotFound) {
            // Transaction does not exist on server (e.g. wiped or offline-created).
            // Fallback to POST to create it on server!
            await _apiClient.dio.post<void>('/transactions', data: data);
          } else {
            rethrow;
          }
        }
      }

      // If server accepted, clean up the mutation from sync queue
      if (mutationId != null) {
        await _database.removeMutations([mutationId]).catchError((_) {});
      }
    } on DioException catch (error) {
      // If it's a network/connection error, don't fail! The mutation is safe in sync_queue.
      final apiError = ApiException.fromDio(error);
      if (apiError.isConnectionError) {
        return; // Handled offline!
      }

      // The local-first write must not survive a rejected server request.
      // Otherwise the account balance is changed locally while the operation
      // is absent from the server/history.
      if (transactionId == null) {
        await _database.deleteLocalTransaction(clientTxId).catchError((_) {});
        if (mutationId != null) {
          await _database.removeMutations([mutationId]).catchError((_) {});
        }
      }
      throw apiError;
    }
  }

  Future<void> deleteTransaction(String id) async {
    // 1. Immediately delete from local SQLite and reverse balance
    try {
      await _database.deleteLocalTransaction(id);
    } catch (_) {}

    // 2. Enqueue deletion in sync_queue
    String? mutationId;
    try {
      mutationId = await _database.enqueueMutation(
        entityType: 'transaction',
        action: 'delete',
        entityId: id,
        payload: {'id': id},
      );
    } catch (_) {}

    // 3. Try to push deletion to server
    try {
      await _apiClient.dio.delete<void>('/transactions/$id');
      if (mutationId != null) {
        await _database.removeMutations([mutationId]).catchError((_) {});
      }
    } on DioException catch (error) {
      final apiError = ApiException.fromDio(error);
      if (apiError.isConnectionError) {
        return; // Handled offline!
      }
      throw apiError;
    }
  }

  Future<TransactionAttachment> uploadTransactionAttachment({
    required String transactionId,
    required String filePath,
    required String fileName,
  }) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/transactions/$transactionId/attachments',
        data: FormData.fromMap({
          'file': await MultipartFile.fromFile(filePath, filename: fileName),
        }),
      );
      return TransactionAttachment.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> deleteTransactionAttachment(String id) async {
    try {
      await _apiClient.dio.delete<void>('/attachments/$id');
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required String sourceAmount,
    required String destinationAmount,
    required DateTime date,
    String? description,
    String? exchangeRate,
  }) async {
    try {
      final data = <String, dynamic>{
        'from_account_id': fromAccountId,
        'to_account_id': toAccountId,
        'source_amount': sourceAmount,
        'destination_amount': destinationAmount,
        'transaction_date': date.toIso8601String(),
        'description': description?.trim().isEmpty == true ? null : description,
        if (exchangeRate != null && exchangeRate.isNotEmpty)
          'exchange_rate': exchangeRate,
      };
      await _apiClient.dio.post<void>('/transfers', data: data);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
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
    try {
      await _apiClient.dio.put<void>(
        '/transfers/$id',
        data: {
          'from_account_id': fromAccountId,
          'to_account_id': toAccountId,
          'source_amount': sourceAmount,
          'destination_amount': destinationAmount,
          'transaction_date': date.toIso8601String(),
          'description': description?.trim().isEmpty == true
              ? null
              : description,
        },
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> deleteTransfer(String id) async {
    try {
      await _apiClient.dio.delete<void>('/transfers/$id');
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) map) {
    if (raw is! List) return [];
    return raw
        .map((item) => map(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  String _date(DateTime value) => value.toIso8601String().split('T').first;
}
