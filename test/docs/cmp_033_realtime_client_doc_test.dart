import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CMP-033 architecture doc locks BE-077 protocol and DoD items', () {
    final text = File('docs/architecture/cmp-033-realtime-client.md')
        .readAsStringSync();
    expect(text, contains('BE-077'));
    expect(text, contains('ADR-007'));
    expect(text, contains('heartbeat'));
    expect(text, contains('resumeToken'));
    expect(text, contains('RealtimeLifecycleBinder'));
    expect(text, contains('measureLatency'));
    expect(text, contains('IoWebSocketRealtimeClient'));
  });
}
