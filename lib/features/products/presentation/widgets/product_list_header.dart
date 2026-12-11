import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';

class ProductListHeader extends StatefulWidget {
  const ProductListHeader({
    super.key,
    required this.onSearch,
    required this.onSignOut,
    required this.signingOut,
  });

  final ValueChanged<String> onSearch;
  final VoidCallback onSignOut;
  final bool signingOut;

  @override
  State<ProductListHeader> createState() => _ProductListHeaderState();
}

class _ProductListHeaderState extends State<ProductListHeader> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: AppColors.searchOutline),
    );
    return ColoredBox(
      color: AppColors.sky,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: const Text(
                      AppStrings.products,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.4,
                      ),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: widget.signingOut
                      ? AppStrings.signingOut
                      : AppStrings.account,
                  enabled: !widget.signingOut,
                  icon: widget.signingOut
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.person_outline,
                          color: AppColors.ink,
                          size: 30,
                        ),
                  onSelected: (_) => widget.onSignOut(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: AppStrings.signOut,
                      child: Text(AppStrings.signOut),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _search,
              builder: (context, value, _) => TextField(
                controller: _search,
                onChanged: widget.onSearch,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: AppStrings.searchProducts,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: AppStrings.clearSearch,
                          onPressed: () {
                            _search.clear();
                            widget.onSearch('');
                          },
                          icon: const Icon(Icons.close),
                        ),
                  filled: true,
                  fillColor: AppColors.white,
                  isDense: true,
                  border: outline,
                  enabledBorder: outline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
