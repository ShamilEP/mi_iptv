import '../companion_remote_keys.dart';
import '../entities/companion_remote_key_result.dart';
import '../repositories/companion_remote_command_gateway.dart';
import '../repositories/linked_tv_status_store.dart';

/// Sends a CMP-030 key to the active TV (FR-036 / TV-016 / BE-079).
///
/// Refuses transport, text, send-to-TV, and every unsupported system command.
final class SendCompanionRemoteKey {
  const SendCompanionRemoteKey({
    required LinkedTvStatusStore activeTv,
    required CompanionRemoteCommandGateway gateway,
  }) : _activeTv = activeTv,
       _gateway = gateway;

  final LinkedTvStatusStore _activeTv;
  final CompanionRemoteCommandGateway _gateway;

  Future<CompanionRemoteKeyResult> call(String wireName) async {
    final allowed = CompanionRemoteKeys.allow(wireName);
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
