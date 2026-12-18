import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/core/theme/theme.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv_snapshot.dart';
import 'package:mi_iptv/features/devices/domain/repositories/companion_remote_command_gateway.dart';
import 'package:mi_iptv/features/devices/domain/tv_remote_command_catalog.dart';
import 'package:mi_iptv/features/devices/domain/usecases/send_companion_remote_key.dart';
import 'package:mi_iptv/features/devices/presentation/companion/companion_remote_connectivity_binder.dart';
import 'package:mi_iptv/features/devices/presentation/companion/companion_remote_copy.dart';

void main() {
  test('CMP-030 labels match the TV-016 companion key list', () {
    final mapped = CompanionRemoteCommand.values
        .map(CompanionRemoteCopy.wireNameFor)
        .whereType<String>()
        .toList();
    expect(mapped, TvRemoteCommandCatalog.companionRemoteWireNames);
    expect(
      CompanionRemoteCopy.wireNameFor(CompanionRemoteCommand.play),
      isNull,
    );
    expect(
      CompanionRemoteCopy.wireNameFor(CompanionRemoteCommand.seekForward),
      isNull,
    );
  });

  testWidgets('CMP-030 Up is sent and Play is not', (tester) async {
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
    final send = SendCompanionRemoteKey(activeTv: store, gateway: gateway);
    var haptics = 0;

    await tester.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.companionLight(),
        home: CompanionRemoteConnectivityBinder(
          linkedTvStatusStore: store,
          sendKey: send,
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

    expect(gateway.sent, hasLength(1));
    expect(
      find.text(CompanionRemoteCopy.labelFor(CompanionRemoteCommand.play)),
      findsWidgets,
    );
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
  final List<({String wireName, String targetDeviceId})> sent = [];

  @override
  Future<String?> send({
    required String wireName,
    required String targetDeviceId,
  }) async {
    sent.add((wireName: wireName, targetDeviceId: targetDeviceId));
    return 'cmd';
  }
}
