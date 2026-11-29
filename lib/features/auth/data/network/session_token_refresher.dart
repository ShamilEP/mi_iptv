import '../../../../core/network/access_token_source.dart';
import '../../../../core/network/openapi/mi_iptv_api_client.dart';
import '../../../../core/network/openapi/openapi_auth_models.dart';
import '../../domain/entities/session_tokens.dart';
import '../../domain/repositories/session_token_store.dart';

/// Rotates refresh tokens via OpenAPI `/api/v1/auth/refresh` and persists them.
///
/// Uses a raw (non-authenticating) [MiIptvApiClient] so refresh never nests
/// inside the 401 interceptor. Never logs token values (CMP-004 / TV-006 / SEC-C06).
final class StoreSessionTokenRefresher implements SessionTokenRefresher {
  StoreSessionTokenRefresher({
    required this.store,
    required this.refreshClient,
  });

  final SessionTokenStore store;
  final MiIptvApiClient refreshClient;

  @override
  Future<String?> refreshSession() async {
    final existing = await store.read();
    final refresh = existing?.refreshToken;
    if (refresh == null || refresh.isEmpty) return null;

    try {
      final session = await refreshClient.refreshSession(
        RefreshRequest(refreshToken: refresh),
      );
      await store.save(
        SessionTokens(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken,
        ),
      );
      return session.accessToken;
    } catch (_) {
      await store.clear();
      return null;
    }
  }
}

/// [SessionTokenStore] → [AccessTokenSource] adapter.
final class StoreAccessTokenSource implements AccessTokenSource {
  StoreAccessTokenSource(this.store);

  final SessionTokenStore store;

  @override
  Future<String?> readAccessToken() async {
    final tokens = await store.read();
    final access = tokens?.accessToken;
    if (access == null || access.isEmpty) return null;
    return access;
  }
}
