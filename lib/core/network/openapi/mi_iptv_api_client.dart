import '../api_client.dart';
import '../authenticating_api_client.dart';
import '../api_exception.dart';
import 'generated/mi_iptv_api_operations.dart';
import 'openapi_auth_models.dart';
import 'openapi_device_models.dart';
import 'openapi_profile_models.dart';
import 'openapi_source_models.dart';

/// Typed Mi IPTV API facade over OpenAPI MVP v1.0.0 (CMP-004 / TV-006).
///
/// Transport is [apiClient] (usually [AuthenticatingApiClient] → [HttpApiClient]).
final class MiIptvApiClient extends MiIptvApiOperations {
  MiIptvApiClient(this.apiClient);

  @override
  final ApiClient apiClient;

  Future<Map<String, Object?>> getHealthJson() async {
    return _requireJsonObject(await getHealth());
  }

  /// `GET /api/v1/devices` → parsed [DevicePublicDto] items (CMP-022).
  Future<List<DevicePublicDto>> listDevicePublics() async {
    final json = _requireSuccessJson(await listDevices());
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw ApiException(
        message: 'Expected devices.items array',
        statusCode: 200,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    final out = <DevicePublicDto>[];
    for (final item in rawItems) {
      final dto = DevicePublicDto.tryParse(item);
      if (dto != null) out.add(dto);
    }
    return out;
  }

  /// `PATCH /api/v1/devices/{id}` rename (CMP-022 human-approved contract).
  Future<DevicePublicDto> updateDevicePublic({
    required String id,
    required String name,
  }) async {
    final json = _requireSuccessJson(
      await updateDevice(id: id, body: <String, Object?>{'name': name}),
    );
    final dto = DevicePublicDto.tryParse(json);
    if (dto == null) {
      throw ApiException(
        message: 'Expected DevicePublic body',
        statusCode: 200,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    return dto;
  }

  /// `POST /api/v1/devices/{senderId}/send-to-tv` (CMP-043 / BE-080).
  Future<SendToTvResponseDto> sendContentToTv({
    required String senderDeviceId,
    required String targetDeviceId,
    required String contentId,
    required String sourceId,
    int? startPositionSec,
  }) async {
    final body = <String, Object?>{
      'targetDeviceId': targetDeviceId,
      'contentId': contentId,
      'sourceId': sourceId,
      'action': 'play',
      'startPositionSec': ?startPositionSec,
    };
    final json = _requireSuccessJson(
      await sendToTv(id: senderDeviceId, body: body),
    );
    final dto = SendToTvResponseDto.tryParse(json);
    if (dto == null) {
      throw ApiException(
        message: 'Expected SendToTvResponse body',
        statusCode: 202,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    return dto;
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

  /// `GET /api/v1/profiles` → [ProfilePublicDto] items (TV-023 / BE-035).
  Future<List<ProfilePublicDto>> listProfilePublics() async {
    final json = _requireSuccessJson(await listProfiles());
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw ApiException(
        message: 'Expected profiles.items array',
        statusCode: 200,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    final out = <ProfilePublicDto>[];
    for (final item in rawItems) {
      final dto = ProfilePublicDto.tryParse(item);
      if (dto != null) out.add(dto);
    }
    return out;
  }

  /// `POST /api/v1/profiles` → [ProfilePublicDto] (TV-023 / BE-035).
  Future<ProfilePublicDto> createProfilePublic(Map<String, Object?> body) async {
    final json = _requireSuccessJson(await createProfile(body: body));
    final dto = ProfilePublicDto.tryParse(json);
    if (dto == null) {
      throw ApiException(
        message: 'Expected ProfilePublic body',
        statusCode: 201,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    return dto;
  }

  /// `PATCH /api/v1/profiles/{id}` → [ProfilePublicDto] (TV-023 / BE-035).
  Future<ProfilePublicDto> updateProfilePublic({
    required String id,
    required Map<String, Object?> body,
  }) async {
    final json = _requireSuccessJson(
      await updateProfile(id: id, body: body),
    );
    final dto = ProfilePublicDto.tryParse(json);
    if (dto == null) {
      throw ApiException(
        message: 'Expected ProfilePublic body',
        statusCode: 200,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    return dto;
  }

  /// `POST /api/v1/sources` → [SourcePublicDto] (TV-024).
  Future<SourcePublicDto> createSourcePublic(Map<String, Object?> body) async {
    final json = _requireSuccessJson(await createSource(body: body));
    final dto = SourcePublicDto.tryParse(json);
    if (dto == null) {
      throw ApiException(
        message: 'Expected SourcePublic body',
        statusCode: 200,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    return dto;
  }

  /// `PATCH /api/v1/sources/{id}` → [SourcePublicDto] (TV-024).
  Future<SourcePublicDto> updateSourcePublic({
    required String id,
    required Map<String, Object?> body,
  }) async {
    final json = _requireSuccessJson(await updateSource(id: id, body: body));
    final dto = SourcePublicDto.tryParse(json);
    if (dto == null) {
      throw ApiException(
        message: 'Expected SourcePublic body',
        statusCode: 200,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    return dto;
  }

  /// `POST /api/v1/sources/{id}/test` — accepts 200 (ok) or 422 (classified).
  Future<SourceTestResultDto> testSourceResult({required String id}) async {
    final response = await testSource(id: id);
    if (response.statusCode != 200 && response.statusCode != 422) {
      throw apiExceptionFromResponse(response);
    }
    final dto = SourceTestResultDto.tryParse(_requireJsonObject(response));
    if (dto == null) {
      throw ApiException(
        message: 'Expected SourceTestResult body',
        statusCode: response.statusCode,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    return dto;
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
