class ImportPreviewRow {
  final String tempId;
  final String date;
  final double amount;
  final String type; // 'income' or 'expense'
  final String description;
  final String merchant;
  final String? suggestedCategoryId;
  final String? suggestedCategoryName;
  String? categoryId;
  final bool isDuplicate;
  final String? duplicateReason;
  bool selected;

  ImportPreviewRow({
    required this.tempId,
    required this.date,
    required this.amount,
    required this.type,
    required this.description,
    required this.merchant,
    this.suggestedCategoryId,
    this.suggestedCategoryName,
    this.categoryId,
    required this.isDuplicate,
    this.duplicateReason,
    required this.selected,
  });

  factory ImportPreviewRow.fromJson(Map<String, dynamic> json) {
    return ImportPreviewRow(
      tempId: json['temp_id'] as String? ?? '',
      date: json['date'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: json['type'] as String? ?? 'expense',
      description: json['description'] as String? ?? '',
      merchant: json['merchant'] as String? ?? '',
      suggestedCategoryId: json['suggested_category_id'] as String?,
      suggestedCategoryName: json['suggested_category_name'] as String?,
      categoryId:
          (json['category_id'] ?? json['suggested_category_id']) as String?,
      isDuplicate: json['is_duplicate'] as bool? ?? false,
      duplicateReason: json['duplicate_reason'] as String?,
      selected: json['selected'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toConfirmJson() {
    return {
      'date': date,
      'amount': amount,
      'type': type,
      'description': description,
      'category_id': categoryId,
      'selected': selected,
    };
  }
}

class ImportPreviewSummary {
  final int totalRows;
  final int duplicateCount;
  final double totalIncome;
  final double totalExpense;

  ImportPreviewSummary({
    required this.totalRows,
    required this.duplicateCount,
    required this.totalIncome,
    required this.totalExpense,
  });

  factory ImportPreviewSummary.fromJson(Map<String, dynamic> json) {
    return ImportPreviewSummary(
      totalRows: (json['total_rows'] as num?)?.toInt() ?? 0,
      duplicateCount: (json['duplicate_count'] as num?)?.toInt() ?? 0,
      totalIncome: (json['total_income'] as num?)?.toDouble() ?? 0.0,
      totalExpense: (json['total_expense'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ImportPreviewResponse {
  final String bank;
  final String fileName;
  final List<String> headers;
  final List<ImportPreviewRow> rows;
  final ImportPreviewSummary summary;

  ImportPreviewResponse({
    required this.bank,
    required this.fileName,
    required this.headers,
    required this.rows,
    required this.summary,
  });

  factory ImportPreviewResponse.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['headers'] as List<dynamic>? ?? [];
    final rawRows = json['rows'] as List<dynamic>? ?? [];
    return ImportPreviewResponse(
      bank: json['bank'] as String? ?? 'universal',
      fileName: json['file_name'] as String? ?? '',
      headers: rawHeaders.map((e) => e.toString()).toList(),
      rows: rawRows
          .map((e) => ImportPreviewRow.fromJson(e as Map<String, dynamic>))
          .toList(),
      summary: ImportPreviewSummary.fromJson(
        json['summary'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class ImportConfirmResult {
  final String importId;
  final int importedCount;
  final int skippedCount;
  final int errorCount;
  final double totalIncome;
  final double totalExpense;

  ImportConfirmResult({
    required this.importId,
    required this.importedCount,
    required this.skippedCount,
    required this.errorCount,
    required this.totalIncome,
    required this.totalExpense,
  });

  factory ImportConfirmResult.fromJson(Map<String, dynamic> json) {
    return ImportConfirmResult(
      importId: json['import_id'] as String? ?? '',
      importedCount: (json['imported_count'] as num?)?.toInt() ?? 0,
      skippedCount: (json['skipped_count'] as num?)?.toInt() ?? 0,
      errorCount: (json['error_count'] as num?)?.toInt() ?? 0,
      totalIncome: (json['total_income'] as num?)?.toDouble() ?? 0.0,
      totalExpense: (json['total_expense'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class StatementImportHistoryItem {
  final String id;
  final String accountId;
  final String? accountName;
  final String bankName;
  final String fileName;
  final int totalRows;
  final int importedCount;
  final int skippedCount;
  final int errorCount;
  final double totalIncome;
  final double totalExpense;
  final String status;
  final String? createdAt;

  StatementImportHistoryItem({
    required this.id,
    required this.accountId,
    this.accountName,
    required this.bankName,
    required this.fileName,
    required this.totalRows,
    required this.importedCount,
    required this.skippedCount,
    required this.errorCount,
    required this.totalIncome,
    required this.totalExpense,
    required this.status,
    this.createdAt,
  });

  factory StatementImportHistoryItem.fromJson(Map<String, dynamic> json) {
    return StatementImportHistoryItem(
      id: json['id'] as String? ?? '',
      accountId: json['account_id'] as String? ?? '',
      accountName: json['account_name'] as String?,
      bankName: json['bank_name'] as String? ?? '',
      fileName: json['file_name'] as String? ?? '',
      totalRows: (json['total_rows'] as num?)?.toInt() ?? 0,
      importedCount: (json['imported_count'] as num?)?.toInt() ?? 0,
      skippedCount: (json['skipped_count'] as num?)?.toInt() ?? 0,
      errorCount: (json['error_count'] as num?)?.toInt() ?? 0,
      totalIncome: (json['total_income'] as num?)?.toDouble() ?? 0.0,
      totalExpense: (json['total_expense'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'completed',
      createdAt: json['created_at'] as String?,
    );
  }

  String get bankDisplayName {
    switch (bankName.toLowerCase()) {
      case 'optima':
        return 'Оптима Банк';
      case 'mbank':
        return 'MBank (Кыргызстан)';
      case 'demir':
        return 'Demir Bank';
      case 'universal':
      default:
        return 'Универсальный CSV/Excel';
    }
  }
}
