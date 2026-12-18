import '../entities/linked_tv.dart';
import '../entities/send_to_tv_command.dart';

/// Account devices port — list + rename TVs (CMP-022) and send-to-TV (CMP-043).
/// Active selection is client-local via [LinkedTvStatusStore], not this API.
abstract interface class DevicesRepository {
  /// Linked TVs only (`deviceType == tv`), with [LinkedTv.isActive] unset
  /// (caller merges client preference).
  Future<List<LinkedTv>> listLinkedTvs();

  /// Persist a new display name via `PATCH /api/v1/devices/{id}`.
  Future<LinkedTv> renameLinkedTv({required String id, required String name});

  /// `POST /api/v1/devices/{senderDeviceId}/send-to-tv` (BE-080 / FR-037).
  Future<SendToTvCommand> sendToTv({
    required String senderDeviceId,
    required String targetDeviceId,
    required String contentId,
    required String sourceId,
    int? startPositionSec,
  });
}
