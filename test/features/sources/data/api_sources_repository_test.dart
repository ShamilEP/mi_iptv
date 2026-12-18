import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/api_client.dart';
import 'package:mi_iptv/core/network/memory_api_client.dart';
import 'package:mi_iptv/core/network/openapi/mi_iptv_api_client.dart';
import 'package:mi_iptv/features/sources/data/repositories/api_sources_repository.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_kind.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_setup_draft.dart';
import 'package:mi_iptv/features/sources/domain/entities/source_test_reason.dart';

Map<String, Object?> _sourcePublic({
  required String id,
  String kind = 'm3u',
  String name = 'Home',
  String? uriRef = 'https://example.com/list.m3u',
}) {
  return {
    'id': id,
    'kind': kind,
    'name': name,
    'uriRef': uriRef,
    'priority': 0,
    'enabled': true,
    'status': 'unknown',
    'statusReason': null,
    'syncVersion': 1,
    'credentialsConfigured': false,
    'username': null,
    'password': null,
    'token': null,
  };
}

void main() {
  test('createSource POSTs body and maps SourcePublic', () async {
    final transport = MemoryApiClient()
      ..enqueue(
        ApiResponse(
          statusCode: 201,
          body: _sourcePublic(id: 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'),
        ),
      );
    final repo = ApiSourcesRepository(MiIptvApiClient(transport));

    final source = await repo.createSource(
      const SourceSetupDraft(
        kind: SourceKind.m3u,
        name: 'Home',
        uriRef: 'https://example.com/list.m3u',
      ),
    );

    expect(source.id, 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee');
    expect(source.kind, SourceKind.m3u);
    expect(transport.requests.single.method, 'POST');
    expect(transport.requests.single.path, '/api/v1/sources');
    expect(
      transport.requests.single.body,
      {
        'kind': 'm3u',
        'name': 'Home',
        'uriRef': 'https://example.com/list.m3u',
      },
    );
  });

  test('testSource accepts 422 classified failure', () async {
    final source = _sourcePublic(id: 'src-1', kind: 'xtream', name: 'X');
    final transport = MemoryApiClient()
      ..enqueue(
        ApiResponse(
          statusCode: 422,
          body: {
            'ok': false,
            'reason': 'auth_failed',
            'message': 'Xtream login rejected',
            'source': source,
          },
        ),
      );
    final repo = ApiSourcesRepository(MiIptvApiClient(transport));

    final result = await repo.testSource('src-1');

    expect(result.ok, isFalse);
    expect(result.reason, SourceTestReason.authFailed);
    expect(result.message, 'Xtream login rejected');
    expect(transport.requests.single.path, '/api/v1/sources/src-1/test');
  });

  test('createSource includes Xtream credentials', () async {
    final transport = MemoryApiClient()
      ..enqueue(
        ApiResponse(
          statusCode: 201,
          body: _sourcePublic(id: 'src-2', kind: 'xtream', name: 'X'),
        ),
      );
    final repo = ApiSourcesRepository(MiIptvApiClient(transport));

    await repo.createSource(
      const SourceSetupDraft(
        kind: SourceKind.xtream,
        name: 'X',
        uriRef: 'https://xtream.example.com',
        username: 'u',
        password: 'p',
      ),
    );

    expect(
      transport.requests.single.body,
      {
        'kind': 'xtream',
        'name': 'X',
        'uriRef': 'https://xtream.example.com',
        'credentials': {'username': 'u', 'password': 'p'},
      },
    );
  });
}
