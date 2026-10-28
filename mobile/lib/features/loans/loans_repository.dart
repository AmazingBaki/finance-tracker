import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../models/loan.dart';

class LoansRepository {
  LoansRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<LoanCalculationResult> calculate({
    required double totalAmount,
    double downPayment = 0,
    required double interestRate,
    required int termMonths,
    String paymentType = 'annuity',
    String? startDate,
    int paymentDay = 1,
  }) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/loans/calculate',
        data: {
          'total_amount': totalAmount,
          'down_payment': downPayment,
          'interest_rate': interestRate,
          'term_months': termMonths,
          'payment_type': paymentType,
          'start_date': startDate,
          'payment_day': paymentDay,
        },
      );

      return LoanCalculationResult.fromJson(
        res.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<LoansSummary> getLoans() async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>('/loans');
      return LoansSummary.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Loan> getLoan(String id) async {
    try {
      final res = await _apiClient.dio.get<Map<String, dynamic>>('/loans/$id');
      return Loan.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Loan> createLoan({
    required String name,
    String? bankName,
    String? currencyId,
    String? accountId,
    required double totalAmount,
    double downPayment = 0,
    required double interestRate,
    required int termMonths,
    String paymentType = 'annuity',
    required String startDate,
    int paymentDay = 1,
    String? notes,
  }) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/loans',
        data: {
          'name': name,
          if (bankName != null && bankName.isNotEmpty) 'bank_name': bankName,
          'currency_id': ?currencyId,
          'account_id': ?accountId,
          'total_amount': totalAmount,
          'down_payment': downPayment,
          'interest_rate': interestRate,
          'term_months': termMonths,
          'payment_type': paymentType,
          'start_date': startDate,
          'payment_day': paymentDay,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
      );

      return Loan.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Loan> updateLoan(
    String id, {
    String? name,
    String? bankName,
    String? accountId,
    int? paymentDay,
    String? status,
    String? notes,
  }) async {
    try {
      final res = await _apiClient.dio.put<Map<String, dynamic>>(
        '/loans/$id',
        data: {
          'name': ?name,
          'bank_name': ?bankName,
          'account_id': ?accountId,
          'payment_day': ?paymentDay,
          'status': ?status,
          'notes': ?notes,
        },
      );

      return Loan.fromJson(res.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteLoan(String id) async {
    try {
      await _apiClient.dio.delete('/loans/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> addPayment(
    String loanId, {
    required double amount,
    double? principalPart,
    double? interestPart,
    String? accountId,
    String? paymentDate,
    bool isEarly = false,
    String? earlyType,
    String? notes,
  }) async {
    try {
      final res = await _apiClient.dio.post<Map<String, dynamic>>(
        '/loans/$loanId/payments',
        data: {
          'amount': amount,
          'principal_part': ?principalPart,
          'interest_part': ?interestPart,
          'account_id': ?accountId,
          'payment_date': ?paymentDate,
          'is_early': isEarly,
          'early_type': ?earlyType,
          'notes': ?notes,
        },
      );

      final data = res.data!['data'] as Map<String, dynamic>;
      return {
        'payment': LoanPayment.fromJson(
          data['payment'] as Map<String, dynamic>,
        ),
        'loan': Loan.fromJson(data['loan'] as Map<String, dynamic>),
      };
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> convertPaymentToEarly(
    String loanId,
    String paymentId, {
    required String earlyType,
  }) async {
    try {
      final res = await _apiClient.dio.patch<Map<String, dynamic>>(
        '/loans/$loanId/payments/$paymentId/early',
        data: {'early_type': earlyType},
      );
      final data = res.data!['data'] as Map<String, dynamic>;

      return {
        'payment': LoanPayment.fromJson(
          data['payment'] as Map<String, dynamic>,
        ),
        'loan': Loan.fromJson(data['loan'] as Map<String, dynamic>),
      };
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
