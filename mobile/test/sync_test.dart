import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:finance_tracker_mobile/core/database/app_database.dart';
import 'package:finance_tracker_mobile/models/sync_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Initialize FFI for tests
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.instance;
    final inMemoryDb = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
    );
    db.setDatabaseForTesting(inMemoryDb);

    // Run schema creation
    final database = await db.database;
    await database.execute('''
      CREATE TABLE IF NOT EXISTS local_accounts (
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
    await database.execute('''
      CREATE TABLE IF NOT EXISTS local_categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon TEXT,
        color TEXT
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS local_transactions (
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
    await database.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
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
    await database.execute('''
      CREATE TABLE IF NOT EXISTS sync_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  });

  tearDown(() async {
    final database = await db.database;
    await database.close();
  });

  group('Offline SQLite & Sync Queue Tests', () {
    test('Can set and retrieve metadata from SQLite', () async {
      await db.setMeta('last_synced_at', '2026-10-26T10:00:00Z');
      final val = await db.getMeta('last_synced_at');
      expect(val, '2026-10-26T10:00:00Z');
    });

    test('Can enqueue offline mutations and retrieve them in queue', () async {
      final mutationId1 = await db.enqueueMutation(
        entityType: 'transaction',
        action: 'create',
        entityId: 'tx-001',
        payload: {
          'id': 'tx-001',
          'amount': 500.0,
          'type': 'expense',
          'description': 'Кофе',
        },
      );

      final count = await db.getPendingQueueCount();
      expect(count, 1);

      final pending = await db.getPendingMutations();
      expect(pending.length, 1);
      expect(pending.first['client_mutation_id'], mutationId1);
      expect(pending.first['action'], 'create');
      expect(pending.first['payload']['amount'], 500.0);

      // Remove after successful push
      await db.removeMutations([mutationId1]);
      final countAfter = await db.getPendingQueueCount();
      expect(countAfter, 0);
    });

    test(
      'Failed mutation leaves pending queue and is counted separately',
      () async {
        final mutationId = await db.enqueueMutation(
          entityType: 'transaction',
          action: 'create',
          entityId: 'tx-invalid',
          payload: {'amount': -1},
        );

        await db.markMutationFailed(
          mutationId,
          'Сумма должна быть больше нуля',
        );

        expect(await db.getPendingQueueCount(), 0);
        expect(await db.getFailedQueueCount(), 1);
        expect(await db.getPendingMutations(), isEmpty);
      },
    );

    test(
      'Can merge server pull data into local tables and handle soft deletes',
      () async {
        // 1. Merge account
        await db.mergeAccounts([
          {
            'id': 'acc-1',
            'name': 'Карта Оптима',
            'type': 'bank_card',
            'currency_id': 'cur-1',
            'currency_code': 'KGS',
            'currency_symbol': 'сом',
            'initial_balance': 10000.0,
            'current_balance': 9500.0,
            'is_archived': false,
            'include_in_total': true,
            'deleted_at': null,
          },
        ]);

        var localAccs = await db.getLocalAccounts();
        expect(localAccs.length, 1);
        expect(localAccs.first['name'], 'Карта Оптима');
        expect(localAccs.first['current_balance'], 9500.0);

        // 2. Merge transaction
        await db.mergeTransactions([
          {
            'id': 'tx-1',
            'account_id': 'acc-1',
            'type': 'expense',
            'amount': 500.0,
            'transaction_date': '2026-10-26',
            'description': 'Бензин',
            'deleted_at': null,
          },
        ]);

        var localTxs = await db.getLocalTransactions(accountId: 'acc-1');
        expect(localTxs.length, 1);
        expect(localTxs.first['description'], 'Бензин');

        // 3. Merge soft delete from server
        await db.mergeTransactions([
          {'id': 'tx-1', 'deleted_at': '2026-10-26T10:30:00Z'},
        ]);

        localTxs = await db.getLocalTransactions(accountId: 'acc-1');
        expect(localTxs.length, 0);
      },
    );

    test('Sync models parse server responses accurately', () {
      final pullJson = {
        'server_time': '2026-10-26T10:45:00Z',
        'accounts': [
          {'id': 'acc-1', 'name': 'Карта', 'current_balance': 5000.0},
        ],
        'categories': [
          {'id': 'cat-1', 'name': 'Еда', 'type': 'expense'},
        ],
        'transactions': [
          {'id': 'tx-1', 'amount': 200.0, 'type': 'expense'},
        ],
      };

      final pull = SyncPullResult.fromJson(pullJson);
      expect(pull.serverTime, '2026-10-26T10:45:00Z');
      expect(pull.accounts.length, 1);
      expect(pull.categories.length, 1);
      expect(pull.transactions.length, 1);

      final pushJson = {
        'server_time': '2026-10-26T10:45:05Z',
        'results': [
          {
            'client_mutation_id': 'mut-123',
            'status': 'applied',
            'entity_id': 'tx-123',
            'message': 'Успешно применено',
          },
        ],
      };

      final push = SyncPushResult.fromJson(pushJson);
      expect(push.results.length, 1);
      expect(push.results.first.isSuccess, true);
      expect(push.results.first.clientMutationId, 'mut-123');
    });
  });
}
