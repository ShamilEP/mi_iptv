import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/realtime/memory_realtime_client.dart';
import 'package:mi_iptv/core/network/realtime/realtime_client.dart';
import 'package:mi_iptv/features/devices/presentation/companion/realtime_lifecycle_binder.dart';

void main() {
  testWidgets('reconnects on resumed when disconnected', (tester) async {
    final client = MemoryRealtimeClient();
    await client.connect(deviceId: 'companion-1');
    await client.disconnect(forgetResume: false);
    expect(client.connectionState, RealtimeConnectionState.disconnected);

    await tester.pumpWidget(
      RealtimeLifecycleBinder(
        client: client,
        child: const SizedBox(),
      ),
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));

    expect(client.connectionState, RealtimeConnectionState.connected);
  });

  testWidgets('does not reconnect when already connected', (tester) async {
    final client = MemoryRealtimeClient();
    await client.connect(deviceId: 'companion-1');
    final resume = client.session!.resumeToken;

    await tester.pumpWidget(
      RealtimeLifecycleBinder(
        client: client,
        child: const SizedBox(),
      ),
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(client.session!.resumeToken, resume);
    expect(client.connectionState, RealtimeConnectionState.connected);
  });
}
