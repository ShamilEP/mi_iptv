import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/core/theme/theme.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv_snapshot.dart';
import 'package:mi_iptv/features/devices/domain/repositories/companion_remote_command_gateway.dart';
import 'package:mi_iptv/features/devices/domain/tv_remote_command_catalog.dart';
import 'package:mi_iptv/features/devices/domain/usecases/send_companion_remote_key.dart';
import 'package:mi_iptv/features/devices/domain/usecases/send_companion_transport_command.dart';
import 'package:mi_iptv/features/devices/presentation/companion/companion_remote_connectivity_binder.dart';
import 'package:mi_iptv/features/devices/presentation/companion/companion_remote_copy.dart';

void main() {
  test('CMP-030 key labels match the TV-016 companion key list', () {
    final mapped = CompanionRemoteCommand.values
        .where((c) => !CompanionRemoteCopy.isTransport(c))
        .map(CompanionRemoteCopy.wireNameFor)
        .whereType<String>()
        .toList();
    expect(mapped, TvRemoteCommandCatalog.companionRemoteWireNames);
  });

  test('CMP-031 transport labels map to transport.* wire names', () {
    expect(
      CompanionRemoteCopy.wireNameFor(CompanionRemoteCommand.play),
      'transport.play',
    );
    expect(
      CompanionRemoteCopy.wireNameFor(CompanionRemoteCommand.pause),
      'transport.pause',
    );
    expect(
      CompanionRemoteCopy.wireNameFor(CompanionRemoteCommand.seekBack),
      'transport.seek',
    );
    expect(
      CompanionRemoteCopy.wireNameFor(CompanionRemoteCommand.seekForward),
      'transport.seek',
    );
  });

  testWidgets('CMP-030 Up and CMP-031 Play are both sent', (tester) async {
    final store = LocalLinkedTvStatusStore(MemoryLocalMediaStore());
    await store.save(
      LinkedTvSnapshot(
        deviceId: 'tv-den',
        displayName: 'Den TV',
        lastKnownOnline: true,
        updatedAt: DateTime.utc(2026, 12, 17),
      ),
    );
    final gateway = _RecordingGateway();
    final sendKey = SendCompanionRemoteKey(activeTv: store, gateway: gateway);
    final sendTransport = SendCompanionTransportCommand(
      activeTv: store,
      gateway: gateway,
    );
    var haptics = 0;

    await tester.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.companionLight(),
        home: CompanionRemoteConnectivityBinder(
          linkedTvStatusStore: store,
          sendKey: sendKey,
          sendTransport: sendTransport,
          scrubberDuration: const Duration(minutes: 10),
          scrubberPosition: const Duration(minutes: 1),
          onFeedback: () async {
            haptics++;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('remote-key-Up')));
    await tester.pump();

    expect(haptics, 1);
    expect(find.text('Up'), findsWidgets);
    expect(gateway.sent, hasLength(1));
    expect(gateway.sent.single.wireName, 'dpad.up');
    expect(gateway.sent.single.targetDeviceId, 'tv-den');

    await tester.tap(find.byKey(const ValueKey('remote-key-Play')));
    await tester.pump();

    expect(gateway.sent, hasLength(2));
    expect(gateway.sent.last.wireName, 'transport.play');
    expect(
      find.text(CompanionRemoteCopy.labelFor(CompanionRemoteCommand.play)),
      findsWidgets,
    );
  });

  testWidgets('CMP-031 pause, ±10 s, and scrubber are sent', (tester) async {
    final store = LocalLinkedTvStatusStore(MemoryLocalMediaStore());
    await store.save(
      LinkedTvSnapshot(
        deviceId: 'tv-den',
        displayName: 'Den TV',
        lastKnownOnline: true,
        updatedAt: DateTime.utc(2026, 12, 17),
      ),
    );
    final gateway = _RecordingGateway();
    final sendTransport = SendCompanionTransportCommand(
      activeTv: store,
      gateway: gateway,
    );

    await tester.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.companionLight(),
        home: CompanionRemoteConnectivityBinder(
          linkedTvStatusStore: store,
          sendTransport: sendTransport,
          scrubberDuration: const Duration(minutes: 10),
          scrubberPosition: const Duration(minutes: 1),
          onFeedback: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('remote-key-Pause')));
    await tester.pump();
    expect(gateway.sent.single.wireName, 'transport.pause');
    expect(gateway.sent.single.params, isEmpty);

    await tester.tap(
      find.byKey(
        ValueKey(
          'remote-key-${CompanionRemoteCopy.labelFor(CompanionRemoteCommand.seekBack)}',
        ),
      ),
    );
    await tester.pump();
    expect(gateway.sent[1].wireName, 'transport.seek');
    expect(gateway.sent[1].params, {'offsetMs': -10000});

    await tester.tap(
      find.byKey(
        ValueKey(
          'remote-key-${CompanionRemoteCopy.labelFor(CompanionRemoteCommand.seekForward)}',
        ),
      ),
    );
    await tester.pump();
    expect(gateway.sent[2].wireName, 'transport.seek');
    expect(gateway.sent[2].params, {'offsetMs': 10000});

    final slider = find.byKey(const ValueKey('remote-scrubber'));
    expect(slider, findsOneWidget);
    await tester.drag(slider, const Offset(80, 0));
    await tester.pumpAndSettle();

    expect(gateway.sent.length, greaterThanOrEqualTo(4));
    final scrub = gateway.sent.last;
    expect(scrub.wireName, 'transport.seek');
    expect(scrub.params.containsKey('positionMs'), isTrue);
    expect(scrub.params['positionMs'], isA<int>());
  });

  testWidgets('press fills the key with the companion primary color', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.companionLight(),
        home: CompanionRemoteConnectivityBinder(onFeedback: () async {}),
      ),
    );
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('remote-key-Mute'))),
    );
    await tester.pump(AppMotion.fast);

    final container = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('remote-key-Mute')),
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, AppColors.companionPrimary);

    await gesture.up();
    await tester.pump();
  });
}

final class _RecordingGateway implements CompanionRemoteCommandGateway {
  final List<
    ({String wireName, String targetDeviceId, Map<String, Object?> params})
  >
  sent = [];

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
    return 'cmd';
  }
}
