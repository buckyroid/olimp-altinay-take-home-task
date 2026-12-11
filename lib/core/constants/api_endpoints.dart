abstract final class ApiEndpoints {
  static const baseUrl = 'https://dummyjson.com';
  static const login = '/auth/login';
  static const refresh = '/auth/refresh';
  static const products = '/auth/products';
  static const searchProducts = '$products/search';
  static const productById = '$products/{id}';
}

const requiresAuthKey = 'requiresAuth';
