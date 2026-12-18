import '../../../../core/persistence/local_media_store.dart';
import '../../../settings/domain/entities/cached_setting.dart';
import '../../../sync/domain/services/client_event_id_generator.dart';
import '../../domain/repositories/self_device_id_store.dart';

/// [LocalMediaStore] settings-backed self device id (CMP-043).
final class LocalSelfDeviceIdStore implements SelfDeviceIdStore {
  LocalSelfDeviceIdStore(
    this._store, {
    ClientEventIdGenerator? ids,
  }) : _ids = ids ?? RandomClientEventIdGenerator();

  static const String settingKey = 'devices.self_device_id.v1';

  final LocalMediaStore _store;
  final ClientEventIdGenerator _ids;

  @override
  Future<String> readOrCreate() async {
    final row = await _store.loadSetting(settingKey);
    final existing = row?.value.trim() ?? '';
    if (existing.isNotEmpty) return existing;
    final created = _ids.next();
    await _store.upsertSetting(CachedSetting(key: settingKey, value: created));
    return created;
  }
}
