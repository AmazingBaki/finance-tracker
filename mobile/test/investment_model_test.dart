import 'package:finance_tracker_mobile/models/investment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Investment Model Tests', () {
    test('parses deposit json correctly with analytics', () {
      final json = {
        'id': 'inv-123',
        'type': 'deposit',
        'title': 'Оптима Банк Депозит',
        'amount': 100000.0,
        'interest_rate': 14.5,
        'start_date': '2026-01-01',
        'end_date': '2027-01-01',
        'payout_period': 'monthly',
        'is_capitalized': false,
        'notes': 'На 1 год',
        'status': 'active',
        'currency': {
          'id': 'curr-1',
          'code': 'KGS',
          'name': 'Kyrgyzstani Som',
          'symbol': 'сом',
          'decimal_places': 2,
          'is_active': true,
        },
        'analytics': {
          'total_days': 365,
          'days_passed': 100,
          'days_remaining': 265,
          'progress_percentage': 27.4,
          'projected_profit': 14500.0,
          'total_projected_amount': 114500.0,
          'current_earned': 3972.6,
          'periodic_payout': 1208.33,
          'next_payout_date': '2026-05-01',
          'is_matured': false,
        },
      };

      final inv = Investment.fromJson(json);

      expect(inv.id, equals('inv-123'));
      expect(inv.type, equals('deposit'));
      expect(inv.isDeposit, isTrue);
      expect(inv.isBond, isFalse);
      expect(inv.typeLabel, equals('Депозит'));
      expect(inv.payoutPeriodLabel, equals('Ежемесячно'));
      expect(inv.title, equals('Оптима Банк Депозит'));
      expect(inv.amount, equals(100000.0));
      expect(inv.interestRate, equals(14.5));
      expect(inv.currency?.code, equals('KGS'));
      expect(inv.projectedProfit, equals(14500.0));
      expect(inv.totalProjectedAmount, equals(114500.0));
      expect(inv.periodicPayout, equals(1208.33));
      expect(inv.isMatured, isFalse);
    });

    test('parses bond json correctly', () {
      final json = {
        'id': 'bond-456',
        'type': 'bond',
        'title': 'ОАО Кыргызтелеком Выпуск 3',
        'amount': 50000.0,
        'interest_rate': 16.0,
        'start_date': '2026-01-01',
        'end_date': '2028-01-01',
        'payout_period': 'quarterly',
        'is_capitalized': false,
        'status': 'active',
        'analytics': {
          'total_days': 730,
          'days_passed': 50,
          'days_remaining': 680,
          'progress_percentage': 6.8,
          'projected_profit': 16000.0,
          'total_projected_amount': 66000.0,
          'current_earned': 1095.89,
          'periodic_payout': 2000.0,
          'is_matured': false,
        },
      };

      final bond = Investment.fromJson(json);

      expect(bond.id, equals('bond-456'));
      expect(bond.isBond, isTrue);
      expect(bond.isDeposit, isFalse);
      expect(bond.typeLabel, equals('Облигация'));
      expect(bond.payoutPeriodLabel, equals('Ежеквартально'));
      expect(bond.amount, equals(50000.0));
      expect(bond.periodicPayout, equals(2000.0));
    });

    test('parses InvestmentSummary correctly', () {
      final json = {
        'total_invested': 250000.0,
        'total_projected_profit': 35000.0,
        'total_current_earned': 8500.0,
        'average_interest_rate': 14.8,
        'active_count': 3,
        'deposits_count': 2,
        'bonds_count': 1,
      };

      final summary = InvestmentSummary.fromJson(json);

      expect(summary.totalInvested, equals(250000.0));
      expect(summary.totalProjectedProfit, equals(35000.0));
      expect(summary.averageInterestRate, equals(14.8));
      expect(summary.depositsCount, equals(2));
      expect(summary.bondsCount, equals(1));
    });

    test(
      'parses json with String formatted decimals (Laravel Eloquent output)',
      () {
        final json = {
          'id': 'inv-str-1',
          'type': 'deposit',
          'title': 'Депозит со строковыми числами',
          'amount': '100000.0000',
          'interest_rate': '14.5000',
          'start_date': '2026-01-01',
          'end_date': '2027-01-01',
          'payout_period': 'monthly',
          'is_capitalized': false,
          'status': 'active',
          'analytics': {
            'total_days': '365',
            'days_passed': '10',
            'days_remaining': '355',
            'progress_percentage': '2.74',
            'projected_profit': '14500.0000',
            'total_projected_amount': '114500.0000',
            'current_earned': '397.26',
            'periodic_payout': '1208.33',
            'is_matured': false,
          },
        };

        final inv = Investment.fromJson(json);

        expect(inv.amount, equals(100000.0));
        expect(inv.interestRate, equals(14.5));
        expect(inv.totalDays, equals(365));
        expect(inv.projectedProfit, equals(14500.0));
        expect(inv.periodicPayout, equals(1208.33));
      },
    );

    test(
      'parses investment with account even if account currency is missing',
      () {
        final json = {
          'id': 'inv-acc-1',
          'type': 'deposit',
          'title': 'Депозит с привязанным счетом',
          'amount': 50000,
          'interest_rate': 12.0,
          'start_date': '2026-01-01',
          'status': 'active',
          'account': {
            'id': 'acc-1',
            'name': 'Bakai',
            'type': 'bank_account',
            'initial_balance': 0,
            'current_balance': 0,
            'is_archived': false,
          },
        };

        final inv = Investment.fromJson(json);

        expect(inv.account, isNotNull);
        expect(inv.account!.name, equals('Bakai'));
        expect(inv.account!.currency.code, equals('KGS'));
      },
    );
  });
}
