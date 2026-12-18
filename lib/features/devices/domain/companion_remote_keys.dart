import 'tv_remote_command_catalog.dart';

/// CMP-030 key names the companion may send (TV-016 supported subset).
abstract final class CompanionRemoteKeys {
  /// Returns [candidate] when it is a supported companion key; otherwise null.
  static String? allow(String candidate) {
    final name = candidate.trim();
    if (!TvRemoteCommandCatalog.companionRemoteWireNames.contains(name)) {
      return null;
    }
    final spec = TvRemoteCommandCatalog.tryByWireName(name);
    if (spec == null || !spec.isSupported) return null;
    return spec.wireName;
  }
}
