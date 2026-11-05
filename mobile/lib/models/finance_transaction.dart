import 'account.dart';
import 'category.dart';
import 'currency.dart';

class TransactionAttachment {
  const TransactionAttachment({
    required this.id,
    required this.originalName,
    required this.mimeType,
    required this.size,
    required this.downloadUrl,
  });

  final String id;
  final String originalName;
  final String mimeType;
  final int size;
  final String downloadUrl;

  factory TransactionAttachment.fromJson(Map<String, dynamic> json) =>
      TransactionAttachment(
        id: json['id'].toString(),
        originalName: json['original_name'].toString(),
        mimeType: json['mime_type'].toString(),
        size: int.tryParse(json['size'].toString()) ?? 0,
        downloadUrl: json['download_url'].toString(),
      );
}

class TransferInfo {
  const TransferInfo({
    required this.id,
    required this.fromAccountId,
    required this.toAccountId,
    required this.sourceAmount,
    required this.destinationAmount,
    this.exchangeRate,
    required this.transactionDate,
    this.description,
    this.fromAccount,
    this.toAccount,
  });

  final String id;
  final String fromAccountId;
  final String toAccountId;
  final double sourceAmount;
  final double destinationAmount;
  final double? exchangeRate;
  final DateTime transactionDate;
  final String? description;
  final Account? fromAccount;
  final Account? toAccount;

  String get directionLabel {
    if (fromAccount != null && toAccount != null) {
      return '${fromAccount!.name} → ${toAccount!.name}';
    }
    return 'Перевод';
  }

  factory TransferInfo.fromJson(Map<String, dynamic> json) => TransferInfo(
    id: json['id'] as String,
    fromAccountId: json['from_account_id'] as String,
    toAccountId: json['to_account_id'] as String,
    sourceAmount: double.parse(json['source_amount'].toString()),
    destinationAmount: double.parse(json['destination_amount'].toString()),
    exchangeRate: json['exchange_rate'] != null
        ? double.tryParse(json['exchange_rate'].toString())
        : null,
    transactionDate: DateTime.parse(json['transaction_date'] as String),
    description: json['description'] as String?,
    fromAccount: json['from_account'] is Map<String, dynamic>
        ? Account.fromJson(json['from_account'] as Map<String, dynamic>)
        : null,
    toAccount: json['to_account'] is Map<String, dynamic>
        ? Account.fromJson(json['to_account'] as Map<String, dynamic>)
        : null,
  );
}

class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.transactionDate,
    required this.account,
    this.category,
    this.description,
    this.transferId,
    this.transfer,
    this.exchangeRate,
    this.amountInBaseCurrency,
    this.attachments = const [],
    this.isPendingSync = false,
  });

  final String id;
  final String type;
  final double amount;
  final DateTime transactionDate;
  final Account account;
  final Category? category;
  final String? description;
  final String? transferId;
  final TransferInfo? transfer;
  final double? exchangeRate;
  final double? amountInBaseCurrency;
  final List<TransactionAttachment> attachments;
  final bool isPendingSync;

  bool get isTransfer => transferId != null;

  FinanceTransaction copyWith({
    String? id,
    String? type,
    double? amount,
    DateTime? transactionDate,
    Account? account,
    Category? category,
    String? description,
    String? transferId,
    TransferInfo? transfer,
    double? exchangeRate,
    double? amountInBaseCurrency,
    List<TransactionAttachment>? attachments,
    bool? isPendingSync,
  }) {
    return FinanceTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      transactionDate: transactionDate ?? this.transactionDate,
      account: account ?? this.account,
      category: category ?? this.category,
      description: description ?? this.description,
      transferId: transferId ?? this.transferId,
      transfer: transfer ?? this.transfer,
      exchangeRate: exchangeRate ?? this.exchangeRate,
      amountInBaseCurrency: amountInBaseCurrency ?? this.amountInBaseCurrency,
      attachments: attachments ?? this.attachments,
      isPendingSync: isPendingSync ?? this.isPendingSync,
    );
  }

  String get displayTitle {
    if (isTransfer) {
      if (transfer != null) {
        return transfer!.directionLabel;
      }
      return type == 'transfer_out'
          ? 'Перевод (списание)'
          : 'Перевод (зачисление)';
    }
    return category?.name ?? (type == 'income' ? 'Доход' : 'Расход');
  }

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) {
    final accountMap = json['account'] is Map<String, dynamic>
        ? json['account'] as Map<String, dynamic>
        : (json['account'] is Map
            ? Map<String, dynamic>.from(json['account'] as Map)
            : null);
    final accountId = json['account_id']?.toString() ??
        accountMap?['id']?.toString() ??
        '';

    final categoryMap = json['category'] is Map<String, dynamic>
        ? json['category'] as Map<String, dynamic>
        : (json['category'] is Map
            ? Map<String, dynamic>.from(json['category'] as Map)
            : null);

    return FinanceTransaction(
      id: json['id'] as String,
      type: json['type'] as String,
      amount: double.parse(json['amount'].toString()),
      transactionDate: DateTime.parse(json['transaction_date'] as String),
      account: accountMap != null
          ? Account.fromJson(accountMap)
          : Account(
              id: accountId,
              name: 'Основной счёт',
              type: 'bank_account',
              initialBalance: 0,
              currentBalance: 0,
              currency: const Currency(
                id: '',
                code: 'KGS',
                name: 'Сом',
                symbol: 'сом',
              ),
              isArchived: false,
            ),
      category: categoryMap != null
          ? Category.fromJson(categoryMap)
          : (json['category_id'] != null
              ? Category(
                  id: json['category_id'].toString(),
                  name: json['category_name']?.toString() ?? '',
                  type: json['type'] as String? ?? 'expense',
                )
              : null),
      description: json['description'] as String?,
      transferId: json['transfer_id'] as String?,
      transfer: json['transfer'] is Map<String, dynamic>
          ? TransferInfo.fromJson(json['transfer'] as Map<String, dynamic>)
          : null,
      exchangeRate: json['exchange_rate'] == null
          ? null
          : double.tryParse(json['exchange_rate'].toString()),
      amountInBaseCurrency: json['amount_in_base_currency'] == null
          ? null
          : double.tryParse(json['amount_in_base_currency'].toString()),
      attachments: (json['attachments'] as List<dynamic>? ?? const [])
          .map(
            (item) => TransactionAttachment.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}
