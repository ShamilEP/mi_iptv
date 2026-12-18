import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/l10n/app_locale.dart';
import 'package:mi_iptv/core/network/api_client.dart';
import 'package:mi_iptv/core/network/memory_api_client.dart';
import 'package:mi_iptv/core/network/openapi/mi_iptv_api_client.dart';
import 'package:mi_iptv/features/profiles/data/repositories/api_profiles_repository.dart';
import 'package:mi_iptv/features/profiles/domain/entities/mvp_country.dart';
import 'package:mi_iptv/features/profiles/domain/entities/onboarding_preferences.dart';

Map<String, Object?> _profile({
  required String id,
  String name = 'Alex',
  String language = 'es',
  String region = 'DO',
  bool autoplay = false,
}) {
  return <String, Object?>{
    'id': id,
    'name': name,
    'language': language,
    'region': region,
    'isDefault': true,
    'autoplay': autoplay,
    'subtitlePrefs': <String, Object?>{
      'enabled': false,
      'defaultAudioLanguage': language,
    },
    'restrictions': <String, Object?>{},
    'createdAt': '2026-01-01T00:00:00Z',
    'updatedAt': '2026-01-01T00:00:00Z',
    'pinConfigured': false,
    'historyEnabled': true,
  };
}

void main() {
  test('listProfiles maps ProfilePublic items', () async {
    final transport = MemoryApiClient()
      ..enqueue(
        ApiResponse(
          statusCode: 200,
          body: <String, Object?>{
            'items': <Object?>[_profile(id: 'p-1')],
          },
        ),
      );
    final repo = ApiProfilesRepository(MiIptvApiClient(transport));

    final profiles = await repo.listProfiles();

    expect(profiles, hasLength(1));
    expect(profiles.single.region, MvpCountry.do_);
    expect(profiles.single.language, AppLocale.es);
    expect(profiles.single.subtitlesEnabled, isFalse);
  });

  test('updateProfile sends onboarding prefs body', () async {
    final transport = MemoryApiClient()
      ..enqueue(
        ApiResponse(statusCode: 200, body: _profile(id: 'p-1', name: 'Sam')),
      );
    final repo = ApiProfilesRepository(MiIptvApiClient(transport));

    final profile = await repo.updateProfile(
      id: 'p-1',
      prefs: const OnboardingPreferences(
        profileName: 'Sam',
        language: AppLocale.fr,
        region: MvpCountry.fr,
        defaultAudioLanguage: AppLocale.fr,
        subtitlesEnabled: false,
        autoplayNext: false,
      ),
    );

    expect(profile.name, 'Sam');
    expect(transport.requests.single.method, 'PATCH');
    expect(transport.requests.single.path, '/api/v1/profiles/p-1');
    expect(transport.requests.single.body, <String, Object?>{
      'name': 'Sam',
      'language': 'fr',
      'region': 'FR',
      'autoplay': false,
      'subtitlePrefs': <String, Object?>{
        'enabled': false,
        'defaultAudioLanguage': 'fr',
      },
      'isDefault': true,
    });
  });
}
