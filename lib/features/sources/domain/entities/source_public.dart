import 'source_kind.dart';

/// Credential-masked source descriptor from the API (TV-024).
final class SourcePublic {
  const SourcePublic({
    required this.id,
    required this.kind,
    required this.name,
    this.uriRef,
    this.statusReason,
  });

  final String id;
  final SourceKind kind;
  final String name;
  final String? uriRef;
  final String? statusReason;
}
