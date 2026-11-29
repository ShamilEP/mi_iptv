import 'dart:async';
import 'dart:math';

import 'realtime_client.dart';
import 'realtime_protocol.dart';

/// In-memory [RealtimeClient] for unit tests (CMP-033).
///
/// Optionally auto-acks [sendCommand] so callers can assert latency without a
/// live gateway. Script inbound events with [emitEvent].
final class MemoryRealtimeClient implements RealtimeClient {
  MemoryRealtimeClient({
    this.autoAckCommands = true,
    this.simulatedLatency = const Duration(milliseconds: 12),
    Random? random,
    DateTime Function()? clock,
  })  : _random = random ?? Random(1),
        _clock = clock ?? DateTime.now;

  final bool autoAckCommands;
  final Duration simulatedLatency;
  final Random _random;
  final DateTime Function() _clock;

  final _stateController =
      StreamController<RealtimeConnectionState>.broadcast();
  final _eventController = StreamController<RealtimeEventMessage>.broadcast();

  RealtimeConnectionState _state = RealtimeConnectionState.disconnected;
  String? _deviceId;
  String? _resumeToken;
  RealtimeHelloMessage? _session;
  RealtimeLatencySample? _lastLatency;
  int _heartbeatCount = 0;
  final List<Map<String, Object?>> sent = <Map<String, Object?>>[];

  int get heartbeatCount => _heartbeatCount;

  @override
  RealtimeConnectionState get connectionState => _state;

  @override
  Stream<RealtimeConnectionState> get connectionStates =>
      _stateController.stream;

  @override
  Stream<RealtimeEventMessage> get events => _eventController.stream;

  @override
  RealtimeHelloMessage? get session => _session;

  @override
  RealtimeLatencySample? get lastLatency => _lastLatency;

  @override
  Future<void> connect({
    required String deviceId,
    String? resumeToken,
  }) async {
    _setState(RealtimeConnectionState.connecting);
    _deviceId = deviceId;
    final resume = (resumeToken != null && resumeToken.isNotEmpty)
        ? resumeToken
        : (_resumeToken ?? _newId());
    _resumeToken = resume;
    _session = RealtimeHelloMessage(
      sessionId: _newId(),
      resumeToken: resume,
      deviceChannel: realtimeDeviceChannel(deviceId),
      serverTimestamp: _clock().toUtc().toIso8601String(),
    );
    _setState(RealtimeConnectionState.connected);
  }

  @override
  Future<void> disconnect({bool forgetResume = false}) async {
    _session = null;
    if (forgetResume) {
      _resumeToken = null;
      _deviceId = null;
    }
    _setState(RealtimeConnectionState.disconnected);
  }

  @override
  Future<void> reconnect() async {
    final deviceId = _deviceId;
    if (deviceId == null) {
      throw StateError('RealtimeClient.reconnect requires a prior connect');
    }
    _setState(RealtimeConnectionState.reconnecting);
    await disconnect(forgetResume: false);
    await connect(deviceId: deviceId, resumeToken: _resumeToken);
  }

  @override
  Future<void> sendHeartbeat() async {
    _ensureConnected();
    _heartbeatCount += 1;
    sent.add(const RealtimeHeartbeatMessage().toJson());
  }

  @override
  Future<RealtimeLatencySample> measureLatency({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    _ensureConnected();
    sent.add(const RealtimePingMessage().toJson());
    await Future<void>.delayed(Duration.zero);
    final sample = RealtimeLatencySample(
      roundTrip: simulatedLatency,
      measuredAt: _clock(),
    );
    _lastLatency = sample;
    return sample;
  }

  @override
  Future<RealtimeCommandResult> sendCommand({
    required String name,
    required String targetDeviceId,
    String? commandId,
    Map<String, Object?> extra = const {},
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _ensureConnected();
    final session = _session!;
    final id = commandId ?? _newId();
    final sentAt = _clock().toUtc().toIso8601String();
    final payload = RealtimeCommandPayload.command(
      commandId: id,
      name: name,
      targetDeviceId: targetDeviceId,
      clientSentAt: sentAt,
      extra: extra,
    );
    final event = RealtimeEventMessage(
      channel: session.deviceChannel,
      payload: payload,
    );
    sent.add(event.toJson());
    _eventController.add(event);

    if (!autoAckCommands) {
      return RealtimeCommandResult(
        commandId: id,
        acknowledged: false,
        latency: null,
      );
    }

    await Future<void>.delayed(Duration.zero);
    final ackPayload = RealtimeCommandPayload.ack(
      commandId: id,
      ackedAt: _clock().toUtc().toIso8601String(),
      clientSentAt: sentAt,
    );
    final ack = RealtimeEventMessage(
      channel: session.deviceChannel,
      payload: ackPayload,
    );
    _eventController.add(ack);
    final sample = RealtimeLatencySample(
      roundTrip: simulatedLatency,
      measuredAt: _clock(),
      commandId: id,
    );
    _lastLatency = sample;
    return RealtimeCommandResult(
      commandId: id,
      acknowledged: true,
      latency: simulatedLatency,
    );
  }

  @override
  Future<void> acknowledgeCommand({
    required String commandId,
    String? clientSentAt,
  }) async {
    _ensureConnected();
    final session = _session!;
    final ack = RealtimeEventMessage(
      channel: session.deviceChannel,
      payload: RealtimeCommandPayload.ack(
        commandId: commandId,
        ackedAt: _clock().toUtc().toIso8601String(),
        clientSentAt: clientSentAt,
      ),
    );
    sent.add(ack.toJson());
    _eventController.add(ack);
  }

  /// Injects an inbound event as if delivered by the gateway.
  void emitEvent(RealtimeEventMessage event) {
    _eventController.add(event);
  }

  void _ensureConnected() {
    if (_state != RealtimeConnectionState.connected || _session == null) {
      throw StateError('RealtimeClient is not connected');
    }
  }

  void _setState(RealtimeConnectionState next) {
    if (_state == next) return;
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  String _newId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}
