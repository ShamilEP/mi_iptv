/// Classified connectivity result from `POST /sources/{id}/test` (BE-043).
enum SourceTestReason {
  ok,
  unreachable,
  authFailed,
  invalidPlaylist,
  timeout;

  String get apiValue => switch (this) {
        SourceTestReason.ok => 'ok',
        SourceTestReason.unreachable => 'unreachable',
        SourceTestReason.authFailed => 'auth_failed',
        SourceTestReason.invalidPlaylist => 'invalid_playlist',
        SourceTestReason.timeout => 'timeout',
      };

  static SourceTestReason? tryParse(String? raw) {
    switch (raw) {
      case 'ok':
        return SourceTestReason.ok;
      case 'unreachable':
        return SourceTestReason.unreachable;
      case 'auth_failed':
        return SourceTestReason.authFailed;
      case 'invalid_playlist':
        return SourceTestReason.invalidPlaylist;
      case 'timeout':
        return SourceTestReason.timeout;
      default:
        return null;
    }
  }
}
