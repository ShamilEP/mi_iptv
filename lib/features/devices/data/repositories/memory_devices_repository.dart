import '../../domain/entities/linked_tv.dart';
import '../../domain/repositories/devices_repository.dart';

/// In-memory [DevicesRepository] for unit / widget tests (CMP-022).
final class MemoryDevicesRepository implements DevicesRepository {
  MemoryDevicesRepository([List<LinkedTv>? seed])
      : _tvs = List<LinkedTv>.of(seed ?? const <LinkedTv>[]);

  final List<LinkedTv> _tvs;

  List<LinkedTv> get tvs => List<LinkedTv>.unmodifiable(_tvs);

  @override
  Future<List<LinkedTv>> listLinkedTvs() async =>
      List<LinkedTv>.unmodifiable(_tvs);

  @override
  Future<LinkedTv> renameLinkedTv({
    required String id,
    required String name,
  }) async {
    final index = _tvs.indexWhere((tv) => tv.id == id);
    if (index < 0) {
      throw StateError('Unknown TV $id');
    }
    final updated = _tvs[index].copyWith(name: name.trim());
    _tvs[index] = updated;
    return updated;
  }
}
