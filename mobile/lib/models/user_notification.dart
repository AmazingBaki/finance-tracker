import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:flutter/material.dart';

class UserNotification {
  const UserNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    this.data,
    this.readAt,
    this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final Map<String, dynamic>? data;
  final DateTime? readAt;
  final DateTime? createdAt;

  factory UserNotification.fromJson(Map<String, dynamic> json) {
    return UserNotification(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'general',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      isRead: json['is_read'] == true || json['is_read'] == 1,
      data: json['data'] is Map<String, dynamic>
          ? json['data'] as Map<String, dynamic>
          : null,
      readAt: json['read_at'] != null
          ? DateTime.tryParse(json['read_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'title': title,
    'body': body,
    'is_read': isRead,
    'data': data,
    'read_at': readAt?.toIso8601String(),
    'created_at': createdAt?.toIso8601String(),
  };

  UserNotification copyWith({
    String? id,
    String? type,
    String? title,
    String? body,
    bool? isRead,
    Map<String, dynamic>? data,
    DateTime? readAt,
    DateTime? createdAt,
  }) {
    return UserNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      isRead: isRead ?? this.isRead,
      data: data ?? this.data,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  IconData get iconData {
    return switch (type) {
      'budget_warning' => PhosphorIconsRegular.warning,
      'budget_exceeded' => PhosphorIconsRegular.warningCircle,
      'loan_payment_due' => PhosphorIconsRegular.bank,
      'debt_due_soon' => PhosphorIconsRegular.handshake,
      'debt_overdue' => PhosphorIconsRegular.warning,
      'goal_reached' => PhosphorIconsRegular.trophy,
      'monthly_summary' => PhosphorIconsRegular.chartBar,
      'recurring_due' => PhosphorIconsRegular.calendarDots,
      _ => PhosphorIconsRegular.bellRinging,
    };
  }

  Color get typeColor {
    return switch (type) {
      'budget_warning' => Colors.amber.shade800,
      'budget_exceeded' => Colors.red.shade700,
      'loan_payment_due' => Colors.indigo.shade600,
      'debt_due_soon' => Colors.blue.shade700,
      'debt_overdue' => Colors.deepOrange.shade700,
      'goal_reached' => Colors.green.shade600,
      'monthly_summary' => Colors.teal.shade700,
      _ => Colors.blueGrey,
    };
  }

  String get typeLabel {
    return switch (type) {
      'budget_warning' => 'Предупреждение о бюджете',
      'budget_exceeded' => 'Лимит бюджета превышен',
      'loan_payment_due' => 'Платёж по кредиту',
      'debt_due_soon' => 'Срок возврата долга',
      'debt_overdue' => 'Просроченный долг',
      'goal_reached' => 'Цель достигнута',
      'monthly_summary' => 'Ежемесячный отчёт',
      'recurring_due' => 'Регулярный платёж',
      _ => 'Уведомление',
    };
  }
}
