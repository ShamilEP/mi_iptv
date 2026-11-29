import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../access_token_source.dart';
import '../api_config.dart';
import '../transport_security_policy.dart';
import 'realtime_client.dart';
import 'realtime_protocol.dart';
import 'realtime_socket.dart';

/// `dart:io` WebSocket adapter for authenticated `/realtime` (CMP-033 / BE-077).
///
/// No extra pubspec packages. Prefer `Authorization: Bearer` over query tokens.
final class IoWebSocketRealtimeClient implements RealtimeClient {
  IoWebSocketRealtimeClient({
    required this.apiConfig,
    required this.tokenSource,
    RealtimeSocketConnector? connector,
    this.heartbeatInterval = defaultHeartbeatInterval,
    Random? random,
    DateTime Function()? clock,
  })  : _connector = connector ?? connectDartIoRealtimeSocket,
        _random = random ?? Random.secure(),
        _clock = clock ?? DateTime.now;

  /// Presence TTL is ~45s; refresh well inside that window.
  static const Duration defaultHeartbeatInterval = Duration(seconds: 15);

  final ApiConfig apiConfig;
  final AccessTokenSource tokenSource;
  final RealtimeSocketConnector _connector;
  final Random _random;
  final DateTime Function() _clock;

  final Duration heartbeatInterval;

  final _stateController =
      StreamController<RealtimeConnectionState>.broadcast();
  final _eventController = StreamController<RealtimeEventMessage>.broadcast();

