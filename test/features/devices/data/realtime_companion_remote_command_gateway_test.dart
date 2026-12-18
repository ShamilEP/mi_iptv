import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/realtime/memory_realtime_client.dart';
import 'package:mi_iptv/features/devices/data/gateways/realtime_companion_remote_command_gateway.dart';

void main() {
  test('disconnected socket does not publish a key', () async {
    final client = MemoryRealtimeClient();
    final gateway = RealtimeCompanionRemoteCommandGateway(client);

    final id = await gateway.send(wireName: 'dpad.up', targetDeviceId: 'tv-1');

    expect(id, isNull);
    expect(client.sent, isEmpty);
  });

  test(
    'connected socket publishes the BE-079 key and returns the ack id',
    () async {
      final client = MemoryRealtimeClient();
      await client.connect(deviceId: 'companion-1');
      final gateway = RealtimeCompanionRemoteCommandGateway(client);

      final id = await gateway.send(wireName: 'home', targetDeviceId: 'tv-9');

      expect(id, isNotNull);
      final command = client.sent.lastWhere(
        (frame) => frame['type'] == 'event',
      );
      final payload = command['payload']! as Map<String, Object?>;
      expect(payload['kind'], 'command');
      expect(payload['name'], 'home');
      expect(payload['targetDeviceId'], 'tv-9');
      expect(payload['commandId'], id);
    },
  );

  test('missing ack is not a delivery', () async {
    final client = MemoryRealtimeClient(autoAckCommands: false);
    await client.connect(deviceId: 'companion-1');
    final gateway = RealtimeCompanionRemoteCommandGateway(client);

    final id = await gateway.send(
      wireName: 'volume.down',
      targetDeviceId: 'tv-9',
    );

    expect(id, isNull);
  });

  test('transport seek merges params into the command payload', () async {
    final client = MemoryRealtimeClient();
    await client.connect(deviceId: 'companion-1');
    final gateway = RealtimeCompanionRemoteCommandGateway(client);

    final id = await gateway.send(
      wireName: 'transport.seek',
      targetDeviceId: 'tv-9',
      params: const {'offsetMs': -10000},
    );

    expect(id, isNotNull);
    final command = client.sent.lastWhere((frame) => frame['type'] == 'event');
    final payload = command['payload']! as Map<String, Object?>;
    expect(payload['name'], 'transport.seek');
    expect(payload['offsetMs'], -10000);
  });
}
