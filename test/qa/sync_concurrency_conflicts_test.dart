import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/features/catalog/domain/entities/content_item.dart';
import 'package:mi_iptv/features/sync/domain/entities/favorite_entry.dart';
import 'package:mi_iptv/features/sync/domain/entities/playback_progress.dart';
import 'package:mi_iptv/features/sync/domain/entities/sync_conflict_notice.dart';
import 'package:mi_iptv/features/sync/domain/entities/sync_metadata.dart';
import 'package:mi_iptv/features/sync/domain/entities/sync_push_result.dart';
import 'package:mi_iptv/features/sync/domain/repositories/sync_remote_gateway.dart';
import 'package:mi_iptv/features/sync/domain/services/client_event_id_generator.dart';
import 'package:mi_iptv/features/sync/domain/services/offline_sync_engine.dart';
import 'package:mi_iptv/features/sync/domain/services/sync_backoff_policy.dart';
import 'package:mi_iptv/features/sync/domain/usecases/resolve_sync_conflict.dart';

/// QA-030 / FR-033 / FR-034 — sync concurrency, conflicts, idempotency (US-22).
void main() {
  const resolver = ResolveSyncConflict();
  final t0 = DateTime.utc(2026, 12, 17, 20);
  final t60 = t0.add(ResolveSyncConflict.defaultPlaybackShortWindow);
  final t61 = t0.add(const Duration(seconds: 61));

  group('QA-030 60 s max-position rule', () {
    test('exactly 60 s window prefers higher position', () {
      final local = PlaybackProgress(
        contentId: 'vod-1',
        position: const Duration(minutes: 10),
        sync: SyncMetadata(syncVersion: 1, updatedAtServer: t0),
      );
      final remote = PlaybackProgress(
        contentId: 'vod-1',
        position: const Duration(minutes: 25),
        sync: SyncMetadata(syncVersion: 2, updatedAtServer: t60),
      );

      expect(
        resolver.resolvePlaybackProgress(local, remote).position,
        const Duration(minutes: 25),
      );
      expect(
        ResolveSyncConflict.defaultPlaybackShortWindow,
        const Duration(seconds: 60),
      );
    });

    test('beyond 60 s uses server-time LWW even with lower position', () {
      final local = PlaybackProgress(
        contentId: 'vod-1',
        position: const Duration(minutes: 40),
        sync: SyncMetadata(syncVersion: 1, updatedAtServer: t0),
      );
      final remote = PlaybackProgress(
        contentId: 'vod-1',
        position: const Duration(minutes: 2),
        sync: SyncMetadata(syncVersion: 2, updatedAtServer: t61),
      );

      expect(
        resolver.resolvePlaybackProgress(local, remote).position,
        const Duration(minutes: 2),
      );
    });
  });

  group('QA-030 forceReset', () {
    test('forceReset wins inside short window over higher position', () {
      final reset = PlaybackProgress(
        contentId: 'vod-1',
        position: Duration.zero,
        forceReset: true,
        sync: SyncMetadata(syncVersion: 3, updatedAtServer: t0),
      );
      final ahead = PlaybackProgress(
        contentId: 'vod-1',
        position: const Duration(hours: 1),
        sync: SyncMetadata(syncVersion: 9, updatedAtServer: t60),
      );

      final winner = resolver.resolvePlaybackProgress(reset, ahead);
      expect(winner.forceReset, isTrue);
      expect(winner.position, Duration.zero);
    });

    test('matching forceReset falls through to higher position', () {
      final a = PlaybackProgress(
        contentId: 'vod-1',
        position: const Duration(seconds: 30),
        forceReset: true,
        sync: SyncMetadata(syncVersion: 1, updatedAtServer: t0),
      );
      final b = PlaybackProgress(
        contentId: 'vod-1',
        position: const Duration(seconds: 90),
        forceReset: true,
        sync: SyncMetadata(syncVersion: 2, updatedAtServer: t0),
      );

      expect(
        resolver.resolvePlaybackProgress(a, b).position,
        const Duration(seconds: 90),
      );
    });
  });

  group('QA-030 clock skew', () {
    test('device wall clock is irrelevant; only server metadata decides', () {
      // Skewed device clocks must never enter SyncMetadata / conflict rules.
      final deviceTvSkewed = DateTime.utc(1999, 1, 1);
      final deviceCmpSkewed = DateTime.utc(2099, 6, 1);
      expect(deviceTvSkewed.isBefore(deviceCmpSkewed), isTrue);

      final olderOnServer = FavoriteEntry(
        contentId: 'ch-1',
        contentType: ContentType.channel,
        title: 'TV edit',
        order: 0,
        sync: SyncMetadata(syncVersion: 4, updatedAtServer: t0),
      );
      final newerOnServer = FavoriteEntry(
        contentId: 'ch-1',
        contentType: ContentType.channel,
        title: 'Companion edit',
        order: 1,
        sync: SyncMetadata(
          syncVersion: 4,
          updatedAtServer: t0.add(const Duration(seconds: 5)),
        ),
      );

      expect(
        resolver.resolveFavorite(olderOnServer, newerOnServer).title,
        'Companion edit',
      );
      expect(
        resolver.pickMetadata(olderOnServer.sync, newerOnServer.sync),
        newerOnServer.sync,
      );
    });

    test('equal server time uses higher syncVersion (not device clock)', () {
      final low = PlaybackProgress(
        contentId: 'vod-2',
        position: const Duration(seconds: 5),
        sync: SyncMetadata(syncVersion: 2, updatedAtServer: t0),
      );
      final high = PlaybackProgress(
        contentId: 'vod-2',
        position: const Duration(seconds: 5),
        sync: SyncMetadata(syncVersion: 7, updatedAtServer: t0),
      );

      expect(
        resolver.resolvePlaybackProgress(low, high).sync.syncVersion,
        7,
      );
    });
  });

  group('QA-030 simultaneous TV and companion + offline replay', () {
    late _Be061SyncHub hub;
    late MemoryLocalMediaStore tvStore;
    late MemoryLocalMediaStore companionStore;
    late OfflineSyncEngine tv;
    late OfflineSyncEngine companion;
    var serverNow = DateTime.utc(2026, 12, 17, 21);

    setUp(() {
      serverNow = DateTime.utc(2026, 12, 17, 21);
      hub = _Be061SyncHub(clock: () => serverNow);
      tvStore = MemoryLocalMediaStore();
      companionStore = MemoryLocalMediaStore();
      tv = OfflineSyncEngine(
        store: tvStore,
        remote: hub,
        eventIds: _SeqIds(ns: 1),
        clock: () => serverNow,
        backoff: const SyncBackoffPolicy(
          initial: Duration(seconds: 1),
          max: Duration(seconds: 4),
        ),
      );
      companion = OfflineSyncEngine(
        store: companionStore,
        remote: hub,
        eventIds: _SeqIds(ns: 2),
        clock: () => serverNow,
        backoff: const SyncBackoffPolicy(
          initial: Duration(seconds: 1),
          max: Duration(seconds: 4),
        ),
      );
    });

    tearDown(() async {
      await tv.dispose();
      await companion.dispose();
    });

    test('concurrent favorite edits converge via server-time LWW', () async {
      // Outbox payloads carry sortOrder (not title); assert on order.
      await tv.upsertFavoriteLocally(
        FavoriteEntry(
          contentId: 'ch-news',
          contentType: ContentType.channel,
          title: 'TV title',
          order: 0,
          sync: SyncMetadata(syncVersion: 0, updatedAtServer: serverNow),
        ),
        scheduleTick: false,
      );
      await companion.upsertFavoriteLocally(
        FavoriteEntry(
          contentId: 'ch-news',
          contentType: ContentType.channel,
          title: 'Companion title',
          order: 3,
          sync: SyncMetadata(syncVersion: 0, updatedAtServer: serverNow),
        ),
        scheduleTick: false,
      );

      // Server clock advances between device pushes (BE-061 LWW).
      await tv.drainOutbox();
      serverNow = serverNow.add(const Duration(seconds: 2));
      await companion.drainOutbox();
      expect(hub.favorites['ch-news']!.order, 3,
          reason: 'hub should keep companion sortOrder after LWW');
      expect(hub.version, 2);
      await tv.pullAndApplyDeltas();
      await companion.pullAndApplyDeltas();

      expect((await tvStore.loadFavorites()).single.order, 3);
      expect((await companionStore.loadFavorites()).single.order, 3);
    });

    test('concurrent playback within 60 s keeps max position', () async {
      await tv.upsertPlaybackLocally(
        PlaybackProgress(
          contentId: 'vod-film',
          position: const Duration(minutes: 12),
          sync: SyncMetadata(syncVersion: 0, updatedAtServer: serverNow),
        ),
        scheduleTick: false,
      );
      await companion.upsertPlaybackLocally(
        PlaybackProgress(
          contentId: 'vod-film',
          position: const Duration(minutes: 18),
          sync: SyncMetadata(syncVersion: 0, updatedAtServer: serverNow),
        ),
        scheduleTick: false,
      );

      await tv.drainOutbox();
      serverNow = serverNow.add(const Duration(seconds: 15));
      await companion.drainOutbox();
      await tv.pullAndApplyDeltas();
      await companion.pullAndApplyDeltas();

      expect(
        (await tvStore.loadPlaybackProgress('vod-film'))!.position,
        const Duration(minutes: 18),
      );
      expect(
        (await companionStore.loadPlaybackProgress('vod-film'))!.position,
        const Duration(minutes: 18),
      );
    });

    test('forceReset from companion clears TV higher position in window',
        () async {
      await tv.upsertPlaybackLocally(
        PlaybackProgress(
          contentId: 'vod-film',
          position: const Duration(minutes: 40),
          sync: SyncMetadata(syncVersion: 0, updatedAtServer: serverNow),
        ),
        scheduleTick: false,
      );
      await tv.drainOutbox();

      serverNow = serverNow.add(const Duration(seconds: 20));
      await companion.upsertPlaybackLocally(
        PlaybackProgress(
          contentId: 'vod-film',
          position: Duration.zero,
          forceReset: true,
          sync: SyncMetadata(syncVersion: 0, updatedAtServer: serverNow),
        ),
        scheduleTick: false,
      );
      await companion.drainOutbox();
      await tv.pullAndApplyDeltas();

      final progress = await tvStore.loadPlaybackProgress('vod-film');
      expect(progress!.forceReset, isTrue);
      expect(progress.position, Duration.zero);
    });

    test('offline replay drains once after push failure', () async {
      hub.failNextPush = true;
      await tv.upsertPlaybackLocally(
        PlaybackProgress(
          contentId: 'vod-offline',
          position: const Duration(seconds: 33),
          sync: SyncMetadata(syncVersion: 0, updatedAtServer: serverNow),
        ),
        scheduleTick: false,
      );

      await expectLater(tv.drainOutbox(), throwsA(isA<Exception>()));
      final pending = await tvStore.loadOutbox();
      expect(pending, hasLength(1));
      expect(pending.single.attempts, 1);
      final eventId = pending.single.id;

      await tv.drainOutbox();
      expect(await tvStore.loadOutbox(), isEmpty);
      expect(hub.acceptedEventIds, contains(eventId));
      expect(
        hub.acceptedEventIds.where((id) => id == eventId),
        hasLength(1),
      );
    });
  });

  group('QA-030 idempotent retries', () {
    test('same clientEventId does not double-apply on hub', () async {
      final hub = _Be061SyncHub(clock: () => DateTime.utc(2026, 12, 17, 22));
      final event = <String, Object?>{
        'entity': 'playback_state',
        'clientEventId': 'evt-idem-1',
        'contentId': 'vod-1',
        'position': 100,
        'syncVersion': 0,
        'forceReset': false,
      };

      final first = await hub.pushBatchedEvents([event]);
      final second = await hub.pushBatchedEvents([event]);

      expect(first.single.accepted, isTrue);
      expect(second.single.accepted, isTrue);
      expect(second.single.currentVersion, first.single.currentVersion);
      expect(hub.version, 1);
      expect(hub.playback['vod-1']!.position, const Duration(seconds: 100));
    });

    test('engine keeps stable clientEventId across failed then successful drain',
        () async {
      final hub = _Be061SyncHub(clock: () => DateTime.utc(2026, 12, 17, 22));
      final store = MemoryLocalMediaStore();
      final engine = OfflineSyncEngine(
        store: store,
        remote: hub,
        eventIds: _SeqIds(ns: 9),
        clock: () => DateTime.utc(2026, 12, 17, 22),
      );
      addTearDown(engine.dispose);

      await engine.upsertFavoriteLocally(
        FavoriteEntry(
          contentId: 'ch-1',
          contentType: ContentType.channel,
          title: 'News',
          order: 0,
          sync: SyncMetadata(
            syncVersion: 0,
            updatedAtServer: DateTime.utc(2026, 12, 17, 22),
          ),
        ),
        scheduleTick: false,
      );
      final eventId = (await store.loadOutbox()).single.id;

      hub.failNextPush = true;
      await expectLater(engine.drainOutbox(), throwsA(isA<Exception>()));
      expect((await store.loadOutbox()).single.id, eventId);

      await engine.drainOutbox();
      expect(await store.loadOutbox(), isEmpty);
      expect(hub.acceptedEventIds, [eventId]);
    });
  });
}

