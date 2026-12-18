import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/error/failures.dart';
import 'package:mi_iptv/core/l10n/app_locale.dart';
import 'package:mi_iptv/features/profiles/domain/entities/mvp_country.dart';
import 'package:mi_iptv/features/profiles/domain/entities/onboarding_preferences.dart';
import 'package:mi_iptv/features/profiles/domain/entities/user_profile.dart';
import 'package:mi_iptv/features/profiles/domain/repositories/profiles_repository.dart';
import 'package:mi_iptv/features/profiles/domain/usecases/save_onboarding_preferences.dart';

final class _FakeProfiles implements ProfilesRepository {
  List<UserProfile> existing = const <UserProfile>[];
  OnboardingPreferences? created;
  OnboardingPreferences? updated;
  String? updatedId;
  int listCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;

  @override
  Future<List<UserProfile>> listProfiles() async {
    listCalls += 1;
    return existing;
  }

  @override
  Future<UserProfile> createProfile(OnboardingPreferences prefs) async {
    createCalls += 1;
    created = prefs;
    return UserProfile(
      id: 'p-new',
      name: prefs.profileName,
      language: prefs.language,
      region: prefs.region,
      isDefault: true,
      autoplay: prefs.autoplayNext,
      subtitlesEnabled: prefs.subtitlesEnabled,
      defaultAudioLanguage: prefs.defaultAudioLanguage,
    );
  }

  @override
  Future<UserProfile> updateProfile({
    required String id,
    required OnboardingPreferences prefs,
  }) async {
    updateCalls += 1;
    updatedId = id;
    updated = prefs;
    return UserProfile(
      id: id,
      name: prefs.profileName,
      language: prefs.language,
      region: prefs.region,
      isDefault: true,
      autoplay: prefs.autoplayNext,
      subtitlesEnabled: prefs.subtitlesEnabled,
      defaultAudioLanguage: prefs.defaultAudioLanguage,
    );
  }
}

void main() {
  const prefs = OnboardingPreferences(
    profileName: 'Alex',
    language: AppLocale.es,
    region: MvpCountry.do_,
    defaultAudioLanguage: AppLocale.es,
  );

  test('creates when account has no profiles', () async {
    final repo = _FakeProfiles();
    final useCase = SaveOnboardingPreferences(profiles: repo);

    final result = await useCase(prefs);

    expect(result.id, 'p-new');
    expect(repo.createCalls, 1);
    expect(repo.updateCalls, 0);
    expect(repo.created?.region, MvpCountry.do_);
  });

  test('patches default profile when present', () async {
    final repo = _FakeProfiles()
      ..existing = const <UserProfile>[
        UserProfile(
          id: 'p-1',
          name: 'Temp',
          language: AppLocale.en,
          autoplay: false,
          subtitlesEnabled: false,
          defaultAudioLanguage: AppLocale.en,
          isDefault: true,
        ),
      ];
    final useCase = SaveOnboardingPreferences(profiles: repo);

    await useCase(prefs);

    expect(repo.updateCalls, 1);
    expect(repo.updatedId, 'p-1');
    expect(repo.createCalls, 0);
  });

  test('rejects empty profile name', () async {
    final useCase = SaveOnboardingPreferences(profiles: _FakeProfiles());

    await expectLater(
      () => useCase(
        const OnboardingPreferences(
          profileName: '   ',
          language: AppLocale.en,
          region: MvpCountry.us,
          defaultAudioLanguage: AppLocale.en,
        ),
      ),
      throwsA(
        isA<ProfileFailure>().having(
          (f) => f.kind,
          'kind',
          ProfileFailureKind.validation,
        ),
      ),
    );
  });
}
