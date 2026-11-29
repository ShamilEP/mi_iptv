import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/api_client.dart';
import 'package:mi_iptv/core/network/memory_api_client.dart';
import 'package:mi_iptv/core/network/openapi/mi_iptv_api_client.dart';
import 'package:mi_iptv/features/sync/data/gateways/api_sync_remote_gateway.dart';
import 'package:mi_iptv/features/sync/domain/entities/sync_push_result.dart';

void main() {
  test('pushBatchedEvents parses results and conflict', () async {
    final transport = MemoryApiClient();
    transport.enqueue(
      const ApiResponse(
        statusCode: 200,
        body: {
          'status': 'OK',
          'results': [
            {
              'entity': 'favorite',
              'clientEventId': '00000000-0000-4000-8000-000000000001',
              'accepted': true,
              'currentVersion': 2,
              'serverTimestamp': '2026-11-28T12:00:00Z',
              'resolvedBy': 'accepted',
              'changeSeq': 7,
              'conflict': null,
            },
          ],
        },
      ),
    );
    final gateway = ApiSyncRemoteGateway(MiIptvApiClient(transport));

    final results = await gateway.pushBatchedEvents([
      {
        'entity': 'favorite',
        'clientEventId': '00000000-0000-4000-8000-000000000001',
        'itemId': 'vod-1',
        'action': 'add',
        'syncVersion': 1,
      },
    ]);

    expect(results, hasLength(1));
    expect(results.single.accepted, isTrue);
    expect(results.single.changeSeq, 7);
    expect(transport.requests.single.path, '/api/v1/sync/events');
  });

  test('pullState maps 409 to SyncFullResyncRequiredException', () async {
    final transport = MemoryApiClient();
    transport.enqueue(
      const ApiResponse(
        statusCode: 409,
        body: {
          'code': 'SYNC_FULL_RESYNC_REQUIRED',
          'tombstoneFloor': 42,
        },
      ),
    );
    final gateway = ApiSyncRemoteGateway(MiIptvApiClient(transport));

    await expectLater(
      gateway.pullState(cursor: 1),
      throwsA(
        isA<SyncFullResyncRequiredException>().having(
          (e) => e.tombstoneFloor,
          'tombstoneFloor',
          42,
        ),
      ),
    );
  });
}
