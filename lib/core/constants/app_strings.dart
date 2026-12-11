abstract final class AppStrings {
  static const appTitle = 'olimp task altinay';

  static const loginTitle = 'Sign in to\nthe catalog';
  static const username = 'Username';
  static const password = 'Password';
  static const signIn = 'Sign in';
  static const showPassword = 'Show password';
  static const hidePassword = 'Hide password';
  static const usernameRequired = 'Enter your username.';
  static const passwordRequired = 'Enter your password.';
  static const signingIn = 'Signing in…';
  static const signedIn = 'You’re signed in.';
  static const signOut = 'Sign out';
  static const signingOut = 'Signing out…';
  static const signOutFailed = 'Could not sign out. Please try again.';
  static const invalidCredentials =
      'Incorrect username or password. Please try again.';
  static const networkError =
      'Could not connect. Check your connection and try again.';
  static const loginUnavailable =
      'Sign-in is unavailable right now. Please try again.';

  static const products = 'Products';
  static const account = 'Account';
  static const searchProducts = 'Search products';
  static const clearSearch = 'Clear search';
  static const noProductsFound = 'No products found';
  static const retry = 'Try again';
  static const loadProductsError =
      'Could not load products. Check your connection and try again.';
  static const loadMoreError = 'Could not load more products.';
  static const loadMore = 'Load more';
  static const productDetails = 'Product details';
  static const detailLoadError = 'Could not load this product.';
  static const price = 'Price';
  static const description = 'Description';
  static const deleteProduct = 'Delete product';
  static const deletingProduct = 'Deleting…';
  static const deleteProductError =
      'Could not delete this product. Please try again.';
  static const shippingAndReturns = 'Shipping and returns';
  static const shipping = 'Shipping';
  static const returns = 'Returns';
  static const outOfStock = 'Out of stock';
  static String inStock(int count) => 'In stock ($count)';
  static String rating(double value) =>
      'Rating ${value.toStringAsFixed(1)} out of 5';
}
