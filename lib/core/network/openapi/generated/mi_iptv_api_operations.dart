// GENERATED CODE — do not edit by hand.
// Source: openapi/openapi.json (OpenAPI 1.0.0) via tool/openapi_dart/generate_client.py
// Task: CMP-004
// ignore_for_file: prefer_interpolation_to_compose_strings, use_null_aware_elements

import '../../api_client.dart';

/// Typed operation surface for Mi IPTV OpenAPI MVP v1.0.0.
///
/// JSON bodies are maps at the boundary; auth DTOs live in
/// `openapi_auth_models.dart` and are encoded by [MiIptvApiClient].
abstract class MiIptvApiOperations {
  ApiClient get apiClient;

  /// Liveness / readiness probe
  Future<ApiResponse> getHealth() {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/health',
      requiresAuth: false,
      ),
    );
  }
  /// Scrape aggregated QoE metrics for Grafana
  Future<ApiResponse> scrapeQoeMetrics({int? windowHours}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/metrics/qoe',
      query: <String, Object?>{
        if (windowHours != null) 'windowHours': windowHours,
      },
      requiresAuth: false,
      ),
    );
  }
  /// Create an account and issue a device-bound session
  Future<ApiResponse> register({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/auth/register',
      body: body,
      requiresAuth: false,
      ),
    );
  }
  /// Authenticate with email and password
  Future<ApiResponse> login({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/auth/login',
      body: body,
      requiresAuth: false,
      ),
    );
  }
  /// Rotate refresh token and issue a new access JWT
  Future<ApiResponse> refresh({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/auth/refresh',
      body: body,
      requiresAuth: false,
      ),
    );
  }
  /// Revoke the current device session (or all sessions)
  Future<ApiResponse> logout({Map<String, Object?>? body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/auth/logout',
      body: body,
      ),
    );
  }
  /// Export account-owned data (privacy-safe)
  Future<ApiResponse> exportAccountData() {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/account/export',
      ),
    );
  }
  /// Delete the account and cascade tenant data
  Future<ApiResponse> deleteAccount() {
    return apiClient.send(
      ApiRequest(
        method: 'DELETE',
        path: '/api/v1/account',
      ),
    );
  }
  /// List profiles for the account
  Future<ApiResponse> listProfiles() {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/profiles',
      ),
    );
  }
  /// Create a profile
  Future<ApiResponse> createProfile({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/profiles',
      body: body,
      ),
    );
  }
  /// List account IPTV sources
  Future<ApiResponse> listSources() {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/sources',
      ),
    );
  }
  /// Add an M3U or Xtream source
  Future<ApiResponse> createSource({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/sources',
      body: body,
      ),
    );
  }
  /// Edit, prioritize, or deactivate a source
  Future<ApiResponse> updateSource({required String id, required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'PATCH',
        path: '/api/v1/sources/${Uri.encodeComponent(id)}',
      body: body,
      ),
    );
  }
  /// Delete (tombstone) a source
  Future<ApiResponse> deleteSource({required String id}) {
    return apiClient.send(
      ApiRequest(
        method: 'DELETE',
        path: '/api/v1/sources/${Uri.encodeComponent(id)}',
      ),
    );
  }
  /// Connectivity-check an IPTV source
  Future<ApiResponse> testSource({required String id}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/sources/${Uri.encodeComponent(id)}/test',
      ),
    );
  }
  /// List linked devices for the account
  Future<ApiResponse> listDevices() {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/devices',
      ),
    );
  }
  /// Register a TV or Companion device
  Future<ApiResponse> registerDevice({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/devices/register',
      body: body,
      ),
    );
  }
  /// Push companion status fallback (FCM / APNs)
  Future<ApiResponse> notifyCompanionStatus({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/devices/companion-status',
      body: body,
      ),
    );
  }
  /// Rename or update a linked device
  Future<ApiResponse> updateDevice({required String id, required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'PATCH',
        path: '/api/v1/devices/${Uri.encodeComponent(id)}',
      body: body,
      ),
    );
  }
  /// Unlink (revoke) a device
  Future<ApiResponse> unlinkDevice({required String id}) {
    return apiClient.send(
      ApiRequest(
        method: 'DELETE',
        path: '/api/v1/devices/${Uri.encodeComponent(id)}',
      ),
    );
  }
  /// Update device last_seen_at (optional push token refresh)
  Future<ApiResponse> deviceHeartbeat({required String id, Map<String, Object?>? body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/devices/${Uri.encodeComponent(id)}/heartbeat',
      body: body,
      ),
    );
  }
  /// Upsert playback progress (offline-first sync)
  Future<ApiResponse> upsertPlaybackState({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/sync/playback-state',
      body: body,
      ),
    );
  }
  /// Accept batched offline sync events
  Future<ApiResponse> acceptBatchedSyncEvents({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/sync/events',
      body: body,
      ),
    );
  }
  /// List favorites for the active profile
  Future<ApiResponse> listFavorites() {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/sync/favorites',
      ),
    );
  }
  /// Add or remove a favorite (offline-first sync)
  Future<ApiResponse> setFavorite({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/sync/favorites',
      body: body,
      ),
    );
  }
  /// Get one profile
  Future<ApiResponse> getProfile({required String id}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}',
      ),
    );
  }
  /// Update a profile
  Future<ApiResponse> updateProfile({required String id, required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'PATCH',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}',
      body: body,
      ),
    );
  }
  /// Delete a profile
  Future<ApiResponse> deleteProfile({required String id}) {
    return apiClient.send(
      ApiRequest(
        method: 'DELETE',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}',
      ),
    );
  }
  /// List playback progress/history for a profile
  Future<ApiResponse> listPlaybackHistory() {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/sync/playback-history',
      ),
    );
  }
  /// Set or clear parental PIN
  Future<ApiResponse> setParentalPin({required String id, required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'PUT',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}/pin',
      body: body,
      ),
    );
  }
  /// Verify parental PIN
  Future<ApiResponse> verifyParentalPin({required String id, required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}/verify-pin',
      body: body,
      ),
    );
  }
  /// Update kid/parental content restrictions
  Future<ApiResponse> updateProfileRestrictions({required String id, required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'PATCH',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}/restrictions',
      body: body,
      ),
    );
  }
  /// List watch history for a profile
  Future<ApiResponse> listWatchHistory({required String id}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}/history',
      ),
    );
  }
  /// Append a watch history entry
  Future<ApiResponse> recordWatchHistory({required String id, required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}/history',
      body: body,
      ),
    );
  }
  /// Clear watch history for a profile
  Future<ApiResponse> clearWatchHistory({required String id}) {
    return apiClient.send(
      ApiRequest(
        method: 'DELETE',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}/history',
      ),
    );
  }
  /// Get watch history privacy toggle
  Future<ApiResponse> getWatchHistoryPrivacy({required String id}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}/privacy',
      ),
    );
  }
  /// Update watch history privacy toggle
  Future<ApiResponse> updateWatchHistoryPrivacy({required String id, required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'PATCH',
        path: '/api/v1/profiles/${Uri.encodeComponent(id)}/privacy',
      body: body,
      ),
    );
  }
  /// Get syncable profile settings
  Future<ApiResponse> getProfileSettings() {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/sync/settings',
      ),
    );
  }
  /// Upsert syncable profile settings
  Future<ApiResponse> upsertProfileSettings({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/sync/settings',
      body: body,
      ),
    );
  }
  /// Request a password-reset email
  Future<ApiResponse> requestPasswordReset({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/auth/reset-password',
      body: body,
      requiresAuth: false,
      ),
    );
  }
  /// Confirm password reset with token
  Future<ApiResponse> confirmPasswordReset({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/auth/reset-password/confirm',
      body: body,
      requiresAuth: false,
      ),
    );
  }
  /// List normalized live channels
  Future<ApiResponse> listCatalogChannels({String? group, String? language, String? country, String? cursor, int? limit}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/catalog/channels',
      query: <String, Object?>{
        if (group != null) 'group': group,
        if (language != null) 'language': language,
        if (country != null) 'country': country,
        if (cursor != null) 'cursor': cursor,
        if (limit != null) 'limit': limit,
      },
      ),
    );
  }
  /// List VOD home rows / carousels
  Future<ApiResponse> listCatalogVod({String? type, String? genre, String? sourceId, String? cursor, int? limit}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/catalog/vod',
      query: <String, Object?>{
        if (type != null) 'type': type,
        if (genre != null) 'genre': genre,
        if (sourceId != null) 'sourceId': sourceId,
        if (cursor != null) 'cursor': cursor,
        if (limit != null) 'limit': limit,
      },
      ),
    );
  }
  /// Search catalog by title, channel, or genre
  Future<ApiResponse> searchCatalog({required String q, int? limit}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/catalog/search',
      query: <String, Object?>{
        'q': q,
        if (limit != null) 'limit': limit,
      },
      ),
    );
  }
  /// Content detail
  Future<ApiResponse> getCatalogItem({required String id}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/catalog/items/${Uri.encodeComponent(id)}',
      ),
    );
  }
  /// Pull sync deltas by change_seq cursor
  Future<ApiResponse> getSyncState({int? cursor, int? limit}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/sync/state',
      query: <String, Object?>{
        if (cursor != null) 'cursor': cursor,
        if (limit != null) 'limit': limit,
      },
      ),
    );
  }
  /// Send content to a target TV
  Future<ApiResponse> sendToTv({required String id, required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/devices/${Uri.encodeComponent(id)}/send-to-tv',
      body: body,
      ),
    );
  }
  /// Ingest anonymous QoE telemetry
  Future<ApiResponse> ingestQoeEvents({required Map<String, Object?> body}) {
    return apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/api/v1/diagnostics/qoe',
      body: body,
      ),
    );
  }
  /// Lightweight network latency probe
  Future<ApiResponse> networkDiagnostics() {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/api/v1/diagnostics/network',
      ),
    );
  }
  /// Authenticated WebSocket upgrade (WSS)
  Future<ApiResponse> realtimeHandshake({required String deviceId, String? accessToken}) {
    return apiClient.send(
      ApiRequest(
        method: 'GET',
        path: '/realtime',
      query: <String, Object?>{
        if (accessToken != null) 'access_token': accessToken,
        'deviceId': deviceId,
      },
      ),
    );
  }
}
