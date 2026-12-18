/// Publishes one already-validated remote command to a TV (BE-079 envelope).
abstract interface class CompanionRemoteCommandGateway {
  /// Returns the acked command id, or null when delivery was not confirmed.
  ///
  /// [params] are merged into the command payload (CMP-031 seek `offsetMs` /
  /// `positionMs`). Keys omit params.
  Future<String?> send({
    required String wireName,
    required String targetDeviceId,
    Map<String, Object?> params = const {},
  });
}
