import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../data/models/product.dart';
import '../data/models/product_page.dart';
import '../data/product_service.dart';

enum ProductListStatus { loading, ready, loadingMore, failure, loadMoreFailure }

class ProductListState {
  const ProductListState({
    this.products = const [],
    this.status = ProductListStatus.loading,
    this.hasMore = false,
    this.hasLoadedOnce = false,
  });

  final List<Product> products;
  final ProductListStatus status;
  final bool hasMore;
  final bool hasLoadedOnce;
}

sealed class ProductListEvent {
  const ProductListEvent();
}

final class ProductsRefreshRequested extends ProductListEvent {
  const ProductsRefreshRequested([this._done]);
  final Completer<void>? _done;
}

final class ProductSearchChanged extends ProductListEvent {
  const ProductSearchChanged(this.query);
  final String query;
}

final class ProductsNextPageRequested extends ProductListEvent {
  const ProductsNextPageRequested();
}

final class _ProductDeleteRequested extends ProductListEvent {
  const _ProductDeleteRequested(this.id, this.done);
  final int id;
  final Completer<bool> done;
}

@injectable
class ProductListBloc extends Bloc<ProductListEvent, ProductListState> {
  ProductListBloc(this._service) : super(const ProductListState()) {
    on<ProductsRefreshRequested>(_onRefresh);
    on<ProductSearchChanged>(_onSearch);
    on<ProductsNextPageRequested>(_onNextPage);
    on<_ProductDeleteRequested>(_onDelete);
  }

  final ProductService _service;
  static const _pageSize = 20;
  static const _searchDebounce = Duration(milliseconds: 250);

  // Keep the server order intact so a failed delete restores the exact position.
  final _loadedProducts = <Product>[];
  final _deletedIds = <int>{};
  String _query = '';
  int _nextSkip = 0;
  int _requestVersion = 0;

  // The refresh indicator and detail screen await their own request's outcome.
  Future<void> refresh() {
    final done = Completer<void>();
    add(ProductsRefreshRequested(done));
    return done.future;
  }

  Future<bool> deleteProduct(int id) {
    final done = Completer<bool>();
    add(_ProductDeleteRequested(id, done));
    return done.future;
  }

  Future<void> _onRefresh(
    ProductsRefreshRequested event,
    Emitter<ProductListState> emit,
  ) async {
    final requestVersion = _beginLoad(emit);
    try {
      await _fetch(requestVersion, emit, append: false);
    } finally {
      event._done?.complete();
    }
  }

  Future<void> _onSearch(
    ProductSearchChanged event,
    Emitter<ProductListState> emit,
  ) async {
    final query = event.query.trim();
    if (query == _query) return;
    _query = query;
    _loadedProducts.clear();
    final requestVersion = _beginLoad(emit);
    await Future<void>.delayed(_searchDebounce);
    if (emit.isDone || requestVersion != _requestVersion) return;
    await _fetch(requestVersion, emit, append: false);
  }

  int _beginLoad(Emitter<ProductListState> emit) {
    // Invalidate older requests immediately, including during the search debounce.
    _requestVersion++;
    _publish(emit, ProductListStatus.loading, hasMore: false);
    return _requestVersion;
  }

  Future<void> _onNextPage(
    ProductsNextPageRequested event,
    Emitter<ProductListState> emit,
  ) async {
    if (!state.hasMore ||
        (state.status != ProductListStatus.ready &&
            state.status != ProductListStatus.loadMoreFailure)) {
      return;
    }
    _publish(emit, ProductListStatus.loadingMore);
    await _fetch(_requestVersion, emit, append: true);
  }

  Future<void> _fetch(
    int requestVersion,
    Emitter<ProductListState> emit, {
    required bool append,
  }) async {
    var skip = append ? _nextSkip : 0;
    final fetched = <Product>[];
    try {
      bool hasMore;
      do {
        final page = await _requestPage(_query, skip);
        if (emit.isDone || requestVersion != _requestVersion) return;
        // The server includes locally deleted products in its offsets.
        skip += page.products.length;
        hasMore = page.products.isNotEmpty && skip < page.total;
        fetched.addAll(page.products);
      } while (hasMore && fetched.every((p) => _deletedIds.contains(p.id)));

      if (!append) _loadedProducts.clear();
      _loadedProducts.addAll(fetched);
      _nextSkip = skip;
      _publish(
        emit,
        ProductListStatus.ready,
        hasMore: hasMore,
        hasLoadedOnce: true,
      );
    } catch (_) {
      if (emit.isDone || requestVersion != _requestVersion) return;
      _publish(
        emit,
        append ? ProductListStatus.loadMoreFailure : ProductListStatus.failure,
      );
    }
  }

  Future<ProductPage> _requestPage(String query, int skip) {
    if (query.isEmpty) {
      return _service.listProducts(limit: _pageSize, skip: skip);
    }
    return _service.searchProducts(query: query, limit: _pageSize, skip: skip);
  }

  Future<void> _onDelete(
    _ProductDeleteRequested event,
    Emitter<ProductListState> emit,
  ) async {
    if (!_deletedIds.add(event.id)) {
      event.done.complete(false);
      return;
    }
    _publish(emit, state.status);
    if (state.products.isEmpty &&
        state.hasMore &&
        state.status == ProductListStatus.ready) {
      add(const ProductsNextPageRequested());
    }
    try {
      await _service.deleteProduct(event.id);
      event.done.complete(true);
    } catch (_) {
      _deletedIds.remove(event.id);
      if (!emit.isDone) _publish(emit, state.status);
      event.done.complete(false);
    }
  }

  void _publish(
    Emitter<ProductListState> emit,
    ProductListStatus status, {
    bool? hasMore,
    bool? hasLoadedOnce,
  }) {
    emit(
      ProductListState(
        products: List.unmodifiable(
          _loadedProducts.where((p) => !_deletedIds.contains(p.id)),
        ),
        status: status,
        hasMore: hasMore ?? state.hasMore,
        hasLoadedOnce: hasLoadedOnce ?? state.hasLoadedOnce,
      ),
    );
  }
}
