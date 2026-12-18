import '../../../../core/network/openapi/openapi_source_models.dart';
import '../../domain/entities/source_kind.dart';
import '../../domain/entities/source_public.dart';
import '../../domain/entities/source_setup_draft.dart';
import '../../domain/entities/source_test_reason.dart';
import '../../domain/entities/source_test_result.dart';

/// Maps OpenAPI source DTOs ↔ domain (TV-024).
abstract final class SourceDtoMapper {
  static SourcePublic? toPublic(SourcePublicDto dto) {
    final kind = SourceKind.tryParse(dto.kind);
    if (kind == null) return null;
    return SourcePublic(
      id: dto.id,
      kind: kind,
      name: dto.name,
      uriRef: dto.uriRef,
      statusReason: dto.statusReason,
    );
  }

  static SourceTestResult? toTestResult(SourceTestResultDto dto) {
    final reason = SourceTestReason.tryParse(dto.reason);
    final source = toPublic(dto.source);
    if (reason == null || source == null) return null;
    return SourceTestResult(
      ok: dto.ok,
      reason: reason,
      message: dto.message,
      source: source,
    );
  }

  static Map<String, Object?> createBody(SourceSetupDraft draft) {
    final body = <String, Object?>{
      'kind': draft.kind.apiValue,
      'name': draft.name,
      'uriRef': draft.uriRef,
    };
    final credentials = _credentialsBody(draft);
    if (credentials != null) {
      body['credentials'] = credentials;
    }
    return body;
  }

  static Map<String, Object?> updateBody(SourceSetupDraft draft) {
    final body = <String, Object?>{
      'name': draft.name,
      'uriRef': draft.uriRef,
    };
    final credentials = _credentialsBody(draft);
    if (credentials != null) {
      body['credentials'] = credentials;
    }
    return body;
  }

  static Map<String, Object?>? _credentialsBody(SourceSetupDraft draft) {
    if (!draft.hasCredentials) return null;
    return <String, Object?>{
      if (draft.username != null && draft.username!.isNotEmpty)
        'username': draft.username,
      if (draft.password != null && draft.password!.isNotEmpty)
        'password': draft.password,
    };
  }
}
