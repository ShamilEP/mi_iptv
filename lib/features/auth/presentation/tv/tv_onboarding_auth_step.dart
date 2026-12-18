/// Ordered TV onboarding / auth steps (DSN-031).
enum TvOnboardingAuthStep {
  registerLogin,
  preferences,
  addSource,
  validationResult,
  continueLater,
}

/// Locked copy for [TvOnboardingAuthStep] — DoD wording only.
abstract final class TvOnboardingAuthCopy {
  static String titleFor(TvOnboardingAuthStep step) {
    switch (step) {
      case TvOnboardingAuthStep.registerLogin:
        return 'Register / Login';
      case TvOnboardingAuthStep.preferences:
        return 'Preferences';
      case TvOnboardingAuthStep.addSource:
        return 'Add source';
      case TvOnboardingAuthStep.validationResult:
        return 'Validation result';
      case TvOnboardingAuthStep.continueLater:
        return 'Continue later';
    }
  }

  static String bodyFor(TvOnboardingAuthStep step) {
    switch (step) {
      case TvOnboardingAuthStep.registerLogin:
        return 'Sign in with email and password. Receive text from the Companion when typing is easier on your phone.';
      case TvOnboardingAuthStep.preferences:
        return 'Set basics now, or skip and continue later.';
      case TvOnboardingAuthStep.addSource:
        return 'Add an M3U URL or Xtream credentials. Validate before continuing.';
      case TvOnboardingAuthStep.validationResult:
        return 'See whether the source validated. Continue when ready.';
      case TvOnboardingAuthStep.continueLater:
        return 'Leave onboarding and return when you are ready.';
    }
  }

  static const String continueLaterLabel = 'Continue later';
  static const String continueLabel = 'Continue';
  static const String loginLabel = 'Log in';
  static const String registerLabel = 'Register';
  static const String validateLabel = 'Validate';
  static const String retryLabel = 'Retry';
  static const String emailLabel = 'Email';
  static const String passwordLabel = 'Password';
  static const String editEmailLabel = 'Edit email';
  static const String editPasswordLabel = 'Edit password';
  static const String sourceUrlLabel = 'Source URL';
  static const String validationOkTitle = 'Source validated';
  static const String validationFailTitle = 'Validation failed';

  /// TV-021 form / API feedback (not step titles).
  static const String emailConflictMessage =
      'This email is already registered. Log in instead.';
  static const String emptyFieldsMessage = 'Enter email and password.';
  static const String invalidEmailMessage = 'Enter a valid email address.';
  static const String weakPasswordMessage =
      'Password needs 8+ characters, a number, and a special character.';
  static const String invalidCredentialsMessage =
      'Email or password is incorrect.';
  static const String rateLimitedMessage =
      'Too many attempts. Wait a moment and try again.';
  static const String networkErrorMessage =
      'Could not reach the server. Try again.';
  static const String authUnavailableMessage =
      'Sign-in is unavailable right now.';
}
