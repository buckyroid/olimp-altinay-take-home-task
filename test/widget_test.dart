import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:olimp_2_interview/core/constants/app_strings.dart';
import 'package:olimp_2_interview/features/auth/data/login_tokens.dart';
import 'package:olimp_2_interview/features/auth/data/secure_token_storage.dart';
import 'package:olimp_2_interview/features/login/presentation/login_screen.dart';
import 'package:olimp_2_interview/main.dart';

import 'fakes/fake_http_adapter.dart';
import 'helpers/test_app.dart';

ResponseBody _catalogPage() => jsonResponse(
  '{"products":[{"id":1,"title":"Test product","price":9.99}],"skip":0,"limit":20,"total":1}',
  200,
);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('The login screen stays mounted while checking for a session', (
    tester,
  ) async {
    final storage = _PendingReadStorage();
    await tester.pumpWidget(buildTestApp(tokenStorage: storage));
    await tester.pump();
    final login = find.byType(LoginScreen);
    final initialScreen = tester.element(login);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);

    storage.result.complete(null);
    await tester.pumpAndSettle();
    expect(tester.element(login), same(initialScreen));
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets(
    'The sign-in fields and button are visible on a small screen after scrolling',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 560);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const OlimpTaskAltinayApp());
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.loginTitle), findsOneWidget);
      expect(find.text(AppStrings.username), findsOneWidget);
      expect(find.text(AppStrings.password), findsOneWidget);

      final submit = find.widgetWithText(FilledButton, AppStrings.signIn);
      await tester.ensureVisible(submit);
      expect(submit.hitTestable(), findsOneWidget);
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Edited fields show and clear their own validation errors', (
    tester,
  ) async {
    await tester.pumpWidget(const OlimpTaskAltinayApp());
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    final usernameError = find.text(AppStrings.usernameRequired);
    final passwordError = find.text(AppStrings.passwordRequired);
    expect(usernameError, findsNothing);
    expect(passwordError, findsNothing);

    await tester.enterText(fields.first, '   ');
    await tester.pumpAndSettle();
    expect(usernameError, findsOneWidget);
    expect(passwordError, findsNothing);

    await tester.enterText(fields.first, 'emilys');
    await tester.enterText(fields.last, 'x');
    await tester.enterText(fields.last, '');
    await tester.pumpAndSettle();
    expect(usernameError, findsNothing);
    expect(passwordError, findsOneWidget);

    await tester.enterText(fields.last, 'x');
    await tester.pumpAndSettle();
    expect(passwordError, findsNothing);
  });

  testWidgets('Toggling password visibility preserves the entered password', (
    tester,
  ) async {
    await tester.pumpWidget(const OlimpTaskAltinayApp());
    await tester.pumpAndSettle();
    final password = find.byType(EditableText).last;
    EditableText field() => tester.widget<EditableText>(password);
    expect(field().obscureText, isTrue);
    await tester.enterText(password, 'sample input');

    final show = find.byTooltip(AppStrings.showPassword);
    await tester.ensureVisible(show);
    await tester.tap(show);
    await tester.pump();
    expect(field().obscureText, isFalse);
    expect(field().controller.text, 'sample input');

    await tester.tap(find.byTooltip(AppStrings.hidePassword));
    await tester.pump();
    expect(field().obscureText, isTrue);
    expect(field().controller.text, 'sample input');
  });

  testWidgets('Sign-in shows progress, handles rejection, then allows retry', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final firstResponse = Completer<ResponseBody>();
    final requests = <RequestOptions>[];
    final client = fakeDio((request) async {
      requests.add(request);
      if (request.uri.path == '/auth/products') return _catalogPage();
      if (requests.length == 1) return firstResponse.future;
      return jsonResponse(
        '{"accessToken":"test-access","refreshToken":"test-refresh"}',
        200,
      );
    });
    await tester.pumpWidget(buildTestApp(createClient: () => client));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    final button = find.byType(FilledButton);

    await tester.enterText(fields.first, '  sample-user  ');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.enterText(fields.last, 'invalid');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

    await tester.tap(button);
    await tester.pump();
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(find.text(AppStrings.signingIn), findsOneWidget);
    firstResponse.complete(
      jsonResponse('{"message":"Invalid credentials"}', 400),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.invalidCredentials), findsOneWidget);

    await tester.enterText(fields.last, ' corrected ');
    await tester.pump();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(requests.map((request) => request.uri.path), [
      '/auth/login',
      '/auth/login',
      '/auth/products',
    ]);
    expect(requests[1].data, containsPair('username', 'sample-user'));
    expect(requests[1].data, containsPair('password', ' corrected '));
    expect(find.text(AppStrings.products), findsOneWidget);
    expect(fields, findsNothing);
  });

  testWidgets('Reopening the app restores the session without a new login', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        createClient: () => fakeDio(
          (request) async => request.uri.path == '/auth/products'
              ? _catalogPage()
              : jsonResponse(
                  '{"accessToken":"saved-access","refreshToken":"saved-refresh"}',
                  200,
                ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'sample-user');
    await tester.enterText(fields.last, 'sample-password');
    await tester.pump();
    final submit = find.byType(FilledButton);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.products), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      buildTestApp(
        createClient: () => fakeDio((request) async {
          expect(request.uri.path, '/auth/products');
          expect(request.headers['Authorization'], 'Bearer saved-access');
          return _catalogPage();
        }),
      ),
    );
    expect(fields, findsNothing);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.products), findsOneWidget);
  });

  testWidgets(
    'Signing out clears the session and keeps it closed after restart',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'login.session':
            '{"accessToken":"saved-access","refreshToken":"saved-refresh"}',
        'other.setting': 'keep',
      });
      final requests = <Uri>[];
      final app = buildTestApp(
        createClient: () => fakeDio((request) async {
          requests.add(request.uri);
          return _catalogPage();
        }),
      );
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      final account = find.byTooltip(AppStrings.account);
      await tester.tap(account);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.signOut));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.loginTitle), findsOneWidget);
      expect(await const FlutterSecureStorage().readAll(), {
        'other.setting': 'keep',
      });

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.loginTitle), findsOneWidget);
      expect(account, findsNothing);
      expect(requests.map((uri) => uri.path), ['/auth/products']);
    },
  );

  testWidgets('A failed refresh returns a signed-in user to the login form', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({
      'login.session': '{"accessToken":"expired","refreshToken":"revoked"}',
    });
    final paths = <String>[];
    await tester.pumpWidget(
      buildTestApp(
        createClient: () => fakeDio((request) async {
          paths.add(request.uri.path);
          return jsonResponse('{}', 401);
        }),
      ),
    );
    await tester.pumpAndSettle();
    expect(paths, ['/auth/products', '/auth/refresh']);
    expect(find.text(AppStrings.products), findsNothing);
    expect(find.text(AppStrings.loginTitle), findsOneWidget);
  });

  testWidgets(
    'A new sign-in succeeds even when clearing the expired session fails',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'login.session': '{"accessToken":"expired","refreshToken":"revoked"}',
        'other.setting': 'keep',
      });
      final storage = _FailingTokenStorage();
      final paths = <String>[];
      const newSession =
          '{"accessToken":"new-access","refreshToken":"new-refresh"}';
      final app = buildTestApp(
        tokenStorage: storage,
        createClient: () => fakeDio((request) async {
          paths.add(request.uri.path);
          if (request.uri.path == '/auth/login') {
            return jsonResponse(newSession, 200);
          }
          if (request.headers['Authorization'] == 'Bearer new-access') {
            return _catalogPage();
          }
          return jsonResponse('{}', 401);
        }),
      );
      final products = find.text(AppStrings.products);

      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expect(products, findsNothing);
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.first, 'new-user');
      await tester.enterText(fields.last, 'sample-password');
      await tester.pump();
      final submit = find.widgetWithText(FilledButton, AppStrings.signIn);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      storage.finishClear.complete();
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(products, findsOneWidget);
      expect(await const FlutterSecureStorage().readAll(), {
        'login.session': newSession,
        'other.setting': 'keep',
      });

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expect(products, findsOneWidget);
      expect(paths, [
        '/auth/products',
        '/auth/refresh',
        '/auth/login',
        '/auth/products',
        '/auth/products',
      ]);
    },
  );
}

class _PendingReadStorage extends SecureTokenStorage {
  final result = Completer<LoginTokens?>();

  @override
  Future<LoginTokens?> read() => result.future;
}

class _FailingTokenStorage extends SecureTokenStorage {
  final finishClear = Completer<void>();

  @override
  Future<void> clear() async {
    await finishClear.future;
    throw Exception('Secure storage unavailable');
  }
}
