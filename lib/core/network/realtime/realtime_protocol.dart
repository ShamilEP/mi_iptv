/// JSON text-frame protocol for authenticated WSS `/realtime` (BE-077 / ADR-007).
///
/// Matches the backend `realtime-protocol` envelope. Command/ack payload shapes
/// under [RealtimeEventMessage.payload] are client correlation helpers until
/// BE-079 freezes the remote-command schema.
library;

/// Server hello after a successful upgrade.
final class RealtimeHelloMessage {
  const RealtimeHelloMessage({
    required this.sessionId,
    required this.resumeToken,
    required this.deviceChannel,
    required this.serverTimestamp,
  });

  final String sessionId;
  final String resumeToken;
  final String deviceChannel;
  final String serverTimestamp;

  static const String type = 'hello';

  factory RealtimeHelloMessage.fromJson(Map<String, Object?> json) {
    return RealtimeHelloMessage(
      sessionId: json['sessionId'] as String,
      resumeToken: json['resumeToken'] as String,
      deviceChannel: json['deviceChannel'] as String,
      serverTimestamp: json['serverTimestamp'] as String,
    );
  }
}

/// Client → server presence refresh (presence TTL ~45s).
final class RealtimeHeartbeatMessage {
  const RealtimeHeartbeatMessage();

  static const String type = 'heartbeat';

  Map<String, Object?> toJson() => const {'type': type};
}

/// Client → server latency probe.
final class RealtimePingMessage {
  const RealtimePingMessage();

  static const String type = 'ping';

  Map<String, Object?> toJson() => const {'type': type};
}

/// Server → client reply to [RealtimePingMessage].
final class RealtimePongMessage {
  const RealtimePongMessage();

  static const String type = 'pong';
}

/// Bidirectional device-channel event (fan-out on `dev:{deviceId}`).
final class RealtimeEventMessage {
  const RealtimeEventMessage({
    required this.channel,
    required this.payload,
  });

  final String channel;
  final Map<String, Object?> payload;

  static const String type = 'event';

  Map<String, Object?> toJson() => {
        'type': type,
        'channel': channel,
        'payload': payload,
      };

  factory RealtimeEventMessage.fromJson(Map<String, Object?> json) {
    final raw = json['payload'];
    final payload = <String, Object?>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        payload['$key'] = value;
      });
    }
    return RealtimeEventMessage(
      channel: json['channel'] as String,
      payload: payload,
    );
  }
}

/// Builds the Redis/device channel name for [deviceId].
String realtimeDeviceChannel(String deviceId) => 'dev:$deviceId';

/// Payload kinds for command correlation (CMP-033). BE-079 may rename fields.
abstract final class RealtimeCommandPayload {
  static const String kindCommand = 'command';
  static const String kindAck = 'ack';
  static const int version = 1;

  static Map<String, Object?> command({
    required String commandId,
    required String name,
    required String targetDeviceId,
    required String clientSentAt,
    Map<String, Object?> extra = const {},
  }) {
    return <String, Object?>{
      'v': version,
      'kind': kindCommand,
      'commandId': commandId,
      'name': name,
      'targetDeviceId': targetDeviceId,
      'clientSentAt': clientSentAt,
      ...extra,
    };
  }

  static Map<String, Object?> ack({
    required String commandId,
    required String ackedAt,
    String? clientSentAt,
  }) {
    return <String, Object?>{
      'v': version,
      'kind': kindAck,
      'commandId': commandId,
      'ackedAt': ackedAt,
      'clientSentAt': ?clientSentAt,
    };
  }

  static bool isAckFor(Map<String, Object?> payload, String commandId) {
    return payload['kind'] == kindAck && payload['commandId'] == commandId;
  }

  static bool isCommand(Map<String, Object?> payload) {
    return payload['kind'] == kindCommand;
  }
}
