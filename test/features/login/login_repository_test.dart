import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:olimp_2_interview/features/auth/data/secure_token_storage.dart';
import 'package:olimp_2_interview/features/login/data/i_login_repository.dart';
import 'package:olimp_2_interview/features/login/data/login_repository.dart';
import 'package:olimp_2_interview/features/login/data/login_service.dart';

import '../../fakes/fake_http_adapter.dart';

void main() {
  const storage = SecureTokenStorage();
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  LoginRepository repositoryWithClient(
    Dio client, {
    SecureTokenStorage tokenStorage = storage,
  }) {
    final repository = LoginRepository(LoginService(client), tokenStorage);
    addTearDown(client.close);
    addTearDown(repository.dispose);
    return repository;
  }

  Future<void> signIn(ILoginRepository repository) =>
      repository.signIn(username: 'test-user', password: ' sample ');

  test('Posts JSON credentials and keeps the issued token pair', () async {
    final repository = repositoryWithClient(
      fakeDio((request) async {
        expect(request.method, 'POST');
        expect(request.uri.toString(), 'https://dummyjson.com/auth/login');
        expect(request.headers['content-type'], startsWith('application/json'));
        expect(request.headers['authorization'], isNull);
        final body = request.data as Map<String, dynamic>;
        expect(body['username'], 'test-user');
        expect(body['password'], ' sample ');
        return jsonResponse(
          '{"accessToken":"access-fixture","refreshToken":"refresh-fixture"}',
          200,
        );
      }),
    );

    await signIn(repository);
    final saved = await storage.read();
    expect(saved?.accessToken, 'access-fixture');
    expect(saved?.refreshToken, 'refresh-fixture');
    final records = await const FlutterSecureStorage().readAll();
    expect(records, hasLength(1));
    expect(jsonDecode(records.values.single), {
      'accessToken': 'access-fixture',
      'refreshToken': 'refresh-fixture',
    });
  });

  for (final status in [400, 401]) {
    test('Treats HTTP $status as invalid credentials', () async {
      final repository = repositoryWithClient(
        fakeDio((_) async => jsonResponse('{}', status)),
      );
      await expectLater(
        signIn(repository),
        throwsA(LoginException.invalidCredentials),
      );
      expect(await repository.hasStoredSession(), isFalse);
    });
  }

  test('Reports connection failures', () async {
    final repository = repositoryWithClient(
      fakeDio(
        (request) async => throw DioException.connectionError(
          requestOptions: request,
          reason: 'offline',
        ),
      ),
    );
    await expectLater(signIn(repository), throwsA(LoginException.network));
  });

  test(
    'Rejects server errors and success responses without a valid pair',
    () async {
      for (final response in [
        jsonResponse('{}', 503),
        jsonResponse('not-json', 200),
        jsonResponse('null', 200),
        jsonResponse('[]', 200),
        jsonResponse('{"accessToken":"access-fixture"}', 200),
        jsonResponse(
          '{"accessToken":"","refreshToken":"refresh-fixture"}',
          200,
        ),
      ]) {
        final repository = repositoryWithClient(fakeDio((_) async => response));
        await expectLater(signIn(repository), throwsA(LoginException.service));
        expect(await repository.hasStoredSession(), isFalse);
      }
    },
  );

  test('Discards incomplete or unreadable token pairs on restart', () async {
    for (final invalid in [
      'not-json',
      '[]',
      '{"accessToken":"access-only"}',
      '{"accessToken":"access","refreshToken":"   "}',
      '{"accessToken":1,"refreshToken":"refresh"}',
    ]) {
      FlutterSecureStorage.setMockInitialValues({
        'login.session': invalid,
        'other.setting': 'keep',
      });
      expect(await storage.read(), isNull);
      expect(await const FlutterSecureStorage().readAll(), {
        'other.setting': 'keep',
      });
    }
  });

  test(
    'A failed delete still removes the token pair across restarts',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'login.session': '{"accessToken":"old","refreshToken":"revoked"}',
        'other.setting': 'keep',
      });
      LoginRepository open() => repositoryWithClient(
        fakeDio((_) async => fail('Local cleanup should not call the API')),
        tokenStorage: const SecureTokenStorage(_DeleteFailingStorage()),
      );
      final repository = open();

      await repository.expire((await repository.currentSession())!, () {});

      expect(await const FlutterSecureStorage().readAll(), {
        'login.session': '',
        'other.setting': 'keep',
      });
      expect(await open().hasStoredSession(), isFalse);
    },
  );
}

class _DeleteFailingStorage extends FlutterSecureStorage {
  const _DeleteFailingStorage();

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => throw PlatformException(code: 'delete_failed');
}
