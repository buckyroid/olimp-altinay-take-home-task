import 'package:json_annotation/json_annotation.dart';

import 'product.dart';

part 'product_page.g.dart';

@JsonSerializable(createToJson: false)
class ProductPage {
  const ProductPage({
    required this.products,
    required this.total,
    required this.skip,
    required this.limit,
  });

  final List<Product> products;
  final int total;
  final int skip;
  final int limit;

  factory ProductPage.fromJson(Map<String, dynamic> json) =>
      _$ProductPageFromJson(json);
}
