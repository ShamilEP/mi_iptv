/// IPTV source kinds accepted by create/test (TV-024 / OpenAPI).
enum SourceKind {
  m3u,
  xtream;

  String get apiValue => name;

  static SourceKind? tryParse(String? raw) {
    switch (raw) {
      case 'm3u':
        return SourceKind.m3u;
      case 'xtream':
        return SourceKind.xtream;
      default:
        return null;
    }
  }
}
