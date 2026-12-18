import '../../../../core/network/api_exception.dart';
import '../../../../core/network/openapi/mi_iptv_api_client.dart';
import '../../domain/entities/linked_tv.dart';
import '../../domain/entities/send_to_tv_command.dart';
import '../../domain/repositories/devices_repository.dart';
import '../models/device_public_mapper.dart';

/// OpenAPI-backed [DevicesRepository] (CMP-022 / CMP-043).
final class ApiDevicesRepository implements DevicesRepository {
  ApiDevicesRepository(this._api);

  final MiIptvApiClient _api;

  @override
  Future<List<LinkedTv>> listLinkedTvs() async {
    final items = await _api.listDevicePublics();
    return [
      for (final dto in items)
        if (dto.isTv) DevicePublicMapper.toLinkedTv(dto),
    ];
  }

  @override
  Future<LinkedTv> renameLinkedTv({
    required String id,
    required String name,
  }) async {
    final dto = await _api.updateDevicePublic(id: id, name: name);
    if (!dto.isTv) {
      throw const ApiException(
        message: 'Renamed device is not a TV',
        statusCode: 400,
        code: 'CLIENT_NOT_TV',
      );
    }
    return DevicePublicMapper.toLinkedTv(dto);
  }

  @override
  Future<SendToTvCommand> sendToTv({
    required String senderDeviceId,
    required String targetDeviceId,
    required String contentId,
    required String sourceId,
    int? startPositionSec,
  }) async {
    final dto = await _api.sendContentToTv(
      senderDeviceId: senderDeviceId,
      targetDeviceId: targetDeviceId,
      contentId: contentId,
      sourceId: sourceId,
      startPositionSec: startPositionSec,
    );
    return SendToTvCommand(
      commandId: dto.commandId,
      status: dto.isQueued
          ? SendToTvDeliveryStatus.queued
          : SendToTvDeliveryStatus.delivered,
      expiresAt: dto.expiresAt,
    );
  }
}
