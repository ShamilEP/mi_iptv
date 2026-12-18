/// Wire DTO for OpenAPI `SourcePublic` (credentials always null).
final class SourcePublicDto {
  const SourcePublicDto({
    required this.id,
    required this.kind,
    required this.name,
    this.uriRef,
    this.statusReason,
  });

  final String id;
  final String kind;
  final String name;
  final String? uriRef;
  final String? statusReason;

  static SourcePublicDto? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString();
    final kind = raw['kind']?.toString();
    final name = raw['name']?.toString();
    if (id == null ||
        id.isEmpty ||
        kind == null ||
        kind.isEmpty ||
        name == null ||
        name.isEmpty) {
      return null;
    }
    final uriRaw = raw['uriRef'];
    final reasonRaw = raw['statusReason'];
    return SourcePublicDto(
      id: id,
      kind: kind,
      name: name,
      uriRef: uriRaw?.toString(),
      statusReason: reasonRaw?.toString(),
    );
  }
}

/// Wire DTO for OpenAPI `SourceTestResult` (200 or 422).
final class SourceTestResultDto {
  const SourceTestResultDto({
    required this.ok,
    required this.reason,
    required this.message,
    required this.source,
  });

  final bool ok;
  final String reason;
  final String message;
  final SourcePublicDto source;

  static SourceTestResultDto? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final okRaw = raw['ok'];
    final reason = raw['reason']?.toString();
    final message = raw['message']?.toString();
    final source = SourcePublicDto.tryParse(raw['source']);
    if (okRaw is! bool ||
        reason == null ||
        reason.isEmpty ||
        message == null ||
        source == null) {
      return null;
    }
    return SourceTestResultDto(
      ok: okRaw,
      reason: reason,
      message: message,
      source: source,
    );
  }
}
