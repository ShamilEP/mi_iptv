import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TV-016 doc locks the supported command list for BE-079 and CMP-030', () {
    final file = File('docs/architecture/tv-016-remote-control-feasibility.md');
    expect(file.existsSync(), isTrue);
    final text = file.readAsStringSync();
    expect(text, contains('TV-016'));
    expect(text, contains('BE-077'));
    expect(text, contains('BE-079'));
    expect(text, contains('CMP-030'));
    expect(text, contains('FR-036'));
    expect(text, contains('FR-037'));
    expect(text, contains('US-08'));
    expect(text, contains('TvRemoteCommandCatalog'));
    expect(text, contains('API 34'));
    expect(text, contains('CATEGORY_HOME'));
    expect(text, contains('STREAM_MUSIC'));
    expect(text, contains('MODIFY_AUDIO_SETTINGS'));
    expect(text, contains('session.wake'));
    expect(text, contains('INJECT_EVENTS'));
    expect(text, contains('session.open'));
    expect(text, contains('10 second'));
  });
}
