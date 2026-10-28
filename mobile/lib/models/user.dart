import 'currency.dart';

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.baseCurrency,
  });

  final String id;
  final String name;
  final String email;
  final Currency? baseCurrency;

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    baseCurrency: json['base_currency'] is Map<String, dynamic>
        ? Currency.fromJson(json['base_currency'] as Map<String, dynamic>)
        : null,
  );
}
