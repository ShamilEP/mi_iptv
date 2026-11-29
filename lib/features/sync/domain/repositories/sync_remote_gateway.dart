import '../entities/sync_push_result.dart';

/// Network port for offline-first sync push/pull (TV-009).
///
/// Domain never imports OpenAPI / HTTP adapters — implementations live in data/.
abstract interface class SyncRemoteGateway {
  /// Drains outbox events via `POST /api/v1/sync/events`.
  Future<List<SyncPushEventResult>> pushBatchedEvents(
    List<Map<String, Object?>> events,
  );

  /// Pulls deltas via `GET /api/v1/sync/state?cursor=`.
  ///
  /// Throws [SyncFullResyncRequiredException] on 409.
  Future<SyncDeltaPage> pullState({required int cursor, int limit = 500});
}
