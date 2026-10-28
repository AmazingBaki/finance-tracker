import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker_mobile/models/statement_import.dart';
import 'package:finance_tracker_mobile/features/imports/imports_repository.dart';

// Mock repository for testing controller logic
class MockImportsRepository implements ImportsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('StatementImport Models & Logic', () {
    test('ImportPreviewRow parses JSON and formats confirmation correctly', () {
      final json = {
        'temp_id': 'row_1',
        'date': '2026-10-15',
        'amount': 1500.5,
        'type': 'expense',
        'description': 'Супермаркет Глобус-1',
        'merchant': 'Глобус',
        'suggested_category_id': 'cat-123',
        'suggested_category_name': 'Продукты',
        'is_duplicate': false,
        'duplicate_reason': null,
        'selected': true,
      };

      final row = ImportPreviewRow.fromJson(json);

      expect(row.tempId, 'row_1');
      expect(row.date, '2026-10-15');
      expect(row.amount, 1500.5);
      expect(row.type, 'expense');
      expect(row.merchant, 'Глобус');
      expect(row.categoryId, 'cat-123');
      expect(row.isDuplicate, false);
      expect(row.selected, true);

      final confirmJson = row.toConfirmJson();
      expect(confirmJson['date'], '2026-10-15');
      expect(confirmJson['amount'], 1500.5);
      expect(confirmJson['type'], 'expense');
      expect(confirmJson['category_id'], 'cat-123');
      expect(confirmJson['selected'], true);
    });

    test(
      'ImportPreviewResponse correctly parses headers, rows, and summary',
      () {
        final json = {
          'bank': 'optima',
          'file_name': 'optima_oct.csv',
          'headers': ['Дата', 'Описание', 'Расход', 'Приход'],
          'rows': [
            {
              'temp_id': 'row_0',
              'date': '2026-10-10',
              'amount': 2500.0,
              'type': 'expense',
              'description': 'GLOBUS',
              'merchant': 'Globus',
              'suggested_category_id': 'cat-1',
              'suggested_category_name': 'Продукты',
              'is_duplicate': false,
              'selected': true,
            },
            {
              'temp_id': 'row_1',
              'date': '2026-10-11',
              'amount': 50000.0,
              'type': 'income',
              'description': 'Зарплата',
              'merchant': 'Компания',
              'suggested_category_id': 'cat-2',
              'suggested_category_name': 'Зарплата',
              'is_duplicate': false,
              'selected': true,
            },
            {
              'temp_id': 'row_2',
              'date': '2026-10-11',
              'amount': 2500.0,
              'type': 'expense',
              'description': 'GLOBUS',
              'merchant': 'Globus',
              'suggested_category_id': 'cat-1',
              'suggested_category_name': 'Продукты',
              'is_duplicate': true,
              'duplicate_reason': 'Дубликат внутри файла',
              'selected': false,
            },
          ],
          'summary': {
            'total_rows': 3,
            'duplicate_count': 1,
            'total_income': 50000.0,
            'total_expense': 5000.0,
          },
        };

        final response = ImportPreviewResponse.fromJson(json);

        expect(response.bank, 'optima');
        expect(response.fileName, 'optima_oct.csv');
        expect(response.headers, ['Дата', 'Описание', 'Расход', 'Приход']);
        expect(response.rows.length, 3);
        expect(response.summary.totalRows, 3);
        expect(response.summary.duplicateCount, 1);
        expect(response.summary.totalIncome, 50000.0);
        expect(response.summary.totalExpense, 5000.0);
      },
    );

    test(
      'StatementImportHistoryItem bankDisplayName returns human-readable names',
      () {
        final optima = StatementImportHistoryItem(
          id: '1',
          accountId: 'acc1',
          bankName: 'optima',
          fileName: 'opt.csv',
          totalRows: 10,
          importedCount: 9,
          skippedCount: 1,
          errorCount: 0,
          totalIncome: 1000,
          totalExpense: 500,
          status: 'completed',
        );
        expect(optima.bankDisplayName, 'Оптима Банк');

        final mbank = StatementImportHistoryItem(
          id: '2',
          accountId: 'acc1',
          bankName: 'mbank',
          fileName: 'mbank.xlsx',
          totalRows: 5,
          importedCount: 5,
          skippedCount: 0,
          errorCount: 0,
          totalIncome: 0,
          totalExpense: 2000,
          status: 'completed',
        );
        expect(mbank.bankDisplayName, 'MBank (Кыргызстан)');

        final universal = StatementImportHistoryItem(
          id: '3',
          accountId: 'acc1',
          bankName: 'universal',
          fileName: 'other.csv',
          totalRows: 2,
          importedCount: 2,
          skippedCount: 0,
          errorCount: 0,
          totalIncome: 300,
          totalExpense: 0,
          status: 'completed',
        );
        expect(universal.bankDisplayName, 'Универсальный CSV/Excel');
      },
    );
  });
}
