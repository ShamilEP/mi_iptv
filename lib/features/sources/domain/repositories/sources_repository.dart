import '../entities/source_public.dart';
import '../entities/source_setup_draft.dart';
import '../entities/source_test_result.dart';

/// Account IPTV source registry (TV-024 / BE-040 / BE-043).
abstract interface class SourcesRepository {
  /// `POST /api/v1/sources` — credentials go to the server only.
  Future<SourcePublic> createSource(SourceSetupDraft draft);

  /// `PATCH /api/v1/sources/{id}` — edit URI / credentials before re-test.
  Future<SourcePublic> updateSource({
    required String id,
    required SourceSetupDraft draft,
  });

  /// `POST /api/v1/sources/{id}/test` — classified ok / failure (incl. 422).
  Future<SourceTestResult> testSource(String id);
}
