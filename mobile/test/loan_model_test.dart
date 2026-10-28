import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker_mobile/models/loan.dart';

void main() {
  group('Loan Models Test', () {
    test('LoanScheduleRow parses from JSON correctly', () {
      final json = {
        'month': 1,
        'date': '2026-11-01',
        'payment': 18829.0,
        'principal': 14829.0,
        'interest': 4000.0,
        'remaining_balance': 385171.0,
        'is_paid': true,
      };

      final row = LoanScheduleRow.fromJson(json);
      expect(row.month, 1);
      expect(row.date, '2026-11-01');
      expect(row.payment, 18829.0);
      expect(row.principal, 14829.0);
      expect(row.interest, 4000.0);
      expect(row.remainingBalance, 385171.0);
      expect(row.isPaid, true);
    });

    test('LoanCalculationResult parses from JSON correctly', () {
      final json = {
        'total_amount': 1000000,
        'down_payment': 200000,
        'principal_amount': 800000,
        'interest_rate': 14.5,
        'term_months': 60,
        'payment_type': 'annuity',
        'monthly_payment': 18829.0,
        'first_month_payment': 18829.0,
        'last_month_payment': 18829.0,
        'total_interest': 329740.0,
        'total_payout': 1129740.0,
        'schedule': [
          {
            'month': 1,
            'date': '2026-11-01',
            'payment': 18829.0,
            'principal': 9162.0,
            'interest': 9667.0,
            'remaining_balance': 790838.0,
            'is_paid': false,
          },
        ],
      };

      final res = LoanCalculationResult.fromJson(json);
      expect(res.principalAmount, 800000.0);
      expect(res.monthlyPayment, 18829.0);
      expect(res.totalInterest, 329740.0);
      expect(res.schedule.length, 1);
      expect(res.schedule.first.month, 1);
    });

    test('Loan parses from JSON and evaluates getters', () {
      final json = {
        'id': 'loan-uuid-1',
        'name': 'Ипотека на квартиру',
        'bank_name': 'Демир Банк',
        'currency_code': 'KGS',
        'currency_symbol': 'сом',
        'total_amount': 3000000,
        'down_payment': 600000,
        'principal_amount': 2400000,
        'interest_rate': 14.0,
        'term_months': 120,
        'payment_type': 'annuity',
        'start_date': '2026-10-01',
        'payment_day': 10,
        'monthly_payment': 37280.0,
        'total_interest': 2073600.0,
        'total_payout': 4473600.0,
        'paid_principal': 240000.0,
        'paid_interest': 132000.0,
        'total_paid': 372000.0,
        'remaining_principal': 2160000.0,
        'progress_percentage': 10.0,
        'next_payment_date': '2026-11-10',
        'days_until_next_payment': 17,
        'status': 'active',
        'payments_count': 3,
      };

      final loan = Loan.fromJson(json);
      expect(loan.id, 'loan-uuid-1');
      expect(loan.name, 'Ипотека на квартиру');
      expect(loan.isActive, true);
      expect(loan.isPaidOff, false);
      expect(loan.isAnnuity, true);
      expect(loan.remainingPrincipal, 2160000.0);
      expect(loan.progressPercentage, 10.0);
      expect(loan.statusLabel, 'Активен');
    });

    test('LoansSummary parses items list and metrics', () {
      final json = {
        'total_loans': 2,
        'active_loans': 1,
        'total_debt_remaining': 500000.0,
        'total_monthly_commitment': 15000.0,
        'items': [
          {
            'id': 'l1',
            'name': 'Кредит 1',
            'total_amount': 600000,
            'down_payment': 100000,
            'principal_amount': 500000,
            'interest_rate': 12.0,
            'term_months': 24,
            'payment_type': 'annuity',
            'start_date': '2026-10-01',
            'payment_day': 1,
            'monthly_payment': 23536.0,
            'total_interest': 64864.0,
            'total_payout': 564864.0,
            'paid_principal': 0.0,
            'paid_interest': 0.0,
            'total_paid': 0.0,
            'remaining_principal': 500000.0,
            'progress_percentage': 0.0,
            'status': 'active',
            'payments_count': 0,
          },
        ],
      };

      final summary = LoansSummary.fromJson(json);
      expect(summary.totalLoans, 2);
      expect(summary.activeLoans, 1);
      expect(summary.totalDebtRemaining, 500000.0);
      expect(summary.totalMonthlyCommitment, 15000.0);
      expect(summary.items.length, 1);
      expect(summary.items.first.name, 'Кредит 1');
    });
  });
}
