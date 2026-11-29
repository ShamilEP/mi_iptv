/// Transport / API failure raised by network adapters (CMP-004 / TV-006).
///
/// Never put JWT, passwords, or refresh tokens in [message] or [details].
final class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.statusCode,
    this.code,
    this.traceId,
    this.details,
  });

  final String message;
  final int statusCode;

  /// Stable machine-readable code from ErrorEnvelope when present.
  final String? code;

  final String? traceId;

  /// Safe structured hints only (never secrets).
  final Map<String, Object?>? details;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, code: $code, message: $message)';
}
