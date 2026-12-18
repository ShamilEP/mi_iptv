import '../entities/onboarding_preferences.dart';
import '../entities/user_profile.dart';

/// Profile CRUD used by onboarding (BE-035 / TV-023).
abstract interface class ProfilesRepository {
  Future<List<UserProfile>> listProfiles();

  Future<UserProfile> createProfile(OnboardingPreferences prefs);

  Future<UserProfile> updateProfile({
    required String id,
    required OnboardingPreferences prefs,
  });
}
