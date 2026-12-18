import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/domain/companion_transport_commands.dart';
import 'package:mi_iptv/features/devices/domain/entities/companion_remote_key_result.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv_snapshot.dart';
import 'package:mi_iptv/features/devices/domain/repositories/companion_remote_command_gateway.dart';
import 'package:mi_iptv/features/devices/domain/tv_remote_command_catalog.dart';
import 'package:mi_iptv/features/devices/domain/usecases/send_companion_transport_command.dart';

void main() {
  group('SendCompanionTransportCommand', () {
    late LocalLinkedTvStatusStore store;
    late _RecordingGateway gateway;
    late SendCompanionTransportCommand send;

    setUp(() {
      store = LocalLinkedTvStatusStore(MemoryLocalMediaStore());
      gateway = _RecordingGateway();
      send = SendCompanionTransportCommand(activeTv: store, gateway: gateway);
    });

    test('sends play and pause to the active TV', () async {
      await store.save(
        LinkedTvSnapshot(
          deviceId: 'tv-1',
          displayName: 'Living room',
          lastKnownOnline: true,
          updatedAt: DateTime.utc(2026, 12, 17),
        ),
      );
      gateway.nextId = 'cmd-play';

      final play = await send(wireName: CompanionTransportCommands.play);
      expect(play.delivery, CompanionRemoteKeyDelivery.sent);
      expect(play.commandId, 'cmd-play');
      expect(gateway.sent.single.wireName, 'transport.play');
      expect(gateway.sent.single.targetDeviceId, 'tv-1');
      expect(gateway.sent.single.params, isEmpty);

      gateway.nextId = 'cmd-pause';
      final pause = await send(wireName: CompanionTransportCommands.pause);
      expect(pause.delivery, CompanionRemoteKeyDelivery.sent);
      expect(pause.commandId, 'cmd-pause');
      expect(gateway.sent.last.wireName, 'transport.pause');
      expect(gateway.sent.last.params, isEmpty);
    });

    test('sends seek with offsetMs for −10 s and +10 s', () async {
      await store.save(
        LinkedTvSnapshot(
          deviceId: 'tv-1',
          displayName: 'Living room',
          lastKnownOnline: true,
          updatedAt: DateTime.utc(2026, 12, 17),
        ),
      );

      final back = await send(
        wireName: CompanionTransportCommands.seek,
        params: CompanionTransportCommands.seekOffset(
          -TvRemoteCommandCatalog.seekStep,
        ),
      );
      expect(back.delivery, CompanionRemoteKeyDelivery.sent);
      expect(gateway.sent.single.wireName, 'transport.seek');
      expect(gateway.sent.single.params, {'offsetMs': -10000});

      final forward = await send(
        wireName: CompanionTransportCommands.seek,
        params: CompanionTransportCommands.seekOffset(
          TvRemoteCommandCatalog.seekStep,
        ),
      );
      expect(forward.delivery, CompanionRemoteKeyDelivery.sent);
      expect(gateway.sent.last.params, {'offsetMs': 10000});
    });

    test('sends seek with positionMs for scrubber', () async {
      await store.save(
        LinkedTvSnapshot(
          deviceId: 'tv-1',
          displayName: 'Living room',
          lastKnownOnline: true,
          updatedAt: DateTime.utc(2026, 12, 17),
        ),
      );

      final result = await send(
        wireName: CompanionTransportCommands.seek,
        params: CompanionTransportCommands.seekPosition(
          const Duration(seconds: 42),
        ),
      );

      expect(result.delivery, CompanionRemoteKeyDelivery.sent);
      expect(gateway.sent.single.params, {'positionMs': 42000});
    });

    test('refuses keys, text, and unsupported commands', () async {
      await store.save(
        LinkedTvSnapshot(
          deviceId: 'tv-1',
          displayName: 'Living room',
          lastKnownOnline: true,
          updatedAt: DateTime.utc(2026, 12, 17),
        ),
      );

      for (final name in [
        'dpad.up',
        'ok',
        'text',
        'session.open',
        'system.power',
      ]) {
        final result = await send(wireName: name);
        expect(
          result.delivery,
          CompanionRemoteKeyDelivery.refused,
          reason: name,
        );
      }
      expect(gateway.sent, isEmpty);
    });

    test('does not send when no active TV is stored', () async {
      final result = await send(wireName: CompanionTransportCommands.pause);

      expect(result.delivery, CompanionRemoteKeyDelivery.noTarget);
      expect(gateway.sent, isEmpty);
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
