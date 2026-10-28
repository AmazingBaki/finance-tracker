class NotificationPreference {
  const NotificationPreference({
    this.budgetAlerts = true,
    this.loanReminders = true,
    this.debtReminders = true,
    this.goalMilestones = true,
    this.monthlyReports = true,
    this.recurringReminders = true,
    this.remindDaysBefore = 3,
  });

  final bool budgetAlerts;
  final bool loanReminders;
  final bool debtReminders;
  final bool goalMilestones;
  final bool monthlyReports;
  final bool recurringReminders;
  final int remindDaysBefore;

  factory NotificationPreference.fromJson(Map<String, dynamic> json) {
    return NotificationPreference(
      budgetAlerts: json['budget_alerts'] == true || json['budget_alerts'] == 1,
      loanReminders:
          json['loan_reminders'] == true || json['loan_reminders'] == 1,
      debtReminders:
          json['debt_reminders'] == true || json['debt_reminders'] == 1,
      goalMilestones:
          json['goal_milestones'] == true || json['goal_milestones'] == 1,
      monthlyReports:
          json['monthly_reports'] == true || json['monthly_reports'] == 1,
      recurringReminders:
          json['recurring_reminders'] == true ||
          json['recurring_reminders'] == 1,
      remindDaysBefore:
          int.tryParse(json['remind_days_before']?.toString() ?? '3') ?? 3,
    );
  }

  Map<String, dynamic> toJson() => {
    'budget_alerts': budgetAlerts,
    'loan_reminders': loanReminders,
    'debt_reminders': debtReminders,
    'goal_milestones': goalMilestones,
    'monthly_reports': monthlyReports,
    'recurring_reminders': recurringReminders,
    'remind_days_before': remindDaysBefore,
  };

  NotificationPreference copyWith({
    bool? budgetAlerts,
    bool? loanReminders,
    bool? debtReminders,
    bool? goalMilestones,
    bool? monthlyReports,
    bool? recurringReminders,
    int? remindDaysBefore,
  }) {
    return NotificationPreference(
      budgetAlerts: budgetAlerts ?? this.budgetAlerts,
      loanReminders: loanReminders ?? this.loanReminders,
      debtReminders: debtReminders ?? this.debtReminders,
      goalMilestones: goalMilestones ?? this.goalMilestones,
      monthlyReports: monthlyReports ?? this.monthlyReports,
      recurringReminders: recurringReminders ?? this.recurringReminders,
      remindDaysBefore: remindDaysBefore ?? this.remindDaysBefore,
    );
  }
}
