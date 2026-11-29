/// Wire DTO for OpenAPI `DevicePublic` (list/rename responses).
final class DevicePublicDto {
  const DevicePublicDto({
    required this.id,
    required this.deviceType,
    required this.name,
    required this.connectionStatus,
  });

  final String id;
  final String deviceType;
  final String? name;
  final String connectionStatus;

  static DevicePublicDto? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString();
    final deviceType = raw['deviceType']?.toString();
    final connectionStatus = raw['connectionStatus']?.toString();
    if (id == null ||
        id.isEmpty ||
        deviceType == null ||
        deviceType.isEmpty ||
        connectionStatus == null ||
        connectionStatus.isEmpty) {
      return null;
    }
    final nameRaw = raw['name'];
    return DevicePublicDto(
      id: id,
      deviceType: deviceType,
      name: nameRaw?.toString(),
      connectionStatus: connectionStatus,
    );
  }

  bool get isTv => deviceType == 'tv';

  bool get isOnline => connectionStatus == 'online';

  /// Non-empty display name, or a short id fallback (never secrets).
  String get displayName {
    final trimmed = name?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return 'TV ${id.length >= 8 ? id.substring(0, 8) : id}';
    }
    return trimmed;
  }
}