  RealtimeConnectionState _state = RealtimeConnectionState.disconnected;
  RealtimeSocket? _socket;
  StreamSubscription<Object?>? _socketSub;
  Timer? _heartbeatTimer;
  String? _deviceId;
  String? _resumeToken;
  RealtimeHelloMessage? _session;
  RealtimeLatencySample? _lastLatency;
  Completer<void>? _helloCompleter;
  Completer<RealtimeLatencySample>? _pongCompleter;
  DateTime? _pendingPingSentAt;
  final Map<String, Completer<RealtimeCommandResult>> _pendingCommands = {};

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
    _deviceId = deviceId;
    if (resumeToken != null && resumeToken.isNotEmpty) {
      _resumeToken = resumeToken;
    }
    await _openSocket(resume: _resumeToken);
  }

  @override
  Future<void> disconnect({bool forgetResume = false}) async {
    await _teardownSocket(failPending: true);
    if (forgetResume) {
      _resumeToken = null;
      _deviceId = null;
    }
    _setState(RealtimeConnectionState.disconnected);
  }

  @override
  Future<void> reconnect() async {
    final deviceId = _deviceId;
    if (deviceId == null || deviceId.isEmpty) {
      throw StateError('RealtimeClient.reconnect requires a prior connect');
    }
    _setState(RealtimeConnectionState.reconnecting);
    await _teardownSocket(failPending: true);
    await _openSocket(resume: _resumeToken);
  }

  @override
  Future<void> sendHeartbeat() async {
    _sendJson(const RealtimeHeartbeatMessage().toJson());
  }

  @override
  Future<RealtimeLatencySample> measureLatency({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    _ensureConnected();
    if (_pongCompleter != null && !_pongCompleter!.isCompleted) {
      throw StateError('Latency probe already in flight');
    }
    final completer = Completer<RealtimeLatencySample>();
    _pongCompleter = completer;
    _pendingPingSentAt = _clock();
    _sendJson(const RealtimePingMessage().toJson());
    try {
      return await completer.future.timeout(timeout);
    } on TimeoutException {
      if (!completer.isCompleted) {
        completer.completeError(
          TimeoutException('Realtime ping timed out', timeout),
        );
      }
      rethrow;
    } finally {
      if (identical(_pongCompleter, completer)) {
        _pongCompleter = null;
      }
      _pendingPingSentAt = null;
    }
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
    final session = _session;
    if (session == null) {
      throw StateError('Realtime session missing hello');
    }
    final id = commandId ?? _newId();
    final sentAt = _clock().toUtc();
    final completer = Completer<RealtimeCommandResult>();
    _pendingCommands[id] = completer;
    _sendJson(
      RealtimeEventMessage(
        channel: session.deviceChannel,
        payload: RealtimeCommandPayload.command(
          commandId: id,
          name: name,
          targetDeviceId: targetDeviceId,
          clientSentAt: sentAt.toIso8601String(),
          extra: extra,
        ),
      ).toJson(),
    );
    try {
      return await completer.future.timeout(
        timeout,
        onTimeout: () {
          _pendingCommands.remove(id);
          return RealtimeCommandResult(
            commandId: id,
            acknowledged: false,
            latency: null,
          );
        },
      );
    } finally {
      _pendingCommands.remove(id);
    }
  }

  @override
  Future<void> acknowledgeCommand({
    required String commandId,
    String? clientSentAt,
  }) async {
    _ensureConnected();
    final session = _session;
    if (session == null) {
      throw StateError('Realtime session missing hello');
    }
    _sendJson(
      RealtimeEventMessage(
        channel: session.deviceChannel,
        payload: RealtimeCommandPayload.ack(
          commandId: commandId,
          ackedAt: _clock().toUtc().toIso8601String(),
          clientSentAt: clientSentAt,
        ),
      ).toJson(),
    );
  }

  Future<void> _openSocket({String? resume}) async {
    _setState(
      _state == RealtimeConnectionState.reconnecting
          ? RealtimeConnectionState.reconnecting
          : RealtimeConnectionState.connecting,
    );

    final deviceId = _deviceId;
    if (deviceId == null || deviceId.isEmpty) {
      throw ArgumentError.value(deviceId, 'deviceId', 'Required');
    }

    final access = await tokenSource.readAccessToken();
    if (access == null || access.isEmpty) {
      _setState(RealtimeConnectionState.disconnected);
      throw StateError('Realtime connect requires an access token');
    }

    final uri = _buildUri(deviceId: deviceId, resumeToken: resume);
    if (!_isWssAllowed(uri)) {
      _setState(RealtimeConnectionState.disconnected);
      throw ArgumentError.value(
        uri,
        'uri',
        'Realtime URL must be WSS with a host',
      );
    }

    await _teardownSocket(failPending: false);

    final helloCompleter = Completer<void>();
    _helloCompleter = helloCompleter;

    try {
      final socket = await _connector(
        uri: uri,
        headers: <String, String>{
          HttpHeaders.authorizationHeader: 'Bearer $access',
        },
      );
      _socket = socket;
      _socketSub = socket.messages.listen(
        _onMessage,
        onError: (_) => unawaited(_handleSocketLost()),
        onDone: () => unawaited(_handleSocketLost()),
        cancelOnError: false,
      );

      await helloCompleter.future.timeout(const Duration(seconds: 10));
      _setState(RealtimeConnectionState.connected);
      _startHeartbeat();
    } catch (error) {
      await _teardownSocket(failPending: true);
      _setState(RealtimeConnectionState.disconnected);
      rethrow;
    } finally {
      if (identical(_helloCompleter, helloCompleter)) {
        _helloCompleter = null;
      }
    }
  }

  Future<void> _teardownSocket({required bool failPending}) async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    await _socketSub?.cancel();
    _socketSub = null;
    final socket = _socket;
    _socket = null;
    if (socket != null && !socket.isClosed) {
      await socket.close(1000, 'client disconnect');
    }
    _session = null;
    if (failPending) {
      _failPending(disconnect: true);
    }
  }

  void _onMessage(Object? raw) {
    final map = _decodeMap(raw);
    if (map == null) return;
    final type = map['type'];
    if (type == RealtimeHelloMessage.type) {
      final hello = RealtimeHelloMessage.fromJson(map);
      _session = hello;
      _resumeToken = hello.resumeToken;
      final waiting = _helloCompleter;
      if (waiting != null && !waiting.isCompleted) {
        waiting.complete();
      }
      return;
    }
    if (type == RealtimePongMessage.type) {
      final waiting = _pongCompleter;
      if (waiting != null && !waiting.isCompleted) {
        final sentAt = _pendingPingSentAt;
        final sample = RealtimeLatencySample(
          roundTrip:
              sentAt == null ? Duration.zero : _clock().difference(sentAt),
          measuredAt: _clock(),
        );
        _lastLatency = sample;
        waiting.complete(sample);
      }
      return;
    }
    if (type == RealtimeEventMessage.type) {
      final event = RealtimeEventMessage.fromJson(map);
      _eventController.add(event);
      _matchCommandAck(event.payload);
    }
  }

  void _matchCommandAck(Map<String, Object?> payload) {
    final commandId = payload['commandId']?.toString();
    if (commandId == null ||
        !RealtimeCommandPayload.isAckFor(payload, commandId)) {
      return;
    }
    final pending = _pendingCommands.remove(commandId);
    if (pending == null || pending.isCompleted) return;

    Duration? latency;
    final sentRaw = payload['clientSentAt']?.toString();
    if (sentRaw != null) {
      final sent = DateTime.tryParse(sentRaw);
      if (sent != null) {
        latency = _clock().toUtc().difference(sent.toUtc());
        _lastLatency = RealtimeLatencySample(
          roundTrip: latency,
          measuredAt: _clock(),
          commandId: commandId,
        );
      }
    }
    pending.complete(
      RealtimeCommandResult(
        commandId: commandId,
        acknowledged: true,
        latency: latency,
      ),
    );
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(heartbeatInterval, (_) {
      if (_state == RealtimeConnectionState.connected) {
        unawaited(sendHeartbeat());
      }
    });
  }

  Future<void> _handleSocketLost() async {
    if (_state == RealtimeConnectionState.disconnected ||
        _state == RealtimeConnectionState.connecting) {
      return;
    }
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _failPending(disconnect: true);
    _session = null;
    _setState(RealtimeConnectionState.disconnected);
  }

  void _failPending({required bool disconnect}) {
    final pong = _pongCompleter;
    if (pong != null && !pong.isCompleted) {
      pong.completeError(StateError('Realtime socket closed'));
    }
    _pongCompleter = null;
    for (final entry in _pendingCommands.entries) {
      if (!entry.value.isCompleted) {
        entry.value.complete(
          RealtimeCommandResult(
            commandId: entry.key,
            acknowledged: false,
            latency: null,
          ),
        );
      }
    }
    _pendingCommands.clear();
    final hello = _helloCompleter;
    if (disconnect && hello != null && !hello.isCompleted) {
      hello.completeError(StateError('Realtime socket closed before hello'));
    }
  }

  void _sendJson(Map<String, Object?> message) {
    final socket = _socket;
    if (socket == null || socket.isClosed) {
      throw StateError('Realtime socket is not connected');
    }
    socket.add(jsonEncode(message));
  }

  void _ensureConnected() {
    if (_state != RealtimeConnectionState.connected ||
        _socket == null ||
        _socket!.isClosed) {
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

  Uri _buildUri({required String deviceId, String? resumeToken}) {
    final base = apiConfig.baseUrl;
    final query = <String, String>{'deviceId': deviceId};
    if (resumeToken != null && resumeToken.isNotEmpty) {
      query['resumeToken'] = resumeToken;
    }
    return Uri(
      scheme: 'wss',
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: '/realtime',
      queryParameters: query,
    );
  }

  bool _isWssAllowed(Uri uri) {
    if (!uri.hasScheme || uri.host.isEmpty) return false;
    if (uri.scheme.toLowerCase() != 'wss') return false;
    return TransportSecurityPolicy.isBackendUriAllowed(
      Uri(scheme: 'https', host: uri.host, port: uri.hasPort ? uri.port : null),
    );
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

  Map<String, Object?>? _decodeMap(Object? raw) {
    if (raw is Map<String, Object?>) return raw;
    if (raw is Map) {
      return raw.map((key, value) => MapEntry('$key', value));
    }
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return decoded.map((key, value) => MapEntry('$key', value));
        }
      } on FormatException {
        return null;
      }
    }
    if (raw is List<int>) {
      try {
        final decoded = jsonDecode(utf8.decode(raw));
        if (decoded is Map) {
          return decoded.map((key, value) => MapEntry('$key', value));
        }
      } on FormatException {
        return null;
      }
    }
    return null;
  }
}

Future<RealtimeSocket> connectDartIoRealtimeSocket({
  required Uri uri,
  required Map<String, String> headers,
}) async {
  final ws = await WebSocket.connect(uri.toString(), headers: headers);
  return _DartIoRealtimeSocket(ws);
}

final class _DartIoRealtimeSocket implements RealtimeSocket {
  _DartIoRealtimeSocket(this._ws);

  final WebSocket _ws;
  bool _closed = false;

  @override
  Stream<Object?> get messages => _ws;

  @override
  void add(String data) => _ws.add(data);

  @override
  Future<void> close([int? code, String? reason]) async {
    if (_closed) return;
    _closed = true;
    await _ws.close(code, reason);
  }

  @override
  bool get isClosed => _closed || _ws.closeCode != null;
}
