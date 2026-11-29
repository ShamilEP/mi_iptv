import '../../domain/entities/sync_push_result.dart';
import '../../domain/repositories/sync_remote_gateway.dart';

/// In-memory [SyncRemoteGateway] for unit tests (TV-009).
final class MemorySyncRemoteGateway implements SyncRemoteGateway {
  MemorySyncRemoteGateway({
    this.onPush,
    this.onPull,
  });

  Future<List<SyncPushEventResult>> Function(
    List<Map<String, Object?>> events,
  )? onPush;

  Future<SyncDeltaPage> Function({required int cursor, int limit})? onPull;

  final List<List<Map<String, Object?>>> pushedBatches = [];
  final List<int> pulledCursors = [];

  List<SyncPushEventResult> nextPushResults = [];
  SyncDeltaPage nextPage = SyncDeltaPage(
    changes: const [],
    nextCursor: 0,
    serverTimestamp: DateTime.utc(2026, 1, 1),
  );
  Object? nextError;

  @override
  Future<List<SyncPushEventResult>> pushBatchedEvents(
    List<Map<String, Object?>> events,
  ) async {
    pushedBatches.add(events);
    if (onPush != null) return onPush!(events);
    final err = nextError;
    if (err != null) {
      nextError = null;
      throw err;
    }
    final results = nextPushResults;
    nextPushResults = [];
    return results;
  }

  @override
  Future<SyncDeltaPage> pullState({
    required int cursor,
    int limit = 500,
  }) async {
    if (onPull != null) {
      final page = await onPull!(cursor: cursor, limit: limit);
      pulledCursors.add(cursor);
      return page;
    }
    final err = nextError;
    if (err != null) {
      nextError = null;
      throw err;
    }
    pulledCursors.add(cursor);
    return nextPage;
  }
}
