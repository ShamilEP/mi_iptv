import 'dart:async';

import '../../../../core/persistence/local_media_store.dart';
import '../../../settings/domain/entities/cached_setting.dart';
import '../entities/favorite_entry.dart';
import '../entities/playback_progress.dart';
import '../entities/sync_conflict_notice.dart';
import '../entities/sync_outbox_entry.dart';
import '../entities/sync_push_result.dart';
import '../repositories/sync_remote_gateway.dart';
import '../usecases/resolve_sync_conflict.dart';
import 'client_event_id_generator.dart';
import 'sync_backoff_policy.dart';
import 'sync_delta_applier.dart';
import 'sync_outbox_payload_codec.dart';

/// Offline-first sync orchestrator (TV-009 / FR-033 / FR-034).
///
/// Local writes return after durable cache + outbox enqueue. Network drain and
/// delta pull run on [tick] / [start] and never gate UI or playback callers.
final class OfflineSyncEngine {
  OfflineSyncEngine({
    required LocalMediaStore store,
    required this.remote,
    ResolveSyncConflict? conflictResolver,
    ClientEventIdGenerator? eventIds,
    this.backoff = SyncBackoffPolicy.defaults,
    DateTime Function()? clock,
    this.maxBatchSize = 100,
  })  : _store = store,
        _eventIds = eventIds ?? RandomClientEventIdGenerator(),
        _clock = clock ?? DateTime.now,
        _applier = SyncDeltaApplier(
          store: store,
          conflicts: conflictResolver ??
              const ResolveSyncConflict(
                playbackShortWindow:
                    ResolveSyncConflict.defaultPlaybackShortWindow,
              ),
          clock: clock ?? DateTime.now,
        );

  static const String changeSeqCursorKey = 'sync.change_seq_cursor';

  final LocalMediaStore _store;
  final SyncRemoteGateway remote;
  final ClientEventIdGenerator _eventIds;
  final SyncBackoffPolicy backoff;
  final DateTime Function() _clock;
  final int maxBatchSize;
  final SyncDeltaApplier _applier;

  final StreamController<SyncConflictNotice> _conflictsOut =
      StreamController<SyncConflictNotice>.broadcast();

  Timer? _timer;
  bool _stopped = true;
  bool _tickInFlight = false;
  int _failureStreak = 0;
  DateTime? _nextAttemptAt;

  /// Hook for Sync Conflict UI (banner / toast). Never drops kept values.
  Stream<SyncConflictNotice> get conflictNotices => _conflictsOut.stream;

  bool get isRunning => !_stopped;

