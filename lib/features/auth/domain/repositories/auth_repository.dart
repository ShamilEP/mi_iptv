import '../entities/session_tokens.dart';

/// Account register / login against `/api/v1/auth/*` (TV-021 / US-01).
///
/// Implementations resolve `deviceId` and map transport errors to [AuthFailure].
/// Token persistence is owned by use cases via [SessionTokenStore].
abstract interface class AuthRepository {
  Future<SessionTokens> register({
    required String email,
    required String password,
  });

  Future<SessionTokens> login({
    required String email,
    required String password,
  });
}
