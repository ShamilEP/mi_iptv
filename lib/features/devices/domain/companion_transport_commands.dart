import 'tv_remote_command_catalog.dart';

/// CMP-031 transport wire names the companion may send (TV-016 / BE-079).
abstract final class CompanionTransportCommands {
  static const String play = 'transport.play';
  static const String pause = 'transport.pause';
  static const String seek = 'transport.seek';

  static const List<String> wireNames = <String>[play, pause, seek];

  /// Returns [candidate] when it is a supported transport command; otherwise null.
  static String? allow(String candidate) {
    final name = candidate.trim();
    if (!wireNames.contains(name)) return null;
    final spec = TvRemoteCommandCatalog.tryByWireName(name);
    if (spec == null || !spec.isSupported) return null;
    return spec.wireName;
  }

  /// Relative seek payload (±[TvRemoteCommandCatalog.seekStep] for DSN-051).
  static Map<String, Object?> seekOffset(Duration offset) {
    return <String, Object?>{'offsetMs': offset.inMilliseconds};
  }

  /// Absolute scrubber seek payload (Media3 / TV player convention).
  static Map<String, Object?> seekPosition(Duration position) {
    return <String, Object?>{'positionMs': position.inMilliseconds};
  }
}
