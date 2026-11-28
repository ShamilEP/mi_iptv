import '../api_client.dart';
import '../authenticating_api_client.dart';
import '../api_exception.dart';
import 'generated/mi_iptv_api_operations.dart';
import 'openapi_auth_models.dart';

/// Typed Mi IPTV API facade over OpenAPI MVP v1.0.0 (CMP-004).
///
/// Transport is [apiClient] (usually [AuthenticatingApiClient] → [HttpApiClient]).
final class MiIptvApiClient extends MiIptvApiOperations {
  MiIptvApiClient(this.apiClient);

  @override
  final ApiClient apiClient;

  Future<Map<String, Object?>> getHealthJson() async {
    return _requireJsonObject(await getHealth());
  }

  Future<AuthSessionResponse> registerAccount(RegisterRequest request) async {
    final response = await register(body: request.toJson());
    return AuthSessionResponse.fromJson(_requireSuccessJson(response));
  }

  Future<AuthSessionResponse> loginAccount(LoginRequest request) async {
    final response = await login(body: request.toJson());
    return AuthSessionResponse.fromJson(_requireSuccessJson(response));
  }

  Future<AuthSessionResponse> refreshSession(RefreshRequest request) async {
    final response = await refresh(body: request.toJson());
    return AuthSessionResponse.fromJson(_requireSuccessJson(response));
  }

  Future<void> logoutSession([LogoutRequest? request]) async {
    final response = await logout(body: request?.toJson());
    _ensureSuccess(response);
  }

  Future<void> sendPasswordResetRequest(PasswordResetRequest request) async {
    final response = await requestPasswordReset(body: request.toJson());
    _ensureSuccess(response);
  }

  Future<void> sendPasswordResetConfirm(
    PasswordResetConfirmRequest request,
  ) async {
    final response = await confirmPasswordReset(body: request.toJson());
    _ensureSuccess(response);
  }

  Map<String, Object?> _requireSuccessJson(ApiResponse response) {
    _ensureSuccess(response);
    return _requireJsonObject(response);
  }

  Map<String, Object?> _requireJsonObject(ApiResponse response) {
    final body = response.body;
    if (body is Map<String, Object?>) return body;
    if (body is Map) {
      return body.map((key, value) => MapEntry('$key', value));
    }
    throw ApiException(
      message: 'Expected JSON object response',
      statusCode: response.statusCode,
      code: 'CLIENT_INVALID_BODY',
    );
  }

  void _ensureSuccess(ApiResponse response) {
    if (response.isSuccess) return;
    throw apiExceptionFromResponse(response);
  }
}
