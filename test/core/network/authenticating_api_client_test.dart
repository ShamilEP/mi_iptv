import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/access_token_source.dart';
import 'package:mi_iptv/core/network/api_client.dart';
import 'package:mi_iptv/core/network/authenticating_api_client.dart';
import 'package:mi_iptv/core/network/memory_api_client.dart';

void main() {
  group('AuthenticatingApiClient (TV-006)', () {
    test('attaches Bearer access token when requiresAuth is true', () async {
      final transport = MemoryApiClient()
        ..enqueue(const ApiResponse(statusCode: 200, body: {'ok': true}));
      final client = AuthenticatingApiClient(
        inner: transport,
        tokenSource: _FixedTokenSource('access-1'),
        tokenRefresher: _FixedRefresher(null),
      );

      await client.send(
        const ApiRequest(method: 'GET', path: '/api/v1/devices'),
      );

      final auth = transport.requests.single.headers['authorization'];
      expect(auth, 'Bearer access-1');
    });

    test('skips Bearer and refresh when requiresAuth is false', () async {
      final transport = MemoryApiClient()
        ..enqueue(const ApiResponse(statusCode: 401, body: {'error': 'no'}));
      var refreshCalls = 0;
      final client = AuthenticatingApiClient(
        inner: transport,
        tokenSource: _FixedTokenSource('access-1'),
        tokenRefresher: _CountingRefresher(() {
          refreshCalls++;
          return null;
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
      expect(transport.requests.single.headers.containsKey('authorization'), isFalse);
      expect(refreshCalls, 0);
    });

    test('refreshes once on 401 and retries with new access token', () async {
      final transport = MemoryApiClient()
        ..enqueue(
          const ApiResponse(
            statusCode: 401,
            body: {'error': 'expired', 'code': 'AUTH_EXPIRED'},
          ),
        )
        ..enqueue(const ApiResponse(statusCode: 200, body: {'items': []}));
      var refreshCalls = 0;
      final client = AuthenticatingApiClient(
        inner: transport,
        tokenSource: _FixedTokenSource('stale-access'),
        tokenRefresher: _CountingRefresher(() {
          refreshCalls++;
          return 'fresh-access';
        }),
      );

      final response = await client.send(
        const ApiRequest(method: 'GET', path: '/api/v1/devices'),
      );

      expect(response.statusCode, 200);
      expect(refreshCalls, 1);
      expect(transport.requests, hasLength(2));
      expect(
        transport.requests[0].headers['authorization'],
        'Bearer stale-access',
      );
      expect(
        transport.requests[1].headers['authorization'],
        'Bearer fresh-access',
      );
    });

    test('returns original 401 when refresh fails', () async {
      final transport = MemoryApiClient()
        ..enqueue(
          const ApiResponse(
            statusCode: 401,
            body: {'error': 'expired', 'code': 'AUTH_EXPIRED'},
          ),
        );
      final client = AuthenticatingApiClient(
        inner: transport,
        tokenSource: _FixedTokenSource('stale-access'),
        tokenRefresher: _FixedRefresher(null),
      );

      final response = await client.send(
        const ApiRequest(method: 'GET', path: '/api/v1/devices'),
      );

      expect(response.statusCode, 401);
      expect(transport.requests, hasLength(1));
    });
  });

  group('apiExceptionFromResponse (TV-006)', () {
    test('maps ErrorEnvelope fields and x-trace-id header', () {
      final exception = apiExceptionFromResponse(
        const ApiResponse(
          statusCode: 403,
          body: {
            'error': 'Forbidden',
            'code': 'AUTH_FORBIDDEN',
            'details': {'reason': 'scope'},
          },
          headers: {'x-trace-id': 'trace-42'},
        ),
      );

      expect(exception.statusCode, 403);
      expect(exception.message, 'Forbidden');
      expect(exception.code, 'AUTH_FORBIDDEN');
      expect(exception.traceId, 'trace-42');
      expect(exception.details?['reason'], 'scope');
      expect(exception.toString(), isNot(contains('Bearer')));
    });

    test('falls back when body is not an ErrorEnvelope', () {
      final exception = apiExceptionFromResponse(
        const ApiResponse(statusCode: 500, body: 'boom'),
      );

      expect(exception.statusCode, 500);
      expect(exception.message, 'Request failed with 500');
      expect(exception.code, isNull);
    });
  });
}

final class _FixedTokenSource implements AccessTokenSource {
  _FixedTokenSource(this.token);

  final String? token;

  @override
  Future<String?> readAccessToken() async => token;
}

final class _FixedRefresher implements SessionTokenRefresher {
  _FixedRefresher(this.token);

  final String? token;

  @override
  Future<String?> refreshSession() async => token;
}

final class _CountingRefresher implements SessionTokenRefresher {
  _CountingRefresher(this.onRefresh);

  final String? Function() onRefresh;

  @override
  Future<String?> refreshSession() async => onRefresh();
}
