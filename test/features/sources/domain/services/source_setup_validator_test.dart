import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/error/failures.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_kind.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_setup_draft.dart';
import 'package:mi_iptv/features/sources/domain/services/source_setup_validator.dart';

void main() {
  group('SourceSetupValidator', () {
    test('accepts HTTPS M3U draft', () {
      final failure = SourceSetupValidator.validate(
        const SourceSetupDraft(
          kind: SourceKind.m3u,
          name: 'Living room',
          uriRef: 'https://example.com/playlist.m3u',
        ),
      );
      expect(failure, isNull);
    });

    test('rejects empty name', () {
      final failure = SourceSetupValidator.validate(
        const SourceSetupDraft(
          kind: SourceKind.m3u,
          name: '  ',
          uriRef: 'https://example.com/list.m3u',
        ),
      );
      expect(failure?.kind, SourceFailureKind.validation);
      expect(failure?.message, SourceSetupValidator.emptyNameMessage);
    });

    test('rejects non-HTTPS URL', () {
      final failure = SourceSetupValidator.validate(
        const SourceSetupDraft(
          kind: SourceKind.m3u,
          name: 'Bad',
          uriRef: 'http://example.com/list.m3u',
        ),
      );
      expect(failure?.kind, SourceFailureKind.validation);
      expect(failure?.message, SourceSetupValidator.invalidUrlMessage);
    });

    test('requires Xtream username and password', () {
      final failure = SourceSetupValidator.validate(
        const SourceSetupDraft(
          kind: SourceKind.xtream,
          name: 'Xtream box',
          uriRef: 'https://xtream.example.com',
          username: 'user',
        ),
      );
      expect(failure?.message, SourceSetupValidator.xtreamCredentialsMessage);
    });

    test('accepts Xtream with credentials', () {
      final failure = SourceSetupValidator.validate(
        const SourceSetupDraft(
          kind: SourceKind.xtream,
          name: 'Xtream box',
          uriRef: 'https://xtream.example.com',
          username: 'user',
          password: 'secret',
        ),
      );
      expect(failure, isNull);
    });
  });
}
