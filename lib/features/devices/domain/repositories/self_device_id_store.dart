/// Persists this client's device id used as send-to-TV sender path id (CMP-043).
///
/// Login / register (CMP-021) should eventually align this with the id sent to
/// auth; until then the store ensures a stable local UUID.
abstract interface class SelfDeviceIdStore {
  /// Returns the persisted id, creating one when absent.
  Future<String> readOrCreate();
}
