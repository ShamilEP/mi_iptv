import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/api_client.dart';
import 'package:mi_iptv/core/network/api_exception.dart';
import 'package:mi_iptv/core/network/memory_api_client.dart';
import 'package:mi_iptv/core/network/openapi/mi_iptv_api_client.dart';
import 'package:mi_iptv/core/network/openapi/openapi_auth_models.dart';
import 'package:mi_iptv/features/auth/data/network/session_token_refresher.dart';
import 'package:mi_iptv/features/auth/data/repositories/secure_session_token_store.dart';
import 'package:mi_iptv/core/storage/memory_secure_storage.dart';
import 'package:mi_iptv/features/auth/domain/entities/session_tokens.dart';

void main() {
  group('MiIptvApiClient auth DTOs', () {
    test('login encodes body and parses AuthSessionResponse', () async {
      final transport = MemoryApiClient()
        ..enqueue(
          const ApiResponse(
            statusCode: 200,
            body: {
              'accountId': 'acc-1',
              'accessToken': 'tok-access',
              'refreshToken': 'tok-refresh',
              'expiresIn': 3600,
            },
          ),
        );
      final api = MiIptvApiClient(transport);

      final session = await api.loginAccount(
        const LoginRequest(
          email: 'user@example.com',
          password: 'secret1!',
          deviceId: '11111111-1111-1111-1111-111111111111',
        ),
      );

      expect(session.accountId, 'acc-1');
      expect(session.accessToken, 'tok-access');
      expect(session.toString(), isNot(contains('tok-access')));
      expect(session.toString(), isNot(contains('tok-refresh')));
      expect(transport.requests.single.path, '/api/v1/auth/login');
      expect(transport.requests.single.requiresAuth, isFalse);
      final body = transport.requests.single.body as Map<String, Object?>;
      expect(body['email'], 'user@example.com');
      expect(body['password'], 'secret1!');
    });

    test('throws ApiException on error envelope', () async {
      final transport = MemoryApiClient()
        ..enqueue(
          const ApiResponse(
            statusCode: 401,
            body: {'error': 'Invalid', 'code': 'AUTH_INVALID'},
          ),
        );
      final api = MiIptvApiClient(transport);

      expect(
        () => api.loginAccount(
          const LoginRequest(
            email: 'user@example.com',
            password: 'bad',
            deviceId: '11111111-1111-1111-1111-111111111111',
          ),
        ),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'AUTH_INVALID'),
        ),
      );
    });
  });

  group('StoreSessionTokenRefresher', () {
    test('persists rotated tokens from refresh endpoint', () async {
      final store = SecureSessionTokenStore(MemorySecureStorage());
      await store.save(
        const SessionTokens(accessToken: 'old-a', refreshToken: 'old-r'),
      );
      final transport = MemoryApiClient()
        ..enqueue(
          const ApiResponse(
            statusCode: 200,
            body: {
              'accountId': 'acc-1',
              'accessToken': 'new-a',
              'refreshToken': 'new-r',
              'expiresIn': 3600,
            },
          ),
        );
      final refresher = StoreSessionTokenRefresher(
        store: store,
        refreshClient: MiIptvApiClient(transport),
      );

      final access = await refresher.refreshSession();

      expect(access, 'new-a');
      final saved = await store.read();
      expect(saved?.accessToken, 'new-a');
      expect(saved?.refreshToken, 'new-r');
      expect(transport.requests.single.path, '/api/v1/auth/refresh');
      expect(transport.requests.single.requiresAuth, isFalse);
    });
  });

  group('generated operations', () {
    test('searchCatalog builds query and auth flag', () async {
      final transport = MemoryApiClient()
        ..enqueue(const ApiResponse(statusCode: 200, body: {'items': []}));
      final api = MiIptvApiClient(transport);

      await api.searchCatalog(q: 'news', limit: 10);

      final request = transport.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/v1/catalog/search');
      expect(request.query['q'], 'news');
      expect(request.query['limit'], 10);
      expect(request.requiresAuth, isTrue);
    });
  });
}
