import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';

class ProductLoadError extends StatelessWidget {
  const ProductLoadError({
    super.key,
    required this.message,
    required this.onRetry,
  });
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        TextButton(onPressed: onRetry, child: const Text(AppStrings.retry)),
      ],
    ),
  );
}
