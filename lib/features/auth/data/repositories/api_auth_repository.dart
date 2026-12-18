import '../../../../core/error/failures.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/openapi/mi_iptv_api_client.dart';
import '../../../../core/network/openapi/openapi_auth_models.dart';
import '../../../devices/domain/repositories/self_device_id_store.dart';
import '../../domain/entities/session_tokens.dart';
import '../../domain/repositories/auth_repository.dart';

/// OpenAPI-backed [AuthRepository] (TV-021 / BE-020 register conflict).
final class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({
    required MiIptvApiClient api,
    required SelfDeviceIdStore selfDeviceIdStore,
  })  : _api = api,
        _selfDeviceIdStore = selfDeviceIdStore;

  final MiIptvApiClient _api;
  final SelfDeviceIdStore _selfDeviceIdStore;

  @override
  Future<SessionTokens> register({
    required String email,
    required String password,
  }) async {
    try {
      final deviceId = await _selfDeviceIdStore.readOrCreate();
      final response = await _api.registerAccount(
        RegisterRequest(
          email: email,
          password: password,
          deviceId: deviceId,
        ),
      );
      return _tokensFrom(response);
    } on ApiException catch (e) {
      throw _map(e);
    } on AuthFailure {
      rethrow;
    } on Object {
      throw const AuthFailure(
        'Could not reach the server. Try again.',
        AuthFailureKind.network,
      );
    }
  }

  @override
  Future<SessionTokens> login({
    required String email,
    required String password,
  }) async {
    try {
      final deviceId = await _selfDeviceIdStore.readOrCreate();
      final response = await _api.loginAccount(
        LoginRequest(
          email: email,
          password: password,
          deviceId: deviceId,
        ),
      );
      return _tokensFrom(response);
    } on ApiException catch (e) {
      throw _map(e);
    } on AuthFailure {
      rethrow;
    } on Object {
      throw const AuthFailure(
        'Could not reach the server. Try again.',
        AuthFailureKind.network,
      );
    }
  }

  SessionTokens _tokensFrom(AuthSessionResponse response) {
    return SessionTokens(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
    );
  }

  AuthFailure _map(ApiException e) {
    if (e.statusCode == 409 || e.code == 'AUTH_EMAIL_CONFLICT') {
      return const AuthFailure(
        'This email is already registered. Log in instead.',
        AuthFailureKind.emailConflict,
      );
    }
    if (e.statusCode == 401 || e.code == 'AUTH_INVALID') {
      return const AuthFailure(
        'Email or password is incorrect.',
        AuthFailureKind.invalidCredentials,
      );
    }
    if (e.statusCode == 429 || e.code == 'AUTH_RATE_LIMITED') {
      return const AuthFailure(
        'Too many attempts. Wait a moment and try again.',
        AuthFailureKind.rateLimited,
      );
    }
    if (e.statusCode == 400) {
      return AuthFailure(
        e.message.isNotEmpty
            ? e.message
            : 'Check email and password and try again.',
        AuthFailureKind.validation,
      );
    }
    if (e.statusCode == 0 || e.statusCode >= 500) {
      return const AuthFailure(
        'Could not reach the server. Try again.',
        AuthFailureKind.network,
      );
    }
    return AuthFailure(
      e.message.isNotEmpty ? e.message : 'Authentication failed',
      AuthFailureKind.unknown,
    );
  }
}
