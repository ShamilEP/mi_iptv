import '../../../../core/l10n/app_locale.dart';
import 'mvp_country.dart';

/// Account profile fields used by onboarding / settings (BE-035).
final class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.language,
    required this.autoplay,
    required this.subtitlesEnabled,
    required this.defaultAudioLanguage,
    this.region,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final AppLocale language;
  final MvpCountry? region;
  final bool isDefault;
  final bool autoplay;
  final bool subtitlesEnabled;
  final AppLocale defaultAudioLanguage;
}
