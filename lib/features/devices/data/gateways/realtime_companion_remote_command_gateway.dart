import '../../../../core/network/realtime/realtime_client.dart';
import '../../domain/repositories/companion_remote_command_gateway.dart';

/// [RealtimeClient.sendCommand] adapter for CMP-030 keys.
final class RealtimeCompanionRemoteCommandGateway
    implements CompanionRemoteCommandGateway {
  const RealtimeCompanionRemoteCommandGateway(this._client);

  final RealtimeClient _client;

  @override
  Future<String?> send({
    required String wireName,
    required String targetDeviceId,
  }) async {
    if (_client.connectionState != RealtimeConnectionState.connected) {
      return null;
    }
    try {
      final result = await _client.sendCommand(
        name: wireName,
        targetDeviceId: targetDeviceId,
      );
      if (!result.acknowledged) return null;
      return result.commandId;
    } on Object {
      return null;
    }
  }
}
