import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/product_list_bloc.dart';
import 'widgets/product_grid.dart';
import 'widgets/product_list_header.dart';
import 'widgets/product_list_initial_view.dart';
import 'widgets/product_load_error.dart';

class ProductListScreen extends StatelessWidget {
  const ProductListScreen({
    super.key,
    required this.onSignOut,
    required this.onOpenProduct,
    this.signingOut = false,
    this.signOutFailed = false,
  });

  final VoidCallback onSignOut;
  final ValueChanged<int> onOpenProduct;
  final bool signingOut;
  final bool signOutFailed;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProductListBloc, ProductListState>(builder: _buildList);
  }

  Widget _buildList(BuildContext context, ProductListState state) {
    final bloc = context.read<ProductListBloc>();
    return Scaffold(
      backgroundColor: state.hasLoadedOnce ? AppColors.sky : null,
      body: SafeArea(
        bottom: !state.hasLoadedOnce,
        child: state.hasLoadedOnce
            ? _catalog(state, bloc)
            : ProductListInitialView(
                loadFailed: state.status == ProductListStatus.failure,
                onRetry: bloc.refresh,
                onSignOut: signingOut ? null : onSignOut,
                signOutFailed: signOutFailed,
              ),
      ),
    );
  }

  Widget _catalog(ProductListState state, ProductListBloc bloc) {
    return ColoredBox(
      color: AppColors.white,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: RefreshIndicator(
            onRefresh: bloc.refresh,
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: (event) {
                if (event.depth == 0 &&
                    event.metrics.extentAfter < 240 &&
                    state.hasMore &&
                    state.status == ProductListStatus.ready) {
                  bloc.add(const ProductsNextPageRequested());
                }
                return false;
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: ProductListHeader(
                      onSearch: (query) =>
                          bloc.add(ProductSearchChanged(query)),
                      onSignOut: onSignOut,
                      signingOut: signingOut,
                    ),
                  ),
                  if (signOutFailed)
                    const SliverToBoxAdapter(
                      child: Center(child: Text(AppStrings.signOutFailed)),
                    ),
                  if (state.products.isNotEmpty)
                    ProductGrid(
                      products: state.products,
                      onOpen: (product) => onOpenProduct(product.id),
                    ),
                  SliverToBoxAdapter(
                    child: SafeArea(
                      top: false,
                      child: _listFooter(state, bloc),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _listFooter(ProductListState state, ProductListBloc bloc) {
    switch (state.status) {
      case ProductListStatus.failure:
        return ProductLoadError(
          message: AppStrings.loadProductsError,
          onRetry: bloc.refresh,
        );
      case ProductListStatus.loadMoreFailure:
        return ProductLoadError(
          message: AppStrings.loadMoreError,
          onRetry: () => bloc.add(const ProductsNextPageRequested()),
        );
      case ProductListStatus.loading:
      case ProductListStatus.loadingMore:
        return const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        );
      case ProductListStatus.ready:
        if (state.products.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text(AppStrings.noProductsFound)),
          );
        }
        if (state.hasMore) {
          return TextButton(
            onPressed: () => bloc.add(const ProductsNextPageRequested()),
            child: const Text(AppStrings.loadMore),
          );
        }
        return const SizedBox(height: 12);
    }
  }
}
