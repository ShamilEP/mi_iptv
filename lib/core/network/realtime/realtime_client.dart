import 'realtime_protocol.dart';

/// Connection / session state for the authenticated realtime socket (CMP-033).
enum RealtimeConnectionState {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

/// Result of a ping/pong or command→ack round trip.
final class RealtimeLatencySample {
  const RealtimeLatencySample({
    required this.roundTrip,
    required this.measuredAt,
    this.commandId,
  });

  final Duration roundTrip;
  final DateTime measuredAt;

  /// Set when the sample came from a command acknowledgement.
  final String? commandId;
}

/// Result of [RealtimeClient.sendCommand] after an ack (or timeout).
final class RealtimeCommandResult {
  const RealtimeCommandResult({
    required this.commandId,
    required this.acknowledged,
    required this.latency,
  });

  final String commandId;
  final bool acknowledged;
  final Duration? latency;
}

/// Authenticated WSS client for companion ↔ TV realtime (BE-077 / FR-036).
///
/// Domain and UI depend on this port only. Concrete transports live in
/// `io_websocket_realtime_client.dart` / `memory_realtime_client.dart`.
abstract interface class RealtimeClient {
  /// Latest connection state.
  RealtimeConnectionState get connectionState;

  /// Emits on every state change.
  Stream<RealtimeConnectionState> get connectionStates;

  /// Inbound device-channel events after hello.
  Stream<RealtimeEventMessage> get events;

  /// Latest hello, when connected.
  RealtimeHelloMessage? get session;

  /// Last measured ping/pong or command RTT (null until first sample).
  RealtimeLatencySample? get lastLatency;

  /// Opens (or re-opens) an authenticated socket for [deviceId].
  ///
  /// Pass [resumeToken] from a prior [session] when reconnecting.
  Future<void> connect({
    required String deviceId,
    String? resumeToken,
  });

  /// Closes the socket and stops heartbeat. Clears resume only when [forgetResume]
  /// is true (explicit logout / device switch).
  Future<void> disconnect({bool forgetResume = false});

  /// Reconnect using the last [deviceId] and stored resume token.
  Future<void> reconnect();

  /// Sends `{type:heartbeat}` (presence refresh).
  Future<void> sendHeartbeat();

  /// Sends `{type:ping}` and waits for `{type:pong}`; updates [lastLatency].
  Future<RealtimeLatencySample> measureLatency({
    Duration timeout = const Duration(seconds: 5),
  });

  /// Publishes a command event and waits for a matching ack payload.
  Future<RealtimeCommandResult> sendCommand({
    required String name,
    required String targetDeviceId,
    String? commandId,
    Map<String, Object?> extra = const {},
    Duration timeout = const Duration(seconds: 2),
  });

  /// Publishes an ack for an inbound command (TV / peer role).
  Future<void> acknowledgeCommand({
    required String commandId,
    String? clientSentAt,
  });
}
