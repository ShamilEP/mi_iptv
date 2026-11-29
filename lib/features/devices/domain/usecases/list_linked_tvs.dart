import '../entities/linked_tv.dart';
import '../repositories/devices_repository.dart';
import '../repositories/linked_tv_status_store.dart';

/// Loads linked TVs and marks the client-preferred active TV (CMP-022).
final class ListLinkedTvs {
  const ListLinkedTvs({
    required DevicesRepository devices,
    required LinkedTvStatusStore activeTvStore,
  })  : _devices = devices,
        _activeTvStore = activeTvStore;

  final DevicesRepository _devices;
  final LinkedTvStatusStore _activeTvStore;

  Future<List<LinkedTv>> call() async {
    final tvs = await _devices.listLinkedTvs();
    final active = await _activeTvStore.load();
    final activeId = active?.deviceId;
    if (activeId == null || activeId.isEmpty) {
      return tvs;
    }
    return [
      for (final tv in tvs) tv.copyWith(isActive: tv.id == activeId),
    ];
  }
}
