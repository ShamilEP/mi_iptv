import '../../../../core/persistence/local_media_store.dart';
import '../../../catalog/domain/entities/content_item.dart';
import '../../../sources/domain/entities/cached_source.dart';
import '../entities/favorite_entry.dart';
import '../entities/playback_progress.dart';
import '../entities/sync_metadata.dart';
import '../entities/sync_outbox_entry.dart';
import '../entities/sync_push_result.dart';
import '../usecases/resolve_sync_conflict.dart';

/// Applies server deltas and push acks to [LocalMediaStore] (TV-009).
final class SyncDeltaApplier {
  SyncDeltaApplier({
    required this.store,
    required this.conflicts,
    required this.clock,
  });

  final LocalMediaStore store;
  final ResolveSyncConflict conflicts;
  final DateTime Function() clock;

  Future<void> applyPushAck(
    SyncOutboxEntry entry,
    SyncPushEventResult result,
  ) async {
    final meta = SyncMetadata(
      syncVersion: result.currentVersion,
      updatedAtServer: result.serverTimestamp.toUtc(),
    );
    switch (entry.entityKind) {
      case SyncOutboxEntityKind.playbackProgress:
        final local = await store.loadPlaybackProgress(entry.entityId);
        if (local == null) return;
        await store.upsertPlaybackProgress(local.copyWith(sync: meta));
      case SyncOutboxEntityKind.favorite:
        if (entry.operation == SyncOutboxOperation.delete) return;
        final favorites = await store.loadFavorites();
        if (!favorites.any((f) => f.contentId == entry.entityId)) return;
        await store.replaceFavorites([
          for (final f in favorites)
            if (f.contentId == entry.entityId)
              FavoriteEntry(
                contentId: f.contentId,
                contentType: f.contentType,
                title: f.title,
                order: f.order,
                sync: meta,
              )
            else
              f,
        ]);
      case SyncOutboxEntityKind.setting:
      case SyncOutboxEntityKind.source:
        break;
    }
  }

  Future<void> applyDelta(SyncDeltaChange change) async {
    switch (change.entity) {
      case 'playback_state':
        await _applyPlaybackDelta(change);
      case 'favorite':
        await _applyFavoriteDelta(change);
      case 'source':
        await _applySourceDelta(change);
    }
  }

  String? pendingKeyForDelta(SyncDeltaChange change) {
    switch (change.entity) {
      case 'playback_state':
        final id = change.payload['contentId'];
        if (id is! String) return null;
        return '${SyncOutboxEntityKind.playbackProgress.name}:$id';
      case 'favorite':
        final id = change.payload['itemId'] ?? change.payload['contentId'];
        if (id is! String) return null;
        return '${SyncOutboxEntityKind.favorite.name}:$id';
      default:
        return null;
    }
  }

  Future<void> _applyPlaybackDelta(SyncDeltaChange change) async {
    final contentId = change.payload['contentId'];
    if (contentId is! String) return;
    if (change.deleted) {
      await store.removePlaybackProgress(contentId);
      return;
    }
    final remote = _playbackFromPayload(change.payload, contentId);
    if (remote == null) return;
    final local = await store.loadPlaybackProgress(contentId);
    final winner = local == null
        ? remote
        : conflicts.resolvePlaybackProgress(local, remote);
    await store.upsertPlaybackProgress(winner);
  }

  Future<void> _applyFavoriteDelta(SyncDeltaChange change) async {
    final contentId = change.payload['itemId'] ?? change.payload['contentId'];
    if (contentId is! String) return;
    if (change.deleted) {
      await store.removeFavorite(contentId);
      return;
    }
    final remote = _favoriteFromPayload(change.payload, contentId);
    if (remote == null) return;
    final localList = await store.loadFavorites();
    FavoriteEntry? local;
    for (final f in localList) {
      if (f.contentId == contentId) {
        local = f;
        break;
      }
    }
    final winner =
        local == null ? remote : conflicts.resolveFavorite(local, remote);
    await store.replaceFavorites([
      for (final f in localList)
        if (f.contentId != contentId) f,
      winner,
    ]);
  }

  Future<void> _applySourceDelta(SyncDeltaChange change) async {
    final sourceId = change.payload['sourceId'] ?? change.payload['id'];
    if (sourceId is! String) return;
    if (change.deleted) {
      await store.removeSource(sourceId);
      return;
    }
    final kind = change.payload['kind'] ?? change.payload['type'] ?? 'm3u';
    final name =
        change.payload['displayName'] ?? change.payload['name'] ?? sourceId;
    if (kind is! String || name is! String) return;
    final baseRaw = change.payload['baseUrl'];
    Uri? baseUrl;
    if (baseRaw is String && baseRaw.isNotEmpty) {
      baseUrl = Uri.tryParse(baseRaw);
      if (baseUrl != null && baseUrl.userInfo.isNotEmpty) {
        baseUrl = baseUrl.replace(userInfo: '');
      }
    }
    final sources = await store.loadSources();
    await store.replaceSources([
      for (final s in sources)
        if (s.sourceId != sourceId) s,
      CachedSource(
        sourceId: sourceId,
        kind: kind,
        displayName: name,
        baseUrl: baseUrl,
      ),
    ]);
  }

  PlaybackProgress? _playbackFromPayload(
    Map<String, Object?> payload,
    String contentId,
  ) {
    final positionSec =
        _asInt(payload['position'] ?? payload['positionSeconds']);
    final syncVersion = _asInt(payload['syncVersion']) ?? 0;
    final updatedAt =
        _asDateTime(payload['updatedAt'] ?? payload['updatedAtServer']) ??
            clock().toUtc();
    if (positionSec == null) return null;
    final durationSec =
        _asInt(payload['duration'] ?? payload['durationSeconds']);
    return PlaybackProgress(
      contentId: contentId,
      position: Duration(seconds: positionSec),
      duration: durationSec == null ? null : Duration(seconds: durationSec),
      forceReset: payload['forceReset'] == true,
      sync: SyncMetadata(
        syncVersion: syncVersion,
        updatedAtServer: updatedAt,
      ),
    );
  }

  FavoriteEntry? _favoriteFromPayload(
    Map<String, Object?> payload,
    String contentId,
  ) {
    final syncVersion = _asInt(payload['syncVersion']) ?? 0;
    final updatedAt =
        _asDateTime(payload['updatedAt'] ?? payload['updatedAtServer']) ??
            clock().toUtc();
    final order = _asInt(payload['sortOrder'] ?? payload['order']) ?? 0;
    final typeRaw = payload['type'] ?? payload['contentType'];
    final contentType = switch (typeRaw) {
      'channel' => ContentType.channel,
      'vodSeries' => ContentType.vodSeries,
      _ => ContentType.vodMovie,
    };
    final title = payload['title'];
    return FavoriteEntry(
      contentId: contentId,
      contentType: contentType,
      title: title is String ? title : contentId,
      order: order,
      sync: SyncMetadata(
        syncVersion: syncVersion,
        updatedAtServer: updatedAt,
      ),
    );
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }

  DateTime? _asDateTime(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }
}
