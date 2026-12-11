import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:olimp_2_interview/core/constants/api_endpoints.dart';
import 'package:olimp_2_interview/features/auth/data/auth_interceptor.dart';
import 'package:olimp_2_interview/features/auth/data/login_tokens.dart';
import 'package:olimp_2_interview/features/auth/data/secure_token_storage.dart';
import 'package:olimp_2_interview/features/login/data/i_login_repository.dart';
import 'package:olimp_2_interview/features/login/data/login_repository.dart';
import 'package:olimp_2_interview/features/login/data/login_service.dart';

import '../../fakes/fake_http_adapter.dart';

void main() {
  const storage = SecureTokenStorage();
  const original = LoginTokens(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
  );
  const rotated = LoginTokens(
    accessToken: 'access-2',
    refreshToken: 'refresh-2',
  );
  const nextUser = LoginTokens(
    accessToken: 'next-access',
    refreshToken: 'next-refresh',
  );
  final product = Uri.https('dummyjson.com', '/auth/products/7');
  final refresh = Uri.https('dummyjson.com', '/auth/refresh');
  final cancelled = throwsA(
    isA<DioException>().having(
      (error) => error.type,
      'type',
      DioExceptionType.cancel,
    ),
  );
  late LoginRepository repository;
  var expirationNotifications = 0;

  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    expirationNotifications = 0;
  });

  Matcher badResponse(int statusCode) => throwsA(
    isA<DioException>()
        .having((error) => error.type, 'type', DioExceptionType.badResponse)
        .having(
          (error) => error.response?.statusCode,
          'statusCode',
          statusCode,
        ),
  );

  Future<Dio> clientWith(
    Future<ResponseBody> Function(RequestOptions) respond,
  ) async {
    final transport = fakeDio(respond);
    repository = LoginRepository(LoginService(transport), storage);
    addTearDown(() => transport.close());
    addTearDown(repository.dispose);
    await storage.save(original);
    return transport
      ..interceptors.add(
        AuthInterceptor(
          transport,
          repository,
          onSessionExpired: () => expirationNotifications++,
        ),
      );
  }

  test('A login 401 does not refresh or expire a stored session', () async {
    final login = Uri.https('api.example.test', '/auth/login');
    final requests = <Uri>[];
    final client = await clientWith((request) async {
      requests.add(request.uri);
      expect(request.headers['authorization'], isNull);
      return jsonResponse('{}', 401);
    });
    client.options.baseUrl = login.origin;

    await expectLater(
      repository.signIn(username: 'test-user', password: 'incorrect'),
      throwsA(LoginException.invalidCredentials),
    );
    expect(requests, [login]);
    expect(expirationNotifications, 0);
    expect((await storage.read())?.toJson(), original.toJson());
  });

  test('Requests require a token unless explicitly marked public', () async {
    final headers = <String?>[];
    final client = await clientWith((request) async {
      headers.add(request.headers['authorization'] as String?);
      return jsonResponse('{}', 200);
    });

    await client.getUri(product);
    await client.getUri(
      product,
      options: Options(extra: {requiresAuthKey: false}),
    );

    expect(headers, ['Bearer access-1', null]);
  });

  test('Propagates a server error without refreshing the session', () async {
    var requests = 0;
    final client = await clientWith((request) async {
      requests++;
      expect(request.uri, product);
      expect(request.headers['authorization'], 'Bearer access-1');
      return jsonResponse('{"message":"Service unavailable"}', 503);
    });
    await expectLater(client.getUri(product), badResponse(503));
    expect(requests, 1);
    expect((await storage.read())?.refreshToken, original.refreshToken);
  });

  test(
    'Rotates both tokens and repeats the original DELETE on a 401',
    () async {
      final attempts = <String?>[];
      final target = product.replace(queryParameters: {'version': '7'});
      const payload = {'reason': 'out-of-stock'};
      var refreshes = 0;
      final client = await clientWith((request) async {
        if (request.uri == refresh) {
          refreshes++;
          expect(request.method, 'POST');
          expect(request.headers['authorization'], isNull);
          expect(request.data, containsPair('refreshToken', 'refresh-1'));
          return jsonResponse(jsonEncode(rotated.toJson()), 200);
        }
        expect(request.uri, target);
        expect(request.method, 'DELETE');
        expect(request.followRedirects, isFalse);
        expect(request.data, payload);
        expect(request.headers['if-match'], 'v7');
        attempts.add(request.headers['authorization']);
        return jsonResponse('{}', attempts.length == 1 ? 401 : 200);
      });

      final response = await client.deleteUri(
        target,
        data: payload,
        options: Options(headers: {'if-match': 'v7'}),
      );
      expect(response.statusCode, 200);
      expect(refreshes, 1);
      expect(attempts, ['Bearer access-1', 'Bearer access-2']);
      expect((await storage.read())?.toJson(), rotated.toJson());
    },
  );

  test('Concurrent rejected requests share one token refresh', () async {
    final oldRequests = Completer<void>();
    final refreshStarted = Completer<void>();
    final refreshResponse = Completer<ResponseBody>();
    var rejected = 0;
    var refreshes = 0;
    final retries = <Uri>[];
    final client = await clientWith((request) async {
      if (request.uri == refresh) {
        refreshes++;
        if (!refreshStarted.isCompleted) refreshStarted.complete();
        return refreshResponse.future;
      }
      if (request.headers['authorization'] == 'Bearer access-1') {
        if (++rejected == 2) oldRequests.complete();
        return jsonResponse('{}', 401);
      }
      expect(request.headers['authorization'], 'Bearer access-2');
      retries.add(request.uri);
      return jsonResponse('{}', 200);
    });

    final list = Uri.https('dummyjson.com', '/auth/products', {'skip': '4'});
    final responses = Future.wait([
      client.getUri(product),
      client.getUri(list),
    ]);
    await Future.wait([oldRequests.future, refreshStarted.future]);
    refreshResponse.complete(jsonResponse(jsonEncode(rotated.toJson()), 200));
    expect((await responses).map((r) => r.statusCode), [200, 200]);
    expect(refreshes, 1);
    expect(retries, unorderedEquals([product, list]));
  });

  test(
    'Concurrent 401s with a rejected refresh signal expiration once',
    () async {
      final requests = <Uri>[];
      final bothRequests = Completer<void>();
      final client = await clientWith((request) async {
        requests.add(request.uri);
        if (request.uri == product) {
          if (requests.length == 2) bothRequests.complete();
          await bothRequests.future;
        } else {
          expect(request.uri, refresh);
          expect(request.headers['authorization'], isNull);
        }
        return jsonResponse('{}', 401);
      });
      Future<void> rejectedRequest() =>
          expectLater(client.getUri(product), throwsA(isA<DioException>()));
      await Future.wait([rejectedRequest(), rejectedRequest()]);
      expect(requests, [product, product, refresh]);
      expect(await storage.read(), isNull);
      await rejectedRequest();
      expect(requests, hasLength(3));
      expect(expirationNotifications, 1);
    },
  );

  test('A second 401 ends the session after a single replay', () async {
    final requests = <Uri>[];
    final client = await clientWith((request) async {
      requests.add(request.uri);
      if (request.uri == refresh) {
        return jsonResponse(jsonEncode(rotated.toJson()), 200);
      }
      return jsonResponse('{}', 401);
    });
    await expectLater(client.getUri(product), badResponse(401));
    expect(requests, [product, refresh, product]);
    expect(await storage.read(), isNull);
    expect(expirationNotifications, 1);
  });

  test('Rejects a different origin before sending credentials', () async {
    var requests = 0;
    final client = await clientWith((_) async {
      requests++;
      return jsonResponse('{}', 200);
    });
    final external = Uri.https('example.org', '/auth/products');
    await expectLater(client.getUri(external), throwsA(isA<DioException>()));
    await expectLater(
      client.getUri(
        external,
        options: Options(extra: {requiresAuthKey: false}),
      ),
      throwsA(isA<DioException>()),
    );
    expect(requests, 0);
  });

  test('Cancelling one request leaves the session available', () async {
    final started = Completer<void>();
    final pending = Completer<ResponseBody>();
    final client = await clientWith((request) async {
      expect(request.uri, product);
      if (started.isCompleted) return jsonResponse('{}', 200);
      started.complete();
      return pending.future;
    });

    final caller = CancelToken();
    final result = expectLater(
      client.getUri(product, cancelToken: caller),
      cancelled,
    );
    await started.future;
    caller.cancel();
    try {
      await result.timeout(const Duration(seconds: 3));
    } finally {
      pending.complete(jsonResponse('{}', 200));
    }

    expect((await client.getUri(product)).statusCode, 200);
    expect(expirationNotifications, 0);
  });

  test('Logout cancels pending requests from the previous session', () async {
    final getStarted = Completer<void>();
    final replayStarted = Completer<CancelToken?>();
    final oldResponse = Completer<ResponseBody>();
    final client = await clientWith((request) async {
      if (request.uri.path == '/auth/login') {
        return jsonResponse(jsonEncode(nextUser.toJson()), 200);
      }
      if (request.uri == refresh) {
        return jsonResponse(jsonEncode(rotated.toJson()), 200);
      }
      expect(request.uri, product);
      final bearer = request.headers['authorization'];
      if (bearer == 'Bearer next-access') return jsonResponse('{}', 200);
      if (request.method == 'GET') {
        getStarted.complete();
      } else if (bearer == 'Bearer access-1') {
        return jsonResponse('{}', 401);
      } else {
        expect(bearer, 'Bearer access-2');
        replayStarted.complete(request.cancelToken);
      }
      return oldResponse.future;
    });

    final get = expectLater(client.getUri(product), cancelled);
    await getStarted.future;
    final delete = expectLater(client.deleteUri(product), cancelled);
    final replayToken = await replayStarted.future;
    await repository.signOut();
    try {
      await Future.wait([get, delete]).timeout(const Duration(seconds: 3));
    } finally {
      oldResponse.complete(jsonResponse('{}', 200));
    }
    expect(replayToken?.isCancelled, isTrue);

    await repository.signIn(username: 'next-user', password: 'sample');
    expect((await client.getUri(product)).statusCode, 200);
    expect(expirationNotifications, 0);
  });

  Future<void> expectNoDeleteReplayAfter(
    Future<void> Function() changeSession,
  ) async {
    final refreshStarted = Completer<CancelToken?>();
    final refreshResponse = Completer<ResponseBody>();
    var deletes = 0;
    final client = await clientWith((request) async {
      if (request.uri == refresh) {
        refreshStarted.complete(request.cancelToken);
        return refreshResponse.future;
      }
      if (request.uri.path == '/auth/login') {
        expect(request.method, 'POST');
        expect(request.data['username'], 'next-user');
        return jsonResponse(jsonEncode(nextUser.toJson()), 200);
      }
      expect(request.method, 'DELETE');
      expect(request.uri, product);
      deletes++;
      return jsonResponse('{}', 401);
    });

    final pending = expectLater(client.deleteUri(product), cancelled);
    final refreshToken = await refreshStarted.future;
    await changeSession();
    try {
      await pending.timeout(const Duration(seconds: 3));
    } finally {
      refreshResponse.complete(jsonResponse(jsonEncode(rotated.toJson()), 200));
    }
    expect(refreshToken?.isCancelled, isTrue);
    expect(deletes, 1);
    expect(expirationNotifications, 0);
  }

  test('A pending DELETE is never replayed under a new login', () async {
    await expectNoDeleteReplayAfter(
      () => repository.signIn(username: 'next-user', password: 'sample'),
    );
    expect((await storage.read())?.toJson(), nextUser.toJson());
  });

  test('A pending refresh cannot restore a signed-out session', () async {
    await expectNoDeleteReplayAfter(() => repository.signOut());
    expect(await repository.hasStoredSession(), isFalse);
    expect(await storage.read(), isNull);
  });
}
