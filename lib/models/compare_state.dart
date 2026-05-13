import 'product.dart';

/// State model for product comparison (max 4 products)

class CompareState {
  final List<Product> products;

  const CompareState({this.products = const []});

  factory CompareState.empty() => const CompareState();

  bool get isEmpty => products.isEmpty;
  bool get isFull => products.length >= 4;
  int get count => products.length;

  bool contains(String itemCode) =>
      products.any((p) => p.itemCode == itemCode);

  CompareState addProduct(Product p) {
    if (isFull || contains(p.itemCode)) return this;
    return CompareState(products: [...products, p]);
  }

  CompareState removeProduct(String itemCode) {
    return CompareState(
      products: products.where((p) => p.itemCode != itemCode).toList(),
    );
  }

  CompareState clear() => CompareState.empty();
}
