import '../../../../core/error/failures.dart';
import '../entities/source_credentials.dart';
import '../entities/source_setup_draft.dart';
import '../entities/source_test_result.dart';
import '../repositories/source_credential_store.dart';
import '../repositories/sources_repository.dart';
import '../services/source_setup_validator.dart';

/// Creates or updates a source, then runs `POST /sources/{id}/test` (TV-024).
///
/// Classified test failures return [SourceTestResult] with `ok: false` (input
/// stays in the UI). Transport / create errors throw [SourceFailure].
final class AddAndTestSource {
  const AddAndTestSource({
    required SourcesRepository sources,
    required SourceCredentialStore credentialStore,
  })  : _sources = sources,
        _credentialStore = credentialStore;

  final SourcesRepository _sources;
  final SourceCredentialStore _credentialStore;

  /// When [existingSourceId] is set, PATCHes then re-tests instead of creating.
  Future<SourceTestResult> call(
    SourceSetupDraft draft, {
    String? existingSourceId,
  }) async {
    final failure = SourceSetupValidator.validate(draft);
    if (failure != null) throw failure;

    final normalized = SourceSetupDraft(
      kind: draft.kind,
      name: draft.name.trim(),
      uriRef: draft.uriRef.trim(),
      username: draft.username?.trim(),
      password: draft.password,
    );

    final source = existingSourceId == null || existingSourceId.isEmpty
        ? await _sources.createSource(normalized)
        : await _sources.updateSource(
            id: existingSourceId,
            draft: normalized,
          );

    if (normalized.hasCredentials) {
      await _credentialStore.save(
        SourceCredentials(
          sourceId: source.id,
          username: normalized.username,
          password: normalized.password,
        ),
      );
    }

    return _sources.testSource(source.id);
  }
}
