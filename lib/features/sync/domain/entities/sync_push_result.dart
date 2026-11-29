import 'sync_conflict_notice.dart';

/// Per-event decision from `POST /api/v1/sync/events` (TV-009).
final class SyncPushEventResult {
  const SyncPushEventResult({
    required this.entity,
    required this.clientEventId,
    required this.accepted,
    required this.currentVersion,
    required this.serverTimestamp,
    required this.resolvedBy,
    this.changeSeq,
    this.conflict,
  });

  final String entity;
  final String clientEventId;
  final bool accepted;
  final int currentVersion;
  final DateTime serverTimestamp;
  final String resolvedBy;
  final int? changeSeq;
  final SyncConflictNotice? conflict;
}

/// Page from `GET /api/v1/sync/state` (TV-009).
final class SyncDeltaPage {
  const SyncDeltaPage({
    required this.changes,
    required this.nextCursor,
    required this.serverTimestamp,
    this.truncated = false,
  });

  final List<SyncDeltaChange> changes;
  final int nextCursor;
  final DateTime serverTimestamp;
  final bool truncated;
}

final class SyncDeltaChange {
  const SyncDeltaChange({
    required this.entity,
    required this.seq,
    required this.deleted,
    required this.payload,
  });

  /// playback_state | favorite | source
  final String entity;
  final int seq;
  final bool deleted;
  final Map<String, Object?> payload;
}

/// Cursor behind tombstone floor — client must advance and retry (409).
final class SyncFullResyncRequiredException implements Exception {
  const SyncFullResyncRequiredException({
    required this.tombstoneFloor,
    this.message,
  });

  final int tombstoneFloor;
  final String? message;

  @override
  String toString() =>
      'SyncFullResyncRequiredException(tombstoneFloor: $tombstoneFloor)';
}
