import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class TransactionTemplate {
  const TransactionTemplate({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.accountId,
    this.categoryId,
    this.description,
  });

  final String id;
  final String name;
  final String type;
  final double amount;
  final String accountId;
  final String? categoryId;
  final String? description;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'amount': amount,
    'account_id': accountId,
    'category_id': categoryId,
    'description': description,
  };

  factory TransactionTemplate.fromJson(Map<String, dynamic> json) {
    return TransactionTemplate(
      id: json['id']?.toString() ?? const Uuid().v4(),
      name: json['name']?.toString() ?? 'Шаблон',
      type: json['type']?.toString() ?? 'expense',
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0,
      accountId: json['account_id']?.toString() ?? '',
      categoryId: json['category_id']?.toString(),
      description: json['description']?.toString(),
    );
  }
}

class TransactionTemplateStore {
  const TransactionTemplateStore();

  String _key(String userId) => 'transaction_templates_v1_$userId';

  Future<List<TransactionTemplate>> load(String userId) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_key(userId));
    if (encoded == null || encoded.isEmpty) return const [];

    try {
      final values = jsonDecode(encoded) as List<dynamic>;
      return values
          .map(
            (item) => TransactionTemplate.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .where((template) => template.accountId.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<TransactionTemplate> save({
    required String userId,
    required String name,
    required String type,
    required double amount,
    required String accountId,
    String? categoryId,
    String? description,
  }) async {
    final templates = await load(userId);
    final template = TransactionTemplate(
      id: const Uuid().v4(),
      name: name.trim(),
      type: type,
      amount: amount,
      accountId: accountId,
      categoryId: categoryId,
      description: description?.trim().isEmpty == true
          ? null
          : description?.trim(),
    );
    final updated = [template, ...templates].take(12).toList();
    await _write(userId, updated);
    return template;
  }

  Future<void> delete(String userId, String templateId) async {
    final templates = await load(userId);
    templates.removeWhere((template) => template.id == templateId);
    await _write(userId, templates);
  }

  Future<void> _write(
    String userId,
    List<TransactionTemplate> templates,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _key(userId),
      jsonEncode(templates.map((template) => template.toJson()).toList()),
    );
  }
}
