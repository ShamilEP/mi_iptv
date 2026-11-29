import 'transport_security_policy.dart';

/// Backend HTTP settings for the OpenAPI client (CMP-004 / TV-006).
///
/// Base URLs must be HTTPS ([TransportSecurityPolicy]). Override at bootstrap
/// with `--dart-define=API_BASE_URL=https://...`.
final class ApiConfig {
  ApiConfig({
    required Uri baseUrl,
    this.connectTimeout = defaultConnectTimeout,
    this.receiveTimeout = defaultReceiveTimeout,
  }) : baseUrl = _normalizeBase(baseUrl) {
    if (!TransportSecurityPolicy.isBackendUriAllowed(this.baseUrl)) {
      throw ArgumentError.value(
        baseUrl,
        'baseUrl',
        'Backend API base URL must be HTTPS with a host',
      );
    }
  }

  /// Bound for TCP/TLS connect — keep short so UI can fail fast offline.
  static const Duration defaultConnectTimeout = Duration(seconds: 10);

  /// Bound for reading a full response body.
  static const Duration defaultReceiveTimeout = Duration(seconds: 30);

  /// Origin only (no trailing slash), e.g. `https://api.example.com`.
  final Uri baseUrl;

  final Duration connectTimeout;
  final Duration receiveTimeout;

  /// Parses `--dart-define=API_BASE_URL=...` when non-empty; otherwise [fallback].
  factory ApiConfig.resolve({
    required Uri fallback,
    String dartDefine = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: '',
    ),
  }) {
    final raw = dartDefine.trim();
    if (raw.isEmpty) {
      return ApiConfig(baseUrl: fallback);
    }
    final parsed = TransportSecurityPolicy.tryParseBackendUri(raw);
    if (parsed == null) {
      throw ArgumentError.value(
        raw,
        'API_BASE_URL',
        'Must be an HTTPS URL with a host',
      );
    }
    return ApiConfig(baseUrl: parsed);
  }

  static Uri _normalizeBase(Uri uri) {
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
    );
  }
}
