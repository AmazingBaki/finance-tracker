import 'package:flutter/foundation.dart';

import '../../models/loan.dart';
import 'loans_repository.dart';

class LoansController extends ChangeNotifier {
  LoansController(this._repository);

  final LoansRepository _repository;

  LoansSummary? _summary;
  LoansSummary? get summary => _summary;

  List<Loan> get loans {
    if (_summary == null) return [];
    if (_statusFilter == 'all') return _summary!.items;
    return _summary!.items.where((l) => l.status == _statusFilter).toList();
  }

  String _statusFilter = 'all'; // 'all', 'active', 'paid_off'
  String get statusFilter => _statusFilter;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void setStatusFilter(String filter) {
    _statusFilter = filter;
    notifyListeners();
  }

  Future<void> loadLoans() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _summary = await _repository.getLoans();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<LoanCalculationResult> calculate({
    required double totalAmount,
    double downPayment = 0,
    required double interestRate,
    required int termMonths,
    String paymentType = 'annuity',
    String? startDate,
    int paymentDay = 1,
  }) async {
    return _repository.calculate(
      totalAmount: totalAmount,
      downPayment: downPayment,
      interestRate: interestRate,
      termMonths: termMonths,
      paymentType: paymentType,
      startDate: startDate,
      paymentDay: paymentDay,
    );
  }

  Future<Loan> getLoan(String id) async {
    return _repository.getLoan(id);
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
    final loan = await _repository.createLoan(
      name: name,
      bankName: bankName,
      currencyId: currencyId,
      accountId: accountId,
      totalAmount: totalAmount,
      downPayment: downPayment,
      interestRate: interestRate,
      termMonths: termMonths,
      paymentType: paymentType,
      startDate: startDate,
      paymentDay: paymentDay,
      notes: notes,
    );
    await loadLoans();
    return loan;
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
    final loan = await _repository.updateLoan(
      id,
      name: name,
      bankName: bankName,
      accountId: accountId,
      paymentDay: paymentDay,
      status: status,
      notes: notes,
    );
    await loadLoans();
    return loan;
  }

  Future<void> deleteLoan(String id) async {
    await _repository.deleteLoan(id);
    await loadLoans();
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
    final res = await _repository.addPayment(
      loanId,
      amount: amount,
      principalPart: principalPart,
      interestPart: interestPart,
      accountId: accountId,
      paymentDate: paymentDate,
      isEarly: isEarly,
      earlyType: earlyType,
      notes: notes,
    );
    await loadLoans();
    return res;
  }

  Future<Map<String, dynamic>> convertPaymentToEarly(
    String loanId,
    String paymentId, {
    required String earlyType,
  }) async {
    final result = await _repository.convertPaymentToEarly(
      loanId,
      paymentId,
      earlyType: earlyType,
    );
    await loadLoans();

    return result;
  }
}
