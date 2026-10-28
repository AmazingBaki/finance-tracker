enum SyncStatus { idle, synced, syncing, offline, error }

class SyncPullResult {
  final String serverTime;
  final List<Map<String, dynamic>> accounts;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> transactions;

  SyncPullResult({
    required this.serverTime,
    required this.accounts,
    required this.categories,
    required this.transactions,
  });

  factory SyncPullResult.fromJson(Map<String, dynamic> json) {
    return SyncPullResult(
      serverTime: json['server_time'] as String? ?? '',
      accounts:
          (json['accounts'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
      categories:
          (json['categories'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
      transactions:
          (json['transactions'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
    );
  }
}

class SyncPushItemResult {
  final String clientMutationId;
  final String status;
  final String? entityId;
  final String? message;

  SyncPushItemResult({
    required this.clientMutationId,
    required this.status,
    this.entityId,
    this.message,
  });

  factory SyncPushItemResult.fromJson(Map<String, dynamic> json) {
    return SyncPushItemResult(
      clientMutationId: json['client_mutation_id'] as String? ?? '',
      status: json['status'] as String? ?? 'applied',
      entityId: json['entity_id'] as String?,
      message: json['message'] as String?,
    );
  }

  bool get isSuccess => status == 'applied';
}

class SyncPushResult {
  final String serverTime;
  final List<SyncPushItemResult> results;

  SyncPushResult({required this.serverTime, required this.results});

  factory SyncPushResult.fromJson(Map<String, dynamic> json) {
    final rawResults = (json['results'] as List?) ?? [];
    return SyncPushResult(
      serverTime: json['server_time'] as String? ?? '',
      results: rawResults
          .map(
            (e) => SyncPushItemResult.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );
  }
}
