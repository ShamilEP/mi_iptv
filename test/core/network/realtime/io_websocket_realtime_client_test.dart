import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/access_token_source.dart';
import 'package:mi_iptv/core/network/api_config.dart';
import 'package:mi_iptv/core/network/realtime/io_websocket_realtime_client.dart';
import 'package:mi_iptv/core/network/realtime/realtime_client.dart';
import 'package:mi_iptv/core/network/realtime/realtime_protocol.dart';
import 'package:mi_iptv/core/network/realtime/realtime_socket.dart';

void main() {
  group('IoWebSocketRealtimeClient', () {
    test('authenticates, hellos, heartbeats, ping latency, and command ack',
        () async {
      late _FakeRealtimeSocket socket;
      final outbound = <Map<String, Object?>>[];
      var now = DateTime.utc(2026, 11, 29, 12);

      final client = IoWebSocketRealtimeClient(
        apiConfig: ApiConfig(baseUrl: Uri.parse('https://api.example.com')),
        tokenSource: const _FixedTokenSource('access-token'),
        heartbeatInterval: const Duration(days: 1),
        clock: () => now,
        connector: ({required uri, required headers}) async {
          expect(uri.scheme, 'wss');
          expect(uri.path, '/realtime');
          expect(uri.queryParameters['deviceId'], 'device-1');
          expect(headers['authorization'], 'Bearer access-token');
          socket = _FakeRealtimeSocket(onAdd: (text) {
            final decoded = jsonDecode(text) as Map;
            outbound.add(
              decoded.map((key, value) => MapEntry('$key', value)),
            );
          });
          return socket;
        },
      );

      final connecting = client.connect(deviceId: 'device-1');
      await Future<void>.delayed(Duration.zero);
      socket.emit({
        'type': 'hello',
        'sessionId': 'sess-1',
        'resumeToken': 'resume-1',
        'deviceChannel': 'dev:device-1',
        'serverTimestamp': '2026-11-29T12:00:00Z',
      });
      await connecting;

      expect(client.connectionState, RealtimeConnectionState.connected);
      expect(client.session?.resumeToken, 'resume-1');

      await client.sendHeartbeat();
      expect(outbound.last['type'], 'heartbeat');

      final latencyFuture = client.measureLatency();
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(milliseconds: 25));
      socket.emit({'type': 'pong'});
      final sample = await latencyFuture;
      expect(sample.roundTrip, const Duration(milliseconds: 25));

      final commandFuture = client.sendCommand(
        name: 'dpad.ok',
        targetDeviceId: 'tv-9',
        commandId: 'cmd-1',
      );
      await Future<void>.delayed(Duration.zero);
      final commandFrame = outbound.last;
      expect(commandFrame['type'], 'event');
      final payload = Map<String, Object?>.from(
        commandFrame['payload']! as Map,
      );
      expect(payload['kind'], 'command');
      expect(payload['commandId'], 'cmd-1');

      now = now.add(const Duration(milliseconds: 40));
      socket.emit({
        'type': 'event',
        'channel': 'dev:device-1',
        'payload': RealtimeCommandPayload.ack(
          commandId: 'cmd-1',
          ackedAt: now.toIso8601String(),
          clientSentAt: payload['clientSentAt'] as String,
        ),
      });
      final result = await commandFuture;
      expect(result.acknowledged, isTrue);
      expect(result.latency, const Duration(milliseconds: 40));

      await client.disconnect(forgetResume: true);
      expect(client.connectionState, RealtimeConnectionState.disconnected);
    });

    test('reconnect passes resumeToken query', () async {
      final uris = <Uri>[];
      late _FakeRealtimeSocket socket;

      final client = IoWebSocketRealtimeClient(
        apiConfig: ApiConfig(baseUrl: Uri.parse('https://api.example.com')),
        tokenSource: const _FixedTokenSource('tok'),
        heartbeatInterval: const Duration(days: 1),
        connector: ({required uri, required headers}) async {
          uris.add(uri);
          socket = _FakeRealtimeSocket();
          return socket;
        },
      );

      final first = client.connect(deviceId: 'device-1');
      await Future<void>.delayed(Duration.zero);
      socket.emit({
        'type': 'hello',
        'sessionId': 's1',
        'resumeToken': 'resume-abc',
        'deviceChannel': 'dev:device-1',
        'serverTimestamp': '2026-11-29T12:00:00Z',
      });
      await first;

      final second = client.reconnect();
      await Future<void>.delayed(Duration.zero);
      socket.emit({
        'type': 'hello',
        'sessionId': 's1',
        'resumeToken': 'resume-abc',
        'deviceChannel': 'dev:device-1',
        'serverTimestamp': '2026-11-29T12:00:01Z',
      });
      await second;

      expect(uris, hasLength(2));
      expect(uris.last.queryParameters['resumeToken'], 'resume-abc');
    });
  });
}

final class _FixedTokenSource implements AccessTokenSource {
  const _FixedTokenSource(this.token);
  final String token;

  @override
  Future<String?> readAccessToken() async => token;
}

final class _FakeRealtimeSocket implements RealtimeSocket {
  _FakeRealtimeSocket({this.onAdd});

  final void Function(String text)? onAdd;
  final _controller = StreamController<Object?>.broadcast();
  bool _closed = false;

  @override
  Stream<Object?> get messages => _controller.stream;

  @override
  void add(String data) => onAdd?.call(data);

  @override
  Future<void> close([int? code, String? reason]) async {
    _closed = true;
    await _controller.close();
  }

  @override
  bool get isClosed => _closed;

  void emit(Map<String, Object?> message) {
    _controller.add(jsonEncode(message));
  }
}
