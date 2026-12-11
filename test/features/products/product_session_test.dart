import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:olimp_2_interview/core/constants/app_strings.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../helpers/test_app.dart';

void main() {
  const product = '{"id":7,"title":"Desk lamp","price":32.5}';
  const page = '{"products":[$product],"total":1,"limit":1,"skip":0}';
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'login.session':
          '{"accessToken":"sample-access","refreshToken":"sample-refresh"}',
    }),
  );

  testWidgets('System back from detail preserves the current product search', (
    tester,
  ) async {
    final paths = <String>[];
    final client = fakeDio((request) async {
      final path = request.uri.path;
      paths.add(path);
      if (path == '/auth/products/search') {
        expect(request.queryParameters['q'], 'lamp');
        return jsonResponse(page, 200);
      }
      return switch (path) {
        '/auth/products' => jsonResponse(
          '{"products":[],"total":0,"limit":20,"skip":0}',
          200,
        ),
        '/auth/products/7' => jsonResponse(product, 200),
        _ => fail('Unexpected request: $path'),
      };
    });
    await tester.pumpWidget(buildTestApp(createClient: () => client));
    await tester.pumpAndSettle();
    final search = find.byType(TextField);
    await tester.enterText(search, 'lamp');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desk lamp'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.productDetails), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.products), findsOneWidget);
    expect(tester.widget<TextField>(search).controller!.text, 'lamp');
    expect(find.text('Desk lamp'), findsOneWidget);
    expect(paths, [
      '/auth/products',
      '/auth/products/search',
      '/auth/products/7',
    ]);
  });

  testWidgets('An expired session closes a protected detail route', (
    tester,
  ) async {
    final detail = Completer<ResponseBody>();
    final paths = <String>[];
    final client = fakeDio((request) async {
      paths.add(request.uri.path);
      return switch (request.uri.path) {
        '/auth/products' => jsonResponse(page, 200),
        '/auth/products/7' => await detail.future,
        '/auth/refresh' => jsonResponse('{}', 401),
        _ => fail('Unexpected request: ${request.uri.path}'),
      };
    });
    await tester.pumpWidget(buildTestApp(createClient: () => client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desk lamp'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(AppStrings.productDetails), findsOneWidget);
    detail.complete(jsonResponse('{}', 401));
    await tester.pumpAndSettle();

    expect(paths, ['/auth/products', '/auth/products/7', '/auth/refresh']);
    expect(find.text(AppStrings.productDetails), findsNothing);
    expect(find.text(AppStrings.loginTitle), findsOneWidget);
    expect(await const FlutterSecureStorage().readAll(), isEmpty);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.productDetails), findsNothing);
    expect(find.text(AppStrings.products), findsNothing);
  });

  testWidgets(
    'A failed delete restores the item; a successful delete survives pull-to-refresh',
    (tester) async {
      var deletes = 0;
      var loads = 0;
      final client = fakeDio((request) async {
        if (request.uri.path == '/auth/products') {
          loads++;
          return jsonResponse(page, 200);
        }
        expect(request.uri.path, '/auth/products/7');
        if (request.method == 'DELETE') {
          deletes++;
          return jsonResponse('{}', deletes == 1 ? 503 : 200);
        }
        return jsonResponse(product, 200);
      });
      await tester.pumpWidget(buildTestApp(createClient: () => client));
      await tester.pumpAndSettle();
      final title = find.text('Desk lamp');
      Future<void> openAndDelete() async {
        await tester.tap(title);
        await tester.pumpAndSettle();
        final delete = find.text(AppStrings.deleteProduct);
        await tester.scrollUntilVisible(delete, 200);
        await tester.tap(delete);
        await tester.pumpAndSettle();
      }

      await openAndDelete();
      expect(find.text(AppStrings.deleteProductError), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      await openAndDelete();
      expect(find.text(AppStrings.products), findsOneWidget);
      expect(title, findsNothing);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(loads, 2);
      expect(deletes, 2);
      expect(title, findsNothing);
      expect(find.text(AppStrings.noProductsFound), findsOneWidget);
    },
  );
}
