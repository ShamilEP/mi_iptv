import '../../domain/entities/linked_tv.dart';
import '../../domain/entities/send_to_tv_command.dart';
import '../../domain/repositories/devices_repository.dart';

/// In-memory [DevicesRepository] for unit / widget tests (CMP-022 / CMP-043).
final class MemoryDevicesRepository implements DevicesRepository {
  MemoryDevicesRepository([List<LinkedTv>? seed])
      : _tvs = List<LinkedTv>.of(seed ?? const <LinkedTv>[]);

  final List<LinkedTv> _tvs;
  final List<Map<String, Object?>> sendCalls = <Map<String, Object?>>[];

  /// When set, [sendToTv] throws this error instead of succeeding.
  Object? sendError;

  /// Override delivery status for the next successful send (default delivered).
  SendToTvDeliveryStatus nextStatus = SendToTvDeliveryStatus.delivered;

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

  @override
  Future<SendToTvCommand> sendToTv({
    required String senderDeviceId,
    required String targetDeviceId,
    required String contentId,
    required String sourceId,
    int? startPositionSec,
  }) async {
    sendCalls.add(<String, Object?>{
      'senderDeviceId': senderDeviceId,
      'targetDeviceId': targetDeviceId,
      'contentId': contentId,
      'sourceId': sourceId,
      'startPositionSec': ?startPositionSec,
    });
    final err = sendError;
    if (err != null) {
      throw err;
    }
    final index = _tvs.indexWhere((tv) => tv.id == targetDeviceId);
    if (index < 0) {
      throw StateError('Unknown TV $targetDeviceId');
    }
    final status = _tvs[index].online
        ? nextStatus
        : SendToTvDeliveryStatus.queued;
    return SendToTvCommand(
      commandId: 'cmd-${sendCalls.length}',
      status: status,
      expiresAt: DateTime.utc(2026, 1, 1, 0, 5),
    );
  }
}
