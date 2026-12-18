import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/error/failures.dart';
import 'package:mi_iptv/core/network/api_client.dart';
import 'package:mi_iptv/core/network/api_exception.dart';
import 'package:mi_iptv/core/network/memory_api_client.dart';
import 'package:mi_iptv/core/network/openapi/mi_iptv_api_client.dart';
import 'package:mi_iptv/features/auth/data/repositories/api_auth_repository.dart';
import 'package:mi_iptv/features/devices/domain/repositories/self_device_id_store.dart';

final class _FixedDeviceIdStore implements SelfDeviceIdStore {
  const _FixedDeviceIdStore(this.id);
  final String id;

  @override
  Future<String> readOrCreate() async => id;
}

void main() {
  const deviceId = '11111111-1111-4111-8111-111111111111';

  ApiAuthRepository repo(MemoryApiClient transport) {
    return ApiAuthRepository(
      api: MiIptvApiClient(transport),
      selfDeviceIdStore: const _FixedDeviceIdStore(deviceId),
    );
  }

  test('register maps 201 session tokens', () async {
    final transport = MemoryApiClient(
      onSend: (request) async {
        expect(request.path, contains('/auth/register'));
        expect(request.requiresAuth, isFalse);
        return const ApiResponse(
          statusCode: 201,
          body: {
            'accountId': 'acc-1',
            'accessToken': 'access',
            'refreshToken': 'refresh',
            'expiresIn': 3600,
          },
        );
      },
    );

    final tokens = await repo(transport).register(
      email: 'a@b.co',
      password: 'Secret1!',
    );
    expect(tokens.accessToken, 'access');
    expect(tokens.refreshToken, 'refresh');
  });

  test('register maps 409 AUTH_EMAIL_CONFLICT', () async {
    final transport = MemoryApiClient(
      onSend: (_) async => const ApiResponse(
        statusCode: 409,
        body: {
          'error': 'Conflict',
          'code': 'AUTH_EMAIL_CONFLICT',
        },
      ),
    );

    expect(
      () => repo(transport).register(email: 'a@b.co', password: 'Secret1!'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.kind,
          'kind',
          AuthFailureKind.emailConflict,
        ),
      ),
    );
  });

  test('login maps 401 AUTH_INVALID', () async {
    final transport = MemoryApiClient(
      onSend: (_) async => const ApiResponse(
        statusCode: 401,
        body: {
          'error': 'Unauthorized',
          'code': 'AUTH_INVALID',
        },
      ),
    );

    expect(
      () => repo(transport).login(email: 'a@b.co', password: 'Secret1!'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.kind,
          'kind',
          AuthFailureKind.invalidCredentials,
        ),
      ),
    );
  });

  test('login maps network-class ApiException', () async {
    final transport = MemoryApiClient(
      onSend: (_) async {
        throw const ApiException(
          message: 'boom',
          statusCode: 503,
          code: 'UNAVAILABLE',
        );
      },
    );

    expect(
      () => repo(transport).login(email: 'a@b.co', password: 'Secret1!'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.kind,
          'kind',
          AuthFailureKind.network,
        ),
      ),
    );
  });
}
