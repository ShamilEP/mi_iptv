/// Outcome of sending one CMP-030 key to the active TV.
enum CompanionRemoteKeyDelivery {
  /// Peer acknowledged the command.
  sent,

  /// Name is outside the TV-016 companion key list.
  refused,

  /// No active linked TV is stored.
  noTarget,

  /// Socket was down, timed out, or the peer did not ack.
  notDelivered,
}

/// Result of sending one companion remote key.
final class CompanionRemoteKeyResult {
  const CompanionRemoteKeyResult({required this.delivery, this.commandId});

  final CompanionRemoteKeyDelivery delivery;

  /// Set when [delivery] is [CompanionRemoteKeyDelivery.sent].
  final String? commandId;
}
