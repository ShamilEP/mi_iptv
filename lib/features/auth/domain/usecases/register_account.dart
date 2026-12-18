import '../../../../core/error/failures.dart';
import '../entities/session_tokens.dart';
import '../repositories/auth_repository.dart';
import '../repositories/session_token_store.dart';
import '../services/auth_credentials_validator.dart';

/// Registers a new account, then persists the session (TV-021).
final class RegisterAccount {
  const RegisterAccount({
    required AuthRepository auth,
    required SessionTokenStore sessionTokenStore,
  })  : _auth = auth,
        _sessionTokenStore = sessionTokenStore;

  final AuthRepository _auth;
  final SessionTokenStore _sessionTokenStore;

  /// On success returns tokens already saved. On failure throws [AuthFailure].
  Future<SessionTokens> call({
    required String email,
    required String password,
  }) async {
    final failure = AuthCredentialsValidator.validate(
      email: email,
      password: password,
    );
    if (failure != null) throw failure;

    final tokens = await _auth.register(
      email: email.trim(),
      password: password,
    );
    await _sessionTokenStore.save(tokens);
    return tokens;
  }
}
