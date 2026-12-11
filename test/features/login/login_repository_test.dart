import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:olimp_2_interview/features/login/data/i_login_repository.dart';
import 'package:olimp_2_interview/features/login/data/login_repository.dart';
import 'package:olimp_2_interview/features/login/data/login_service.dart';
import 'package:olimp_2_interview/features/login/data/secure_token_storage.dart';

void main() {
  const storage = SecureTokenStorage();
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  LoginRepository repositoryWithClient(http.Client client) =>
      LoginRepository(LoginService(client), storage);

  Future<void> signIn(ILoginRepository repository) =>
      repository.signIn(username: 'test-user', password: ' sample ');

  test('Posts JSON credentials and keeps the issued token pair', () async {
    final repository = repositoryWithClient(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), 'https://dummyjson.com/auth/login');
        expect(request.headers['content-type'], startsWith('application/json'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['username'], 'test-user');
        expect(body['password'], ' sample ');
        return http.Response(
          '{"accessToken":"access-fixture","refreshToken":"refresh-fixture"}',
          200,
        );
      }),
    );

    await signIn(repository);
    repository.close();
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
        MockClient((_) async => http.Response('{}', status)),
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
      MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(signIn(repository), throwsA(LoginException.network));
  });

  test(
    'Rejects server errors and success responses without a valid pair',
    () async {
      for (final response in [
        http.Response('{}', 503),
        http.Response('not-json', 200),
        http.Response('{"accessToken":"access-fixture"}', 200),
        http.Response(
          '{"accessToken":"","refreshToken":"refresh-fixture"}',
          200,
        ),
      ]) {
        final repository = repositoryWithClient(
          MockClient((_) async => response),
        );
        await expectLater(signIn(repository), throwsA(LoginException.service));
        expect(await repository.hasStoredSession(), isFalse);
      }
    },
  );

  test('Discards incomplete or unreadable token pairs on restart', () async {
    for (final invalid in ['not-json', '{"accessToken":"access-only"}']) {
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
}
