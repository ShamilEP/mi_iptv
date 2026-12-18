import '../companion_transport_commands.dart';
import '../entities/companion_remote_key_result.dart';
import '../repositories/companion_remote_command_gateway.dart';
import '../repositories/linked_tv_status_store.dart';

/// Sends a CMP-031 transport command to the active TV (FR-036 / TV-016 / BE-079).
///
/// Accepts only [CompanionTransportCommands] wire names. Seek params use
/// `offsetMs` (±10 s) or `positionMs` (scrubber) until BE-079 freezes the schema.
final class SendCompanionTransportCommand {
  const SendCompanionTransportCommand({
    required LinkedTvStatusStore activeTv,
    required CompanionRemoteCommandGateway gateway,
  }) : _activeTv = activeTv,
       _gateway = gateway;

  final LinkedTvStatusStore _activeTv;
  final CompanionRemoteCommandGateway _gateway;

  Future<CompanionRemoteKeyResult> call({
    required String wireName,
    Map<String, Object?> params = const {},
  }) async {
    final allowed = CompanionTransportCommands.allow(wireName);
    if (allowed == null) {
      return const CompanionRemoteKeyResult(
        delivery: CompanionRemoteKeyDelivery.refused,
      );
    }
    final targetId = (await _activeTv.load())?.deviceId ?? '';
    if (targetId.isEmpty) {
      return const CompanionRemoteKeyResult(
        delivery: CompanionRemoteKeyDelivery.noTarget,
      );
    }
    final commandId = await _gateway.send(
      wireName: allowed,
      targetDeviceId: targetId,
      params: params,
    );
    if (commandId == null || commandId.isEmpty) {
      return const CompanionRemoteKeyResult(
        delivery: CompanionRemoteKeyDelivery.notDelivered,
      );
    }
    return CompanionRemoteKeyResult(
      delivery: CompanionRemoteKeyDelivery.sent,
      commandId: commandId,
    );
  }
}
