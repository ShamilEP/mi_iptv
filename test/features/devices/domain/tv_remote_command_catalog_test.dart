import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/features/devices/domain/entities/tv_remote_command.dart';
import 'package:mi_iptv/features/devices/domain/tv_remote_command_catalog.dart';

void main() {
  group('TV-016 remote command catalog', () {
    test('wire names are unique', () {
      final names = TvRemoteCommandCatalog.all.map((spec) => spec.wireName);
      expect(names.toSet(), hasLength(TvRemoteCommandCatalog.all.length));
    });

    test('BE-079 schema commands are supported', () {
      expect(TvRemoteCommandCatalog.remoteSchemaWireNames, [
        'dpad.up',
        'dpad.down',
        'dpad.left',
        'dpad.right',
        'ok',
        'back',
        'home',
        'volume.up',
        'volume.down',
        'volume.mute',
        'transport.play',
        'transport.pause',
        'transport.seek',
        'text',
      ]);
      for (final name in TvRemoteCommandCatalog.remoteSchemaWireNames) {
        final spec = TvRemoteCommandCatalog.tryByWireName(name);
        expect(spec, isNotNull, reason: name);
        expect(spec!.isSupported, isTrue, reason: name);
        expect(spec.precondition, isNotEmpty, reason: name);
      }
    });

    test('CMP-030 buttons are the supported key subset', () {
      expect(
        TvRemoteCommandCatalog.companionRemoteWireNames,
        containsAll(<String>['dpad.up', 'ok', 'back', 'home', 'volume.mute']),
      );
      for (final name in TvRemoteCommandCatalog.companionRemoteWireNames) {
        expect(
          TvRemoteCommandCatalog.remoteSchemaWireNames,
          contains(name),
        );
      }
    });

    test('home is the launcher intent, not key injection', () {
      final home = TvRemoteCommandCatalog.tryByWireName('home')!;
      expect(home.mechanism, contains('ACTION_MAIN'));
      expect(home.mechanism, contains('CATEGORY_HOME'));
      expect(home.mechanism, contains('KEYCODE_HOME'));
      expect(home.precondition, contains('resumed'));
    });

    test('volume uses AudioManager STREAM_MUSIC, not player gain', () {
      expect(TvRemoteCommandCatalog.seekStep, const Duration(seconds: 10));
      for (final name in ['volume.up', 'volume.down', 'volume.mute']) {
        final spec = TvRemoteCommandCatalog.tryByWireName(name)!;
        expect(spec.mechanism, contains('AudioManager'));
        expect(spec.mechanism, contains('STREAM_MUSIC'));
        expect(spec.mechanism, contains('PlaybackAudioState'));
        expect(
          spec.normalPermission,
          TvRemoteCommandCatalog.modifyAudioSettings,
        );
      }
      expect(
        TvRemoteCommandCatalog.tryByWireName('volume.mute')!.mechanism,
        contains('ADJUST_TOGGLE_MUTE'),
      );
    });

    test('transport stays on the resumed player session', () {
      final play = TvRemoteCommandCatalog.tryByWireName('transport.play')!;
      expect(play.mechanism, contains('MediaPlayerController'));
      expect(play.mechanism, contains('TV-052'));
      expect(play.precondition, contains('resumed'));
      final seek = TvRemoteCommandCatalog.tryByWireName('transport.seek')!;
      expect(seek.mechanism, contains('10 second'));
      expect(seek.mechanism, contains('absolute position'));
    });

    test('send-to-TV opens in-app only while resumed', () {
      final open = TvRemoteCommandCatalog.tryByWireName('session.open')!;
      expect(open.isSupported, isTrue);
      expect(open.mechanism, contains('FR-037'));
      expect(open.mechanism, contains('singleTop'));
      expect(open.precondition, contains('resumed'));
    });

    test('system home injection, silent wake, power, and CEC are refused', () {
      expect(
        TvRemoteCommandCatalog.unsupported.map((spec) => spec.wireName),
        containsAll(<String>[
          'session.wake',
          'system.injectKey',
          'system.power',
          'system.hdmiCec',
        ]),
      );
      expect(
        TvRemoteCommandCatalog.tryByWireName('session.wake')!.feasibility,
        TvRemoteFeasibility.unsupported,
      );
      expect(
        TvRemoteCommandCatalog.tryByWireName('system.injectKey')!.mechanism,
        contains('INJECT_EVENTS'),
      );
      expect(TvRemoteCommandCatalog.tryByWireName('unknown.command'), isNull);
    });

    test('domain sources do not import Flutter or plugins', () {
      for (final path in [
        'lib/features/devices/domain/entities/tv_remote_command.dart',
        'lib/features/devices/domain/tv_remote_command_catalog.dart',
      ]) {
        final text = File(path).readAsStringSync();
        expect(text, isNot(contains("import 'package:flutter")));
        expect(text, isNot(contains('package:audioplayers')));
      }
    });
  });
}
