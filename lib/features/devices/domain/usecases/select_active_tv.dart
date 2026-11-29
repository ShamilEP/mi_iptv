import '../entities/linked_tv.dart';
import '../entities/linked_tv_snapshot.dart';
import '../repositories/linked_tv_status_store.dart';

/// Persists the companion's preferred active TV locally (CMP-022).
final class SelectActiveTv {
  const SelectActiveTv({required LinkedTvStatusStore activeTvStore})
      : _activeTvStore = activeTvStore;

  final LinkedTvStatusStore _activeTvStore;

  Future<void> call(LinkedTv tv) {
    return _activeTvStore.save(
      LinkedTvSnapshot(
        deviceId: tv.id,
        displayName: tv.name,
        lastKnownOnline: tv.online,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }
}
