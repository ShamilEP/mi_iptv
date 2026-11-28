import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_client.dart';
import 'api_config.dart';
import 'api_exception.dart';
import 'transport_security_policy.dart';

/// `dart:io` [HttpClient] adapter implementing [ApiClient] (CMP-004).
///
/// No extra pubspec packages — same approach as [DnsLookupConnectivityProbe].
/// Replace with `package:http` / Dio behind this port after explicit approval.
final class HttpApiClient implements ApiClient {
  HttpApiClient({
    required ApiConfig config,
    HttpClient? httpClient,
  })  : _config = config,
        _httpClient = httpClient ?? HttpClient() {
    _httpClient.connectionTimeout = config.connectTimeout;
  }

  final ApiConfig _config;
  final HttpClient _httpClient;

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    final uri = _resolveUri(request);
    if (!TransportSecurityPolicy.isBackendUriAllowed(uri)) {
      throw ApiException(
        message: 'Refusing non-HTTPS backend request',
        statusCode: 0,
        code: 'TRANSPORT_TLS_REQUIRED',
      );
    }

    try {
      final httpRequest = await _httpClient
          .openUrl(request.method, uri)
          .timeout(_config.connectTimeout);

      request.headers.forEach(httpRequest.headers.set);
      httpRequest.headers.set(HttpHeaders.acceptHeader, 'application/json');

      final body = request.body;
      if (body != null) {
        final encoded = body is String ? body : jsonEncode(body);
        final bytes = utf8.encode(encoded);
        httpRequest.headers.contentType = ContentType.json;
        httpRequest.contentLength = bytes.length;
        httpRequest.add(bytes);
      }

      final httpResponse =
          await httpRequest.close().timeout(_config.receiveTimeout);
      final raw = await utf8.decoder
          .bind(httpResponse)
          .join()
          .timeout(_config.receiveTimeout);

      Object? parsed;
      if (raw.isNotEmpty) {
        try {
          parsed = jsonDecode(raw);
        } on FormatException {
          parsed = raw;
        }
      }

      final headers = <String, String>{};
      httpResponse.headers.forEach((name, values) {
        if (values.isNotEmpty) {
          headers[name.toLowerCase()] = values.join(',');
        }
      });

      return ApiResponse(
        statusCode: httpResponse.statusCode,
        body: parsed,
        headers: headers,
      );
    } on TimeoutException {
      throw const ApiException(
        message: 'Request timed out',
        statusCode: 0,
        code: 'NETWORK_TIMEOUT',
      );
    } on SocketException catch (e) {
      throw ApiException(
        message: 'Network unavailable',
        statusCode: 0,
        code: 'NETWORK_UNAVAILABLE',
        details: {'osError': e.osError?.message},
      );
    } on HttpException catch (e) {
      throw ApiException(
        message: 'HTTP transport error',
        statusCode: 0,
        code: 'HTTP_TRANSPORT',
        details: {'error': e.message},
      );
    }
  }

  Uri _resolveUri(ApiRequest request) {
    final path = request.path.startsWith('/')
        ? request.path
        : '/${request.path}';
    final base = _config.baseUrl;
    final query = <String, String>{};
    request.query.forEach((key, value) {
      if (value == null) return;
      query[key] = '$value';
    });
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: path,
      queryParameters: query.isEmpty ? null : query,
    );
  }

  /// Closes the underlying [HttpClient]. Safe to call more than once.
  void close() {
    _httpClient.close(force: true);
  }
}
