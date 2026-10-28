import 'package:flutter/material.dart';

class LoanScheduleRow {
  final int month;
  final String date;
  final double payment;
  final double principal;
  final double interest;
  final double remainingBalance;
  final bool isPaid;

  LoanScheduleRow({
    required this.month,
    required this.date,
    required this.payment,
    required this.principal,
    required this.interest,
    required this.remainingBalance,
    this.isPaid = false,
  });

  factory LoanScheduleRow.fromJson(Map<String, dynamic> json) {
    return LoanScheduleRow(
      month: (json['month'] as num?)?.toInt() ?? 0,
      date: json['date']?.toString() ?? '',
      payment: (json['payment'] as num?)?.toDouble() ?? 0.0,
      principal: (json['principal'] as num?)?.toDouble() ?? 0.0,
      interest: (json['interest'] as num?)?.toDouble() ?? 0.0,
      remainingBalance: (json['remaining_balance'] as num?)?.toDouble() ?? 0.0,
      isPaid: json['is_paid'] == true,
    );
  }
}

class LoanCalculationResult {
  final double totalAmount;
  final double downPayment;
  final double principalAmount;
  final double interestRate;
  final int termMonths;
  final String paymentType;
  final double monthlyPayment;
  final double firstMonthPayment;
  final double lastMonthPayment;
  final double totalInterest;
  final double totalPayout;
  final List<LoanScheduleRow> schedule;

  LoanCalculationResult({
    required this.totalAmount,
    required this.downPayment,
    required this.principalAmount,
    required this.interestRate,
    required this.termMonths,
    required this.paymentType,
    required this.monthlyPayment,
    required this.firstMonthPayment,
    required this.lastMonthPayment,
    required this.totalInterest,
    required this.totalPayout,
    required this.schedule,
  });

