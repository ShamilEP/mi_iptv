import '../../../../core/error/failures.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/openapi/mi_iptv_api_client.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profiles_repository.dart';
import '../models/profile_dto_mapper.dart';

/// OpenAPI-backed [ProfilesRepository] (TV-023 / BE-035).
final class ApiProfilesRepository implements ProfilesRepository {
  ApiProfilesRepository(this._api);

  final MiIptvApiClient _api;

  @override
  Future<List<UserProfile>> listProfiles() async {
    try {
      final dtos = await _api.listProfilePublics();
      return [
        for (final dto in dtos) ?ProfileDtoMapper.toDomain(dto),
      ];
    } on ProfileFailure {
      rethrow;
    } on ApiException catch (e) {
      throw _map(e);
    } on Object {
      throw const ProfileFailure(
        'Could not reach the server. Try again.',
        ProfileFailureKind.network,
      );
    }
  }

  @override
  Future<UserProfile> createProfile(OnboardingPreferences prefs) async {
    try {
      final dto = await _api.createProfilePublic(
        ProfileDtoMapper.writeBody(prefs),
      );
      final profile = ProfileDtoMapper.toDomain(dto);
      if (profile == null) {
        throw const ProfileFailure(
          'Unexpected profile response from server.',
          ProfileFailureKind.unknown,
        );
      }
      return profile;
    } on ProfileFailure {
      rethrow;
    } on ApiException catch (e) {
      throw _map(e);
    } on Object {
      throw const ProfileFailure(
        'Could not reach the server. Try again.',
        ProfileFailureKind.network,
      );
    }
  }

  @override
  Future<UserProfile> updateProfile({
    required String id,
    required OnboardingPreferences prefs,
  }) async {
    try {
      final dto = await _api.updateProfilePublic(
        id: id,
        body: ProfileDtoMapper.writeBody(prefs),
      );
      final profile = ProfileDtoMapper.toDomain(dto);
      if (profile == null) {
        throw const ProfileFailure(
          'Unexpected profile response from server.',
          ProfileFailureKind.unknown,
        );
      }
      return profile;
    } on ProfileFailure {
      rethrow;
    } on ApiException catch (e) {
      throw _map(e);
    } on Object {
      throw const ProfileFailure(
        'Could not reach the server. Try again.',
        ProfileFailureKind.network,
      );
    }
  }

  ProfileFailure _map(ApiException e) {
    if (e.statusCode == 400) {
      return ProfileFailure(
        e.message.isNotEmpty
            ? e.message
            : 'Check the preferences and try again.',
        ProfileFailureKind.validation,
      );
    }
    if (e.statusCode == 0 || e.statusCode >= 500) {
      return const ProfileFailure(
        'Could not reach the server. Try again.',
        ProfileFailureKind.network,
      );
    }
    return ProfileFailure(
      e.message.isNotEmpty ? e.message : 'Profile operation failed',
      ProfileFailureKind.unknown,
    );
  }
}
