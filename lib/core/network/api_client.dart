/// Narrow HTTP port. Concrete client (e.g. `dart:io` / `http` / Dio) lives in
/// an adapter — domain and UI must depend on this contract only.
abstract interface class ApiClient {
  Future<ApiResponse> send(ApiRequest request);
}

final class ApiRequest {
  const ApiRequest({
    required this.method,
    required this.path,
    this.body,
    this.query = const {},
    this.headers = const {},
    this.requiresAuth = true,
  });

  final String method;

  /// Absolute path beginning with `/` (no origin). May include encoded segments.
  final String path;

  /// JSON-encodable body (map/list/primitives) or raw [String].
  final Object? body;

  /// Query parameters; null values are omitted by the transport.
  final Map<String, Object?> query;

  final Map<String, String> headers;

  /// When true, [AuthenticatingApiClient] attaches Bearer and may refresh on 401.
  final bool requiresAuth;
}

final class ApiResponse {
  const ApiResponse({
    required this.statusCode,
    this.body,
    this.headers = const {},
  });

  final int statusCode;
  final Object? body;
  final Map<String, String> headers;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}
