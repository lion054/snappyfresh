import 'package:snappyfresh/models/product.dart';

// Cart item model for shopping cart
class CartItem {
  final String itemCode;
  final String itemName;
  final String? image;
  final int quantity;
  final UnitOfMeasure uom;
  final String warehouseCode;
  final String? salesVatGroup;
  final double? salesVatRate;

  CartItem({
    required this.itemCode,
    required this.itemName,
    this.image,
    required this.quantity,
    required this.uom,
    this.warehouseCode = 'DEFAULT',
    this.salesVatGroup,
    this.salesVatRate,
  });

  double get subtotal => uom.price * quantity;

  double get unitPrice => uom.price;

  factory CartItem.fromProduct(Product product, {int quantity = 1, UnitOfMeasure? uom}) {
    final selectedUom = uom ?? product.defaultUom;
    return CartItem(
      itemCode: product.itemCode,
      itemName: product.itemName,
      image: product.image.isNotEmpty ? product.image : null,
      quantity: quantity,
      uom: selectedUom,
      warehouseCode: product.warehouseCode,
      salesVatGroup: product.salesVATGroup,
      salesVatRate: product.salesVATRate,
    );
  }

  Map<String, dynamic> toJson() => {
    'itemCode': itemCode,
    'itemName': itemName,
    'quantity': quantity,
    'unitPrice': uom.price,
    'uomEntry': uom.uomEntry,
    'warehouseCode': warehouseCode,
  };

  Map<String, dynamic> toOrderLineJson() => {
    'itemCode': itemCode,
    'itemName': itemName,
    'quantity': quantity,
    'unitPrice': uom.price,
    'uomEntry': uom.uomEntry,
    'warehouseCode': warehouseCode,
  };

  CartItem copyWith({
    String? itemCode,
    String? itemName,
    String? image,
    int? quantity,
    UnitOfMeasure? uom,
    String? warehouseCode,
    String? salesVatGroup,
    double? salesVatRate,
  }) {
    return CartItem(
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      image: image ?? this.image,
      quantity: quantity ?? this.quantity,
      uom: uom ?? this.uom,
      warehouseCode: warehouseCode ?? this.warehouseCode,
      salesVatGroup: salesVatGroup ?? this.salesVatGroup,
      salesVatRate: salesVatRate ?? this.salesVatRate,
    );
  }
}

// Cart state for the app
class CartState {
  final List<CartItem> items;
  final bool isLoading;
  final String? error;

  const CartState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  factory CartState.initial() => const CartState();

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.subtotal);

  double get deliveryFee => 2.50; // Fixed delivery fee

  double get total => subtotal + deliveryFee;

  bool get isEmpty => items.isEmpty;

  bool get isNotEmpty => items.isNotEmpty;

  CartItem? findItem(String itemCode) {
    try {
      return items.firstWhere((item) => item.itemCode == itemCode);
    } catch (_) {
      return null;
    }
  }

  bool hasItem(String itemCode) => findItem(itemCode) != null;

  CartState copyWith({
    List<CartItem>? items,
    bool? isLoading,
    String? error,
  }) {
    return CartState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}
