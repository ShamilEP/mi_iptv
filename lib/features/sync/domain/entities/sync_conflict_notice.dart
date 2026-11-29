/// Non-intrusive Sync Conflict UI signal (FR-034 / BE-065 / TV-009).
///
/// Presentation may bind [OfflineSyncEngine.conflictNotices] to banners/toasts.
final class SyncConflictNotice {
  const SyncConflictNotice({
    required this.entity,
    required this.operation,
    required this.resolvedBy,
    this.entityId,
  });

  /// playback_state | favorite | source | setting
  final String entity;

  /// upsert | delete | reset
  final String operation;

  /// accepted | lww | max_position | force_reset
  final String resolvedBy;

  final String? entityId;
}
