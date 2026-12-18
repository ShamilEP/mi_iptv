import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/error/failures.dart';
import 'package:mi_iptv/features/auth/domain/entities/session_tokens.dart';
import 'package:mi_iptv/features/auth/domain/repositories/auth_repository.dart';
import 'package:mi_iptv/features/auth/domain/repositories/session_token_store.dart';
import 'package:mi_iptv/features/auth/domain/usecases/login_account.dart';
import 'package:mi_iptv/features/auth/domain/usecases/register_account.dart';

final class _MemoryAuthRepository implements AuthRepository {
  _MemoryAuthRepository({this.registerFailure, this.loginFailure});

  AuthFailure? registerFailure;
  AuthFailure? loginFailure;
  int registerCalls = 0;
  int loginCalls = 0;

  @override
  Future<SessionTokens> register({
    required String email,
    required String password,
  }) async {
    registerCalls += 1;
    final failure = registerFailure;
    if (failure != null) throw failure;
    return const SessionTokens(accessToken: 'a', refreshToken: 'r');
  }

  @override
  Future<SessionTokens> login({
    required String email,
    required String password,
  }) async {
    loginCalls += 1;
    final failure = loginFailure;
    if (failure != null) throw failure;
    return const SessionTokens(accessToken: 'a2', refreshToken: 'r2');
  }
}

final class _MemorySessionStore implements SessionTokenStore {
  SessionTokens? saved;

  @override
  Future<void> save(SessionTokens tokens) async => saved = tokens;

  @override
  Future<SessionTokens?> read() async => saved;

  @override
  Future<void> clear() async => saved = null;
}

void main() {
  test('RegisterAccount validates before calling repository', () async {
    final auth = _MemoryAuthRepository();
    final store = _MemorySessionStore();
    final useCase = RegisterAccount(auth: auth, sessionTokenStore: store);

    await expectLater(
      () => useCase(email: 'bad', password: 'Secret1!'),
      throwsA(isA<AuthFailure>()),
    );
    expect(auth.registerCalls, 0);
    expect(store.saved, isNull);
  });

  test('RegisterAccount persists tokens on success', () async {
    final auth = _MemoryAuthRepository();
    final store = _MemorySessionStore();
    final useCase = RegisterAccount(auth: auth, sessionTokenStore: store);

    final tokens = await useCase(
      email: 'user@example.com',
      password: 'Secret1!',
    );
    expect(tokens.accessToken, 'a');
    expect(store.saved?.accessToken, 'a');
    expect(auth.registerCalls, 1);
  });

  test('RegisterAccount surfaces email conflict without saving', () async {
    final auth = _MemoryAuthRepository(
      registerFailure: const AuthFailure(
        'conflict',
        AuthFailureKind.emailConflict,
      ),
    );
    final store = _MemorySessionStore();
    final useCase = RegisterAccount(auth: auth, sessionTokenStore: store);

    await expectLater(
      () => useCase(email: 'user@example.com', password: 'Secret1!'),
      throwsA(
        isA<AuthFailure>().having(
          (f) => f.kind,
          'kind',
          AuthFailureKind.emailConflict,
        ),
      ),
    );
    expect(store.saved, isNull);
  });

  test('LoginAccount persists tokens on success', () async {
    final auth = _MemoryAuthRepository();
    final store = _MemorySessionStore();
    final useCase = LoginAccount(auth: auth, sessionTokenStore: store);

    final tokens = await useCase(
      email: 'user@example.com',
      password: 'Secret1!',
    );
    expect(tokens.refreshToken, 'r2');
    expect(store.saved?.refreshToken, 'r2');
    expect(auth.loginCalls, 1);
  });
}
