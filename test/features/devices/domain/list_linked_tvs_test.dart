import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/memory_devices_repository.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv_snapshot.dart';
import 'package:mi_iptv/features/devices/domain/usecases/list_linked_tvs.dart';

void main() {
  test('marks client-preferred active TV', () async {
    final devices = MemoryDevicesRepository(const [
      LinkedTv(id: 'a', name: 'Living room', online: true, isActive: false),
      LinkedTv(id: 'b', name: 'Bedroom', online: false, isActive: false),
    ]);
    final store = LocalLinkedTvStatusStore(MemoryLocalMediaStore());
    await store.save(
      LinkedTvSnapshot(
        deviceId: 'b',
        displayName: 'Bedroom',
        lastKnownOnline: false,
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );

    final list = await ListLinkedTvs(
      devices: devices,
      activeTvStore: store,
    )();

    expect(list.singleWhere((tv) => tv.id == 'b').isActive, isTrue);
    expect(list.singleWhere((tv) => tv.id == 'a').isActive, isFalse);
    expect(list.firstWhere((tv) => tv.id == 'a').online, isTrue);
  });
}