final class _SeqIds implements ClientEventIdGenerator {
  _SeqIds({required this.ns});

  final int ns;
  int n = 0;

  @override
  String next() {
    n += 1;
    final body = (ns * 1000 + n).toString().padLeft(12, '0');
    return '00000000-0000-4000-8000-$body';
  }
}

/// In-test BE-061-style sync hub: LWW + 60 s max-position + forceReset +
/// idempotent [clientEventId] (QA-030 multi-device simulation).
final class _Be061SyncHub implements SyncRemoteGateway {
  _Be061SyncHub({required this._clock});

  final DateTime Function() _clock;
  final ResolveSyncConflict _conflicts = const ResolveSyncConflict();

  final Map<String, SyncPushEventResult> _byEventId = {};
  final Map<String, PlaybackProgress> playback = {};
  final Map<String, FavoriteEntry> favorites = {};
  final List<SyncDeltaChange> _log = [];
  final List<String> acceptedEventIds = [];

  int version = 0;
  bool failNextPush = false;

  @override
  Future<List<SyncPushEventResult>> pushBatchedEvents(
    List<Map<String, Object?>> events,
  ) async {
    if (failNextPush) {
      failNextPush = false;
      throw Exception('simulated offline');
    }

    final results = <SyncPushEventResult>[];
    for (final event in events) {
      final clientEventId = event['clientEventId'];
      if (clientEventId is! String) continue;

      final cached = _byEventId[clientEventId];
      if (cached != null) {
        results.add(cached);
        continue;
      }

      final entity = event['entity'];
      final SyncPushEventResult result;
      if (entity == 'playback_state') {
        result = _applyPlayback(event, clientEventId);
      } else if (entity == 'favorite') {
        result = _applyFavorite(event, clientEventId);
      } else {
        continue;
      }
      _byEventId[clientEventId] = result;
      acceptedEventIds.add(clientEventId);
      results.add(result);
    }
    return results;
  }

