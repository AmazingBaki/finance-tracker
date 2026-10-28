import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker_mobile/models/report_models.dart';

void main() {
  group('Report models parsing', () {
    test('SummaryReport parses correctly', () {
      final json = {
        'total_income': 50000.0,
        'total_expense': 8000.0,
        'net_cash_flow': 42000.0,
        'income_count': 1,
        'expense_count': 2,
        'total_count': 3,
        'from': '2026-10-01',
        'to': '2026-10-31',
      };

      final report = SummaryReport.fromJson(json);
      expect(report.totalIncome, 50000.0);
      expect(report.totalExpense, 8000.0);
      expect(report.netCashFlow, 42000.0);
      expect(report.incomeCount, 1);
      expect(report.expenseCount, 2);
      expect(report.totalCount, 3);
      expect(report.from, '2026-10-01');
      expect(report.to, '2026-10-31');
    });

    test('CategoryReport parses categories and percentages', () {
      final json = {
        'type': 'expense',
        'grand_total': 8000.0,
        'categories': [
          {
            'category_id': 'cat-1',
            'category_name': 'Еда',
            'category_icon': 'fastfood',
            'category_color': '#FF0000',
            'total': 8000.0,
            'count': 2,
            'percentage': 100.0,
          },
        ],
      };

      final report = CategoryReport.fromJson(json);
      expect(report.type, 'expense');
      expect(report.grandTotal, 8000.0);
      expect(report.categories.length, 1);
      expect(report.categories.first.categoryName, 'Еда');
      expect(report.categories.first.percentage, 100.0);
    });

    test('MonthlyReportItem parses and formats month names', () {
      final item = MonthlyReportItem.fromJson({
        'month': 10,
        'income': 50000.0,
        'expense': 8000.0,
        'net': 42000.0,
        'income_count': 1,
        'expense_count': 2,
      });

      expect(item.month, 10);
      expect(item.monthName, 'Окт');
      expect(item.income, 50000.0);
    });

    test('ComparisonReport parses current and previous', () {
      final json = {
        'current': {
          'month': 10,
          'year': 2026,
          'income': 50000.0,
          'expense': 8000.0,
          'net': 42000.0,
        },
        'previous': {
          'month': 9,
          'year': 2026,
          'income': 45000.0,
          'expense': 7000.0,
          'net': 38000.0,
        },
        'change': {'income_percent': 11.11, 'expense_percent': 14.29},
      };

      final comparison = ComparisonReport.fromJson(json);
      expect(comparison.current.income, 50000.0);
      expect(comparison.previous.income, 45000.0);
      expect(comparison.incomePercentChange, 11.11);
      expect(comparison.expensePercentChange, 14.29);
    });
  });
}
