import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker_mobile/models/debt.dart';

void main() {
  group('Debt model tests', () {
    test('parses they_owe debt correctly', () {
      final json = {
        'id': 'd-1',
        'type': 'they_owe',
        'person_name': 'Азамат',
        'person_phone': '+996555123456',
        'amount': 10000.0,
        'paid_amount': 4000.0,
        'remaining_amount': 6000.0,
        'percentage': 40.0,
        'issue_date': '2026-10-10',
        'due_date': '2026-11-10',
        'status': 'active',
        'is_settled': false,
        'is_overdue': false,
        'days_until_due': 17,
      };

      final debt = Debt.fromJson(json);

      expect(debt.id, 'd-1');
      expect(debt.personName, 'Азамат');
      expect(debt.isIOwe, false);
      expect(debt.typeLabel, 'Мне должны');
      expect(debt.amount, 10000.0);
      expect(debt.paidAmount, 4000.0);
      expect(debt.remainingAmount, 6000.0);
      expect(debt.percentage, 40.0);
      expect(debt.statusLabel, 'Частично');
      expect(debt.isSettled, false);
      expect(debt.isOverdue, false);
    });

    test('settled debt status', () {
      final json = {
        'id': 'd-2',
        'type': 'i_owe',
        'person_name': 'Бакыт',
        'amount': 20000.0,
        'paid_amount': 20000.0,
        'remaining_amount': 0.0,
        'percentage': 100.0,
        'issue_date': '2026-10-01',
        'status': 'settled',
        'is_settled': true,
        'is_overdue': false,
      };

      final debt = Debt.fromJson(json);

      expect(debt.isIOwe, true);
      expect(debt.typeLabel, 'Я должен');
      expect(debt.isSettled, true);
      expect(debt.statusLabel, 'Погашен');
    });

    test('overdue debt status', () {
      final json = {
        'id': 'd-3',
        'type': 'they_owe',
        'person_name': 'Должник',
        'amount': 5000.0,
        'paid_amount': 0.0,
        'remaining_amount': 5000.0,
        'percentage': 0.0,
        'issue_date': '2026-09-01',
        'due_date': '2026-10-01',
        'status': 'active',
        'is_settled': false,
        'is_overdue': true,
        'days_until_due': -23,
      };

      final debt = Debt.fromJson(json);

      expect(debt.isOverdue, true);
      expect(debt.statusLabel, 'Просрочен!');
    });

    test('parses DebtSummary correctly', () {
      final json = {
        'total_i_owe': 15000.0,
        'total_they_owe': 25000.0,
        'net_balance': 10000.0,
      };

      final summary = DebtSummary.fromJson(json);

      expect(summary.totalIOwe, 15000.0);
      expect(summary.totalTheyOwe, 25000.0);
      expect(summary.netBalance, 10000.0);
    });
  });
}
