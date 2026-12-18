/// Accepted send-to-TV command from BE-080 (`SendToTvResponse`).
enum SendToTvDeliveryStatus { delivered, queued }

final class SendToTvCommand {
  const SendToTvCommand({
    required this.commandId,
    required this.status,
    required this.expiresAt,
  });

  final String commandId;
  final SendToTvDeliveryStatus status;
  final DateTime expiresAt;
}
