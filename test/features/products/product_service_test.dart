import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:olimp_2_interview/features/products/data/product_service.dart';

import '../../fakes/fake_http_adapter.dart';

void main() {
  const item = {
    'id': 12,
    'title': 'Table Lamp',
    'price': 17,
    'images': ['https://example.test/lamp.webp'],
  };

  test('Lists and searches authenticated pages with limit and skip', () async {
    final requests = <RequestOptions>[];
    final client = fakeDio((request) async {
      requests.add(request);
      return jsonResponse(
        jsonEncode({
          'products': [item],
          'total': 15,
          'skip': 10,
          'limit': 5,
        }),
        200,
      );
    });
    addTearDown(client.close);
    final service = ProductService(client);

    final page = await service.listProducts(limit: 5, skip: 10);
    expect(page.skip, 10);
    expect(page.limit, 5);
    expect(page.total, 15);
    expect(page.products.single.id, 12);
    expect(page.products.single.price, 17.0);

    const query = 'lamp & light';
    final results = await service.searchProducts(
      query: query,
      limit: 5,
      skip: 0,
    );
    expect(results.products.single.title, 'Table Lamp');
    expect(requests.map((request) => request.method), ['GET', 'GET']);
    expect(requests.first.uri.path, '/auth/products');
    expect(requests.first.uri.queryParameters, {'limit': '5', 'skip': '10'});
    expect(requests.last.uri.path, '/auth/products/search');
    expect(requests.last.uri.queryParameters, {
      'q': query,
      'limit': '5',
      'skip': '0',
    });
  });

  test('Loads and deletes the selected product by its ID', () async {
    final requests = <RequestOptions>[];
    final client = fakeDio((request) async {
      requests.add(request);
      return jsonResponse(jsonEncode(item), 200);
    });
    addTearDown(client.close);
    final service = ProductService(client);
    final product = await service.getProduct(12);
    expect(product.images, item['images']);
    expect(product.description, isEmpty);

    await service.deleteProduct(product.id);
    expect(requests.map((request) => request.uri.path), [
      '/auth/products/12',
      '/auth/products/12',
    ]);
    expect(requests.map((request) => request.method), ['GET', 'DELETE']);
  });
}
