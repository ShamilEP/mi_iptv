import '../../../../core/network/openapi/openapi_device_models.dart';
import '../../domain/entities/linked_tv.dart';

/// Maps [DevicePublicDto] → domain [LinkedTv].
abstract final class DevicePublicMapper {
  static LinkedTv toLinkedTv(
    DevicePublicDto dto, {
    bool isActive = false,
  }) {
    return LinkedTv(
      id: dto.id,
      name: dto.displayName,
      online: dto.isOnline,
      isActive: isActive,
    );
  }
}
