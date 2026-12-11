import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/product.dart';
import '../product_view_model.dart';
import 'product_image.dart';

class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.products, required this.onOpen});

  final List<Product> products;
  final ValueChanged<Product> onOpen;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
    sliver: SliverList.separated(
      itemCount: (products.length + 1) ~/ 2,
      separatorBuilder: (_, _) => const SizedBox(height: 18),
      itemBuilder: (context, row) {
        final index = row * 2;
        return Row(
          spacing: 10,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final product in products.skip(index).take(2))
              Expanded(
                child: _ProductCard(product, onTap: () => onOpen(product)),
              ),
            if (index + 1 == products.length) const Spacer(),
          ],
        );
      },
    ),
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard(this.product, {required this.onTap});

  static const _viewModel = ProductViewModel();

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: .94,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ProductImage(url: product.thumbnail),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.title,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 16,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _viewModel.formatPrice(product.price),
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 18,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
