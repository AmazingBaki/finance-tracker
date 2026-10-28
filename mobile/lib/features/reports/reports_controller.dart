import 'package:flutter/foundation.dart';

import '../../models/report_models.dart';
import 'reports_repository.dart';

enum PeriodPreset {
  thisWeek('Неделя'),
  thisMonth('Месяц'),
  threeMonths('3 месяца'),
  thisYear('Год'),
  lastMonth('Прошлый месяц'),
  lastYear('Прошлый год'),
  custom('Произвольно');

  const PeriodPreset(this.label);
  final String label;
}

class ReportsController extends ChangeNotifier {
  ReportsController(this._repository) {
    _applyPreset(PeriodPreset.thisMonth);
  }

  final ReportsRepository _repository;

  PeriodPreset _preset = PeriodPreset.thisMonth;
  PeriodPreset get preset => _preset;

  late DateTime _fromDate;
  DateTime get fromDate => _fromDate;

  late DateTime _toDate;
  DateTime get toDate => _toDate;

  int _selectedYear = DateTime.now().year;
  int get selectedYear => _selectedYear;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  SummaryReport? _summary;
  SummaryReport? get summary => _summary;

  CategoryReport? _expenseCategories;
  CategoryReport? get expenseCategories => _expenseCategories;

  CategoryReport? _incomeCategories;
  CategoryReport? get incomeCategories => _incomeCategories;

  List<AccountReportItem> _accounts = [];
  List<AccountReportItem> get accounts => _accounts;

  List<MonthlyReportItem> _monthlyData = [];
  List<MonthlyReportItem> get monthlyData => _monthlyData;

  List<TopTransactionItem> _topTransactions = [];
  List<TopTransactionItem> get topTransactions => _topTransactions;

  ComparisonReport? _comparison;
  ComparisonReport? get comparison => _comparison;

  void selectPreset(PeriodPreset preset) {
    _preset = preset;
    _applyPreset(preset);
    loadReports();
  }

  void setCustomRange(DateTime from, DateTime to) {
    _preset = PeriodPreset.custom;
    _fromDate = DateTime(from.year, from.month, from.day);
    _toDate = DateTime(to.year, to.month, to.day, 23, 59, 59);
    loadReports();
  }

  void setSelectedYear(int year) {
    _selectedYear = year;
    loadMonthlyData();
  }

  Future<void> loadReports() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final targetMonth = _fromDate.month;
      final targetYear = _fromDate.year;

      final results = await Future.wait([
        _repository.getSummary(_fromDate, _toDate),
        _repository.getByCategory(_fromDate, _toDate, type: 'expense'),
        _repository.getByCategory(_fromDate, _toDate, type: 'income'),
        _repository.getByAccount(_fromDate, _toDate),
        _repository.getMonthly(_selectedYear),
        _repository.getTopTransactions(_fromDate, _toDate, limit: 10),
        _repository.getComparison(targetMonth, targetYear),
      ]);

      _summary = results[0] as SummaryReport;
      _expenseCategories = results[1] as CategoryReport;
      _incomeCategories = results[2] as CategoryReport;
      _accounts = results[3] as List<AccountReportItem>;
      _monthlyData = results[4] as List<MonthlyReportItem>;
      _topTransactions = results[5] as List<TopTransactionItem>;
      _comparison = results[6] as ComparisonReport;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMonthlyData() async {
    try {
      _monthlyData = await _repository.getMonthly(_selectedYear);
      notifyListeners();
    } catch (e) {
      // Keep existing data
    }
  }

  void _applyPreset(PeriodPreset preset) {
    final now = DateTime.now();
    switch (preset) {
      case PeriodPreset.thisWeek:
        final weekday = now.weekday; // 1 = Mon, 7 = Sun
        final monday = now.subtract(Duration(days: weekday - 1));
        final sunday = monday.add(const Duration(days: 6));
        _fromDate = DateTime(monday.year, monday.month, monday.day);
        _toDate = DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59);
        _selectedYear = now.year;
        break;
      case PeriodPreset.thisMonth:
        _fromDate = DateTime(now.year, now.month, 1);
        _toDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        _selectedYear = now.year;
        break;
      case PeriodPreset.threeMonths:
        _fromDate = DateTime(now.year, now.month - 2, 1);
        _toDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        _selectedYear = now.year;
        break;
      case PeriodPreset.thisYear:
        _fromDate = DateTime(now.year, 1, 1);
        _toDate = DateTime(now.year, 12, 31, 23, 59, 59);
        _selectedYear = now.year;
        break;
      case PeriodPreset.lastMonth:
        _fromDate = DateTime(now.year, now.month - 1, 1);
        _toDate = DateTime(now.year, now.month, 0, 23, 59, 59);
        _selectedYear = _fromDate.year;
        break;
      case PeriodPreset.lastYear:
        _fromDate = DateTime(now.year - 1, 1, 1);
        _toDate = DateTime(now.year - 1, 12, 31, 23, 59, 59);
        _selectedYear = now.year - 1;
        break;
      case PeriodPreset.custom:
        break;
    }
  }
}
