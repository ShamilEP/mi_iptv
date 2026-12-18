import '../../../../core/error/failures.dart';
import '../entities/source_kind.dart';
import '../entities/source_setup_draft.dart';

/// Boundary validation for source setup forms (TV-024 / SEC-C08).
abstract final class SourceSetupValidator {
  static const String emptyNameMessage = 'Enter a source name.';
  static const String emptyUrlMessage = 'Enter an HTTPS source URL.';
  static const String invalidUrlMessage =
      'Use an HTTPS URL with a host (https://…).';
  static const String xtreamCredentialsMessage =
      'Enter Xtream username and password.';

  /// Returns a [SourceFailure] when [draft] is invalid; otherwise null.
  static SourceFailure? validate(SourceSetupDraft draft) {
    final name = draft.name.trim();
    if (name.isEmpty) {
      return const SourceFailure(
        emptyNameMessage,
        SourceFailureKind.validation,
      );
    }

    final uriFailure = _validateHttpsUri(draft.uriRef);
    if (uriFailure != null) return uriFailure;

    if (draft.kind == SourceKind.xtream) {
      final username = draft.username?.trim() ?? '';
      final password = draft.password ?? '';
      if (username.isEmpty || password.isEmpty) {
        return const SourceFailure(
          xtreamCredentialsMessage,
          SourceFailureKind.validation,
        );
      }
    }

    return null;
  }

  static SourceFailure? _validateHttpsUri(String raw) {
    final value = raw.trim();
    if (value.isEmpty) {
      return const SourceFailure(
        emptyUrlMessage,
        SourceFailureKind.validation,
      );
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasScheme ||
        !uri.isScheme('https') ||
        uri.host.isEmpty) {
      return const SourceFailure(
        invalidUrlMessage,
        SourceFailureKind.validation,
      );
    }
    return null;
  }
}
