import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/access_token_source.dart';
import 'package:mi_iptv/core/network/api_client.dart';
import 'package:mi_iptv/core/network/authenticating_api_client.dart';
import 'package:mi_iptv/core/network/memory_api_client.dart';

void main() {
  group('AuthenticatingApiClient', () {
    test('attaches Bearer access token when requiresAuth', () async {
      final inner = MemoryApiClient()
        ..enqueue(const ApiResponse(statusCode: 200, body: {'ok': true}));
      final client = AuthenticatingApiClient(
        inner: inner,
        tokenSource: _FixedTokenSource('access-1'),
        tokenRefresher: _NoRefresh(),
      );

      await client.send(
        const ApiRequest(method: 'GET', path: '/api/v1/devices'),
      );

      expect(inner.requests, hasLength(1));
      expect(
        inner.requests.single.headers['authorization'],
        'Bearer access-1',
      );
    });

    test('skips Bearer and refresh for unauthenticated routes', () async {
      final inner = MemoryApiClient()
        ..enqueue(const ApiResponse(statusCode: 401, body: {'code': 'NO'}));
      var refreshed = false;
      final client = AuthenticatingApiClient(
        inner: inner,
        tokenSource: _FixedTokenSource('access-1'),
        tokenRefresher: _CallbackRefresh(() async {
          refreshed = true;
          return 'new';
        }),
      );

      final response = await client.send(
        const ApiRequest(
          method: 'POST',
          path: '/api/v1/auth/login',
          requiresAuth: false,
        ),
      );

      expect(response.statusCode, 401);
      expect(inner.requests, hasLength(1));
      expect(inner.requests.single.headers.containsKey('authorization'), isFalse);
      expect(refreshed, isFalse);
    });

    test('refreshes once on 401 and retries with new access token', () async {
      final inner = MemoryApiClient()
        ..enqueue(
          const ApiResponse(
            statusCode: 401,
            body: {'error': 'expired', 'code': 'AUTH_EXPIRED'},
          ),
        )
        ..enqueue(const ApiResponse(statusCode: 200, body: {'items': []}));
      final client = AuthenticatingApiClient(
        inner: inner,
        tokenSource: _FixedTokenSource('old-access'),
        tokenRefresher: _CallbackRefresh(() async => 'new-access'),
      );

      final response = await client.send(
        const ApiRequest(method: 'GET', path: '/api/v1/devices'),
      );

      expect(response.statusCode, 200);
      expect(inner.requests, hasLength(2));
      expect(
        inner.requests[0].headers['authorization'],
        'Bearer old-access',
      );
      expect(
        inner.requests[1].headers['authorization'],
        'Bearer new-access',
      );
    });

    test('does not retry when refresh fails', () async {
      final inner = MemoryApiClient()
        ..enqueue(const ApiResponse(statusCode: 401, body: {'code': 'X'}));
      final client = AuthenticatingApiClient(
        inner: inner,
        tokenSource: _FixedTokenSource('old-access'),
        tokenRefresher: _CallbackRefresh(() async => null),
      );

      final response = await client.send(
        const ApiRequest(method: 'GET', path: '/api/v1/devices'),
      );

      expect(response.statusCode, 401);
      expect(inner.requests, hasLength(1));
    });
  });

  group('apiExceptionFromResponse', () {
    test('maps ErrorEnvelope fields without leaking unknowns as secrets', () {
      final exception = apiExceptionFromResponse(
        const ApiResponse(
          statusCode: 400,
          body: {
            'error': 'Bad input',
            'code': 'VALIDATION',
            'traceId': 't-1',
            'details': {'field': 'email'},
          },
          headers: {'x-trace-id': 't-1'},
        ),
      );
      expect(exception.statusCode, 400);
      expect(exception.code, 'VALIDATION');
      expect(exception.message, 'Bad input');
      expect(exception.traceId, 't-1');
      expect(exception.details?['field'], 'email');
    });
  });
}

final class _FixedTokenSource implements AccessTokenSource {
  _FixedTokenSource(this.token);
  final String token;

  @override
  Future<String?> readAccessToken() async => token;
}

final class _NoRefresh implements SessionTokenRefresher {
  @override
  Future<String?> refreshSession() async => null;
}

final class _CallbackRefresh implements SessionTokenRefresher {
  _CallbackRefresh(this._fn);
  final Future<String?> Function() _fn;

  @override
  Future<String?> refreshSession() => _fn();
}
