import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/models/models.dart';

final productFiltersProvider =
    StateNotifierProvider<ProductFiltersNotifier, ProductFilters>((ref) {
  return ProductFiltersNotifier();
});

class ProductFiltersNotifier extends StateNotifier<ProductFilters> {
  ProductFiltersNotifier() : super(const ProductFilters());

  void updateCategory(int? category) =>
      state = state.copyWith(category: category, clearCategory: category == null);

  void updatePriceRange(double? min, double? max) =>
      state = state.copyWith(minPrice: min, maxPrice: max);

  void toggleVendor(String vendor) {
    final vendors = List<String>.from(state.vendors);
    if (vendors.contains(vendor)) {
      vendors.remove(vendor);
    } else {
      vendors.add(vendor);
    }
    state = state.copyWith(vendors: vendors);
  }

  void updateRating(int? rating) =>
      state = state.copyWith(rating: rating, clearRating: rating == null);

  void toggleInStock(bool value) => state = state.copyWith(inStock: value);

  void updateSortBy(SortOption sort) => state = state.copyWith(sortBy: sort);

  void setFilters(ProductFilters filters) => state = filters;

  void clearAll() => state = const ProductFilters();
}

// Applies active filters to a product list — pure client-side, no API call
List<Product> applyFilters(List<Product> products, ProductFilters filters) {
  var result = products.where((p) {
    if (filters.inStock == true && !p.isInStock) return false;
    if (filters.minPrice != null && p.price < filters.minPrice!) return false;
    if (filters.maxPrice != null && p.price > filters.maxPrice!) return false;
    return true;
  }).toList();

  switch (filters.sortBy) {
    case SortOption.priceAsc:
      result.sort((a, b) => a.price.compareTo(b.price));
    case SortOption.priceDesc:
      result.sort((a, b) => b.price.compareTo(a.price));
    case SortOption.relevance:
    case SortOption.newest:
      break;
  }

  return result;
}
