import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/realtime/memory_realtime_client.dart';
import 'package:mi_iptv/core/network/realtime/realtime_client.dart';
import 'package:mi_iptv/core/network/realtime/realtime_protocol.dart';

void main() {
  group('MemoryRealtimeClient', () {
    test('connects with hello and reconnects with resume token', () async {
      final client = MemoryRealtimeClient();
      await client.connect(deviceId: 'dev-1');
      expect(client.connectionState, RealtimeConnectionState.connected);
      expect(client.session?.deviceChannel, 'dev:dev-1');
      final resume = client.session!.resumeToken;

      await client.reconnect();
      expect(client.connectionState, RealtimeConnectionState.connected);
      expect(client.session?.resumeToken, resume);
    });

    test('heartbeat, ping latency, and command ack', () async {
      final client = MemoryRealtimeClient(
        simulatedLatency: const Duration(milliseconds: 8),
      );
      await client.connect(deviceId: 'dev-1');

      await client.sendHeartbeat();
      expect(client.heartbeatCount, 1);

      final ping = await client.measureLatency();
      expect(ping.roundTrip, const Duration(milliseconds: 8));
      expect(client.lastLatency?.roundTrip, ping.roundTrip);

      final result = await client.sendCommand(
        name: 'dpad.up',
        targetDeviceId: 'tv-1',
      );
      expect(result.acknowledged, isTrue);
      expect(result.latency, const Duration(milliseconds: 8));
      expect(client.lastLatency?.commandId, result.commandId);

      final commandFrames = client.sent.where(
        (frame) => frame['type'] == 'event',
      );
      expect(commandFrames, isNotEmpty);
      final payload =
          (commandFrames.first['payload'] as Map)['kind'];
      expect(payload, RealtimeCommandPayload.kindCommand);
    });

    test('forgetResume clears device on disconnect', () async {
      final client = MemoryRealtimeClient();
      await client.connect(deviceId: 'dev-1');
      await client.disconnect(forgetResume: true);
      expect(
        () => client.reconnect(),
        throwsA(isA<StateError>()),
      );
    });
  });
}
