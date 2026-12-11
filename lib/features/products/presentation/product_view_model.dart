class ProductViewModel {
  const ProductViewModel();

  String formatPrice(double price) => '\$${price.toStringAsFixed(2)}';
}
