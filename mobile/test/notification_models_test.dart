import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker_mobile/models/notification_preference.dart';
import 'package:finance_tracker_mobile/models/user_notification.dart';

void main() {
  group('Notification Models & Logic Tests', () {
    test(
      'UserNotification parses JSON and assigns correct types and icons',
      () {
        final json = {
          'id': 'notif-123',
          'type': 'budget_warning',
          'title': 'Внимание: 80% бюджета',
          'body': 'По бюджету Продукты израсходовано 80%',
          'is_read': false,
          'data': {
            'entity_type': 'budget',
            'budget_id': 'b-456',
            'spent': 800.0,
            'limit': 1000.0,
          },
          'created_at': '2026-10-26T10:00:00Z',
        };

        final notif = UserNotification.fromJson(json);

        expect(notif.id, 'notif-123');
        expect(notif.type, 'budget_warning');
        expect(notif.isRead, false);
        expect(notif.typeLabel, 'Предупреждение о бюджете');
        expect(notif.data?['budget_id'], 'b-456');
        expect(notif.data?['spent'], 800.0);
      },
    );

    test('UserNotification handles different types and copyWith', () {
      final notif = UserNotification(
        id: 'n-1',
        type: 'loan_payment_due',
        title: 'Кредит',
        body: 'Платёж завтра',
        isRead: false,
      );

      expect(notif.typeLabel, 'Платёж по кредиту');

      final updated = notif.copyWith(isRead: true);
      expect(updated.isRead, true);
      expect(updated.id, 'n-1');
    });

    test('NotificationPreference parses JSON and creates JSON correctly', () {
      final json = {
        'budget_alerts': true,
        'loan_reminders': false,
        'debt_reminders': true,
        'goal_milestones': true,
        'monthly_reports': true,
        'recurring_reminders': false,
        'remind_days_before': 5,
      };

      final prefs = NotificationPreference.fromJson(json);

      expect(prefs.budgetAlerts, true);
      expect(prefs.loanReminders, false);
      expect(prefs.debtReminders, true);
      expect(prefs.recurringReminders, false);
      expect(prefs.remindDaysBefore, 5);

      final out = prefs.toJson();
      expect(out['remind_days_before'], 5);
      expect(out['loan_reminders'], false);
    });

    test('NotificationPreference copyWith modifies selected properties', () {
      const prefs = NotificationPreference();

      expect(prefs.remindDaysBefore, 3);
      expect(prefs.budgetAlerts, true);

      final modified = prefs.copyWith(remindDaysBefore: 7, budgetAlerts: false);

      expect(modified.remindDaysBefore, 7);
      expect(modified.budgetAlerts, false);
      expect(modified.loanReminders, true);
    });
  });
}
