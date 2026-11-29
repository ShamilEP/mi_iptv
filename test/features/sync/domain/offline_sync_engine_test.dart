import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/features/catalog/domain/entities/content_item.dart';
import 'package:mi_iptv/features/sync/data/gateways/memory_sync_remote_gateway.dart';
import 'package:mi_iptv/features/sync/domain/entities/favorite_entry.dart';
import 'package:mi_iptv/features/sync/domain/entities/playback_progress.dart';
import 'package:mi_iptv/features/sync/domain/entities/sync_conflict_notice.dart';
import 'package:mi_iptv/features/sync/domain/entities/sync_metadata.dart';
import 'package:mi_iptv/features/sync/domain/entities/sync_push_result.dart';
import 'package:mi_iptv/features/sync/domain/services/client_event_id_generator.dart';
import 'package:mi_iptv/features/sync/domain/services/offline_sync_engine.dart';
import 'package:mi_iptv/features/sync/domain/services/sync_backoff_policy.dart';

final class _SeqIds implements ClientEventIdGenerator {
  int n = 0;
  @override
  String next() {
    n += 1;
    return '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';
  }
}

void main() {
  late MemoryLocalMediaStore store;
  late MemorySyncRemoteGateway remote;
  late OfflineSyncEngine engine;
  late _SeqIds ids;
  var now = DateTime.utc(2026, 11, 28, 12);

  setUp(() {
    store = MemoryLocalMediaStore();
    remote = MemorySyncRemoteGateway();
    ids = _SeqIds();
    now = DateTime.utc(2026, 11, 28, 12);
    engine = OfflineSyncEngine(
      store: store,
      remote: remote,
      eventIds: ids,
      clock: () => now,
      backoff: const SyncBackoffPolicy(
        initial: Duration(seconds: 2),
        max: Duration(seconds: 8),
      ),
    );
  });

  tearDown(() async {
    await engine.dispose();
  });

  group('local-first writes', () {
    test('upsertPlaybackLocally persists and enqueues clientEventId', () async {
      final progress = PlaybackProgress(
        contentId: 'vod-1',
        position: const Duration(seconds: 42),
        sync: SyncMetadata(syncVersion: 1, updatedAtServer: now),
      );

      await engine.upsertPlaybackLocally(progress, scheduleTick: false);

      expect(await store.loadPlaybackProgress('vod-1'), isNotNull);
      final outbox = await store.loadOutbox();
      expect(outbox, hasLength(1));
      expect(outbox.single.id, startsWith('00000000-0000-4000-8000-'));
      expect(outbox.single.entityId, 'vod-1');
      expect(remote.pushedBatches, isEmpty);
    });

    test('upsertFavoriteLocally does not await network', () async {
      remote.onPush = (_) async {
        await Future<void>.delayed(const Duration(days: 1));
        return const [];
      };

      final future = engine.upsertFavoriteLocally(
        FavoriteEntry(
          contentId: 'ch-1',
          contentType: ContentType.channel,
          title: 'News',
          order: 0,
          sync: SyncMetadata(syncVersion: 0, updatedAtServer: now),
        ),
        scheduleTick: false,
      );

      await expectLater(future, completes);
      expect(await store.loadFavorites(), hasLength(1));
      expect(await store.loadOutbox(), hasLength(1));
    });
  });

  group('outbox drain', () {
    test('removes accepted events and emits conflict notice', () async {
      final notices = <SyncConflictNotice>[];
      final sub = engine.conflictNotices.listen(notices.add);

      await engine.upsertPlaybackLocally(
        PlaybackProgress(
          contentId: 'vod-1',
          position: const Duration(seconds: 10),
          sync: SyncMetadata(syncVersion: 1, updatedAtServer: now),
        ),
        scheduleTick: false,
      );
      final eventId = (await store.loadOutbox()).single.id;

      remote.nextPushResults = [
        SyncPushEventResult(
          entity: 'playback_state',
          clientEventId: eventId,
          accepted: false,
          currentVersion: 4,
          serverTimestamp: now.add(const Duration(seconds: 1)),
          resolvedBy: 'lww',
          conflict: const SyncConflictNotice(
            entity: 'playback_state',
            operation: 'upsert',
            resolvedBy: 'lww',
          ),
        ),
      ];
      remote.nextPage = SyncDeltaPage(
        changes: const [],
        nextCursor: 0,
        serverTimestamp: now,
      );

      await engine.drainOutbox();
      await Future<void>.delayed(Duration.zero);

      expect(await store.loadOutbox(), isEmpty);
      expect(notices, hasLength(1));
      expect(notices.single.resolvedBy, 'lww');
      expect(
        (await store.loadPlaybackProgress('vod-1'))!.sync.syncVersion,
        4,
      );
      await sub.cancel();
    });

    test('increments attempts and keeps entry on push failure', () async {
      await engine.upsertFavoriteLocally(
        FavoriteEntry(
          contentId: 'ch-1',
          contentType: ContentType.channel,
          title: 'News',
          order: 0,
          sync: SyncMetadata(syncVersion: 0, updatedAtServer: now),
        ),
        scheduleTick: false,
      );
      remote.nextError = Exception('offline');

      await expectLater(engine.drainOutbox(), throwsA(isA<Exception>()));
      final outbox = await store.loadOutbox();
      expect(outbox, hasLength(1));
      expect(outbox.single.attempts, 1);
    });
  });

  group('delta pull', () {
    test('applies favorite and source deltas and persists cursor', () async {
      remote.nextPage = SyncDeltaPage(
        changes: [
          SyncDeltaChange(
            entity: 'favorite',
            seq: 3,
            deleted: false,
            payload: <String, Object?>{
              'itemId': 'vod-9',
              'type': 'vod',
              'sortOrder': 2,
              'syncVersion': 5,
              'title': 'Remote Fav',
              'updatedAt': '2026-11-28T12:00:05Z',
            },
          ),
          SyncDeltaChange(
            entity: 'source',
            seq: 4,
            deleted: false,
            payload: <String, Object?>{
              'sourceId': 'src-1',
              'kind': 'm3u',
              'displayName': 'Playlist',
              'baseUrl': 'https://user:secret@cdn.example/list',
            },
          ),
        ],
        nextCursor: 4,
        serverTimestamp: now,
      );

      await engine.pullAndApplyDeltas();

      final favorites = await store.loadFavorites();
      expect(favorites.single.contentId, 'vod-9');
      expect(favorites.single.sync.syncVersion, 5);

      final sources = await store.loadSources();
      expect(sources.single.sourceId, 'src-1');
      expect(sources.single.baseUrl.toString(), 'https://cdn.example/list');

      final cursor = await store.loadSetting(
        OfflineSyncEngine.changeSeqCursorKey,
      );
      expect(cursor?.value, '4');
    });

    test('skips delta when matching outbox entry is pending', () async {
      await engine.upsertPlaybackLocally(
        PlaybackProgress(
          contentId: 'vod-1',
          position: const Duration(seconds: 5),
          sync: SyncMetadata(syncVersion: 1, updatedAtServer: now),
        ),
        scheduleTick: false,
      );

      remote.nextPage = SyncDeltaPage(
        changes: [
          SyncDeltaChange(
            entity: 'playback_state',
            seq: 1,
            deleted: false,
            payload: <String, Object?>{
              'contentId': 'vod-1',
              'position': 999,
              'syncVersion': 9,
              'updatedAt': '2026-11-28T12:00:05Z',
            },
          ),
        ],
        nextCursor: 1,
        serverTimestamp: now,
      );

      await engine.pullAndApplyDeltas();
      expect(
        (await store.loadPlaybackProgress('vod-1'))!.position,
        const Duration(seconds: 5),
      );
    });

    test('handles full-resync 409 by advancing cursor', () async {
      var pulls = 0;
      remote.onPull = ({required cursor, limit = 500}) async {
        pulls += 1;
        if (pulls == 1) {
          throw const SyncFullResyncRequiredException(tombstoneFloor: 10);
        }
        expect(cursor, 10);
        return SyncDeltaPage(
          changes: const [],
          nextCursor: 10,
          serverTimestamp: now,
        );
      };

      await engine.pullAndApplyDeltas();
      expect(pulls, 2);
      expect(
        (await store.loadSetting(OfflineSyncEngine.changeSeqCursorKey))?.value,
        '10',
      );
    });
  });

  group('backoff', () {
    test('tick skips while backing off after failure', () async {
      remote.nextError = Exception('down');
      await engine.tick();
      expect(remote.pulledCursors, isEmpty);

      remote.nextError = null;
      remote.nextPage = SyncDeltaPage(
        changes: const [],
        nextCursor: 0,
        serverTimestamp: now,
      );
      await engine.tick();
      expect(remote.pulledCursors, isEmpty);

      now = now.add(const Duration(seconds: 2));
      await engine.tick();
      expect(remote.pulledCursors, isNotEmpty);
    });
  });
}
