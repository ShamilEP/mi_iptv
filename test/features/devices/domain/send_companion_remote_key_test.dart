import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/domain/entities/companion_remote_key_result.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv_snapshot.dart';
import 'package:mi_iptv/features/devices/domain/repositories/companion_remote_command_gateway.dart';
import 'package:mi_iptv/features/devices/domain/usecases/send_companion_remote_key.dart';

void main() {
  group('SendCompanionRemoteKey', () {
    late LocalLinkedTvStatusStore store;
    late _RecordingGateway gateway;
    late SendCompanionRemoteKey send;

    setUp(() {
      store = LocalLinkedTvStatusStore(MemoryLocalMediaStore());
      gateway = _RecordingGateway();
      send = SendCompanionRemoteKey(activeTv: store, gateway: gateway);
    });

    test('sends an allowed key to the active TV', () async {
      await store.save(
        LinkedTvSnapshot(
          deviceId: 'tv-1',
          displayName: 'Living room',
          lastKnownOnline: true,
          updatedAt: DateTime.utc(2026, 12, 17),
        ),
      );
      gateway.nextId = 'cmd-up';

      final result = await send('dpad.up');

      expect(result.delivery, CompanionRemoteKeyDelivery.sent);
      expect(result.commandId, 'cmd-up');
      expect(gateway.sent, hasLength(1));
      expect(gateway.sent.single.wireName, 'dpad.up');
      expect(gateway.sent.single.targetDeviceId, 'tv-1');
    });

    test(
      'refuses transport, text, send-to-TV, and unsupported commands',
      () async {
        await store.save(
          LinkedTvSnapshot(
            deviceId: 'tv-1',
            displayName: 'Living room',
            lastKnownOnline: true,
            updatedAt: DateTime.utc(2026, 12, 17),
          ),
        );

        for (final name in [
          'transport.play',
          'transport.pause',
          'transport.seek',
          'text',
          'session.open',
          'session.wake',
          'system.injectKey',
          'system.power',
          'system.hdmiCec',
          'dpad.upp',
        ]) {
          final result = await send(name);
          expect(
            result.delivery,
            CompanionRemoteKeyDelivery.refused,
            reason: name,
          );
        }
        expect(gateway.sent, isEmpty);
      },
    );

    test('does not send when no active TV is stored', () async {
      final result = await send('ok');

      expect(result.delivery, CompanionRemoteKeyDelivery.noTarget);
      expect(gateway.sent, isEmpty);
    });

    test('reports not delivered when the gateway does not ack', () async {
      await store.save(
        LinkedTvSnapshot(
          deviceId: 'tv-1',
          displayName: 'Living room',
          lastKnownOnline: true,
          updatedAt: DateTime.utc(2026, 12, 17),
        ),
      );
      gateway.nextId = null;

      final result = await send('volume.mute');

      expect(result.delivery, CompanionRemoteKeyDelivery.notDelivered);
      expect(gateway.sent.single.wireName, 'volume.mute');
    });
  });
}

final class _RecordingGateway implements CompanionRemoteCommandGateway {
  final List<
    ({String wireName, String targetDeviceId, Map<String, Object?> params})
  >
  sent = [];
  String? nextId = 'cmd';

  @override
  Future<String?> send({
    required String wireName,
    required String targetDeviceId,
    Map<String, Object?> params = const {},
  }) async {
    sent.add((
      wireName: wireName,
      targetDeviceId: targetDeviceId,
      params: params,
    ));
    return nextId;
  }
}
