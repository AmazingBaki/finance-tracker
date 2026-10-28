import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../models/statement_import.dart';
import 'imports_repository.dart';

class ImportsController extends ChangeNotifier {
  ImportsController(this._repository);

  final ImportsRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;

  String? _selectedFilePath;
  String? _selectedFileName;
  int? _selectedFileSize;

  ImportPreviewResponse? _preview;
  ImportConfirmResult? _lastResult;
  List<StatementImportHistoryItem> _history = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get selectedFilePath => _selectedFilePath;
  String? get selectedFileName => _selectedFileName;
  int? get selectedFileSize => _selectedFileSize;

  ImportPreviewResponse? get preview => _preview;
  ImportConfirmResult? get lastResult => _lastResult;
  List<StatementImportHistoryItem> get history => _history;

  int get selectedCount => _preview?.rows.where((r) => r.selected).length ?? 0;

  double get selectedTotalIncome =>
      _preview?.rows
          .where((r) => r.selected && r.type == 'income')
          .fold<double>(0.0, (sum, r) => sum + r.amount) ??
      0.0;

  double get selectedTotalExpense =>
      _preview?.rows
          .where((r) => r.selected && r.type == 'expense')
          .fold<double>(0.0, (sum, r) => sum + r.amount) ??
      0.0;

  Future<bool> pickFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls', 'csv', 'txt'],
      );

      if (files.isNotEmpty) {
        final file = files.first;
        _selectedFilePath = file.path;
        _selectedFileName = file.name;
        _selectedFileSize = file.lengthSync() ?? await file.length();
        _errorMessage = null;
        _preview = null;
        _lastResult = null;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Не удалось выбрать файл: $e';
      notifyListeners();
      return false;
    }
  }

  void setFile(String path, String name, int size) {
    _selectedFilePath = path;
    _selectedFileName = name;
    _selectedFileSize = size;
    _errorMessage = null;
    _preview = null;
    _lastResult = null;
    notifyListeners();
  }

  void clearFile() {
    _selectedFilePath = null;
    _selectedFileName = null;
    _selectedFileSize = null;
    _preview = null;
    _lastResult = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> generatePreview({
    required String accountId,
    required String bank,
  }) async {
    if (_selectedFilePath == null || _selectedFileName == null) {
      _errorMessage = 'Сначала выберите файл банковской выписки';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _preview = await _repository.preview(
        accountId: accountId,
        filePath: _selectedFilePath!,
        fileName: _selectedFileName!,
        bank: bank,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  void toggleRow(int index) {
    if (_preview == null || index < 0 || index >= _preview!.rows.length) return;
    _preview!.rows[index].selected = !_preview!.rows[index].selected;
    notifyListeners();
  }

  void selectAll(bool selected) {
    if (_preview == null) return;
    for (final row in _preview!.rows) {
      row.selected = selected;
    }
    notifyListeners();
  }

  void selectOnlyNonDuplicates() {
    if (_preview == null) return;
    for (final row in _preview!.rows) {
      row.selected = !row.isDuplicate;
    }
    notifyListeners();
  }

  void updateRowCategory(int index, String? categoryId) {
    if (_preview == null || index < 0 || index >= _preview!.rows.length) return;
    _preview!.rows[index].categoryId = categoryId;
    notifyListeners();
  }

  Future<bool> confirmImport({
    required String accountId,
    required String bank,
  }) async {
    if (_preview == null || _selectedFileName == null) {
      _errorMessage = 'Нет данных для импорта';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _lastResult = await _repository.confirm(
        accountId: accountId,
        bank: bank,
        fileName: _selectedFileName!,
        rows: _preview!.rows,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> loadHistory() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _history = await _repository.getHistory();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void reset() {
    _isLoading = false;
    _errorMessage = null;
    _selectedFilePath = null;
    _selectedFileName = null;
    _selectedFileSize = null;
    _preview = null;
    _lastResult = null;
    notifyListeners();
  }
}
