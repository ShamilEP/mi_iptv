import '../../../../core/error/failures.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/openapi/mi_iptv_api_client.dart';
import '../../domain/entities/source_public.dart';
import '../../domain/entities/source_setup_draft.dart';
import '../../domain/entities/source_test_result.dart';
import '../../domain/repositories/sources_repository.dart';
import '../models/source_dto_mapper.dart';

/// OpenAPI-backed [SourcesRepository] (TV-024 / BE-040 / BE-043).
final class ApiSourcesRepository implements SourcesRepository {
  ApiSourcesRepository(this._api);

  final MiIptvApiClient _api;

  @override
  Future<SourcePublic> createSource(SourceSetupDraft draft) async {
    try {
      final dto = await _api.createSourcePublic(
        SourceDtoMapper.createBody(draft),
      );
      final source = SourceDtoMapper.toPublic(dto);
      if (source == null) {
        throw const SourceFailure(
          'Unexpected source response from server.',
          SourceFailureKind.unknown,
        );
      }
      return source;
    } on SourceFailure {
      rethrow;
    } on ApiException catch (e) {
      throw _map(e);
    } on Object {
      throw const SourceFailure(
        'Could not reach the server. Try again.',
        SourceFailureKind.network,
      );
    }
  }

  @override
  Future<SourcePublic> updateSource({
    required String id,
    required SourceSetupDraft draft,
  }) async {
    try {
      final dto = await _api.updateSourcePublic(
        id: id,
        body: SourceDtoMapper.updateBody(draft),
      );
      final source = SourceDtoMapper.toPublic(dto);
      if (source == null) {
        throw const SourceFailure(
          'Unexpected source response from server.',
          SourceFailureKind.unknown,
        );
      }
      return source;
    } on SourceFailure {
      rethrow;
    } on ApiException catch (e) {
      throw _map(e);
    } on Object {
      throw const SourceFailure(
        'Could not reach the server. Try again.',
        SourceFailureKind.network,
      );
    }
  }

  @override
  Future<SourceTestResult> testSource(String id) async {
    try {
      final dto = await _api.testSourceResult(id: id);
      final result = SourceDtoMapper.toTestResult(dto);
      if (result == null) {
        throw const SourceFailure(
          'Unexpected test response from server.',
          SourceFailureKind.unknown,
        );
      }
      return result;
    } on SourceFailure {
      rethrow;
    } on ApiException catch (e) {
      throw _map(e);
    } on Object {
      throw const SourceFailure(
        'Could not reach the server. Try again.',
        SourceFailureKind.network,
      );
    }
  }

  SourceFailure _map(ApiException e) {
    if (e.statusCode == 400) {
      return SourceFailure(
        e.message.isNotEmpty
            ? e.message
            : 'Check the source details and try again.',
        SourceFailureKind.validation,
      );
    }
    if (e.statusCode == 0 || e.statusCode >= 500) {
      return const SourceFailure(
        'Could not reach the server. Try again.',
        SourceFailureKind.network,
      );
    }
    return SourceFailure(
      e.message.isNotEmpty ? e.message : 'Source operation failed',
      SourceFailureKind.unknown,
    );
  }
}
