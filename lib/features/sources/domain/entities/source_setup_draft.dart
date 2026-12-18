import 'source_kind.dart';

/// User-entered source setup values before create/test (TV-024).
///
/// Passwords stay in memory only until sent to the API / secure store.
final class SourceSetupDraft {
  const SourceSetupDraft({
    required this.kind,
    required this.name,
    required this.uriRef,
    this.username,
    this.password,
  });

  final SourceKind kind;
  final String name;
  final String uriRef;
  final String? username;
  final String? password;

  bool get hasCredentials =>
      (username != null && username!.isNotEmpty) ||
      (password != null && password!.isNotEmpty);

  /// Redacted — safe for accidental logging / debug dumps.
  @override
  String toString() =>
      'SourceSetupDraft(kind: $kind, name: $name, uriRef: $uriRef, ***)';
}
