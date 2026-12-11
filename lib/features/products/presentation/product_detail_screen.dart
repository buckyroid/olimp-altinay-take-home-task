import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/product_detail_bloc.dart';
import 'widgets/product_information.dart';
import 'widgets/product_load_error.dart';

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProductDetailBloc, ProductDetailState>(
      listenWhen: (_, state) => state.status == ProductDetailStatus.deleted,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) => PopScope(
        canPop: state.status != ProductDetailStatus.deleting,
        child: Scaffold(
          backgroundColor: AppColors.white,
          appBar: AppBar(
            title: const Text(AppStrings.productDetails),
            backgroundColor: AppColors.sky,
            foregroundColor: AppColors.ink,
          ),
          body: SafeArea(top: false, child: _body(context, state)),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, ProductDetailState state) {
    final bloc = context.read<ProductDetailBloc>();
    if (state.status == ProductDetailStatus.loadFailed) {
      return Center(
        child: ProductLoadError(
          message: AppStrings.detailLoadError,
          onRetry: () => bloc.add(const ProductDetailRequested()),
        ),
      );
    }
    final product = state.product;
    if (product == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final deleting = state.status == ProductDetailStatus.deleting;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            ProductInformation(product: product),
            const SizedBox(height: 20),
            if (state.status == ProductDetailStatus.deleteFailed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    AppStrings.deleteProductError,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: deleting
                  ? null
                  : () => bloc.add(const ProductDetailDeleteRequested()),
              icon: const Icon(Icons.delete_outline),
              label: Text(
                deleting
                    ? AppStrings.deletingProduct
                    : AppStrings.deleteProduct,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
