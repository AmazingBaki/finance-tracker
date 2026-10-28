import 'package:finance_tracker_mobile/models/account.dart';
import 'package:finance_tracker_mobile/models/finance_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('account model parses exact backend response', () {
    final account = Account.fromJson({
      'id': 'account-id',
      'name': 'Наличные',
      'type': 'cash',
      'initial_balance': '10000.0000',
      'current_balance': '9000.0000',
      'is_archived': false,
      'currency': {
        'id': 'currency-id',
        'code': 'KGS',
        'name': 'Kyrgyzstani som',
        'symbol': 'сом',
      },
    });

    expect(account.currentBalance, 9000);
    expect(account.currency.code, 'KGS');
  });

  test('transaction model recognizes transfer entries', () {
    final transaction = FinanceTransaction.fromJson({
      'id': 'transaction-id',
      'type': 'transfer_out',
      'amount': '250.0000',
      'transaction_date': '2026-10-23T10:00:00.000000Z',
      'description': 'Между счетами',
      'transfer_id': 'transfer-id',
      'category': null,
      'account': {
        'id': 'account-id',
        'name': 'Наличные',
        'type': 'cash',
        'initial_balance': '1000.0000',
        'current_balance': '750.0000',
        'is_archived': false,
        'currency': {
          'id': 'currency-id',
          'code': 'KGS',
          'name': 'Kyrgyzstani som',
          'symbol': 'сом',
        },
      },
    });

    expect(transaction.isTransfer, isTrue);
    expect(transaction.account.currency.code, 'KGS');
  });

  test('transaction model parses Laravel decimal strings', () {
    final transaction = FinanceTransaction.fromJson({
      'id': 'transaction-id',
      'type': 'expense',
      'amount': '470.0000',
      'amount_in_base_currency': '470.0000',
      'exchange_rate': '1.00000000',
      'transaction_date': '2026-10-27T10:00:00.000000Z',
      'account': {
        'id': 'account-id',
        'name': 'Наличные',
        'type': 'cash',
        'initial_balance': '1000.0000',
        'current_balance': '530.0000',
        'is_archived': false,
        'currency': {
          'id': 'currency-id',
          'code': 'KGS',
          'name': 'Kyrgyzstani som',
          'symbol': 'сом',
        },
      },
    });

    expect(transaction.amountInBaseCurrency, 470);
    expect(transaction.exchangeRate, 1);
  });
}
