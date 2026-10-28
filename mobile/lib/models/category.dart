class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    this.icon,
    this.color,
    this.isSystem = false,
    this.isArchived = false,
  });

  final String id;
  final String name;
  final String type;
  final String? icon;
  final String? color;
  final bool isSystem;
  final bool isArchived;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    type: json['type']?.toString() ?? 'expense',
    icon: json['icon']?.toString() ?? json['category_icon']?.toString(),
    color: json['color']?.toString() ?? json['category_color']?.toString(),
    isSystem:
        json['is_system'] == true ||
        json['is_system'] == 1 ||
        json['is_system']?.toString() == 'true',
    isArchived:
        json['is_archived'] == true ||
        json['is_archived'] == 1 ||
        json['is_archived']?.toString() == 'true',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    if (icon != null) 'icon': icon,
    if (color != null) 'color': color,
    'is_system': isSystem,
    'is_archived': isArchived,
  };
}
