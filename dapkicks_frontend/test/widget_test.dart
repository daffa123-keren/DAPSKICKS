import 'package:dapkicks/models/models.dart';
import 'package:dapkicks/widgets/store_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('product parser accepts decimal strings returned by MySQL', () {
    final product = ProductModel.fromJson({
      'id': 12,
      'category_id': 3,
      'name': 'Everyday Runner',
      'price': '125000.00',
      'stock': 4,
      'image_url': null,
    });

    expect(product.price, 125000);
    expect(product.categoryId, 3);
    expect(product.stock, 4);
  });

  test('product parser accepts categoryId in product mutation responses', () {
    final product = ProductModel.fromJson({
      'id': 13,
      'categoryId': 5,
      'name': 'Street Runner',
      'price': '99000.00',
      'stock': 2,
      'image_url': null,
    });

    expect(product.categoryId, 5);
  });

  testWidgets('a local sneaker fallback is rendered without a product URL', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 220,
          height: 160,
          child: ProductImage(url: null),
        ),
      ),
    );

    expect(find.byType(SneakerPlaceholder), findsOneWidget);
  });
}
