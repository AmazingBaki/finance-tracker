import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker_mobile/models/financial_goal.dart';

void main() {
  group('FinancialGoal model tests', () {
    test('parses goal JSON correctly', () {
      final json = {
        'id': 'goal-1',
        'name': 'Автомобиль',
        'target_amount': 500000.0,
        'current_amount': 150000.0,
        'target_date': '2027-10-23',
        'status': 'active',
        'remaining_amount': 350000.0,
        'percentage': 30.0,
        'days_remaining': 365,
        'months_remaining': 12,
        'monthly_required': 29166.67,
        'projected_date': '2027-09-15',
      };

      final goal = FinancialGoal.fromJson(json);

      expect(goal.id, 'goal-1');
      expect(goal.name, 'Автомобиль');
      expect(goal.targetAmount, 500000.0);
      expect(goal.currentAmount, 150000.0);
      expect(goal.remainingAmount, 350000.0);
      expect(goal.percentage, 30.0);
      expect(goal.monthlyRequired, 29166.67);
      expect(goal.isCompleted, false);
      expect(goal.statusLabel, 'В процессе');
    });

    test('completed goal status', () {
      final json = {
        'id': 'goal-2',
        'name': 'Ноутбук',
        'target_amount': 80000.0,
        'current_amount': 80000.0,
        'target_date': '2026-12-31',
        'status': 'completed',
        'remaining_amount': 0.0,
        'percentage': 100.0,
        'days_remaining': 60,
        'months_remaining': 2,
        'monthly_required': 0.0,
      };

      final goal = FinancialGoal.fromJson(json);

      expect(goal.isCompleted, true);
      expect(goal.statusLabel, 'Достигнута!');
    });

    test('parses GoalContribution JSON', () {
      final json = {
        'id': 'c-1',
        'goal_id': 'goal-1',
        'amount': 25000.0,
        'date': '2026-10-23T10:00:00Z',
        'note': 'Бонус',
      };

      final contrib = GoalContribution.fromJson(json);

      expect(contrib.id, 'c-1');
      expect(contrib.amount, 25000.0);
      expect(contrib.note, 'Бонус');
    });
  });
}
