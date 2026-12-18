/// Wire DTO for OpenAPI `SendToTvResponse` (CMP-043 / BE-080).
final class SendToTvResponseDto {
  const SendToTvResponseDto({
    required this.commandId,
    required this.status,
    required this.expiresAt,
  });

  final String commandId;
  final String status;
  final DateTime expiresAt;

  static SendToTvResponseDto? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final commandId = raw['commandId']?.toString();
    final status = raw['status']?.toString();
    final expiresRaw = raw['expiresAt']?.toString();
    if (commandId == null ||
        commandId.isEmpty ||
        status == null ||
        status.isEmpty ||
        expiresRaw == null ||
        expiresRaw.isEmpty) {
      return null;
    }
    final expiresAt = DateTime.tryParse(expiresRaw);
    if (expiresAt == null) return null;
    if (status != 'queued' && status != 'delivered') return null;
    return SendToTvResponseDto(
      commandId: commandId,
      status: status,
      expiresAt: expiresAt.toUtc(),
    );
  }

  bool get isQueued => status == 'queued';
}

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