  @override
  Future<SyncDeltaPage> pullState({
    required int cursor,
    int limit = 500,
  }) async {
    final changes = _log.where((c) => c.seq > cursor).take(limit).toList();
    final next = changes.isEmpty ? cursor : changes.last.seq;
    return SyncDeltaPage(
      changes: changes,
      nextCursor: next,
      serverTimestamp: _clock().toUtc(),
    );
  }

  SyncPushEventResult _applyPlayback(
    Map<String, Object?> event,
    String clientEventId,
  ) {
    final contentId = '${event['contentId']}';
    final positionSec = event['position'];
    final position = Duration(
      seconds: positionSec is int
          ? positionSec
          : int.tryParse('$positionSec') ?? 0,
    );
    final now = _clock().toUtc();
    final incoming = PlaybackProgress(
      contentId: contentId,
      position: position,
      forceReset: event['forceReset'] == true,
      sync: SyncMetadata(syncVersion: version, updatedAtServer: now),
    );

    final existing = playback[contentId];
    final winner = existing == null
        ? incoming
        : _conflicts.resolvePlaybackProgress(existing, incoming);

    final resolvedBy = _playbackResolvedBy(
      existing: existing,
      incoming: incoming,
      winner: winner,
    );

    version += 1;
    final stamped = winner.copyWith(
      sync: SyncMetadata(syncVersion: version, updatedAtServer: now),
    );
    playback[contentId] = stamped;
    _log.add(
      SyncDeltaChange(
        entity: 'playback_state',
        seq: version,
        deleted: false,
        payload: <String, Object?>{
          'contentId': contentId,
          'position': stamped.position.inSeconds,
          'syncVersion': stamped.sync.syncVersion,
          'forceReset': stamped.forceReset,
          'updatedAt': stamped.sync.updatedAtServer.toIso8601String(),
        },
      ),
    );

    final conflicted = existing != null &&
        (stamped.position != incoming.position ||
            stamped.forceReset != incoming.forceReset);
    return SyncPushEventResult(
      entity: 'playback_state',
      clientEventId: clientEventId,
      accepted: true,
      currentVersion: version,
      serverTimestamp: now,
      resolvedBy: resolvedBy,
      changeSeq: version,
      conflict: conflicted
          ? SyncConflictNotice(
              entity: 'playback_state',
              operation: stamped.forceReset ? 'reset' : 'upsert',
              resolvedBy: resolvedBy,
              entityId: contentId,
            )
          : null,
    );
  }

