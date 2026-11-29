/// Reads the current access JWT for Authorization headers (CMP-004 / TV-006).
abstract interface class AccessTokenSource {
  Future<String?> readAccessToken();
}

/// Rotates the refresh token and persists the new pair.
abstract interface class SessionTokenRefresher {
  /// Returns the new access token after a successful refresh, or `null` if
  /// refresh failed / no refresh token is stored.
  Future<String?> refreshSession();
}
