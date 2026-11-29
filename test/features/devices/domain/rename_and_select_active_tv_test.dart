import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/memory_devices_repository.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv.dart';
import 'package:mi_iptv/features/devices/domain/usecases/rename_linked_tv.dart';
import 'package:mi_iptv/features/devices/domain/usecases/select_active_tv.dart';

void main() {
  test('selectActiveTv persists local preference', () async {
    final store = LocalLinkedTvStatusStore(MemoryLocalMediaStore());
    const tv = LinkedTv(
      id: 'tv-1',
      name: 'Den',
      online: true,
      isActive: false,
    );

    await SelectActiveTv(activeTvStore: store)(tv);

    final saved = await store.load();
    expect(saved?.deviceId, 'tv-1');
    expect(saved?.displayName, 'Den');
    expect(saved?.lastKnownOnline, isTrue);
  });

  test('renameLinkedTv updates server name and active snapshot', () async {
    final devices = MemoryDevicesRepository(const [
      LinkedTv(id: 'tv-1', name: 'Old', online: true, isActive: false),
    ]);
    final store = LocalLinkedTvStatusStore(MemoryLocalMediaStore());
    await SelectActiveTv(activeTvStore: store)(
      const LinkedTv(id: 'tv-1', name: 'Old', online: true, isActive: true),
    );

    final updated = await RenameLinkedTv(
      devices: devices,
      activeTvStore: store,
    )(id: 'tv-1', name: '  New den  ');

    expect(updated.name, 'New den');
    expect(updated.isActive, isTrue);
    expect(devices.tvs.single.name, 'New den');
    expect((await store.load())?.displayName, 'New den');
  });
}
