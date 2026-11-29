import 'access_token_source.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Auth interceptor: Bearer access token + single 401 refresh retry (CMP-004 / TV-006).
///
/// Unauthenticated requests (`requiresAuth: false`) skip both attach and refresh.
/// Never logs token values.
final class AuthenticatingApiClient implements ApiClient {
  AuthenticatingApiClient({
    required this.inner,
    required this.tokenSource,
    required this.tokenRefresher,
  });

  final ApiClient inner;
  final AccessTokenSource tokenSource;
  final SessionTokenRefresher tokenRefresher;

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    final first = await inner.send(await _withAuth(request));
    if (first.statusCode != 401 || !request.requiresAuth) {
      return first;
    }

    final refreshed = await tokenRefresher.refreshSession();
    if (refreshed == null || refreshed.isEmpty) {
      return first;
    }

    return inner.send(await _withAuth(request, accessOverride: refreshed));
  }

  Future<ApiRequest> _withAuth(
    ApiRequest request, {
    String? accessOverride,
  }) async {
    if (!request.requiresAuth) return request;

    final access = accessOverride ?? await tokenSource.readAccessToken();
    if (access == null || access.isEmpty) return request;

    final headers = Map<String, String>.from(request.headers);
    headers['authorization'] = 'Bearer $access';
    return ApiRequest(
      method: request.method,
      path: request.path,
      body: request.body,
      query: request.query,
      headers: headers,
      requiresAuth: request.requiresAuth,
    );
  }
}

/// Maps a non-2xx [ApiResponse] into [ApiException] using ErrorEnvelope fields.
ApiException apiExceptionFromResponse(ApiResponse response) {
  final body = response.body;
  var message = 'Request failed with ${response.statusCode}';
  String? code;
  String? traceId;
  Map<String, Object?>? details;

  if (body is Map) {
    final map = body.map((key, value) => MapEntry('$key', value));
    final error = map['error'];
    if (error is String && error.isNotEmpty) {
      message = error;
    }
    final c = map['code'];
    if (c is String && c.isNotEmpty) code = c;
    final t = map['traceId'];
    if (t is String && t.isNotEmpty) traceId = t;
    final d = map['details'];
    if (d is Map) {
      details = d.map((key, value) => MapEntry('$key', value));
    }
  }

  return ApiException(
    message: message,
    statusCode: response.statusCode,
    code: code,
    traceId: traceId ?? response.headers['x-trace-id'],
    details: details,
  );
}
