/// Locked copy for companion login and linked TVs (DSN-050).
abstract final class CompanionLoginPairingCopy {
  static const String logInLabel = 'Log in';
  static const String emailLabel = 'Email';
  static const String passwordLabel = 'Password';
  static const String linkedTvsTitle = 'Linked TVs';
  static const String accountLabel = 'Account';
  static const String signInTitle = 'Sign in';
  static const String signInBody =
      'Log in with your account to see linked TVs.';
  static const String linkedTvsBody =
      'Choose the active TV for remote control. Rename anytime.';
  static const String missingCredentialsMessage =
      'Enter your email and password.';
  static const String emptyTvsMessage = 'No linked TVs on this account.';
  static const String connectedLabel = 'Connected';
  static const String offlineLabel = 'Offline';
  static const String activeLabel = 'Active';
  static const String renameLabel = 'Rename';
  static const String renameTitle = 'Rename TV';
  static const String renameHint = 'Living room';
  static const String saveNameLabel = 'Save';
  static const String cancelLabel = 'Cancel';
  static const String loadErrorMessage =
      'Could not load linked TVs. Try again.';
  static const String renameErrorMessage =
      'Could not rename this TV. Try again.';
  static const String emptyNameMessage = 'Enter a name for this TV.';
  static const String demoAccountEmail = 'you@example.com';

  /// Non-secret store-review hint (CMP-010). Real credentials stay out of git.
  static const String storeReviewAccountHint =
      'Reviewers: use the staging account from the private ops channel.';
}
