import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('QA-003 doc maps fixture pack to suite and security bar', () {
    final file = File('docs/qa/test_data_stream_fixtures.md');
    expect(file.existsSync(), isTrue);
    final text = file.readAsStringSync();
    expect(text, contains('QA-003'));
    expect(text, contains('SRS §22'));
    expect(text, contains('INF-011'));
    expect(text, contains('test_data_stream_fixtures_test.dart'));
    expect(text, contains('stream_test_fixtures.dart'));
    expect(text, contains('M3U'));
    expect(text, contains('Xtream'));
    expect(text, contains('proprietary'));
    expect(text, contains('HLS'));
    expect(text, contains('DASH'));
    expect(text, contains('unstable'));
    expect(text, contains('SEC-C02'));
    expect(text, contains('fixtures.mi-iptv.test'));
  });

  test('test strategy links Sprint 0 fixture pack', () {
    final file = File('docs/qa/test_strategy.md');
    expect(file.existsSync(), isTrue);
    final text = file.readAsStringSync();
    expect(text, contains('QA-003'));
    expect(text, contains('test_data_stream_fixtures.md'));
  });
}
