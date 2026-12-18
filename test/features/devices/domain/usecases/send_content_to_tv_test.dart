import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_self_device_id_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/memory_devices_repository.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv.dart';
import 'package:mi_iptv/features/devices/domain/entities/send_to_tv_command.dart';
import 'package:mi_iptv/features/devices/domain/entities/send_to_tv_result.dart';
import 'package:mi_iptv/features/devices/domain/usecases/select_active_tv.dart';
import 'package:mi_iptv/features/devices/domain/usecases/send_content_to_tv.dart';
import 'package:mi_iptv/features/sync/domain/services/client_event_id_generator.dart';

void main() {
  const sourceId = '00000000-0000-4000-8000-000000000001';
  const living = LinkedTv(
    id: 'tv-living',
    name: 'Living room',
    online: true,
    isActive: false,
  );
  const bedroom = LinkedTv(
    id: 'tv-bed',
    name: 'Bedroom',
    online: false,
    isActive: false,
  );

  Future<SendContentToTv> build({
    List<LinkedTv> tvs = const [living],
    String? activeId,
  }) async {
    final media = MemoryLocalMediaStore();
    final devices = MemoryDevicesRepository(tvs);
    final active = LocalLinkedTvStatusStore(media);
    final self = LocalSelfDeviceIdStore(
      media,
      ids: _FixedIds('sender-1'),
    );
    final useCase = SendContentToTv(
      devices: devices,
      activeTvStore: active,
      selfDeviceIdStore: self,
    );
    if (activeId != null) {
      final match = tvs.firstWhere((tv) => tv.id == activeId);
      await SelectActiveTv(activeTvStore: active)(match);
    }
    return useCase;
  }

  test('delivers to the only linked TV', () async {
    final useCase = await build();
    final result = await useCase(
      contentId: 'movie-1',
      sourceId: sourceId,
    );
    expect(result.outcome, SendToTvOutcome.delivered);
    expect(result.target?.id, 'tv-living');
    expect(result.commandId, isNotEmpty);
  });

  test('queues when target TV is offline', () async {
    final useCase = await build(tvs: [bedroom]);
    final result = await useCase(
      contentId: 'movie-1',
      sourceId: sourceId,
    );
    expect(result.outcome, SendToTvOutcome.queued);
    expect(result.target?.id, 'tv-bed');
  });

  test('returns companionOffline without calling API', () async {
    final media = MemoryLocalMediaStore();
    final devices = MemoryDevicesRepository([living]);
    final useCase = SendContentToTv(
      devices: devices,
      activeTvStore: LocalLinkedTvStatusStore(media),
      selfDeviceIdStore: LocalSelfDeviceIdStore(media, ids: _FixedIds('s')),
    );
    final result = await useCase(
      contentId: 'movie-1',
      sourceId: sourceId,
      companionOnline: false,
    );
    expect(result.outcome, SendToTvOutcome.companionOffline);
    expect(devices.sendCalls, isEmpty);
  });

  test('needsSelection when several TVs and no active', () async {
    final useCase = await build(tvs: [living, bedroom]);
    final result = await useCase(
      contentId: 'movie-1',
      sourceId: sourceId,
    );
    expect(result.outcome, SendToTvOutcome.needsSelection);
    expect(result.candidates, hasLength(2));
  });

  test('uses active TV among several', () async {
    final useCase = await build(tvs: [living, bedroom], activeId: 'tv-bed');
    final result = await useCase(
      contentId: 'movie-1',
      sourceId: sourceId,
    );
    expect(result.outcome, SendToTvOutcome.queued);
    expect(result.target?.id, 'tv-bed');
  });

  test('uses explicit targetDeviceId', () async {
    final useCase = await build(tvs: [living, bedroom]);
    final result = await useCase(
      contentId: 'movie-1',
      sourceId: sourceId,
      targetDeviceId: 'tv-living',
    );
    expect(result.outcome, SendToTvOutcome.delivered);
    expect(result.target?.id, 'tv-living');
  });

  test('noTarget when account has no TVs', () async {
    final useCase = await build(tvs: const []);
    final result = await useCase(
      contentId: 'movie-1',
      sourceId: sourceId,
    );
    expect(result.outcome, SendToTvOutcome.noTarget);
  });

  test('missingSource when sourceId blank', () async {
    final useCase = await build();
    final result = await useCase(contentId: 'movie-1', sourceId: '  ');
    expect(result.outcome, SendToTvOutcome.missingSource);
  });

  test('error when repository throws', () async {
    final media = MemoryLocalMediaStore();
    final devices = MemoryDevicesRepository([living])
      ..sendError = StateError('boom');
    final useCase = SendContentToTv(
      devices: devices,
      activeTvStore: LocalLinkedTvStatusStore(media),
      selfDeviceIdStore: LocalSelfDeviceIdStore(media, ids: _FixedIds('s')),
    );
    final result = await useCase(
      contentId: 'movie-1',
      sourceId: sourceId,
    );
    expect(result.outcome, SendToTvOutcome.error);
  });

  test('forces nextStatus delivered override still maps online TV', () async {
    final media = MemoryLocalMediaStore();
    final devices = MemoryDevicesRepository([living])
      ..nextStatus = SendToTvDeliveryStatus.delivered;
    final useCase = SendContentToTv(
      devices: devices,
      activeTvStore: LocalLinkedTvStatusStore(media),
      selfDeviceIdStore: LocalSelfDeviceIdStore(media, ids: _FixedIds('s')),
    );
    final result = await useCase(
      contentId: 'movie-1',
      sourceId: sourceId,
    );
    expect(result.isSuccess, isTrue);
    expect(devices.sendCalls.single['senderDeviceId'], 's');
    expect(devices.sendCalls.single['targetDeviceId'], 'tv-living');
    expect(devices.sendCalls.single['contentId'], 'movie-1');
    expect(devices.sendCalls.single['sourceId'], sourceId);
  });
}

final class _FixedIds implements ClientEventIdGenerator {
  _FixedIds(this.id);
  final String id;
  @override
  String next() => id;
}
