import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/memory_connectivity_monitor.dart';
import 'package:mi_iptv/core/network/connectivity_status.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/core/theme/theme.dart';
import 'package:mi_iptv/features/catalog/presentation/companion/companion_explore_copy.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_self_device_id_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/memory_devices_repository.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv.dart';
import 'package:mi_iptv/features/devices/domain/usecases/select_active_tv.dart';
import 'package:mi_iptv/features/devices/domain/usecases/send_content_to_tv.dart';
import 'package:mi_iptv/features/devices/presentation/companion/companion_send_to_tv_binder.dart';
import 'package:mi_iptv/features/sync/domain/services/client_event_id_generator.dart';

void main() {
  const living = LinkedTv(
    id: 'tv-living',
    name: 'Living room',
    online: true,
    isActive: false,
  );
  const bedroom = LinkedTv(
    id: 'tv-bed',
    name: 'Bedroom',
    online: true,
    isActive: false,
  );

  Future<MemoryConnectivityMonitor> pumpBinder(
    WidgetTester tester, {
    required List<LinkedTv> tvs,
  }) async {
    final media = MemoryLocalMediaStore();
    final devices = MemoryDevicesRepository(tvs);
    final active = LocalLinkedTvStatusStore(media);
    final send = SendContentToTv(
      devices: devices,
      activeTvStore: active,
      selfDeviceIdStore: LocalSelfDeviceIdStore(
        media,
        ids: _FixedIds('sender-1'),
      ),
    );
    final connectivity = MemoryConnectivityMonitor();
    await tester.binding.setSurfaceSize(const Size(390, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.companionLight(),
        home: CompanionSendToTvBinder(
          sendContentToTv: send,
          selectActiveTv: SelectActiveTv(activeTvStore: active),
          connectivity: connectivity,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return connectivity;
  }

  testWidgets('sends to single TV and shows delivered feedback', (tester) async {
    await pumpBinder(tester, tvs: [living]);

    await tester.tap(find.byKey(const ValueKey('explore-featured-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('explore-detail-send-to-tv')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        CompanionExploreCopy.withTv(
          CompanionExploreCopy.sendDeliveredTemplate,
          'Living room',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows offline feedback when companion is offline', (tester) async {
    final connectivity = await pumpBinder(tester, tvs: [living]);

    await tester.tap(find.byKey(const ValueKey('explore-featured-1')));
    await tester.pumpAndSettle();
    connectivity.emit(ConnectivityStatus.offline);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('explore-detail-send-to-tv')));
    await tester.pumpAndSettle();

    expect(find.text(CompanionExploreCopy.sendOffline), findsOneWidget);
  });

  testWidgets('picks among several TVs then sends', (tester) async {
    await pumpBinder(tester, tvs: [living, bedroom]);

    await tester.tap(find.byKey(const ValueKey('explore-featured-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('explore-detail-send-to-tv')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('send-to-tv-pick-title')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('send-to-tv-pick-tv-bed')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        CompanionExploreCopy.withTv(
          CompanionExploreCopy.sendDeliveredTemplate,
          'Bedroom',
        ),
      ),
      findsOneWidget,
    );
  });
}

final class _FixedIds implements ClientEventIdGenerator {
  _FixedIds(this.id);
  final String id;
  @override
  String next() => id;
}
