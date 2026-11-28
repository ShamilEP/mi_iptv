/// OpenAPI auth DTOs (CMP-004 / BE-003 contract v1.0.0).
///
/// Passwords and tokens are never included in [Object.toString].
library;

/// OpenAPI `RegisterRequest`.
final class RegisterRequest {
  const RegisterRequest({
    required this.email,
    required this.password,
    required this.deviceId,
  });

  final String email;
  final String password;
  final String deviceId;

  Map<String, Object?> toJson() => {
        'email': email,
        'password': password,
        'deviceId': deviceId,
      };

  @override
  String toString() => 'RegisterRequest(email: ***, deviceId: $deviceId)';
}

/// OpenAPI `LoginRequest`.
final class LoginRequest {
  const LoginRequest({
    required this.email,
    required this.password,
    required this.deviceId,
  });

  final String email;
  final String password;
  final String deviceId;

  Map<String, Object?> toJson() => {
        'email': email,
        'password': password,
        'deviceId': deviceId,
      };

  @override
  String toString() => 'LoginRequest(email: ***, deviceId: $deviceId)';
}

/// OpenAPI `LoginResponse` / `RefreshResponse` token bundle.
final class AuthSessionResponse {
  const AuthSessionResponse({
    required this.accountId,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
  });

  final String accountId;
  final String accessToken;
  final String refreshToken;
  final int expiresIn;

  factory AuthSessionResponse.fromJson(Map<String, Object?> json) {
    return AuthSessionResponse(
      accountId: json['accountId'] as String,
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      expiresIn: (json['expiresIn'] as num).toInt(),
    );
  }

  /// Redacted — safe for accidental logging.
  @override
  String toString() =>
      'AuthSessionResponse(accountId: $accountId, tokens: ***, expiresIn: $expiresIn)';
}

/// OpenAPI `RefreshRequest`.
final class RefreshRequest {
  const RefreshRequest({required this.refreshToken});

  final String refreshToken;

  Map<String, Object?> toJson() => {'refreshToken': refreshToken};

  @override
  String toString() => 'RefreshRequest(***)';
}

/// OpenAPI `LogoutRequest`.
final class LogoutRequest {
  const LogoutRequest({this.refreshToken, this.allSessions});

  final String? refreshToken;
  final bool? allSessions;

  Map<String, Object?> toJson() => {
        if (refreshToken != null) 'refreshToken': refreshToken,
        if (allSessions != null) 'allSessions': allSessions,
      };

  @override
  String toString() =>
      'LogoutRequest(refreshToken: ${refreshToken == null ? null : '***'}, '
      'allSessions: $allSessions)';
}

/// OpenAPI password-reset request body.
final class PasswordResetRequest {
  const PasswordResetRequest({required this.email});

  final String email;

  Map<String, Object?> toJson() => {'email': email};

  @override
  String toString() => 'PasswordResetRequest(email: ***)';
}

/// OpenAPI password-reset confirm body.
final class PasswordResetConfirmRequest {
  const PasswordResetConfirmRequest({
    required this.token,
    required this.newPassword,
  });

  final String token;
  final String newPassword;

  Map<String, Object?> toJson() => {
        'token': token,
        'newPassword': newPassword,
      };

  @override
  String toString() => 'PasswordResetConfirmRequest(***)';
}
