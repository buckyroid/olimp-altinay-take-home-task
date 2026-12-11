import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:olimp_2_interview/core/constants/app_strings.dart';
import 'package:olimp_2_interview/features/products/bloc/product_list_bloc.dart';
import 'package:olimp_2_interview/features/products/data/product_service.dart';
import 'package:olimp_2_interview/features/products/presentation/product_list_screen.dart';

import '../../fakes/fake_http_adapter.dart';

final _catalog = [
  _product(1, 'Wireless Headphones'),
  _product(2, 'Table Lamp'),
  _product(3, 'Backpack'),
  _product(4, 'Ceramic Mug'),
];

void main() {
  testWidgets('Search waits for a 250 ms pause after the last edit', (
    tester,
  ) async {
    final queries = <String>[];
    await _openCatalog(tester, (request) async {
      if (request.path == '/auth/products/search') {
        queries.add(request.queryParameters['q'] as String);
        return _page([_catalog[1]]);
      }
      return _page(_catalog);
    });

    final search = find.byType(TextField);
    await tester.enterText(search, 'l');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(search, 'la');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(search, 'lamp');
    await tester.pump(const Duration(milliseconds: 249));
    expect(queries, isEmpty);

    await tester.pump(const Duration(milliseconds: 1));
    expect(queries, ['lamp']);
    await tester.pumpAndSettle();
    expect(find.text('Table Lamp'), findsOneWidget);
  });

  testWidgets(
    'Search displays server results and clearing it returns to the catalog',
    (tester) async {
      final queries = <String>[];
      await _openCatalog(tester, (request) async {
        if (request.path == '/auth/products/search') {
          queries.add(request.queryParameters['q'] as String);
          return _page(queries.last == 'HEAD' ? [_catalog.first] : []);
        }
        expect(request.path, '/auth/products');
        return _page(_catalog);
      });
      final search = find.byType(TextField);
      await tester.enterText(search, '  HEAD  ');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(queries, ['HEAD']);
      expect(find.text('Wireless Headphones'), findsOneWidget);
      expect(find.text('Table Lamp'), findsNothing);

      await tester.enterText(search, 'missing');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.noProductsFound), findsOneWidget);

      await tester.tap(find.byTooltip(AppStrings.clearSearch));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.noProductsFound), findsNothing);
      expect(find.text('Table Lamp'), findsOneWidget);
      expect(find.text('Ceramic Mug'), findsOneWidget);
      expect(find.text('Wireless Headphones'), findsOneWidget);
    },
  );

  testWidgets(
    'Products and search remain usable on a narrow screen with large text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openCatalog(tester, (_) async => _page(_catalog));

      final mug = find.text('Ceramic Mug');
      final scroll = find.byType(CustomScrollView);
      await tester.drag(scroll, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(mug.hitTestable(), findsOneWidget);
      final search = find.byType(TextField);
      await tester.drag(scroll, const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(search.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('The first-page error can be retried into an empty catalog', (
    tester,
  ) async {
    var calls = 0;
    await _openCatalog(
      tester,
      (_) async => ++calls == 1 ? jsonResponse('{}', 503) : _page([]),
    );
    expect(find.text(AppStrings.loadProductsError), findsOneWidget);
    expect(find.text(AppStrings.products), findsNothing);
    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text(AppStrings.products), findsOneWidget);
    expect(find.text(AppStrings.noProductsFound), findsOneWidget);
  });

  testWidgets(
    'Scrolling loads the next page; retry and pull-to-refresh resume at the right offsets',
    (tester) async {
      final offsets = <int>[];
      final firstPage = [
        for (var id = 1; id <= 20; id++) _product(id, 'Item $id'),
      ];
      await _openCatalog(tester, (request) async {
        final skip = request.queryParameters['skip'] as int;
        offsets.add(skip);
        if (skip == 0) return _page(firstPage, total: 21);
        if (offsets.length == 2) return jsonResponse('{}', 503);
        return _page([_product(21, 'Last item')], total: 21, skip: 20);
      });
      final scroll = find.byType(CustomScrollView);
      await tester.drag(scroll, const Offset(0, -6500));
      await tester.pumpAndSettle();
      expect(offsets, [0, 20]);
      final retry = find.text(AppStrings.retry);
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.text('Last item'), findsOneWidget);
      await tester.drag(scroll, const Offset(0, 6500));
      await tester.pumpAndSettle();
      await tester.drag(scroll, const Offset(0, 460));
      await tester.pumpAndSettle();
      expect(offsets, [0, 20, 20, 0]);
      expect(find.text('Item 1'), findsOneWidget);
    },
  );
}

Future<void> _openCatalog(
  WidgetTester tester,
  Future<ResponseBody> Function(RequestOptions) respond,
) async {
  final client = fakeDio(respond);
  addTearDown(client.close);
  final service = ProductService(client);
  await tester.pumpWidget(
    MaterialApp(
      home: BlocProvider(
        create: (_) =>
            ProductListBloc(service)..add(const ProductsRefreshRequested()),
        child: ProductListScreen(onSignOut: () {}, onOpenProduct: (_) {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Map<String, Object> _product(int id, String title) => {
  'id': id,
  'title': title,
  'price': 12,
};

ResponseBody _page(
  List<Map<String, Object>> products, {
  int skip = 0,
  int? total,
}) => jsonResponse(
  jsonEncode({
    'products': products,
    'skip': skip,
    'limit': 20,
    'total': total ?? products.length,
  }),
  200,
);
