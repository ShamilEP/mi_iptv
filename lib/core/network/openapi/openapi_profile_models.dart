/// Wire DTO for OpenAPI `ProfilePublic` / `AccountExportProfile` (BE-035).
final class ProfilePublicDto {
  const ProfilePublicDto({
    required this.id,
    required this.name,
    required this.language,
    required this.autoplay,
    required this.subtitlePrefs,
    this.region,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String language;
  final String? region;
  final bool isDefault;
  final bool autoplay;
  final Map<String, Object?> subtitlePrefs;

  static ProfilePublicDto? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString();
    final name = raw['name']?.toString();
    final language = raw['language']?.toString();
    if (id == null ||
        id.isEmpty ||
        name == null ||
        name.isEmpty ||
        language == null ||
        language.isEmpty) {
      return null;
    }
    final autoplayRaw = raw['autoplay'];
    final isDefaultRaw = raw['isDefault'];
    final prefsRaw = raw['subtitlePrefs'];
    final Map<String, Object?> prefs;
    if (prefsRaw is Map) {
      prefs = prefsRaw.map((key, value) => MapEntry('$key', value));
    } else {
      prefs = const <String, Object?>{};
    }
    return ProfilePublicDto(
      id: id,
      name: name,
      language: language,
      region: raw['region']?.toString(),
      isDefault: isDefaultRaw is bool ? isDefaultRaw : false,
      autoplay: autoplayRaw is bool ? autoplayRaw : false,
      subtitlePrefs: prefs,
    );
  }
}