  /// Starts a non-blocking periodic worker. Safe to call more than once.
  void start({Duration interval = const Duration(seconds: 15)}) {
    _stopped = false;
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) {
      unawaited(tick());
    });
    unawaited(tick());
  }

  void stop() {
    _stopped = true;
    _timer?.cancel();
    _timer = null;
  }

  Future<void> dispose() async {
    stop();
    await _conflictsOut.close();
  }

  /// One drain + pull cycle. Skips when in-flight or backing off.
  ///
  /// Safe while stopped (local writes may schedule a one-shot tick).
  Future<void> tick() async {
    if (_tickInFlight) return;
    final gate = _nextAttemptAt;
    if (gate != null && _clock().isBefore(gate)) return;

    _tickInFlight = true;
    try {
      await drainOutbox();
      await pullAndApplyDeltas();
      _failureStreak = 0;
      _nextAttemptAt = null;
    } catch (_) {
      _failureStreak += 1;
      _nextAttemptAt = _clock().add(backoff.delayFor(_failureStreak));
    } finally {
      _tickInFlight = false;
    }
  }

  /// Local-first playback write + outbox enqueue (`clientEventId` = outbox id).
  Future<void> upsertPlaybackLocally(
    PlaybackProgress progress, {
    bool completed = false,
    bool scheduleTick = true,
  }) async {
    await _store.upsertPlaybackProgress(progress);
    await _store.enqueueOutbox(
      SyncOutboxEntry(
        id: _eventIds.next(),
        entityKind: SyncOutboxEntityKind.playbackProgress,
        operation: SyncOutboxOperation.upsert,
        entityId: progress.contentId,
        payloadJson: SyncOutboxPayloadCodec.encodePlayback(
          progress: progress,
          completed: completed,
        ),
        enqueuedAt: _clock().toUtc(),
      ),
    );
    if (scheduleTick) unawaited(tick());
  }

  /// Local-first favorite upsert + outbox enqueue.
  Future<void> upsertFavoriteLocally(
    FavoriteEntry entry, {
    bool scheduleTick = true,
  }) async {
    final existing = await _store.loadFavorites();
    await _store.replaceFavorites([
      for (final f in existing)
        if (f.contentId != entry.contentId) f,
      entry,
    ]);
    await _store.enqueueOutbox(
      SyncOutboxEntry(
        id: _eventIds.next(),
        entityKind: SyncOutboxEntityKind.favorite,
        operation: SyncOutboxOperation.upsert,
        entityId: entry.contentId,
        payloadJson: SyncOutboxPayloadCodec.encodeFavorite(
          entry: entry,
          operation: SyncOutboxOperation.upsert,
        ),
        enqueuedAt: _clock().toUtc(),
      ),
    );
    if (scheduleTick) unawaited(tick());
  }

  /// Local-first favorite remove + outbox enqueue.
  Future<void> removeFavoriteLocally(
    FavoriteEntry entry, {
    bool scheduleTick = true,
  }) async {
    await _store.removeFavorite(entry.contentId);
    await _store.enqueueOutbox(
      SyncOutboxEntry(
        id: _eventIds.next(),
        entityKind: SyncOutboxEntityKind.favorite,
        operation: SyncOutboxOperation.delete,
        entityId: entry.contentId,
        payloadJson: SyncOutboxPayloadCodec.encodeFavorite(
          entry: entry,
          operation: SyncOutboxOperation.delete,
        ),
        enqueuedAt: _clock().toUtc(),
      ),
    );
    if (scheduleTick) unawaited(tick());
  }

  Future<void> drainOutbox() async {
    final pending = await _store.loadOutbox();
    if (pending.isEmpty) return;

    final batch = pending
        .where(
          (e) =>
              e.entityKind == SyncOutboxEntityKind.playbackProgress ||
              e.entityKind == SyncOutboxEntityKind.favorite,
        )
        .take(maxBatchSize)
        .toList(growable: false);
    if (batch.isEmpty) return;

    final events = batch
        .map(SyncOutboxPayloadCodec.toBatchedEvent)
        .toList(growable: false);

    List<SyncPushEventResult> results;
    try {
      results = await remote.pushBatchedEvents(events);
    } catch (_) {
      for (final entry in batch) {
        await _store.enqueueOutbox(entry.copyWith(attempts: entry.attempts + 1));
      }
      rethrow;
    }

    final byId = <String, SyncPushEventResult>{
      for (final r in results) r.clientEventId: r,
    };

    for (final entry in batch) {
      final result = byId[entry.id];
      if (result == null) {
        await _store.enqueueOutbox(entry.copyWith(attempts: entry.attempts + 1));
        continue;
      }
      await _store.removeOutbox(entry.id);
      await _applier.applyPushAck(entry, result);
      final conflict = result.conflict;
      if (conflict != null && !_conflictsOut.isClosed) {
        _conflictsOut.add(
          SyncConflictNotice(
            entity: conflict.entity,
            operation: conflict.operation,
            resolvedBy: conflict.resolvedBy,
            entityId: entry.entityId,
          ),
        );
      }
    }
  }

  Future<void> pullAndApplyDeltas() async {
    var cursor = await _loadCursor();
    try {
      await _pullOnce(cursor);
    } on SyncFullResyncRequiredException catch (e) {
      cursor = e.tombstoneFloor;
      await _persistCursor(cursor);
      await _pullOnce(cursor);
    }
  }

  Future<void> _pullOnce(int cursor) async {
    final page = await remote.pullState(cursor: cursor);
    final outbox = await _store.loadOutbox();
    final pendingIds = <String>{
      for (final e in outbox)
        if (e.entityKind == SyncOutboxEntityKind.playbackProgress ||
            e.entityKind == SyncOutboxEntityKind.favorite)
          '${e.entityKind.name}:${e.entityId}',
    };

    for (final change in page.changes) {
      final key = _applier.pendingKeyForDelta(change);
      if (key != null && pendingIds.contains(key)) continue;
      await _applier.applyDelta(change);
    }
    await _persistCursor(page.nextCursor);
  }

  Future<int> _loadCursor() async {
    final setting = await _store.loadSetting(changeSeqCursorKey);
    if (setting == null) return 0;
    return int.tryParse(setting.value) ?? 0;
  }

  Future<void> _persistCursor(int cursor) async {
    await _store.upsertSetting(
      CachedSetting(key: changeSeqCursorKey, value: '$cursor'),
    );
  }
}
