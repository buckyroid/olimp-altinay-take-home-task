import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.url, this.fit = BoxFit.contain});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    const fallback = Center(
      child: Icon(Icons.image_outlined, color: AppColors.fieldOutline),
    );
    return ColoredBox(
      color: AppColors.imageBackground,
      child: url.isEmpty
          ? fallback
          : Image.network(
              url,
              fit: fit,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
