import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/product.dart';
import '../product_view_model.dart';
import 'product_image.dart';

class ProductInformation extends StatelessWidget {
  const ProductInformation({super.key, required this.product});

  static const _viewModel = ProductViewModel();

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final shipping = product.shippingInformation;
    final returns = product.returnPolicy;
    final stock = product.stock;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 1.4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ProductImage(
              url: product.images.firstOrNull ?? product.thumbnail,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(
            product.title,
            style: theme.headlineSmall?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (product.rating case final rating?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                const Icon(Icons.star, color: AppColors.cobalt, size: 18),
                const SizedBox(width: 4),
                Flexible(child: Text(AppStrings.rating(rating))),
              ],
            ),
          ),
        const SizedBox(height: 18),
        const Text(AppStrings.price),
        Wrap(
          spacing: 20,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _viewModel.formatPrice(product.price),
              style: theme.headlineMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (stock != null)
              Text(
                stock > 0 ? AppStrings.inStock(stock) : AppStrings.outOfStock,
              ),
          ],
        ),
        if (product.description.isNotEmpty) ...[
          const Divider(height: 28),
          Text(AppStrings.description, style: theme.titleMedium),
          const SizedBox(height: 4),
          Text(product.description),
        ],
        if ((shipping?.isNotEmpty ?? false) ||
            (returns?.isNotEmpty ?? false)) ...[
          const Divider(height: 28),
          Text(AppStrings.shippingAndReturns, style: theme.titleMedium),
          if (shipping != null && shipping.isNotEmpty)
            _DeliveryInfo(
              icon: Icons.local_shipping_outlined,
              label: AppStrings.shipping,
              value: shipping,
            ),
          if (returns != null && returns.isNotEmpty)
            _DeliveryInfo(
              icon: Icons.keyboard_return,
              label: AppStrings.returns,
              value: returns,
            ),
        ],
      ],
    );
  }
}

class _DeliveryInfo extends StatelessWidget {
  const _DeliveryInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19),
        const SizedBox(width: 8),
        Expanded(child: Text(label)),
        const SizedBox(width: 8),
        Flexible(child: Text(value, textAlign: TextAlign.end)),
      ],
    ),
  );
}
