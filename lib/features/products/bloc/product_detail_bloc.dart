import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/product.dart';
import '../data/product_service.dart';

sealed class ProductDetailEvent {
  const ProductDetailEvent();
}

final class ProductDetailRequested extends ProductDetailEvent {
  const ProductDetailRequested();
}

final class ProductDetailDeleteRequested extends ProductDetailEvent {
  const ProductDetailDeleteRequested();
}

enum ProductDetailStatus {
  initial,
  loading,
  loadFailed,
  ready,
  deleting,
  deleteFailed,
  deleted,
}

class ProductDetailState {
  const ProductDetailState(this.status, [this.product]);

  final ProductDetailStatus status;
  final Product? product;
}

class ProductDetailBloc extends Bloc<ProductDetailEvent, ProductDetailState> {
  ProductDetailBloc(this._service, this._productId, this._onDelete)
    : super(const ProductDetailState(ProductDetailStatus.initial)) {
    on<ProductDetailRequested>(_load);
    on<ProductDetailDeleteRequested>(_delete);
  }

  final ProductService _service;
  final int _productId;
  final Future<bool> Function(int id) _onDelete;

  Future<void> _load(
    ProductDetailRequested event,
    Emitter<ProductDetailState> emit,
  ) async {
    if (state.status != ProductDetailStatus.initial &&
        state.status != ProductDetailStatus.loadFailed) {
      return;
    }
    emit(const ProductDetailState(ProductDetailStatus.loading));
    try {
      final product = await _service.getProduct(_productId);
      emit(ProductDetailState(ProductDetailStatus.ready, product));
    } catch (_) {
      emit(const ProductDetailState(ProductDetailStatus.loadFailed));
    }
  }

  Future<void> _delete(
    ProductDetailDeleteRequested event,
    Emitter<ProductDetailState> emit,
  ) async {
    final product = state.product;
    if (product == null ||
        (state.status != ProductDetailStatus.ready &&
            state.status != ProductDetailStatus.deleteFailed)) {
      return;
    }
    emit(ProductDetailState(ProductDetailStatus.deleting, product));
    try {
      final deleted = await _onDelete(product.id);
      emit(
        ProductDetailState(
          deleted
              ? ProductDetailStatus.deleted
              : ProductDetailStatus.deleteFailed,
          product,
        ),
      );
    } catch (_) {
      emit(ProductDetailState(ProductDetailStatus.deleteFailed, product));
    }
  }
}
