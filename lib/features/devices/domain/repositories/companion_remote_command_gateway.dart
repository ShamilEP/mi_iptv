/// Publishes one already-validated remote key to a TV (BE-079 envelope).
abstract interface class CompanionRemoteCommandGateway {
  /// Returns the acked command id, or null when delivery was not confirmed.
  Future<String?> send({
    required String wireName,
    required String targetDeviceId,
  });
}
