import 'package:flutter/material.dart';

import 'account.dart';
import 'currency.dart';

class Debt {
  final String id;
  final String type; // 'i_owe', 'they_owe'
  final String personName;
  final String? personPhone;
  final double amount;
  final double paidAmount;
  final double remainingAmount;
  final double percentage;
  final DateTime issueDate;
  final DateTime? dueDate;
  final String? description;
  final String status; // 'active', 'settled', 'cancelled'
  final bool isSettled;
  final bool isOverdue;
  final int? daysUntilDue;
  final Currency? currency;

  Debt({
    required this.id,
    required this.type,
    required this.personName,
    this.personPhone,
    required this.amount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.percentage,
    required this.issueDate,
    this.dueDate,
    this.description,
    required this.status,
    required this.isSettled,
    required this.isOverdue,
    this.daysUntilDue,
    this.currency,
  });

  factory Debt.fromJson(Map<String, dynamic> json) {
    return Debt(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'they_owe',
      personName: json['person_name']?.toString() ?? '',
      personPhone: json['person_phone']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0.0,
      remainingAmount: (json['remaining_amount'] as num?)?.toDouble() ?? 0.0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      issueDate:
          DateTime.tryParse(json['issue_date']?.toString() ?? '') ??
          DateTime.now(),
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'].toString())
          : null,
      description: json['description']?.toString(),
      status: json['status']?.toString() ?? 'active',
      isSettled: json['is_settled'] == true,
      isOverdue: json['is_overdue'] == true,
      daysUntilDue: (json['days_until_due'] as num?)?.toInt(),
      currency: json['currency'] != null
          ? Currency.fromJson(json['currency'])
          : null,
    );
  }

  bool get isIOwe => type == 'i_owe';

  String get typeLabel => isIOwe ? 'Я должен' : 'Мне должны';

  Color get typeColor => isIOwe ? Colors.deepOrange : Colors.green;

  String get statusLabel {
    if (isSettled) return 'Погашен';
    if (isOverdue) return 'Просрочен!';
    if (paidAmount > 0) return 'Частично';
    return 'Активен';
  }

  Color get statusColor {
    if (isSettled) return Colors.teal;
    if (isOverdue) return Colors.red;
    if (paidAmount > 0) return Colors.amber.shade800;
    return Colors.blue;
  }
}

class DebtPayment {
  final String id;
  final String debtId;
  final String? accountId;
  final double amount;
  final DateTime paymentDate;
  final String? note;
  final Account? account;

  DebtPayment({
    required this.id,
    required this.debtId,
    this.accountId,
    required this.amount,
    required this.paymentDate,
    this.note,
    this.account,
  });

  factory DebtPayment.fromJson(Map<String, dynamic> json) {
    return DebtPayment(
      id: json['id']?.toString() ?? '',
      debtId: json['debt_id']?.toString() ?? '',
      accountId: json['account_id']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      paymentDate:
          DateTime.tryParse(json['payment_date']?.toString() ?? '') ??
          DateTime.now(),
      note: json['note']?.toString(),
      account: json['account'] != null
          ? Account.fromJson(json['account'])
          : null,
    );
  }
}

class DebtSummary {
  final double totalIOwe;
  final double totalTheyOwe;
  final double netBalance;

  DebtSummary({
    required this.totalIOwe,
    required this.totalTheyOwe,
    required this.netBalance,
  });

  factory DebtSummary.fromJson(Map<String, dynamic> json) {
    return DebtSummary(
      totalIOwe: (json['total_i_owe'] as num?)?.toDouble() ?? 0.0,
      totalTheyOwe: (json['total_they_owe'] as num?)?.toDouble() ?? 0.0,
      netBalance: (json['net_balance'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
