import '../../domain/entities/source_test_reason.dart';

/// Locked copy for TV source setup (TV-024 / US-02).
abstract final class TvSourceSetupCopy {
  static const String m3uLabel = 'M3U';
  static const String xtreamLabel = 'Xtream';
  static const String nameLabel = 'Source name';
  static const String urlLabel = 'Source URL';
  static const String usernameLabel = 'Username';
  static const String passwordLabel = 'Password';
  static const String validateLabel = 'Validate';
  static const String editNameLabel = 'Edit name';
  static const String editUrlLabel = 'Edit URL';
  static const String editUsernameLabel = 'Edit username';
  static const String editPasswordLabel = 'Edit password';
  static const String unavailableMessage =
      'Source setup is unavailable right now.';
  static const String networkErrorMessage =
      'Could not reach the server. Try again.';

  static String messageForReason(SourceTestReason reason, String apiMessage) {
    final trimmed = apiMessage.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return switch (reason) {
      SourceTestReason.ok => 'Source validated.',
      SourceTestReason.unreachable =>
        'Could not reach the source. Check the URL and try again.',
      SourceTestReason.authFailed =>
        'Authentication failed. Check username and password.',
      SourceTestReason.invalidPlaylist =>
        'The playlist is invalid. Check the URL and try again.',
      SourceTestReason.timeout =>
        'The source timed out. Try again in a moment.',
    };
  }
}
