import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/api_client.dart';
import 'package:mi_iptv/core/network/memory_api_client.dart';
import 'package:mi_iptv/core/network/openapi/mi_iptv_api_client.dart';
import 'package:mi_iptv/features/devices/data/repositories/api_devices_repository.dart';

Map<String, Object?> _device({
  required String id,
  required String type,
  required String status,
  String? name,
}) {
  return {
    'id': id,
    'deviceType': type,
    'platform': type == 'tv' ? 'android_tv' : 'android',
    'name': name,
    'model': null,
    'appVersion': null,
    'osVersion': null,
    'pushTokenConfigured': false,
    'pairedAt': '2026-01-01T00:00:00Z',
    'lastSeenAt': null,
    'connectionStatus': status,
  };
}

void main() {
  test('listLinkedTvs filters TVs and maps online/offline', () async {
    final transport = MemoryApiClient()
      ..enqueue(
        ApiResponse(
          statusCode: 200,
          body: {
            'items': [
              _device(
                id: 'tv-1',
                type: 'tv',
                status: 'online',
                name: 'Living room',
              ),
              _device(id: 'phone-1', type: 'companion', status: 'online'),
              _device(id: 'tv-2', type: 'tv', status: 'offline', name: 'Bedroom'),
            ],
          },
        ),
      );
    final repo = ApiDevicesRepository(MiIptvApiClient(transport));

    final tvs = await repo.listLinkedTvs();

    expect(tvs, hasLength(2));
    expect(tvs.first.name, 'Living room');
    expect(tvs.first.online, isTrue);
    expect(tvs.last.online, isFalse);
    expect(transport.requests.single.method, 'GET');
    expect(transport.requests.single.path, '/api/v1/devices');
  });

  test('renameLinkedTv PATCHes name', () async {
    final transport = MemoryApiClient()
      ..enqueue(
        ApiResponse(
          statusCode: 200,
          body: _device(
            id: 'tv-1',
            type: 'tv',
            status: 'online',
            name: 'Den',
          ),
        ),
      );
    final repo = ApiDevicesRepository(MiIptvApiClient(transport));

    final tv = await repo.renameLinkedTv(id: 'tv-1', name: 'Den');

    expect(tv.name, 'Den');
    expect(transport.requests.single.method, 'PATCH');
    expect(transport.requests.single.path, '/api/v1/devices/tv-1');
    expect(
      (transport.requests.single.body as Map<String, Object?>)['name'],
      'Den',
    );
  });
}
