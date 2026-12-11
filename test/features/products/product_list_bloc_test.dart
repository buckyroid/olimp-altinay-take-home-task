import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:olimp_2_interview/features/products/bloc/product_list_bloc.dart';
import 'package:olimp_2_interview/features/products/data/models/product.dart';
import 'package:olimp_2_interview/features/products/data/models/product_page.dart';
import 'package:olimp_2_interview/features/products/data/product_service.dart';

void main() {
  late _ProductService service;
  late ProductListBloc bloc;

  setUp(() {
    service = _ProductService();
    bloc = ProductListBloc(service);
  });
  tearDown(() => bloc.close());

  List<int> ids() => bloc.state.products.map((p) => p.id).toList();

  Future<void> loadMore() async {
    final completed = bloc.stream.firstWhere(
      (s) => s.status != ProductListStatus.loadingMore,
    );
    bloc.add(const ProductsNextPageRequested());
    await completed;
  }

  for (final fails in [false, true]) {
    test(
      'An outdated search ${fails ? 'error' : 'result'} is ignored',
      () async {
        final first = Completer<ProductPage>();
        final second = Completer<ProductPage>();
        final firstStarted = Completer<void>();
        final secondStarted = Completer<void>();
        final queries = <String>[];
        service.fetch = (query, _) {
          queries.add(query);
          if (query == 'tab') {
            firstStarted.complete();
            return first.future;
          }
          secondStarted.complete();
          return second.future;
        };
        bloc.add(const ProductSearchChanged('tab'));
        await firstStarted.future;
        bloc.add(const ProductSearchChanged('tabl'));
        bloc.add(const ProductSearchChanged('table'));
        await Future<void>.delayed(Duration.zero);
        if (fails) {
          first.completeError(Exception('Late network error'));
          await Future<void>.delayed(Duration.zero);
          expect(bloc.state.status, ProductListStatus.loading);
        }
        await secondStarted.future;
        final ready = bloc.stream.firstWhere(
          (s) => s.status == ProductListStatus.ready,
        );
        second.complete(_page([2]));
        await ready;
        if (!fails) {
          first.complete(_page([1]));
          await Future<void>.delayed(Duration.zero);
        }
        expect(queries, ['tab', 'table']);
        expect(ids(), [2]);
        expect(bloc.state.status, ProductListStatus.ready);
      },
    );
  }

  test(
    'A failed page retains earlier rows and retries the same skip',
    () async {
      final offsets = <int>[];
      service.fetch = (_, skip) async {
        offsets.add(skip);
        if (offsets.length == 2) throw Exception('offline');
        return skip == 0 ? _page([1, 2], total: 3) : _page([3], skip: 2);
      };
      await bloc.refresh();
      await loadMore();
      expect(bloc.state.status, ProductListStatus.loadMoreFailure);
      expect(ids(), [1, 2]);
      await loadMore();
      expect(ids(), [1, 2, 3]);
      expect(bloc.state.hasMore, isFalse);
      await bloc.refresh();
      expect(ids(), [1, 2]);
      expect(offsets, [0, 2, 2, 0]);
    },
  );

  test(
    'First-page failure can be retried without marking the session as loaded',
    () async {
      service.fetch = (_, _) async => throw Exception('offline');
      await bloc.refresh();
      expect(bloc.state.status, ProductListStatus.failure);
      expect(bloc.state.hasLoadedOnce, isFalse);
      service.fetch = (_, _) async => _page([]);
      await bloc.refresh();
      expect(bloc.state.status, ProductListStatus.ready);
      expect(bloc.state.hasLoadedOnce, isTrue);
      expect(ids(), isEmpty);
    },
  );

  test(
    'A refresh continues past a page containing only locally deleted products',
    () async {
      final offsets = <int>[];
      service.fetch = (_, skip) async {
        offsets.add(skip);
        if (skip == 0) return _page([1, 2], total: 3);
        return _page([3], skip: 2);
      };
      await bloc.refresh();
      await loadMore();
      await bloc.deleteProduct(1);
      await bloc.deleteProduct(2);
      offsets.clear();
      await bloc.refresh();
      expect(offsets, [0, 2]);
      expect(ids(), [3]);
      expect(bloc.state.hasMore, isFalse);
    },
  );

  test(
    'A failed delete restores the product at its original position',
    () async {
      final response = Completer<void>();
      service.fetch = (_, _) async => _page([1, 2, 3]);
      service.remove = (_) => response.future;
      await bloc.refresh();
      final removed = bloc.stream.first;
      final deletion = bloc.deleteProduct(2);
      await removed;
      expect(ids(), [1, 3]);
      await bloc.refresh();
      expect(ids(), [1, 3]);
      response.completeError(Exception('Delete failed'));
      expect(await deletion, isFalse);
      expect(ids(), [1, 2, 3]);
    },
  );

  test('A simulated delete stays hidden after refresh and search', () async {
    service.fetch = (_, _) async => _page([1, 2]);
    await bloc.refresh();
    expect(await bloc.deleteProduct(1), isTrue);
    await bloc.refresh();
    expect(ids(), [2]);
    final ready = bloc.stream.firstWhere(
      (s) => s.status == ProductListStatus.ready,
    );
    bloc.add(const ProductSearchChanged('lamp'));
    await ready;
    expect(ids(), [2]);
  });
}

ProductPage _page(List<int> ids, {int skip = 0, int? total}) {
  return ProductPage(
    products: [
      for (final id in ids) Product(id: id, title: 'Product $id', price: 10),
    ],
    skip: skip,
    limit: 20,
    total: total ?? skip + ids.length,
  );
}

class _ProductService extends Fake implements ProductService {
  late Future<ProductPage> Function(String query, int skip) fetch;
  Future<void> Function(int id) remove = (_) async {};

  @override
  Future<ProductPage> listProducts({required int limit, required int skip}) =>
      fetch('', skip);

  @override
  Future<ProductPage> searchProducts({
    required String query,
    required int limit,
    required int skip,
  }) => fetch(query, skip);

  @override
  Future<void> deleteProduct(int id) => remove(id);
}
