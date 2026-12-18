import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/error/failures.dart';
import 'package:mi_iptv/features/auth/domain/services/auth_credentials_validator.dart';

void main() {
  test('rejects empty fields', () {
    final failure = AuthCredentialsValidator.validate(
      email: '',
      password: '',
    );
    expect(failure?.kind, AuthFailureKind.validation);
    expect(failure?.message, 'Enter email and password.');
  });

  test('rejects malformed email', () {
    final failure = AuthCredentialsValidator.validate(
      email: 'not-an-email',
      password: 'Secret1!',
    );
    expect(failure?.kind, AuthFailureKind.validation);
    expect(failure?.message, 'Enter a valid email address.');
  });

  test('rejects weak password', () {
    final failure = AuthCredentialsValidator.validate(
      email: 'a@b.co',
      password: 'short',
    );
    expect(failure?.kind, AuthFailureKind.validation);
    expect(
      failure?.message,
      'Password needs 8+ characters, a number, and a special character.',
    );
  });

  test('accepts policy-compliant credentials', () {
    expect(
      AuthCredentialsValidator.validate(
        email: 'user@example.com',
        password: 'Secret1!',
      ),
      isNull,
    );
  });
}
