import '../../../../core/l10n/app_locale.dart';
import 'mvp_country.dart';

/// Preferences captured on the TV onboarding step (TV-023 / US-09).
final class OnboardingPreferences {
  const OnboardingPreferences({
    required this.profileName,
    required this.language,
    required this.region,
    required this.defaultAudioLanguage,
    this.subtitlesEnabled = false,
    this.autoplayNext = false,
  });

  final String profileName;
  final AppLocale language;
  final MvpCountry region;
  final AppLocale defaultAudioLanguage;

  /// US-09 default: Off until changed later in Settings.
  final bool subtitlesEnabled;

  /// US-09 default: Off until changed later in Settings.
  final bool autoplayNext;

  /// Wire shape for OpenAPI `subtitlePrefs`.
  Map<String, Object?> get subtitlePrefsJson => <String, Object?>{
        'enabled': subtitlesEnabled,
        'defaultAudioLanguage': defaultAudioLanguage.languageTag,
      };
}
