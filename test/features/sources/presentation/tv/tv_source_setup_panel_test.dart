import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/theme/theme.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_credentials.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_kind.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_public.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_setup_draft.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_test_reason.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_test_result.dart';
import 'package:mi_iptv/features/sources/domain/repositories/source_credential_store.dart';
import 'package:mi_iptv/features/sources/domain/repositories/sources_repository.dart';
import 'package:mi_iptv/features/sources/domain/usecases/add_and_test_source.dart';
import 'package:mi_iptv/features/sources/presentation/tv/tv_source_setup_copy.dart';
import 'package:mi_iptv/features/sources/presentation/tv/tv_source_setup_panel.dart';

final class _ScriptedSources implements SourcesRepository {
  _ScriptedSources({this.testOk = true, this.testReason = SourceTestReason.ok});

  final bool testOk;
  final SourceTestReason testReason;
  int createCalls = 0;
  int testCalls = 0;
  SourceSetupDraft? lastDraft;

  @override
  Future<SourcePublic> createSource(SourceSetupDraft draft) async {
    createCalls += 1;
    lastDraft = draft;
    return SourcePublic(
      id: 'src-1',
      kind: draft.kind,
      name: draft.name,
      uriRef: draft.uriRef,
    );
  }

  @override
  Future<SourcePublic> updateSource({
    required String id,
    required SourceSetupDraft draft,
  }) async {
    lastDraft = draft;
    return SourcePublic(
      id: id,
      kind: draft.kind,
      name: draft.name,
      uriRef: draft.uriRef,
    );
  }

  @override
  Future<SourceTestResult> testSource(String id) async {
    testCalls += 1;
    return SourceTestResult(
      ok: testOk,
      reason: testReason,
      message: testOk ? 'ok' : 'Source unreachable',
      source: SourcePublic(
        id: id,
        kind: lastDraft?.kind ?? SourceKind.m3u,
        name: lastDraft?.name ?? 'n',
        uriRef: lastDraft?.uriRef,
      ),
    );
  }
}

final class _NoopCredentials implements SourceCredentialStore {
  @override
  Future<void> save(SourceCredentials credentials) async {}

  @override
  Future<SourceCredentials?> read(String sourceId) async => null;

  @override
  Future<void> delete(String sourceId) async {}
}

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required AddAndTestSource useCase,
    required VoidCallback onSuccess,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.tvDark(),
        home: Scaffold(
          body: TvSourceSetupPanel(
            addAndTestSource: useCase,
            onSuccess: onSuccess,
          ),
        ),
      ),
    );
  }

  testWidgets('success advances via onSuccess', (tester) async {
    final sources = _ScriptedSources();
    final useCase = AddAndTestSource(
      sources: sources,
      credentialStore: _NoopCredentials(),
    );
    var success = false;

    await pump(tester, useCase: useCase, onSuccess: () => success = true);

    final fields = find.byType(TextField);
    await tester.enterText(fields, 'Home');
    await tester.pump();
    await tester.tap(find.text(TvSourceSetupCopy.editUrlLabel));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'https://example.com/a.m3u');
    await tester.pump();

    await tester.tap(find.text(TvSourceSetupCopy.validateLabel));
    await tester.pumpAndSettle();

    expect(success, isTrue);
    expect(sources.createCalls, 1);
    expect(sources.testCalls, 1);
  });

  testWidgets('failure keeps input and shows reason', (tester) async {
    final sources = _ScriptedSources(
      testOk: false,
      testReason: SourceTestReason.unreachable,
    );
    final useCase = AddAndTestSource(
      sources: sources,
      credentialStore: _NoopCredentials(),
    );
    var success = false;

    await pump(tester, useCase: useCase, onSuccess: () => success = true);

    await tester.enterText(find.byType(TextField), 'Home');
    await tester.pump();
    await tester.tap(find.text(TvSourceSetupCopy.editUrlLabel));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'https://example.com/bad.m3u',
    );
    await tester.pump();

    await tester.tap(find.text(TvSourceSetupCopy.validateLabel));
    await tester.pumpAndSettle();

    expect(success, isFalse);
    expect(find.text('Source unreachable'), findsOneWidget);
    expect(find.text(TvSourceSetupCopy.validateLabel), findsOneWidget);

    await tester.tap(find.text(TvSourceSetupCopy.editUrlLabel));
    await tester.pumpAndSettle();
    final urlField = tester.widget<TextField>(find.byType(TextField));
    expect(urlField.controller?.text, 'https://example.com/bad.m3u');
  });

  testWidgets('Xtream shows credential field actions', (tester) async {
    final useCase = AddAndTestSource(
      sources: _ScriptedSources(),
      credentialStore: _NoopCredentials(),
    );
    await pump(tester, useCase: useCase, onSuccess: () {});

    await tester.tap(find.text(TvSourceSetupCopy.xtreamLabel));
    await tester.pumpAndSettle();

    expect(find.text(TvSourceSetupCopy.editUsernameLabel), findsOneWidget);
    expect(find.text(TvSourceSetupCopy.editPasswordLabel), findsOneWidget);
  });
}
