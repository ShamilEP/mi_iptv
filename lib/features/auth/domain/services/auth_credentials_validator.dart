import '../../../../core/error/failures.dart';

/// Client-side email / password checks aligned with OpenAPI auth (TV-021).
///
/// Server still enforces password policy; this avoids a useless round-trip.
abstract final class AuthCredentialsValidator {
  static final RegExp _emailShape = RegExp(
    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
  );

  static final RegExp _hasDigit = RegExp(r'\d');
  static final RegExp _hasSpecial = RegExp(r'[^A-Za-z0-9]');

  /// Returns a [AuthFailure] when [email] / [password] are not submittable.
  static AuthFailure? validate({
    required String email,
    required String password,
  }) {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      return const AuthFailure(
        'Enter email and password.',
        AuthFailureKind.validation,
      );
    }
    if (!_emailShape.hasMatch(trimmedEmail)) {
      return const AuthFailure(
        'Enter a valid email address.',
        AuthFailureKind.validation,
      );
    }
    if (!_passwordMeetsPolicy(password)) {
      return const AuthFailure(
        'Password needs 8+ characters, a number, and a special character.',
        AuthFailureKind.validation,
      );
    }
    return null;
  }

  static bool _passwordMeetsPolicy(String password) {
    return password.length >= 8 &&
        _hasDigit.hasMatch(password) &&
        _hasSpecial.hasMatch(password);
  }
}
