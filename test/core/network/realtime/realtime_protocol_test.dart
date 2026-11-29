import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/realtime/realtime_protocol.dart';

void main() {
  test('device channel and command/ack payload helpers', () {
    expect(realtimeDeviceChannel('abc'), 'dev:abc');

    final command = RealtimeCommandPayload.command(
      commandId: 'c1',
      name: 'dpad.up',
      targetDeviceId: 'tv',
      clientSentAt: '2026-11-29T00:00:00Z',
    );
    expect(RealtimeCommandPayload.isCommand(command), isTrue);
    expect(RealtimeCommandPayload.isAckFor(command, 'c1'), isFalse);

    final ack = RealtimeCommandPayload.ack(
      commandId: 'c1',
      ackedAt: '2026-11-29T00:00:01Z',
      clientSentAt: '2026-11-29T00:00:00Z',
    );
    expect(RealtimeCommandPayload.isAckFor(ack, 'c1'), isTrue);

    final hello = RealtimeHelloMessage.fromJson({
      'type': 'hello',
      'sessionId': 's',
      'resumeToken': 'r',
      'deviceChannel': 'dev:x',
      'serverTimestamp': 't',
    });
    expect(hello.resumeToken, 'r');
  });
}
