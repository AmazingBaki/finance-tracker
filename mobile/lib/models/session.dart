class UserSession {
  final String id;
  final String deviceName;
  final String? deviceId;
  final bool isCurrent;
  final String? createdAt;
  final String? lastUsedAt;

  UserSession({
    required this.id,
    required this.deviceName,
    this.deviceId,
    required this.isCurrent,
    this.createdAt,
    this.lastUsedAt,
  });

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      id: json['id'] as String? ?? '',
      deviceName: json['device_name'] as String? ?? 'Неизвестное устройство',
      deviceId: json['device_id'] as String?,
      isCurrent: json['is_current'] as bool? ?? false,
      createdAt: json['created_at'] as String?,
      lastUsedAt: json['last_used_at'] as String?,
    );
  }
}
