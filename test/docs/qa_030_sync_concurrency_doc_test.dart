import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('QA-030 doc maps sync concurrency DoD to executable suite', () {
    final file = File('docs/qa/sync_concurrency_conflicts.md');
    expect(file.existsSync(), isTrue);
    final text = file.readAsStringSync();
    expect(text, contains('QA-030'));
    expect(text, contains('FR-033'));
    expect(text, contains('FR-034'));
    expect(text, contains('US-22'));
    expect(text, contains('BE-061'));
    expect(text, contains('TV-009'));
    expect(text, contains('sync_concurrency_conflicts_test.dart'));
    expect(text, contains('60 s'));
    expect(text, contains('forceReset'));
    expect(text, contains('clientEventId'));
    expect(text.toLowerCase(), contains('clock skew'));
  });
}
