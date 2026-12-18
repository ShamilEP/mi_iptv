import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/error/failures.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_credentials.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_kind.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_public.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_setup_draft.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_test_reason.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_test_result.dart';
import 'package:mi_iptv/features/sources/domain/repositories/source_credential_store.dart';
import 'package:mi_iptv/features/sources/domain/repositories/sources_repository.dart';
import 'package:mi_iptv/features/sources/domain/services/source_setup_validator.dart';
import 'package:mi_iptv/features/sources/domain/usecases/add_and_test_source.dart';

final class _FakeSources implements SourcesRepository {
  SourcePublic? created;
  SourcePublic? updated;
  String? testedId;
  SourceTestResult? testResult;
  int createCalls = 0;
  int updateCalls = 0;
  int testCalls = 0;

  @override
  Future<SourcePublic> createSource(SourceSetupDraft draft) async {
    createCalls += 1;
    created = SourcePublic(
      id: 'src-1',
      kind: draft.kind,
      name: draft.name,
      uriRef: draft.uriRef,
    );
    return created!;
  }

  @override
  Future<SourcePublic> updateSource({
    required String id,
    required SourceSetupDraft draft,
  }) async {
    updateCalls += 1;
    updated = SourcePublic(
      id: id,
      kind: draft.kind,
      name: draft.name,
      uriRef: draft.uriRef,
    );
    return updated!;
  }

  @override
  Future<SourceTestResult> testSource(String id) async {
    testCalls += 1;
    testedId = id;
    return testResult ??
        SourceTestResult(
          ok: true,
          reason: SourceTestReason.ok,
          message: 'ok',
          source: created ??
              updated ??
              const SourcePublic(
                id: 'src-1',
                kind: SourceKind.m3u,
                name: 'n',
              ),
        );
  }
}

final class _MemoryCredentials implements SourceCredentialStore {
  final Map<String, SourceCredentials> stored = {};

  @override
  Future<void> save(SourceCredentials credentials) async {
    stored[credentials.sourceId] = credentials;
  }

  @override
  Future<SourceCredentials?> read(String sourceId) async => stored[sourceId];

  @override
  Future<void> delete(String sourceId) async {
    stored.remove(sourceId);
  }
}

void main() {
  const draft = SourceSetupDraft(
    kind: SourceKind.m3u,
    name: 'Home',
    uriRef: 'https://example.com/list.m3u',
  );

  test('create then test on first call', () async {
    final sources = _FakeSources();
    final creds = _MemoryCredentials();
    final useCase = AddAndTestSource(
      sources: sources,
      credentialStore: creds,
    );

    final result = await useCase(draft);

    expect(result.ok, isTrue);
    expect(sources.createCalls, 1);
    expect(sources.updateCalls, 0);
    expect(sources.testCalls, 1);
    expect(sources.testedId, 'src-1');
    expect(creds.stored, isEmpty);
  });

  test('update then test when existingSourceId is set', () async {
    final sources = _FakeSources()
      ..testResult = SourceTestResult(
        ok: false,
        reason: SourceTestReason.authFailed,
        message: 'bad auth',
        source: const SourcePublic(
          id: 'src-9',
          kind: SourceKind.xtream,
          name: 'X',
        ),
      );
    final useCase = AddAndTestSource(
      sources: sources,
      credentialStore: _MemoryCredentials(),
    );

    final result = await useCase(
      const SourceSetupDraft(
        kind: SourceKind.xtream,
        name: 'X',
        uriRef: 'https://xtream.example.com',
        username: 'u',
        password: 'p',
      ),
      existingSourceId: 'src-9',
    );

    expect(result.ok, isFalse);
    expect(result.reason, SourceTestReason.authFailed);
    expect(sources.createCalls, 0);
    expect(sources.updateCalls, 1);
    expect(sources.testCalls, 1);
  });

  test('stores credentials after create', () async {
    final sources = _FakeSources();
    final creds = _MemoryCredentials();
    final useCase = AddAndTestSource(
      sources: sources,
      credentialStore: creds,
    );

    await useCase(
      const SourceSetupDraft(
        kind: SourceKind.xtream,
        name: 'X',
        uriRef: 'https://xtream.example.com',
        username: 'u',
        password: 'p',
      ),
    );

    expect(creds.stored['src-1']?.username, 'u');
    expect(creds.stored['src-1']?.password, 'p');
  });

  test('throws validation failure before network', () async {
    final sources = _FakeSources();
    final useCase = AddAndTestSource(
      sources: sources,
      credentialStore: _MemoryCredentials(),
    );

    await expectLater(
      () => useCase(
        const SourceSetupDraft(
          kind: SourceKind.m3u,
          name: '',
          uriRef: 'https://example.com/a.m3u',
        ),
      ),
      throwsA(
        isA<SourceFailure>().having(
          (f) => f.message,
          'message',
          SourceSetupValidator.emptyNameMessage,
        ),
      ),
    );
    expect(sources.createCalls, 0);
  });
}
