import '../entities/linked_tv.dart';

/// Account devices port — list + rename TVs (CMP-022). Active selection is
/// client-local via [LinkedTvStatusStore], not this API.
abstract interface class DevicesRepository {
  /// Linked TVs only (`deviceType == tv`), with [LinkedTv.isActive] unset
  /// (caller merges client preference).
  Future<List<LinkedTv>> listLinkedTvs();

  /// Persist a new display name via `PATCH /api/v1/devices/{id}`.
  Future<LinkedTv> renameLinkedTv({required String id, required String name});
}
