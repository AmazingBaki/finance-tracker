import 'package:flutter/material.dart';

import 'category.dart';
import 'currency.dart';

class Budget {
  final String id;
  final String name;
  final double amount;
  final String periodType; // monthly, yearly, custom
  final DateTime startDate;
  final DateTime endDate;
  final bool rolloverUnused;
  final bool notifyAt80;
  final bool notifyAt100;
  final double spent;
  final double rollover;
  final double effectiveAmount;
  final double remaining;
  final double overspent;
  final double percentage;
  final String status; // normal, warning, exceeded
  final Category? category;
  final Currency? currency;

  Budget({
    required this.id,
    required this.name,
    required this.amount,
    required this.periodType,
    required this.startDate,
    required this.endDate,
    required this.rolloverUnused,
    required this.notifyAt80,
    required this.notifyAt100,
    required this.spent,
    required this.rollover,
    required this.effectiveAmount,
    required this.remaining,
    required this.overspent,
    required this.percentage,
    required this.status,
    this.category,
    this.currency,
  });

  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      periodType: json['period_type']?.toString() ?? 'monthly',
      startDate:
          DateTime.tryParse(json['start_date']?.toString() ?? '') ??
          DateTime.now(),
      endDate:
          DateTime.tryParse(json['end_date']?.toString() ?? '') ??
          DateTime.now(),
      rolloverUnused: json['rollover_unused'] == true,
      notifyAt80: json['notify_at_80'] == true,
      notifyAt100: json['notify_at_100'] == true,
      spent: (json['spent'] as num?)?.toDouble() ?? 0.0,
      rollover: (json['rollover'] as num?)?.toDouble() ?? 0.0,
      effectiveAmount: (json['effective_amount'] as num?)?.toDouble() ?? 0.0,
      remaining: (json['remaining'] as num?)?.toDouble() ?? 0.0,
      overspent: (json['overspent'] as num?)?.toDouble() ?? 0.0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'normal',
      category: json['category'] != null
          ? Category.fromJson(json['category'])
          : null,
      currency: json['currency'] != null
          ? Currency.fromJson(json['currency'])
          : null,
    );
  }

  Color get statusColor {
    switch (status) {
      case 'exceeded':
        return Colors.red;
      case 'warning':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'exceeded':
        return 'Лимит превышен!';
      case 'warning':
        return 'Внимание: > 80%';
      default:
        return 'В норме';
    }
  }

  String get periodLabel {
    switch (periodType) {
      case 'yearly':
        return 'Годовой';
      case 'custom':
        return 'Период';
      default:
        return 'Месячный';
    }
  }

  int get remainingDays {
    final now = DateTime.now();
    final diff = endDate
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    return diff < 0 ? 0 : diff;
  }
}
