// Product and category related models

class ProductListResponse {
  final int recordCount;
  final int pageCount;
  final int pageNumber;
  final List<Product> products;

  ProductListResponse({
    required this.recordCount,
    required this.pageCount,
    required this.pageNumber,
    required this.products,
  });

  factory ProductListResponse.fromJson(Map<String, dynamic> json) {
    return ProductListResponse(
      recordCount: json['recordCount'] ?? 0,
      pageCount: json['pageCount'] ?? 0,
      pageNumber: json['pageNumber'] ?? 1,
      products: (json['values'] as List<dynamic>?)
              ?.map((p) => Product.fromJson(p as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class Product {
  final String itemCode;
  final String itemName;
  final String image;
  final List<String> pictures;
  final int defaultSalesUoMEntry;
  final String defaultSalesUoMName;
  final double price;
  final String currency;
  final String salesVATGroup;
  final double salesVATRate;
  final String warehouseCode;
  final double unitsOnStock;
  final double storeUnitPrice;
  final int itemsGroupCode;
  final List<UnitOfMeasure> uoMs;
  final String? description;

  Product({
    required this.itemCode,
    required this.itemName,
    required this.image,
    required this.pictures,
    required this.defaultSalesUoMEntry,
    required this.defaultSalesUoMName,
    required this.price,
    required this.currency,
    required this.salesVATGroup,
    required this.salesVATRate,
    required this.warehouseCode,
    required this.unitsOnStock,
    required this.storeUnitPrice,
    required this.itemsGroupCode,
    required this.uoMs,
    this.description,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      itemCode: json['itemCode'] ?? '',
      itemName: json['itemName'] ?? '',
      image: json['image'] ?? '',
      pictures: List<String>.from(json['pictures'] ?? []),
      defaultSalesUoMEntry: json['defaultSalesUoMEntry'] ?? 0,
      defaultSalesUoMName: json['defaultSalesUoMName'] ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] ?? 'USD',
      salesVATGroup: json['salesVATGroup'] ?? '',
      salesVATRate: (json['salesVATRate'] as num?)?.toDouble() ?? 0.0,
      warehouseCode: json['warehouseCode'] ?? '',
      unitsOnStock: (json['unitsOnStock'] as num?)?.toDouble() ?? 0.0,
      storeUnitPrice: (json['storeUnitPrice'] as num?)?.toDouble() ?? 0.0,
      itemsGroupCode: json['itemsGroupCode'] ?? 0,
      uoMs: (json['uoMs'] as List<dynamic>?)
              ?.map((u) => UnitOfMeasure.fromJson(u as Map<String, dynamic>))
              .toList() ??
          [],
      description: json['u_ONA_Description'],
    );
  }

  Map<String, dynamic> toJson() => {
    'itemCode': itemCode,
    'itemName': itemName,
    'image': image,
    'pictures': pictures,
    'defaultSalesUoMEntry': defaultSalesUoMEntry,
    'defaultSalesUoMName': defaultSalesUoMName,
    'price': price,
    'currency': currency,
    'salesVATGroup': salesVATGroup,
    'salesVATRate': salesVATRate,
    'warehouseCode': warehouseCode,
    'unitsOnStock': unitsOnStock,
    'storeUnitPrice': storeUnitPrice,
    'itemsGroupCode': itemsGroupCode,
    'uoMs': uoMs.map((u) => u.toJson()).toList(),
    'u_ONA_Description': description,
  };

  bool get isInStock => unitsOnStock > 0;

  UnitOfMeasure get defaultUom => uoMs.isNotEmpty
      ? uoMs.firstWhere(
          (u) => u.uomEntry == defaultSalesUoMEntry,
          orElse: () => uoMs.first,
        )
      : UnitOfMeasure.empty();

  // Alias getters for consistent naming convention across the app
  String get name => itemName;
  List<UnitOfMeasure> get unitOfMeasures => uoMs;
  String? get imageUrl => image.isNotEmpty ? image : (pictures.isNotEmpty ? pictures.first : null);
  String? get groupName => null; // Category name - would need to be fetched separately
}

class UnitOfMeasure {
  final int uomEntry;
  final String uomName;
  final double price;
  final double inStock;
  final double inventoryQuantityFactor;
  final String currency;
  final bool isPricingUOM;
  final bool isInventoryUOM;
  final double uomQuantity;

  UnitOfMeasure({
    required this.uomEntry,
    required this.uomName,
    required this.price,
    required this.inStock,
    required this.inventoryQuantityFactor,
    required this.currency,
    required this.isPricingUOM,
    required this.isInventoryUOM,
    required this.uomQuantity,
  });

  factory UnitOfMeasure.empty() => UnitOfMeasure(
    uomEntry: 0,
    uomName: 'Unit',
    price: 0.0,
    inStock: 0.0,
    inventoryQuantityFactor: 1.0,
    currency: 'USD',
    isPricingUOM: true,
    isInventoryUOM: true,
    uomQuantity: 1.0,
  );

  factory UnitOfMeasure.fromJson(Map<String, dynamic> json) {
    return UnitOfMeasure(
      uomEntry: json['uomEntry'] ?? 0,
      uomName: json['uomName'] ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      inStock: (json['inStock'] as num?)?.toDouble() ?? 0.0,
      inventoryQuantityFactor:
          (json['inventoryQuantityFactor'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] ?? 'USD',
      isPricingUOM: json['isPricingUOM'] ?? false,
      isInventoryUOM: json['isInventoryOM'] ?? false,
      uomQuantity: (json['uomQuantity'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
    'uomEntry': uomEntry,
    'uomName': uomName,
    'price': price,
    'inStock': inStock,
    'inventoryQuantityFactor': inventoryQuantityFactor,
    'currency': currency,
    'isPricingUOM': isPricingUOM,
    'isInventoryOM': isInventoryUOM,
    'uomQuantity': uomQuantity,
  };
}

class ItemGroup {
  final int groupCode;
  final String groupName;
  final String? image;
  final int itemCount;

  ItemGroup({
    required this.groupCode,
    required this.groupName,
    this.image,
    this.itemCount = 0,
  });

  factory ItemGroup.fromJson(Map<String, dynamic> json) {
    return ItemGroup(
      groupCode: json['number'] ?? json['groupCode'] ?? 0,
      groupName: json['groupName'] ?? json['name'] ?? '',
      image: json['image'],
      itemCount: json['itemCount'] ?? 0,
    );
  }

  // Alias for consistent naming
  String get name => groupName;
}