  factory LoanCalculationResult.fromJson(Map<String, dynamic> json) {
    final scheduleJson = json['schedule'] as List<dynamic>? ?? [];
    return LoanCalculationResult(
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      downPayment: (json['down_payment'] as num?)?.toDouble() ?? 0.0,
      principalAmount: (json['principal_amount'] as num?)?.toDouble() ?? 0.0,
      interestRate: (json['interest_rate'] as num?)?.toDouble() ?? 0.0,
      termMonths: (json['term_months'] as num?)?.toInt() ?? 0,
      paymentType: json['payment_type']?.toString() ?? 'annuity',
      monthlyPayment: (json['monthly_payment'] as num?)?.toDouble() ?? 0.0,
      firstMonthPayment:
          (json['first_month_payment'] as num?)?.toDouble() ?? 0.0,
      lastMonthPayment: (json['last_month_payment'] as num?)?.toDouble() ?? 0.0,
      totalInterest: (json['total_interest'] as num?)?.toDouble() ?? 0.0,
      totalPayout: (json['total_payout'] as num?)?.toDouble() ?? 0.0,
      schedule: scheduleJson
          .map((e) => LoanScheduleRow.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LoanPayment {
  final String id;
  final String loanId;
  final String? accountId;
  final String? accountName;
  final String? transactionId;
  final double amount;
  final double principalPart;
  final double interestPart;
  final DateTime? paymentDate;
  final bool isEarly;
  final String? earlyType;
  final String? notes;

  LoanPayment({
    required this.id,
    required this.loanId,
    this.accountId,
    this.accountName,
    this.transactionId,
    required this.amount,
    required this.principalPart,
    required this.interestPart,
    this.paymentDate,
    required this.isEarly,
    this.earlyType,
    this.notes,
  });

  factory LoanPayment.fromJson(Map<String, dynamic> json) {
    return LoanPayment(
      id: json['id']?.toString() ?? '',
      loanId: json['loan_id']?.toString() ?? '',
      accountId: json['account_id']?.toString(),
      accountName: json['account_name']?.toString(),
      transactionId: json['transaction_id']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      principalPart: (json['principal_part'] as num?)?.toDouble() ?? 0.0,
      interestPart: (json['interest_part'] as num?)?.toDouble() ?? 0.0,
      paymentDate: json['payment_date'] != null
          ? DateTime.tryParse(json['payment_date'].toString())
          : null,
      isEarly: json['is_early'] == true,
      earlyType: json['early_type']?.toString(),
      notes: json['notes']?.toString(),
    );
  }
}

class Loan {
  final String id;
  final String name;
  final String? bankName;
  final String? currencyId;
  final String currencyCode;
  final String currencySymbol;
  final String? accountId;
  final String? accountName;
  final double totalAmount;
  final double downPayment;
  final double principalAmount;
  final double interestRate;
  final int termMonths;
  final int remainingTermMonths;
  final String paymentType; // 'annuity', 'differentiated'
  final String startDate;
  final int paymentDay;
  final double monthlyPayment;
  final double totalInterest;
  final double totalPayout;
  final double paidPrincipal;
  final double paidInterest;
  final double totalPaid;
  final double remainingPrincipal;
  final double progressPercentage;
  final String? nextPaymentDate;
  final int? daysUntilNextPayment;
  final String status; // 'active', 'paid_off', 'archived'
  final String? notes;
  final int paymentsCount;
  final List<LoanScheduleRow>? schedule;
  final List<LoanPayment>? payments;

  Loan({
    required this.id,
    required this.name,
    this.bankName,
    this.currencyId,
    required this.currencyCode,
    required this.currencySymbol,
    this.accountId,
    this.accountName,
    required this.totalAmount,
    required this.downPayment,
    required this.principalAmount,
    required this.interestRate,
    required this.termMonths,
    required this.remainingTermMonths,
    required this.paymentType,
    required this.startDate,
    required this.paymentDay,
    required this.monthlyPayment,
    required this.totalInterest,
    required this.totalPayout,
    required this.paidPrincipal,
    required this.paidInterest,
    required this.totalPaid,
    required this.remainingPrincipal,
    required this.progressPercentage,
    this.nextPaymentDate,
    this.daysUntilNextPayment,
    required this.status,
    this.notes,
    required this.paymentsCount,
    this.schedule,
    this.payments,
  });

  bool get isActive => status == 'active';
  bool get isPaidOff => status == 'paid_off';
  bool get isAnnuity => paymentType == 'annuity';

  LoanPayment? get oversizedRegularPayment {
    for (final payment in payments ?? const <LoanPayment>[]) {
      if (!payment.isEarly && payment.amount > monthlyPayment * 1.5) {
        return payment;
      }
    }

    return null;
  }

  Color get statusColor {
    switch (status) {
      case 'paid_off':
        return Colors.green;
      case 'archived':
        return Colors.grey;
      case 'active':
      default:
        return Colors.blue;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'paid_off':
        return 'Погашен';
      case 'archived':
        return 'В архиве';
      case 'active':
      default:
        return 'Активен';
    }
  }

  factory Loan.fromJson(Map<String, dynamic> json) {
    final scheduleJson = json['schedule'] as List<dynamic>?;
    final paymentsJson = json['payments'] as List<dynamic>?;

    return Loan(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      bankName: json['bank_name']?.toString(),
      currencyId: json['currency_id']?.toString(),
      currencyCode: json['currency_code']?.toString() ?? 'KGS',
      currencySymbol: json['currency_symbol']?.toString() ?? 'сом',
      accountId: json['account_id']?.toString(),
      accountName: json['account_name']?.toString(),
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      downPayment: (json['down_payment'] as num?)?.toDouble() ?? 0.0,
      principalAmount: (json['principal_amount'] as num?)?.toDouble() ?? 0.0,
      interestRate: (json['interest_rate'] as num?)?.toDouble() ?? 0.0,
      termMonths: (json['term_months'] as num?)?.toInt() ?? 0,
      remainingTermMonths:
          (json['remaining_term_months'] as num?)?.toInt() ??
          (json['term_months'] as num?)?.toInt() ??
          0,
      paymentType: json['payment_type']?.toString() ?? 'annuity',
      startDate: json['start_date']?.toString() ?? '',
      paymentDay: (json['payment_day'] as num?)?.toInt() ?? 1,
      monthlyPayment: (json['monthly_payment'] as num?)?.toDouble() ?? 0.0,
      totalInterest: (json['total_interest'] as num?)?.toDouble() ?? 0.0,
      totalPayout: (json['total_payout'] as num?)?.toDouble() ?? 0.0,
      paidPrincipal: (json['paid_principal'] as num?)?.toDouble() ?? 0.0,
      paidInterest: (json['paid_interest'] as num?)?.toDouble() ?? 0.0,
      totalPaid: (json['total_paid'] as num?)?.toDouble() ?? 0.0,
      remainingPrincipal:
          (json['remaining_principal'] as num?)?.toDouble() ?? 0.0,
      progressPercentage:
          (json['progress_percentage'] as num?)?.toDouble() ?? 0.0,
      nextPaymentDate: json['next_payment_date']?.toString(),
      daysUntilNextPayment: (json['days_until_next_payment'] as num?)?.toInt(),
      status: json['status']?.toString() ?? 'active',
      notes: json['notes']?.toString(),
      paymentsCount: (json['payments_count'] as num?)?.toInt() ?? 0,
      schedule: scheduleJson
          ?.map((e) => LoanScheduleRow.fromJson(e as Map<String, dynamic>))
          .toList(),
      payments: paymentsJson
          ?.map((e) => LoanPayment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LoansSummary {
  final int totalLoans;
  final int activeLoans;
  final double totalDebtRemaining;
  final double totalMonthlyCommitment;
  final List<Loan> items;

  LoansSummary({
    required this.totalLoans,
    required this.activeLoans,
    required this.totalDebtRemaining,
    required this.totalMonthlyCommitment,
    required this.items,
  });

  factory LoansSummary.fromJson(Map<String, dynamic> json) {
    final list = json['items'] as List<dynamic>? ?? [];
    return LoansSummary(
      totalLoans: (json['total_loans'] as num?)?.toInt() ?? 0,
      activeLoans: (json['active_loans'] as num?)?.toInt() ?? 0,
      totalDebtRemaining:
          (json['total_debt_remaining'] as num?)?.toDouble() ?? 0.0,
      totalMonthlyCommitment:
          (json['total_monthly_commitment'] as num?)?.toDouble() ?? 0.0,
      items: list.map((e) => Loan.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}
