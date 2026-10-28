class SummaryReport {
  final double totalIncome;
  final double totalExpense;
  final double netCashFlow;
  final int incomeCount;
  final int expenseCount;
  final int totalCount;
  final String from;
  final String to;

  SummaryReport({
    required this.totalIncome,
    required this.totalExpense,
    required this.netCashFlow,
    required this.incomeCount,
    required this.expenseCount,
    required this.totalCount,
    required this.from,
    required this.to,
  });

  factory SummaryReport.fromJson(Map<String, dynamic> json) {
    return SummaryReport(
      totalIncome: (json['total_income'] as num?)?.toDouble() ?? 0.0,
      totalExpense: (json['total_expense'] as num?)?.toDouble() ?? 0.0,
      netCashFlow: (json['net_cash_flow'] as num?)?.toDouble() ?? 0.0,
      incomeCount: (json['income_count'] as num?)?.toInt() ?? 0,
      expenseCount: (json['expense_count'] as num?)?.toInt() ?? 0,
      totalCount: (json['total_count'] as num?)?.toInt() ?? 0,
      from: json['from']?.toString() ?? '',
      to: json['to']?.toString() ?? '',
    );
  }
}

class CategoryReportItem {
  final String categoryId;
  final String categoryName;
  final String? categoryIcon;
  final String? categoryColor;
  final double total;
  final int count;
  final double percentage;

  CategoryReportItem({
    required this.categoryId,
    required this.categoryName,
    this.categoryIcon,
    this.categoryColor,
    required this.total,
    required this.count,
    required this.percentage,
  });

  factory CategoryReportItem.fromJson(Map<String, dynamic> json) {
    return CategoryReportItem(
      categoryId: json['category_id']?.toString() ?? '',
      categoryName: json['category_name']?.toString() ?? 'Без категории',
      categoryIcon: json['category_icon']?.toString(),
      categoryColor: json['category_color']?.toString(),
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      count: (json['count'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class CategoryReport {
  final String type;
  final double grandTotal;
  final List<CategoryReportItem> categories;

  CategoryReport({
    required this.type,
    required this.grandTotal,
    required this.categories,
  });

  factory CategoryReport.fromJson(Map<String, dynamic> json) {
    final list = (json['categories'] as List?) ?? [];
    return CategoryReport(
      type: json['type']?.toString() ?? 'expense',
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0.0,
      categories: list
          .map((e) => CategoryReportItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AccountReportItem {
  final String accountId;
  final String accountName;
  final String? currencyCode;
  final double totalIncome;
  final int incomeCount;
  final double totalExpense;
  final int expenseCount;
  final double net;
  final double currentBalance;

  AccountReportItem({
    required this.accountId,
    required this.accountName,
    this.currencyCode,
    required this.totalIncome,
    required this.incomeCount,
    required this.totalExpense,
    required this.expenseCount,
    required this.net,
    required this.currentBalance,
  });

  factory AccountReportItem.fromJson(Map<String, dynamic> json) {
    return AccountReportItem(
      accountId: json['account_id']?.toString() ?? '',
      accountName: json['account_name']?.toString() ?? '',
      currencyCode: json['currency_code']?.toString(),
      totalIncome: (json['total_income'] as num?)?.toDouble() ?? 0.0,
      incomeCount: (json['income_count'] as num?)?.toInt() ?? 0,
      totalExpense: (json['total_expense'] as num?)?.toDouble() ?? 0.0,
      expenseCount: (json['expense_count'] as num?)?.toInt() ?? 0,
      net: (json['net'] as num?)?.toDouble() ?? 0.0,
      currentBalance: (json['current_balance'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class MonthlyReportItem {
  final int month;
  final double income;
  final double expense;
  final double net;
  final int incomeCount;
  final int expenseCount;

  MonthlyReportItem({
    required this.month,
    required this.income,
    required this.expense,
    required this.net,
    required this.incomeCount,
    required this.expenseCount,
  });

  factory MonthlyReportItem.fromJson(Map<String, dynamic> json) {
    return MonthlyReportItem(
      month: (json['month'] as num?)?.toInt() ?? 1,
      income: (json['income'] as num?)?.toDouble() ?? 0.0,
      expense: (json['expense'] as num?)?.toDouble() ?? 0.0,
      net: (json['net'] as num?)?.toDouble() ?? 0.0,
      incomeCount: (json['income_count'] as num?)?.toInt() ?? 0,
      expenseCount: (json['expense_count'] as num?)?.toInt() ?? 0,
    );
  }

  String get monthName {
    const names = [
      'Янв',
      'Фев',
      'Мар',
      'Апр',
      'Май',
      'Июн',
      'Июл',
      'Авг',
      'Сен',
      'Окт',
      'Ноя',
      'Дек',
    ];
    if (month >= 1 && month <= 12) return names[month - 1];
    return '$month';
  }
}

class TopTransactionItem {
  final String id;
  final String type;
  final double amount;
  final DateTime? transactionDate;
  final String? merchant;
  final String? description;
  final String? categoryName;
  final String? accountName;
  final String? currencyCode;

  TopTransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    this.transactionDate,
    this.merchant,
    this.description,
    this.categoryName,
    this.accountName,
    this.currencyCode,
  });

  factory TopTransactionItem.fromJson(Map<String, dynamic> json) {
    DateTime? date;
    if (json['transaction_date'] != null) {
      date = DateTime.tryParse(json['transaction_date'].toString());
    }
    return TopTransactionItem(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'expense',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      transactionDate: date,
      merchant: json['merchant']?.toString(),
      description: json['description']?.toString(),
      categoryName: json['category_name']?.toString(),
      accountName: json['account_name']?.toString(),
      currencyCode: json['currency_code']?.toString(),
    );
  }
}

class MonthSummary {
  final int month;
  final int year;
  final double income;
  final double expense;
  final double net;

  MonthSummary({
    required this.month,
    required this.year,
    required this.income,
    required this.expense,
    required this.net,
  });

  factory MonthSummary.fromJson(Map<String, dynamic> json) {
    return MonthSummary(
      month: (json['month'] as num?)?.toInt() ?? 1,
      year: (json['year'] as num?)?.toInt() ?? 2026,
      income: (json['income'] as num?)?.toDouble() ?? 0.0,
      expense: (json['expense'] as num?)?.toDouble() ?? 0.0,
      net: (json['net'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ComparisonReport {
  final MonthSummary current;
  final MonthSummary previous;
  final double incomePercentChange;
  final double expensePercentChange;

  ComparisonReport({
    required this.current,
    required this.previous,
    required this.incomePercentChange,
    required this.expensePercentChange,
  });

  factory ComparisonReport.fromJson(Map<String, dynamic> json) {
    final cur = json['current'] as Map<String, dynamic>? ?? {};
    final prev = json['previous'] as Map<String, dynamic>? ?? {};
    final change = json['change'] as Map<String, dynamic>? ?? {};

    return ComparisonReport(
      current: MonthSummary.fromJson(cur),
      previous: MonthSummary.fromJson(prev),
      incomePercentChange:
          (change['income_percent'] as num?)?.toDouble() ?? 0.0,
      expensePercentChange:
          (change['expense_percent'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
