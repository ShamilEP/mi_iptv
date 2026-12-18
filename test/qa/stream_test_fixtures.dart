import 'dart:convert';
import 'dart:io';

/// QA-003 synthetic source / stream fixture catalog (secret-free).
///
/// Paths resolve relative to the package root (where `flutter test` runs).
abstract final class StreamTestFixtures {
  static const String root = 'test/qa/fixtures';
  static const String labHost = 'https://fixtures.mi-iptv.test';
  static const int defaultHugeEntryCount = 10000;

  static final Directory rootDirectory = Directory(root);

  static File file(String relativePath) => File('$root/$relativePath');

  static String read(String relativePath) =>
      file(relativePath).readAsStringSync();

  static Map<String, Object?> readJsonObject(String relativePath) {
    final decoded = jsonDecode(read(relativePath));
    return Map<String, Object?>.from(decoded as Map);
  }

  static List<Object?> readJsonList(String relativePath) {
    final decoded = jsonDecode(read(relativePath));
    return List<Object?>.from(decoded as List);
  }

  /// On-disk fixtures that must ship with the pack (huge M3U is generated).
  static const List<String> requiredRelativePaths = <String>[
    'm3u/valid_small.m3u',
    'm3u/malformed_missing_extinf.m3u',
    'm3u/malformed_bad_url.m3u',
    'm3u/slow_fetch.meta.json',
    'xtream/valid_user_info.json',
    'xtream/valid_live_categories.json',
    'xtream/valid_live_streams.json',
    'xtream/auth_failed.json',
    'proprietary/mock_catalog.json',
    'streams/profiles.json',
  ];

  static String loadM3u(StreamM3uFixture fixture) => read(fixture.relativePath);

  static Map<String, Object?> loadSlowM3uMeta() =>
      readJsonObject(StreamM3uFixture.slowFetchMeta.relativePath);

  static Map<String, Object?> loadXtream(StreamXtreamFixture fixture) {
    final path = fixture.relativePath;
    if (fixture == StreamXtreamFixture.validLiveCategories ||
        fixture == StreamXtreamFixture.validLiveStreams) {
      throw ArgumentError('$fixture is a JSON array — use loadXtreamList');
    }
    return readJsonObject(path);
  }

  static List<Object?> loadXtreamList(StreamXtreamFixture fixture) =>
      readJsonList(fixture.relativePath);

  static Map<String, Object?> loadProprietaryCatalog() =>
      readJsonObject('proprietary/mock_catalog.json');

  static Map<String, Object?> loadStreamProfilesDocument() =>
      readJsonObject('streams/profiles.json');

  static List<StreamProfile> loadStreamProfiles() {
    final doc = loadStreamProfilesDocument();
    final raw = doc['profiles'] as List<dynamic>? ?? const <dynamic>[];
    return raw
        .map((entry) => StreamProfile.fromJson(Map<String, Object?>.from(entry as Map)))
        .toList(growable: false);
  }

  static StreamProfile streamProfile(StreamProfileId id) {
    return loadStreamProfiles().firstWhere((profile) => profile.id == id.wire);
  }

  /// Builds a large synthetic M3U without committing multi-megabyte files.
  static String generateHugeM3u({
    int entryCount = defaultHugeEntryCount,
    String titlePrefix = 'Lab Channel',
  }) {
    if (entryCount < 1) {
      throw ArgumentError.value(entryCount, 'entryCount', 'must be >= 1');
    }
    final buffer = StringBuffer('#EXTM3U\n');
    for (var i = 1; i <= entryCount; i++) {
      buffer
        ..writeln(
          '#EXTINF:-1 tvg-id="lab-$i" group-title="Huge",$titlePrefix $i',
        )
        ..writeln('$labHost/streams/hls/lab-$i/index.m3u8');
    }
    return buffer.toString();
  }

  /// Substrings that must never appear under [root] (SEC-C02).
  static const List<String> forbiddenSecretSubstrings = <String>[
    '"password"',
    "'password'",
    'password=',
    'refresh_token',
    'Bearer ',
    'eyJ',
  ];
}

enum StreamM3uFixture {
  validSmall('m3u/valid_small.m3u'),
  malformedMissingExtinf('m3u/malformed_missing_extinf.m3u'),
  malformedBadUrl('m3u/malformed_bad_url.m3u'),
  slowFetchMeta('m3u/slow_fetch.meta.json');

  const StreamM3uFixture(this.relativePath);
  final String relativePath;
}

enum StreamXtreamFixture {
  validUserInfo('xtream/valid_user_info.json'),
  validLiveCategories('xtream/valid_live_categories.json'),
  validLiveStreams('xtream/valid_live_streams.json'),
  authFailed('xtream/auth_failed.json');

  const StreamXtreamFixture(this.relativePath);
  final String relativePath;
}

enum StreamProfileId {
  hlsStable('hls_stable'),
  dashStable('dash_stable'),
  tsStable('ts_stable'),
  hlsUnstable('hls_unstable'),
  dashUnstable('dash_unstable'),
  tsUnstable('ts_unstable');

  const StreamProfileId(this.wire);
  final String wire;
}

final class StreamProfile {
  const StreamProfile({
    required this.id,
    required this.protocol,
    required this.stability,
    required this.uri,
    this.simulatedDropRate,
    this.simulatedLatencyMs,
    this.notes,
  });

  final String id;
  final String protocol;
  final String stability;
  final Uri uri;
  final double? simulatedDropRate;
  final int? simulatedLatencyMs;
  final String? notes;

  bool get isUnstable => stability == 'unstable';

  factory StreamProfile.fromJson(Map<String, Object?> json) {
    return StreamProfile(
      id: json['id']! as String,
      protocol: json['protocol']! as String,
      stability: json['stability']! as String,
      uri: Uri.parse(json['uri']! as String),
      simulatedDropRate: (json['simulatedDropRate'] as num?)?.toDouble(),
      simulatedLatencyMs: json['simulatedLatencyMs'] as int?,
      notes: json['notes'] as String?,
    );
  }
}
