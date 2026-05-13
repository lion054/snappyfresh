// Product filter state model

enum SortOption {
  relevance,
  priceAsc,
  priceDesc,
  newest,
}

extension SortOptionLabel on SortOption {
  String get label {
    switch (this) {
      case SortOption.relevance: return 'Relevance';
      case SortOption.priceAsc: return 'Price: Low → High';
      case SortOption.priceDesc: return 'Price: High → Low';
      case SortOption.newest: return 'Newest';
    }
  }
}

class ProductFilters {
  final int? category;
  final double? minPrice;
  final double? maxPrice;
  final List<String> vendors;
  final int? rating;
  final bool? inStock;
  final SortOption sortBy;

  const ProductFilters({
    this.category,
    this.minPrice,
    this.maxPrice,
    this.vendors = const [],
    this.rating,
    this.inStock,
    this.sortBy = SortOption.relevance,
  });

  bool get hasActiveFilters =>
      category != null ||
      minPrice != null ||
      maxPrice != null ||
      vendors.isNotEmpty ||
      rating != null ||
      inStock == true ||
      sortBy != SortOption.relevance;

  int get activeCount {
    int count = 0;
    if (category != null) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (vendors.isNotEmpty) count++;
    if (rating != null) count++;
    if (inStock == true) count++;
    if (sortBy != SortOption.relevance) count++;
    return count;
  }

  ProductFilters copyWith({
    int? category,
    bool clearCategory = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    List<String>? vendors,
    int? rating,
    bool clearRating = false,
    bool? inStock,
    SortOption? sortBy,
  }) {
    return ProductFilters(
      category: clearCategory ? null : (category ?? this.category),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      vendors: vendors ?? this.vendors,
      rating: clearRating ? null : (rating ?? this.rating),
      inStock: inStock ?? this.inStock,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}
