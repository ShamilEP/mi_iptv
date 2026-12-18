import '../../../../core/error/failures.dart';
import '../entities/onboarding_preferences.dart';
import '../entities/user_profile.dart';
import '../repositories/profiles_repository.dart';

/// Persists onboarding language / region / playback prefs on the MVP profile.
///
/// Lists profiles; PATCHes the default (or first) profile, or POSTs when empty.
final class SaveOnboardingPreferences {
  const SaveOnboardingPreferences({required this.profiles});

  final ProfilesRepository profiles;

  Future<UserProfile> call(OnboardingPreferences prefs) async {
    final name = prefs.profileName.trim();
    if (name.isEmpty) {
      throw const ProfileFailure(
        'Enter a profile name.',
        ProfileFailureKind.validation,
      );
    }

    final normalized = OnboardingPreferences(
      profileName: name,
      language: prefs.language,
      region: prefs.region,
      defaultAudioLanguage: prefs.defaultAudioLanguage,
      subtitlesEnabled: prefs.subtitlesEnabled,
      autoplayNext: prefs.autoplayNext,
    );

    final existing = await profiles.listProfiles();
    if (existing.isEmpty) {
      return profiles.createProfile(normalized);
    }

    final defaults = existing.where((p) => p.isDefault);
    final target = defaults.isNotEmpty ? defaults.first : existing.first;
    return profiles.updateProfile(id: target.id, prefs: normalized);
  }
}
