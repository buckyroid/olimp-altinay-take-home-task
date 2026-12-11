import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import 'product_load_error.dart';

class ProductListInitialView extends StatelessWidget {
  const ProductListInitialView({
    super.key,
    required this.loadFailed,
    required this.onRetry,
    required this.onSignOut,
    required this.signOutFailed,
  });

  final bool loadFailed;
  final VoidCallback onRetry;
  final VoidCallback? onSignOut;
  final bool signOutFailed;

  @override
  Widget build(BuildContext context) {
    if (!loadFailed) return const Center(child: CircularProgressIndicator());
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ProductLoadError(
            message: AppStrings.loadProductsError,
            onRetry: onRetry,
          ),
          TextButton(
            onPressed: onSignOut,
            child: const Text(AppStrings.signOut),
          ),
          if (signOutFailed) const Text(AppStrings.signOutFailed),
        ],
      ),
    );
  }
}
