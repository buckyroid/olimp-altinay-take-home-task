import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';

import '../../../core/constants/api_endpoints.dart';
import 'models/product.dart';
import 'models/product_page.dart';

part 'product_service.g.dart';

@RestApi()
@lazySingleton
abstract class ProductService {
  @factoryMethod
  factory ProductService(Dio dio) = _ProductService;

  @GET(ApiEndpoints.products)
  Future<ProductPage> listProducts({
    @Query('limit') required int limit,
    @Query('skip') required int skip,
  });

  @GET(ApiEndpoints.searchProducts)
  Future<ProductPage> searchProducts({
    @Query('q') required String query,
    @Query('limit') required int limit,
    @Query('skip') required int skip,
  });

  @GET(ApiEndpoints.productById)
  Future<Product> getProduct(@Path('id') int id);

  @DELETE(ApiEndpoints.productById)
  Future<void> deleteProduct(@Path('id') int id);
}
