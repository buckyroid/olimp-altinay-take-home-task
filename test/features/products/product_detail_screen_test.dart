import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:olimp_2_interview/core/constants/app_strings.dart';
import 'package:olimp_2_interview/features/products/bloc/product_detail_bloc.dart';
import 'package:olimp_2_interview/features/products/data/models/product.dart';
import 'package:olimp_2_interview/features/products/data/product_service.dart';
import 'package:olimp_2_interview/features/products/presentation/product_detail_screen.dart';

class _DetailService extends Fake implements ProductService {
  _DetailService(this.read);
  final Future<Product> Function(int id) read;

  @override
  Future<Product> getProduct(int id) => read(id);
}

void main() {
  const product = Product(id: 8, title: 'Desk lamp', price: 32.5);

  testWidgets('A failed detail request can be retried for the same product', (
    tester,
  ) async {
    final pending = Completer<Product>();
    final requested = <int>[];
    final service = _DetailService((id) {
      requested.add(id);
      return requested.length == 1 ? pending.future : Future.value(product);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) =>
              ProductDetailBloc(service, product.id, (_) async => false)
                ..add(const ProductDetailRequested()),
          child: const ProductDetailScreen(),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pending.completeError(Exception('offline'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.detailLoadError), findsOneWidget);
    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();
    expect(requested, [product.id, product.id]);
    expect(find.text(product.title), findsOneWidget);
    expect(find.text(AppStrings.detailLoadError), findsNothing);
  });

  testWidgets(
    'An unsuccessful delete stays on detail and a successful retry returns to the list',
    (tester) async {
      final pending = Completer<bool>();
      final deleted = <int>[];
      final service = _DetailService((_) async => product);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider(
                      create: (_) =>
                          ProductDetailBloc(service, product.id, (id) {
                            deleted.add(id);
                            return deleted.length == 1
                                ? pending.future
                                : Future.value(true);
                          })..add(const ProductDetailRequested()),
                      child: const ProductDetailScreen(),
                    ),
                  ),
                ),
                child: const Text('Open detail'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open detail'));
      await tester.pumpAndSettle();
      final delete = find.text(AppStrings.deleteProduct);
      await tester.scrollUntilVisible(delete, 200);
      await tester.tap(delete);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text(AppStrings.deletingProduct), findsOneWidget);
      expect(deleted, [product.id]);

      pending.complete(false);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.deleteProductError), findsOneWidget);
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(deleted, [product.id, product.id]);
      expect(find.text('Open detail'), findsOneWidget);
      expect(find.byType(ProductDetailScreen), findsNothing);
    },
  );
}
