import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../../core/database/app_database.dart';
import '../../models/sync_models.dart';
import 'sync_repository.dart';

class SyncController extends ChangeNotifier {
  SyncController(this._repository, [AppDatabase? database])
    : _db = database ?? AppDatabase.instance;

  final SyncRepository _repository;
  final AppDatabase _db;

  SyncStatus _status = SyncStatus.idle;
  int _pendingCount = 0;
  int _failedCount = 0;
  String? _lastSyncedAt;
  String? _lastError;
  bool _isAutoSyncing = false;
  bool _isInitialized = false;

  SyncStatus get status => _status;
  int get pendingCount => _pendingCount;
  int get failedCount => _failedCount;
  String? get lastSyncedAt => _lastSyncedAt;
  String? get lastError => _lastError;
  bool get isSyncing => _status == SyncStatus.syncing;
  bool get hasPendingMutations => _pendingCount > 0;
  bool get hasSyncIssues => _failedCount > 0;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;
    _lastSyncedAt = await _db.getMeta('last_synced_at');
    _pendingCount = await _db.getPendingQueueCount();
    _failedCount = await _db.getFailedQueueCount();
    notifyListeners();

    // Trigger initial sync in background
    synchronize();
  }

  Future<bool> synchronize({bool forceFull = false}) async {
    if (_isAutoSyncing) return false;
    _isAutoSyncing = true;
    _status = SyncStatus.syncing;
    _lastError = null;
    notifyListeners();

    try {
      if (forceFull) {
        await _db.retryFailedMutations();
      }

      // 1. PUSH: Push pending offline mutations
      final pendingMutations = await _db.getPendingMutations();
      if (pendingMutations.isNotEmpty) {
        final pushResult = await _repository.push(pendingMutations);

        final successfulIds = <String>[];
        final failureMessages = <String>[];
        for (final item in pushResult.results) {
          if (item.isSuccess) {
            successfulIds.add(item.clientMutationId);
          } else {
            final msg = item.message ?? 'Ошибка синхронизации';
            failureMessages.add(msg);
            if (msg.contains('No query results for model') ||
                msg.contains('not found') ||
                msg.contains('404')) {
              // Target entity was deleted on server, discard corrupt/orphan mutation
              successfulIds.add(item.clientMutationId);
              final originalMutation = pendingMutations.firstWhere(
                (mutation) =>
                    mutation['client_mutation_id'] == item.clientMutationId,
                orElse: () => const <String, dynamic>{},
              );
              final orphanEntityId =
                  item.entityId ?? originalMutation['entity_id'] as String?;
              if (originalMutation['entity_type'] == 'transaction' &&
                  orphanEntityId != null) {
                // Also remove the optimistic local row and reverse its local
                // balance. Otherwise a rejected operation remains visible in
                // the balance while being absent from server history.
                await _db.deleteLocalTransaction(orphanEntityId);
              }
            } else {
              await _db.markMutationFailed(item.clientMutationId, msg);
            }
          }
        }

        if (successfulIds.isNotEmpty) {
          await _db.removeMutations(successfulIds);
        }
        if (failureMessages.isNotEmpty) {
          _lastError = failureMessages.first;
        }
      }

      // 2. PULL: Pull incremental changes
      final since = forceFull ? null : _lastSyncedAt;
      final pullResult = await _repository.pull(since: since);

      // 3. MERGE: Write to local SQLite database
      await _db.mergeAccounts(pullResult.accounts);
      await _db.mergeCategories(pullResult.categories);
      await _db.mergeTransactions(pullResult.transactions);

      // 4. Update metadata
      _lastSyncedAt = pullResult.serverTime;
      await _db.setMeta('last_synced_at', pullResult.serverTime);

      _pendingCount = await _db.getPendingQueueCount();
      _failedCount = await _db.getFailedQueueCount();
      _status = _failedCount > 0
          ? SyncStatus.error
          : (_pendingCount > 0 ? SyncStatus.offline : SyncStatus.synced);
      if (_failedCount == 0) _lastError = null;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _pendingCount = await _db.getPendingQueueCount();
      _failedCount = await _db.getFailedQueueCount();
      // If network offline or connection refused
      if (e.statusCode == null || e.statusCode == 0 || e.statusCode == 503) {
        _status = SyncStatus.offline;
      } else {
        _status = SyncStatus.error;
      }
      _lastError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _pendingCount = await _db.getPendingQueueCount();
      _failedCount = await _db.getFailedQueueCount();
      _status = SyncStatus.error;
      _lastError = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isAutoSyncing = false;
    }
  }

  Future<void> clearFailedQueue() async {
    await _db.clearFailedMutations();
    _failedCount = 0;
    _pendingCount = await _db.getPendingQueueCount();
    _status = _pendingCount > 0 ? SyncStatus.offline : SyncStatus.synced;
    _lastError = null;
    notifyListeners();
  }

  // -------------------------------------------------------------
  // OFFLINE MUTATION RECORDING
  // -------------------------------------------------------------
  Future<String> recordOfflineTransactionCreate(
    Map<String, dynamic> data,
  ) async {
    final mutationId = await _db.enqueueMutation(
      entityType: 'transaction',
      action: 'create',
      entityId: data['id'] as String?,
      payload: data,
    );

    // Apply optimistic update to local SQLite transactions table
    await _db.mergeTransactions([
      {
        'id': data['id'],
        'account_id': data['account_id'],
        'category_id': data['category_id'],
        'type': data['type'],
        'amount': data['amount'],
        'transaction_date': data['transaction_date'],
        'description': data['description'],
        'created_at': DateTime.now().toIso8601String(),
      },
    ]);

    _pendingCount = await _db.getPendingQueueCount();
    _failedCount = await _db.getFailedQueueCount();
    notifyListeners();

    // Attempt to sync immediately if online
    synchronize();

    return mutationId;
  }

  Future<String> recordOfflineTransactionUpdate(
    String transactionId,
    Map<String, dynamic> data,
  ) async {
    final mutationId = await _db.enqueueMutation(
      entityType: 'transaction',
      action: 'update',
      entityId: transactionId,
      payload: data,
    );

    await _db.mergeTransactions([
      {
        ...data,
        'id': transactionId,
        'updated_at': DateTime.now().toIso8601String(),
      },
    ]);

    await refreshQueueCount();
    synchronize();
    return mutationId;
  }

  Future<String> recordOfflineTransactionDelete(String transactionId) async {
    final mutationId = await _db.enqueueMutation(
      entityType: 'transaction',
      action: 'delete',
      entityId: transactionId,
      payload: {},
    );

    // Optimistically remove from local SQLite
    await _db.deleteLocalTransaction(transactionId);

    _pendingCount = await _db.getPendingQueueCount();
    notifyListeners();

    synchronize();
    return mutationId;
  }

  Future<String> recordOfflineAccountCreate(Map<String, dynamic> data) async {
    final accountId = data['id'] as String;
    final mutationId = await _db.enqueueMutation(
      entityType: 'account',
      action: 'create',
      entityId: accountId,
      payload: data,
    );

    await _db.mergeAccounts([
      {
        ...data,
        'current_balance': data['initial_balance'],
        'is_archived': false,
        'include_in_total': true,
        'updated_at': DateTime.now().toIso8601String(),
      },
    ]);

    await refreshQueueCount();
    synchronize();
    return mutationId;
  }

  Future<String> recordOfflineAccountUpdate(
    String accountId,
    Map<String, dynamic> data,
  ) async {
    final mutationId = await _db.enqueueMutation(
      entityType: 'account',
      action: 'update',
      entityId: accountId,
      payload: data,
    );

    await _db.mergeAccounts([
      {
        ...data,
        'id': accountId,
        'updated_at': DateTime.now().toIso8601String(),
      },
    ]);

    await refreshQueueCount();
    synchronize();
    return mutationId;
  }

  Future<String> recordOfflineAccountDelete(String accountId) async {
    final mutationId = await _db.enqueueMutation(
      entityType: 'account',
      action: 'delete',
      entityId: accountId,
      payload: const {},
    );

    await _db.deleteLocalAccount(accountId);
    await refreshQueueCount();
    synchronize();
    return mutationId;
  }

  Future<void> clearLocalData() async {
    await _db.clearAll();
    _lastSyncedAt = null;
    _pendingCount = 0;
    _failedCount = 0;
    _status = SyncStatus.idle;
    _lastError = null;
    _isInitialized = false;
    notifyListeners();
  }

  Future<void> refreshQueueCount() async {
    _pendingCount = await _db.getPendingQueueCount();
    _failedCount = await _db.getFailedQueueCount();
    notifyListeners();
  }
}
