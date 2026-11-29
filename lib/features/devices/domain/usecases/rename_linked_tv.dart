import '../entities/linked_tv.dart';
import '../entities/linked_tv_snapshot.dart';
import '../repositories/devices_repository.dart';
import '../repositories/linked_tv_status_store.dart';

/// Renames a linked TV on the server and refreshes local active snapshot name.
final class RenameLinkedTv {
  const RenameLinkedTv({
    required DevicesRepository devices,
    required LinkedTvStatusStore activeTvStore,
  })  : _devices = devices,
        _activeTvStore = activeTvStore;

  final DevicesRepository _devices;
  final LinkedTvStatusStore _activeTvStore;

  Future<LinkedTv> call({required String id, required String name}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Display name must not be empty');
    }
    final updated = await _devices.renameLinkedTv(id: id, name: trimmed);
    final active = await _activeTvStore.load();
    if (active != null && active.deviceId == id) {
      await _activeTvStore.save(
        LinkedTvSnapshot(
          deviceId: id,
          displayName: updated.name,
          lastKnownOnline: updated.online,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
    }
    final isActive = active?.deviceId == id;
    return updated.copyWith(isActive: isActive);
  }
}
