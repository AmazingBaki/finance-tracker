import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker_mobile/models/budget.dart';

void main() {
  group('Budget model tests', () {
    test('parses budget json correctly', () {
      final json = {
        'id': 'b-1',
        'name': 'Путешествие',
        'amount': 100000.0,
        'period_type': 'monthly',
        'start_date': '2026-10-01',
        'end_date': '2026-10-31',
        'rollover_unused': true,
        'notify_at_80': true,
        'notify_at_100': true,
        'spent': 85000.0,
        'rollover': 5000.0,
        'effective_amount': 105000.0,
        'remaining': 20000.0,
        'overspent': 0.0,
        'percentage': 80.95,
        'status': 'warning',
      };

      final budget = Budget.fromJson(json);

      expect(budget.id, 'b-1');
      expect(budget.name, 'Путешествие');
      expect(budget.amount, 100000.0);
      expect(budget.rollover, 5000.0);
      expect(budget.effectiveAmount, 105000.0);
      expect(budget.spent, 85000.0);
      expect(budget.remaining, 20000.0);
      expect(budget.percentage, 80.95);
      expect(budget.status, 'warning');
      expect(budget.statusLabel, 'Внимание: > 80%');
      expect(budget.periodLabel, 'Месячный');
    });

    test('statusLabel and color for exceeded budget', () {
      final json = {
        'id': 'b-2',
        'name': 'Кафе',
        'amount': 10000.0,
        'spent': 12000.0,
        'effective_amount': 10000.0,
        'remaining': 0.0,
        'overspent': 2000.0,
        'percentage': 120.0,
        'status': 'exceeded',
      };

      final budget = Budget.fromJson(json);
      expect(budget.status, 'exceeded');
      expect(budget.statusLabel, 'Лимит превышен!');
    });
  });
}
