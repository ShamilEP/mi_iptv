import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'stream_test_fixtures.dart';

/// QA-003 — synthetic M3U / Xtream / proprietary / stream fixture pack.
void main() {
  group('QA-003 test data & stream fixtures', () {
    test('ships every required on-disk fixture', () {
      expect(StreamTestFixtures.rootDirectory.existsSync(), isTrue);
      for (final relative in StreamTestFixtures.requiredRelativePaths) {
        final file = StreamTestFixtures.file(relative);
        expect(file.existsSync(), isTrue, reason: relative);
        expect(file.lengthSync(), greaterThan(0), reason: relative);
      }
    });

    test('covers M3U valid, malformed, slow, and huge scenarios', () {
      final valid = StreamTestFixtures.loadM3u(StreamM3uFixture.validSmall);
      expect(valid, startsWith('#EXTM3U'));
      expect(valid, contains(StreamTestFixtures.labHost));
      expect(valid, contains('#EXTINF'));

      final missing = StreamTestFixtures.loadM3u(
        StreamM3uFixture.malformedMissingExtinf,
      );
      expect(missing, contains('#EXTM3U'));
      expect(
        missing.split('\n').where((line) => line.startsWith('http')).length,
        greaterThan(0),
      );

      final badUrl = StreamTestFixtures.loadM3u(StreamM3uFixture.malformedBadUrl);
      expect(badUrl, contains('not a url at all'));
      expect(badUrl, contains('/relative/path/without/host.ts'));

      final slow = StreamTestFixtures.loadSlowM3uMeta();
      expect(slow['scenario'], 'slow');
      expect(slow['simulatedLatencyMs'], greaterThanOrEqualTo(1000));
      expect(slow['playlistPath'], 'valid_small.m3u');

      const hugeCount = 250;
      final huge = StreamTestFixtures.generateHugeM3u(entryCount: hugeCount);
      expect(huge, startsWith('#EXTM3U'));
      expect(
        RegExp(r'^#EXTINF', multiLine: true).allMatches(huge).length,
        hugeCount,
      );
      expect(
        RegExp(RegExp.escape(StreamTestFixtures.labHost)).allMatches(huge).length,
        hugeCount,
      );
    });

    test('covers Xtream valid sample and bad-credentials response', () {
      final user = StreamTestFixtures.loadXtream(StreamXtreamFixture.validUserInfo);
      final userInfo = Map<String, Object?>.from(user['user_info']! as Map);
      expect(userInfo['auth'], 1);
      expect(userInfo.containsKey('password'), isFalse);

      final categories =
          StreamTestFixtures.loadXtreamList(StreamXtreamFixture.validLiveCategories);
      expect(categories, isNotEmpty);

      final streams =
          StreamTestFixtures.loadXtreamList(StreamXtreamFixture.validLiveStreams);
      expect(streams.length, greaterThanOrEqualTo(2));

      final failed =
          StreamTestFixtures.loadXtream(StreamXtreamFixture.authFailed);
      final failedInfo = Map<String, Object?>.from(failed['user_info']! as Map);
      expect(failedInfo['auth'], 0);
      expect(failedInfo.containsKey('password'), isFalse);
      expect(failed.toString().toLowerCase(), isNot(contains('password=')));
    });

    test('ships a mock proprietary catalog with canonical-ish items', () {
      final catalog = StreamTestFixtures.loadProprietaryCatalog();
      expect(catalog['schema'], 'mi_iptv.proprietary_catalog.v1');
      final items = catalog['items'] as List<dynamic>? ?? const <dynamic>[];
      expect(items.length, greaterThanOrEqualTo(3));
      final titles = items
          .map((item) => (item as Map)['title'] as String)
          .toList(growable: false);
      expect(titles, contains('Signal News'));
      expect(titles, contains('Ember Night'));
      expect(titles, contains('Unstable Lab Feed'));
    });

    test('stream profiles include HLS, DASH, TS and unstable variants', () {
      final profiles = StreamTestFixtures.loadStreamProfiles();
      expect(profiles.length, greaterThanOrEqualTo(6));

      for (final id in StreamProfileId.values) {
        final profile = StreamTestFixtures.streamProfile(id);
        expect(profile.uri.isScheme('https'), isTrue, reason: id.wire);
        expect(
          profile.uri.host,
          'fixtures.mi-iptv.test',
          reason: id.wire,
        );
      }

      expect(
        StreamTestFixtures.streamProfile(StreamProfileId.hlsStable).protocol,
        'hls',
      );
      expect(
        StreamTestFixtures.streamProfile(StreamProfileId.dashStable).protocol,
        'dash',
      );
      expect(
        StreamTestFixtures.streamProfile(StreamProfileId.tsStable).protocol,
        'ts',
      );

      final unstable = profiles.where((profile) => profile.isUnstable).toList();
      expect(unstable.length, greaterThanOrEqualTo(3));
      for (final profile in unstable) {
        expect(profile.simulatedDropRate, isNotNull);
        expect(profile.simulatedLatencyMs, greaterThan(0));
      }
    });

    test('fixture tree contains no forbidden secret substrings', () {
      final files = StreamTestFixtures.rootDirectory
          .listSync(recursive: true)
          .whereType<File>()
          .toList(growable: false);
      expect(files, isNotEmpty);

      for (final file in files) {
        final text = file.readAsStringSync();
        for (final needle in StreamTestFixtures.forbiddenSecretSubstrings) {
          expect(
            text.contains(needle),
            isFalse,
            reason: '${file.path} must not contain $needle',
          );
        }
      }
    });
  });
}
