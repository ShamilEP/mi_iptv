import '../../../../core/l10n/app_locale.dart';
import '../../../../core/network/openapi/openapi_profile_models.dart';
import '../../domain/entities/mvp_country.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';

/// Maps OpenAPI profile DTOs ↔ domain (TV-023 / BE-035).
abstract final class ProfileDtoMapper {
  static UserProfile? toDomain(ProfilePublicDto? dto) {
    if (dto == null) return null;
    final audioRaw = dto.subtitlePrefs['defaultAudioLanguage']?.toString();
    final subtitlesRaw = dto.subtitlePrefs['enabled'];
    return UserProfile(
      id: dto.id,
      name: dto.name,
      language: AppLocale.parse(dto.language),
      region: MvpCountry.tryParse(dto.region),
      isDefault: dto.isDefault,
      autoplay: dto.autoplay,
      subtitlesEnabled: subtitlesRaw is bool ? subtitlesRaw : false,
      defaultAudioLanguage: AppLocale.parse(audioRaw),
    );
  }

  static Map<String, Object?> writeBody(OnboardingPreferences prefs) =>
      <String, Object?>{
        'name': prefs.profileName,
        'language': prefs.language.languageTag,
        'region': prefs.region.isoCode,
        'autoplay': prefs.autoplayNext,
        'subtitlePrefs': prefs.subtitlePrefsJson,
        'isDefault': true,
      };
}
