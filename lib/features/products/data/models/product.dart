import 'package:json_annotation/json_annotation.dart';

part 'product.g.dart';

@JsonSerializable(createToJson: false)
class Product {
  const Product({
    required this.id,
    required this.title,
    required this.price,
    this.thumbnail = '',
    this.description = '',
    this.images = const [],
    this.rating,
    this.stock,
    this.shippingInformation,
    this.returnPolicy,
  });

  final int id;
  final String title;
  final double price;
  final String thumbnail;
  final String description;
  final List<String> images;
  final double? rating;
  final int? stock;
  final String? shippingInformation;
  final String? returnPolicy;

  factory Product.fromJson(Map<String, dynamic> json) =>
      _$ProductFromJson(json);
}
