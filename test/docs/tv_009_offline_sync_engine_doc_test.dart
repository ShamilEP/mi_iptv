import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TV-009 architecture doc covers engine contracts', () {
    final text = File('docs/architecture/tv-009-offline-sync-engine.md')
        .readAsStringSync();
    expect(text, contains('OfflineSyncEngine'));
    expect(text, contains('clientEventId'));
    expect(text, contains('conflictNotices'));
    expect(text, contains('SyncBackoffPolicy'));
    expect(text, contains('ApiSyncRemoteGateway'));
  });
}
