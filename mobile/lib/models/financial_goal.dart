import 'package:flutter/material.dart';

import 'account.dart';
import 'currency.dart';

class FinancialGoal {
  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final DateTime targetDate;
  final String? color;
  final String? icon;
  final String status; // active, completed, archived
  final double remainingAmount;
  final double percentage;
  final int daysRemaining;
  final int monthsRemaining;
  final double monthlyRequired;
  final String? projectedDate;
  final Currency? currency;

  FinancialGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.targetDate,
    this.color,
    this.icon,
    required this.status,
    required this.remainingAmount,
    required this.percentage,
    required this.daysRemaining,
    required this.monthsRemaining,
    required this.monthlyRequired,
    this.projectedDate,
    this.currency,
  });

  factory FinancialGoal.fromJson(Map<String, dynamic> json) {
    return FinancialGoal(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      targetAmount: (json['target_amount'] as num?)?.toDouble() ?? 0.0,
      currentAmount: (json['current_amount'] as num?)?.toDouble() ?? 0.0,
      targetDate:
          DateTime.tryParse(json['target_date']?.toString() ?? '') ??
          DateTime.now(),
      color: json['color']?.toString(),
      icon: json['icon']?.toString(),
      status: json['status']?.toString() ?? 'active',
      remainingAmount: (json['remaining_amount'] as num?)?.toDouble() ?? 0.0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      daysRemaining: (json['days_remaining'] as num?)?.toInt() ?? 0,
      monthsRemaining: (json['months_remaining'] as num?)?.toInt() ?? 1,
      monthlyRequired: (json['monthly_required'] as num?)?.toDouble() ?? 0.0,
      projectedDate: json['projected_date']?.toString(),
      currency: json['currency'] != null
          ? Currency.fromJson(json['currency'])
          : null,
    );
  }

  bool get isCompleted =>
      status == 'completed' || currentAmount >= targetAmount;

  Color get statusColor {
    if (isCompleted) return Colors.green;
    if (status == 'archived') return Colors.grey;
    return const Color(0xFF1976D2);
  }

  String get statusLabel {
    if (isCompleted) return 'Достигнута!';
    if (status == 'archived') return 'В архиве';
    return 'В процессе';
  }
}

class GoalContribution {
  final String id;
  final String goalId;
  final String? accountId;
  final double amount;
  final DateTime date;
  final String? note;
  final Account? account;

  GoalContribution({
    required this.id,
    required this.goalId,
    this.accountId,
    required this.amount,
    required this.date,
    this.note,
    this.account,
  });

  factory GoalContribution.fromJson(Map<String, dynamic> json) {
    return GoalContribution(
      id: json['id']?.toString() ?? '',
      goalId: json['goal_id']?.toString() ?? '',
      accountId: json['account_id']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      note: json['note']?.toString(),
      account: json['account'] != null
          ? Account.fromJson(json['account'])
          : null,
    );
  }
}