  String _playbackResolvedBy({
    required PlaybackProgress? existing,
    required PlaybackProgress incoming,
    required PlaybackProgress winner,
  }) {
    if (existing == null) return 'accepted';
    if (winner.forceReset && !existing.forceReset) return 'force_reset';
    final inWindow = existing.sync.updatedAtServer
            .difference(incoming.sync.updatedAtServer)
            .abs() <=
        ResolveSyncConflict.defaultPlaybackShortWindow;
    if (inWindow && winner.position != existing.position) {
      return 'max_position';
    }
    return 'lww';
  }

  SyncPushEventResult _applyFavorite(
    Map<String, Object?> event,
    String clientEventId,
  ) {
    final itemId = '${event['itemId'] ?? event['contentId']}';
    final now = _clock().toUtc();
    if (event['action'] == 'remove') {
      favorites.remove(itemId);
      version += 1;
      _log.add(
        SyncDeltaChange(
          entity: 'favorite',
          seq: version,
          deleted: true,
          payload: <String, Object?>{'itemId': itemId},
        ),
      );
      return SyncPushEventResult(
        entity: 'favorite',
        clientEventId: clientEventId,
        accepted: true,
        currentVersion: version,
        serverTimestamp: now,
        resolvedBy: 'accepted',
        changeSeq: version,
      );
    }

    final typeRaw = event['type'];
    final contentType =
        typeRaw == 'channel' ? ContentType.channel : ContentType.vodMovie;
    final order = event['sortOrder'] is int ? event['sortOrder'] as int : 0;
    final existing = favorites[itemId];
    final incoming = FavoriteEntry(
      contentId: itemId,
      contentType: contentType,
      title: existing?.title ?? itemId,
      order: order,
      sync: SyncMetadata(syncVersion: version, updatedAtServer: now),
    );

    final winner = existing == null
        ? incoming
        : _conflicts.resolveFavorite(existing, incoming);

    version += 1;
    final stamped = FavoriteEntry(
      contentId: winner.contentId,
      contentType: winner.contentType,
      title: winner.title,
      order: winner.order,
      sync: SyncMetadata(syncVersion: version, updatedAtServer: now),
    );
    favorites[itemId] = stamped;
    _log.add(
      SyncDeltaChange(
        entity: 'favorite',
        seq: version,
        deleted: false,
        payload: <String, Object?>{
          'itemId': itemId,
          'type': contentType == ContentType.channel ? 'channel' : 'vod',
          'sortOrder': stamped.order,
          'syncVersion': stamped.sync.syncVersion,
          'title': stamped.title,
          'updatedAt': stamped.sync.updatedAtServer.toIso8601String(),
        },
      ),
    );

    final conflicted = existing != null && existing.order != stamped.order;
    return SyncPushEventResult(
      entity: 'favorite',
      clientEventId: clientEventId,
      accepted: true,
      currentVersion: version,
      serverTimestamp: now,
      resolvedBy: existing == null ? 'accepted' : 'lww',
      changeSeq: version,
      conflict: conflicted
          ? SyncConflictNotice(
              entity: 'favorite',
              operation: 'upsert',
              resolvedBy: 'lww',
              entityId: itemId,
            )
          : null,
    );
  }
}
