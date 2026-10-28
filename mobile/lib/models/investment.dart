import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';

import 'account.dart';
import 'currency.dart';

double _toDouble(dynamic val) {
  if (val == null) return 0.0;
  if (val is num) return val.toDouble();
  if (val is String) return double.tryParse(val.trim()) ?? 0.0;
  return 0.0;
}

int _toInt(dynamic val) {
  if (val == null) return 0;
  if (val is num) return val.toInt();
  if (val is String) return int.tryParse(val.trim()) ?? 0;
  return 0;
}

class Investment {
  final String id;
  final String type; // deposit, bond, stock, other
  final String title;
  final double amount;
  final double interestRate;
  final DateTime startDate;
  final DateTime? endDate;
  final String
  payoutPeriod; // monthly, quarterly, semi_annual, annual, at_maturity
  final bool isCapitalized;
  final String? notes;
  final String status; // active, closed
  final Currency? currency;
  final Account? account;

  // Analytics
  final int totalDays;
  final int daysPassed;
  final int daysRemaining;
  final double progressPercentage;
  final double projectedProfit;
  final double totalProjectedAmount;
  final double currentEarned;
  final double periodicPayout;
  final DateTime? nextPayoutDate;
  final bool isMatured;

  Investment({
    required this.id,
    required this.type,
    required this.title,
    required this.amount,
    required this.interestRate,
    required this.startDate,
    this.endDate,
    required this.payoutPeriod,
    required this.isCapitalized,
    this.notes,
    required this.status,
    this.currency,
    this.account,
    required this.totalDays,
    required this.daysPassed,
    required this.daysRemaining,
    required this.progressPercentage,
    required this.projectedProfit,
    required this.totalProjectedAmount,
    required this.currentEarned,
    required this.periodicPayout,
    this.nextPayoutDate,
    required this.isMatured,
  });

  bool get isDeposit => type == 'deposit';
  bool get isBond => type == 'bond';
  bool get isActive => status == 'active';

  String get typeLabel {
    switch (type) {
      case 'deposit':
        return 'Депозит';
      case 'bond':
        return 'Облигация';
      case 'stock':
        return 'Акция';
      default:
        return 'Актив';
    }
  }

  IconData get typeIcon {
    switch (type) {
      case 'deposit':
        return PhosphorIconsRegular.bank;
      case 'bond':
        return PhosphorIconsRegular.receipt;
      case 'stock':
        return PhosphorIconsRegular.trendUp;
      default:
        return PhosphorIconsRegular.piggyBank;
    }
  }

  Color get typeColor {
    switch (type) {
      case 'deposit':
        return const Color(0xFF00A389); // Emerald
      case 'bond':
        return const Color(0xFF3B82F6); // Blue
      case 'stock':
        return const Color(0xFF8B5CF6); // Purple
      default:
        return const Color(0xFFF59E0B); // Amber
    }
  }

  String get payoutPeriodLabel {
    switch (payoutPeriod) {
      case 'monthly':
        return 'Ежемесячно';
      case 'quarterly':
        return 'Ежеквартально';
      case 'semi_annual':
        return 'Раз в полгода';
      case 'annual':
        return 'Ежегодно';
      case 'at_maturity':
      default:
        return 'В конце срока';
    }
  }

  factory Investment.fromJson(Map<String, dynamic> json) {
    final analytics = (json['analytics'] as Map<String, dynamic>?) ?? {};

    DateTime? parsedEndDate;
    if (json['end_date'] != null && json['end_date'].toString().isNotEmpty) {
      parsedEndDate = DateTime.tryParse(json['end_date'].toString());
    }

    DateTime? parsedNextPayout;
    if (analytics['next_payout_date'] != null &&
        analytics['next_payout_date'].toString().isNotEmpty) {
      parsedNextPayout = DateTime.tryParse(
        analytics['next_payout_date'].toString(),
      );
    }

    return Investment(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'deposit',
      title: json['title']?.toString() ?? '',
      amount: _toDouble(json['amount']),
      interestRate: _toDouble(json['interest_rate']),
      startDate:
          DateTime.tryParse(json['start_date']?.toString() ?? '') ??
          DateTime.now(),
      endDate: parsedEndDate,
      payoutPeriod: json['payout_period']?.toString() ?? 'at_maturity',
      isCapitalized: json['is_capitalized'] == true,
      notes: json['notes']?.toString(),
      status: json['status']?.toString() ?? 'active',
      currency: json['currency'] is Map<String, dynamic>
          ? Currency.fromJson(json['currency'] as Map<String, dynamic>)
          : null,
      account: json['account'] is Map<String, dynamic>
          ? Account.fromJson(json['account'] as Map<String, dynamic>)
          : null,
      totalDays: _toInt(analytics['total_days']).clamp(1, 999999),
      daysPassed: _toInt(analytics['days_passed']),
      daysRemaining: _toInt(analytics['days_remaining']),
      progressPercentage: _toDouble(analytics['progress_percentage']),
      projectedProfit: _toDouble(analytics['projected_profit']),
      totalProjectedAmount: _toDouble(analytics['total_projected_amount']),
      currentEarned: _toDouble(analytics['current_earned']),
      periodicPayout: _toDouble(analytics['periodic_payout']),
      nextPayoutDate: parsedNextPayout,
      isMatured: analytics['is_matured'] == true,
    );
  }
}

class InvestmentSummary {
  final double totalInvested;
  final double totalProjectedProfit;
  final double totalCurrentEarned;
  final double averageInterestRate;
  final int activeCount;
  final int depositsCount;
  final int bondsCount;

  InvestmentSummary({
    required this.totalInvested,
    required this.totalProjectedProfit,
    required this.totalCurrentEarned,
    required this.averageInterestRate,
    required this.activeCount,
    required this.depositsCount,
    required this.bondsCount,
  });

  factory InvestmentSummary.fromJson(Map<String, dynamic> json) {
    return InvestmentSummary(
      totalInvested: _toDouble(json['total_invested']),
      totalProjectedProfit: _toDouble(json['total_projected_profit']),
      totalCurrentEarned: _toDouble(json['total_current_earned']),
      averageInterestRate: _toDouble(json['average_interest_rate']),
      activeCount: _toInt(json['active_count']),
      depositsCount: _toInt(json['deposits_count']),
      bondsCount: _toInt(json['bonds_count']),
    );
  }

  factory InvestmentSummary.empty() {
    return InvestmentSummary(
      totalInvested: 0.0,
      totalProjectedProfit: 0.0,
      totalCurrentEarned: 0.0,
      averageInterestRate: 0.0,
      activeCount: 0,
      depositsCount: 0,
      bondsCount: 0,
    );
  }
}
