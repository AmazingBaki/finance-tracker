import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static Database? _database;
  static DatabaseFactory? testDatabaseFactory;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // Allows injecting in-memory database for unit tests
  void setDatabaseForTesting(Database db) {
    _database = db;
  }

  Future<Database> _initDatabase() async {
    if (testDatabaseFactory != null) {
      return await testDatabaseFactory!.openDatabase(inMemoryDatabasePath);
    }

    if (kIsWeb) {
      throw UnsupportedError('Web platform is not supported in mobile app.');
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'finance_tracker_v1.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDb,
      onUpgrade: _upgradeDb,
    );
  }

  Future<void> _createDb(Database db, int version) async {
    // Accounts
    await db.execute('''
      CREATE TABLE local_accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        currency_id TEXT NOT NULL,
        currency_code TEXT NOT NULL,
        currency_symbol TEXT NOT NULL,
        initial_balance REAL NOT NULL,
        current_balance REAL NOT NULL,
        current_balance_in_base REAL NOT NULL DEFAULT 0,
        exchange_rate_to_base REAL NOT NULL DEFAULT 1,
        is_archived INTEGER NOT NULL DEFAULT 0,
        include_in_total INTEGER NOT NULL DEFAULT 1,
        color TEXT,
        icon TEXT,
        updated_at TEXT
      )
    ''');

    // Categories
    await db.execute('''
      CREATE TABLE local_categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon TEXT,
        color TEXT
      )
    ''');

    // Transactions
    await db.execute('''
      CREATE TABLE local_transactions (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL,
        category_id TEXT,
        category_name TEXT,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        exchange_rate REAL,
        amount_in_base_currency REAL,
        transaction_date TEXT NOT NULL,
        merchant TEXT,
        description TEXT,
        transfer_id TEXT,
        created_at TEXT,
        updated_at TEXT
      )
    ''');

    // Sync Queue (offline modifications awaiting push)
    await db.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        client_mutation_id TEXT UNIQUE NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT,
        action TEXT NOT NULL,
        payload TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        error_message TEXT,
        attempts INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // Sync Metadata (e.g. last_synced_at)
    await db.execute('''
      CREATE TABLE sync_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _upgradeDb(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE local_accounts ADD COLUMN current_balance_in_base REAL NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE local_accounts ADD COLUMN exchange_rate_to_base REAL NOT NULL DEFAULT 1',
      );
      await db.execute(
        'UPDATE local_accounts SET current_balance_in_base = current_balance',
      );
    }
  }

  // -------------------------------------------------------------
  // SYNC QUEUE OPERATIONS
  // -------------------------------------------------------------
  Future<String> enqueueMutation({
    required String entityType,
    required String action,
    required String? entityId,
    required Map<String, dynamic> payload,
  }) async {
    final db = await database;
    final mutationId = 'mut-${const Uuid().v4()}';
    final id = const Uuid().v4();
    final now = DateTime.now().toIso8601String();

    await db.insert('sync_queue', {
      'id': id,
      'client_mutation_id': mutationId,
      'entity_type': entityType,
      'entity_id': entityId,
      'action': action,
      'payload': jsonEncode(payload),
      'status': 'pending',
      'attempts': 0,
      'created_at': now,
    });

    return mutationId;
  }

  Future<List<Map<String, dynamic>>> getPendingMutations() async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      where: 'status = ?',
      whereArgs: ['pending'],
      orderBy: 'created_at ASC',
    );

    return rows.map((r) {
      return {
        'id': r['id'] as String,
        'client_mutation_id': r['client_mutation_id'] as String,
        'entity_type': r['entity_type'] as String,
        'entity_id': r['entity_id'] as String?,
        'action': r['action'] as String,
        'payload': jsonDecode(r['payload'] as String) as Map<String, dynamic>,
        'attempts': r['attempts'] as int,
        'created_at': r['created_at'] as String,
      };
    }).toList();
  }

  Future<void> removeMutations(List<String> clientMutationIds) async {
    if (clientMutationIds.isEmpty) return;
    final db = await database;
    final placeholders = List.filled(clientMutationIds.length, '?').join(',');
    await db.delete(
      'sync_queue',
      where: 'client_mutation_id IN ($placeholders)',
      whereArgs: clientMutationIds,
    );
  }

  Future<void> markMutationFailed(
    String clientMutationId,
    String errorMessage,
  ) async {
    final db = await database;
    await db.rawUpdate(
      '''
      UPDATE sync_queue
      SET attempts = attempts + 1, status = 'failed', error_message = ?
      WHERE client_mutation_id = ?
    ''',
      [errorMessage, clientMutationId],
    );
  }

  Future<int> getPendingQueueCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM sync_queue WHERE status = ?',
      ['pending'],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getFailedQueueCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM sync_queue WHERE status = ?',
      ['failed'],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> retryFailedMutations() async {
    final db = await database;
    await db.rawUpdate(
      "UPDATE sync_queue SET status = 'pending', attempts = 0 WHERE status = 'failed'",
    );
  }

  Future<void> clearFailedMutations() async {
    final db = await database;
    await db.delete('sync_queue', where: "status = 'failed'");
  }

  // -------------------------------------------------------------
  // METADATA OPERATIONS
  // -------------------------------------------------------------
  Future<String?> getMeta(String key) async {
    final db = await database;
    final rows = await db.query(
      'sync_meta',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      return rows.first['value'] as String?;
    }
    return null;
  }

  Future<void> setMeta(String key, String value) async {
    final db = await database;
    await db.insert('sync_meta', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // -------------------------------------------------------------
  // LOCAL CACHE SYNC MERGE
  // -------------------------------------------------------------
  Future<void> mergeAccounts(List<Map<String, dynamic>> accounts) async {
    final db = await database;
    final batch = db.batch();

    for (final acc in accounts) {
      if (acc['deleted_at'] != null) {
        batch.delete('local_accounts', where: 'id = ?', whereArgs: [acc['id']]);
      } else {
        batch.insert('local_accounts', {
          'id': acc['id'],
          'name': acc['name'],
          'type': acc['type'],
          'currency_id': acc['currency_id'] ?? '',
          'currency_code': acc['currency_code'] ?? 'KGS',
          'currency_symbol': acc['currency_symbol'] ?? 'сом',
          'initial_balance': _asDouble(acc['initial_balance']),
          'current_balance': _asDouble(acc['current_balance']),
          'current_balance_in_base': _asDouble(
            acc['current_balance_in_base'] ?? acc['current_balance'],
          ),
          'exchange_rate_to_base': _asDouble(acc['exchange_rate_to_base'] ?? 1),
          'is_archived': (acc['is_archived'] == true) ? 1 : 0,
          'include_in_total': (acc['include_in_total'] == true) ? 1 : 0,
          'color': acc['color'],
          'icon': acc['icon'],
          'updated_at': acc['updated_at'],
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }

    await batch.commit(noResult: true);
  }

  Future<void> mergeCategories(List<Map<String, dynamic>> categories) async {
    final db = await database;
    final batch = db.batch();

    for (final cat in categories) {
      batch.insert('local_categories', {
        'id': cat['id'],
        'name': cat['name'],
        'type': cat['type'],
        'icon': cat['icon'],
        'color': cat['color'],
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    await batch.commit(noResult: true);
  }

  Future<void> mergeTransactions(
    List<Map<String, dynamic>> transactions,
  ) async {
    final db = await database;
    final batch = db.batch();

    for (final tx in transactions) {
      if (tx['deleted_at'] != null) {
        batch.delete(
          'local_transactions',
          where: 'id = ?',
          whereArgs: [tx['id']],
        );
      } else {
        final accountData = tx['account'];
        final categoryData = tx['category'];
        final accountId = tx['account_id']?.toString() ??
            (accountData is Map ? accountData['id']?.toString() : null);
        if (accountId == null || accountId.isEmpty) {
          // Never insert a record with null account_id into local_transactions
          continue;
        }
        final categoryId = tx['category_id']?.toString() ??
            (categoryData is Map ? categoryData['id']?.toString() : null);
        final categoryName = tx['category_name']?.toString() ??
            (categoryData is Map ? categoryData['name']?.toString() : null);

        batch.insert('local_transactions', {
          'id': tx['id'],
          'account_id': accountId,
          'category_id': categoryId,
          'category_name': categoryName,
          'type': tx['type'],
          'amount': _asDouble(tx['amount']),
          'exchange_rate': _asNullableDouble(tx['exchange_rate']),
          'amount_in_base_currency': _asNullableDouble(
            tx['amount_in_base_currency'],
          ),
          'transaction_date': tx['transaction_date'] ?? '',
          'merchant': tx['merchant'],
          'description': tx['description'],
          'transfer_id': tx['transfer_id'],
          'created_at': tx['created_at'],
          'updated_at': tx['updated_at'],
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }

    await batch.commit(noResult: true);
  }

  // -------------------------------------------------------------
  // LOCAL QUERIES FOR OFFLINE RENDERING
  // -------------------------------------------------------------
  Future<List<Map<String, dynamic>>> getLocalAccounts() async {
    final db = await database;
    return await db.query('local_accounts', orderBy: 'name ASC');
  }

  Future<List<Map<String, dynamic>>> getLocalTransactions({
    String? accountId,
  }) async {
    final db = await database;
    if (accountId != null) {
      return await db.query(
        'local_transactions',
        // Transfers are stored as two transaction rows, each with its own
        // account_id. Case-insensitive match ensures UUID casing differences
        // never result in missing transactions.
        where: 'LOWER(account_id) = ?',
        whereArgs: [accountId.toLowerCase()],
        orderBy: 'transaction_date DESC, created_at DESC',
      );
    }
    return await db.query(
      'local_transactions',
      orderBy: 'transaction_date DESC, created_at DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getLocalCategories(String type) async {
    final db = await database;
    return await db.query(
      'local_categories',
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'name ASC',
    );
  }

  Future<void> saveLocalCategory(Map<String, dynamic> category) async {
    final db = await database;
    await db.insert('local_categories', {
      'id': category['id'],
      'name': category['name'],
      'type': category['type'],
      'icon': category['icon'],
      'color': category['color'],
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteLocalCategory(String id) async {
    final db = await database;
    await db.delete('local_categories', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteLocalAccount(String id) async {
    final db = await database;
    await db.delete('local_accounts', where: 'id = ?', whereArgs: [id]);
    await db.delete(
      'local_transactions',
      where: 'account_id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteLocalTransactionsForAccount(String accountId) async {
    final db = await database;
    await db.delete(
      'local_transactions',
      where: 'account_id = ?',
      whereArgs: [accountId],
    );
  }

  Future<void> deleteLocalTransaction(String id) async {
    final db = await database;
    // Query transaction first to reverse balance
    final rows = await db.query(
      'local_transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isNotEmpty) {
      final tx = rows.first;
      final type = tx['type'] as String;
      final amount = _asDouble(tx['amount']);
      final accountId = tx['account_id'] as String;
      final delta = type == 'income' ? -amount : amount;

      await db.rawUpdate(
        '''
        UPDATE local_accounts
        SET current_balance = current_balance + ?,
            current_balance_in_base = current_balance_in_base + (? * exchange_rate_to_base)
        WHERE id = ?
      ''',
        [delta, delta, accountId],
      );
    }
    await db.delete('local_transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> saveLocalTransactionRecord({
    required String id,
    required String accountId,
    String? categoryId,
    String? categoryName,
    required String type,
    required double amount,
    required String transactionDate,
    String? description,
    double? exchangeRate,
    double? amountInBaseCurrency,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.insert('local_transactions', {
      'id': id,
      'account_id': accountId,
      'category_id': categoryId,
      'category_name': categoryName,
      'type': type,
      'amount': amount,
      'exchange_rate': exchangeRate,
      'amount_in_base_currency': amountInBaseCurrency ?? amount,
      'transaction_date': transactionDate,
      'description': description,
      'created_at': now,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Update account balance locally
    final delta = type == 'income' ? amount : -amount;
    await db.rawUpdate(
      '''
      UPDATE local_accounts
      SET current_balance = current_balance + ?,
          current_balance_in_base = current_balance_in_base + (? * exchange_rate_to_base)
      WHERE id = ?
    ''',
      [delta, delta, accountId],
    );
  }

  Future<Set<String>> getPendingTransactionIds() async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      columns: ['entity_id'],
      where: 'entity_type = ? AND status = ?',
      whereArgs: ['transaction', 'pending'],
    );
    return rows
        .map((r) => r['entity_id'] as String?)
        .whereType<String>()
        .toSet();
  }

  Future<void> clearAll() async {
    final db = await database;
    await db.delete('local_accounts');
    await db.delete('local_categories');
    await db.delete('local_transactions');
    await db.delete('sync_queue');
    await db.delete('sync_meta');
  }

  double _asDouble(dynamic value) =>
      value is num ? value.toDouble() : double.parse(value.toString());

  double? _asNullableDouble(dynamic value) =>
      value == null ? null : _asDouble(value);
}
