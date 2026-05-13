import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/models/models.dart';
import 'package:snappyfresh/providers/auth_provider.dart';
import 'package:snappyfresh/providers/currency_provider.dart';

// Products list provider with pagination and currency support
final productsProvider = FutureProvider.family<ProductListResponse, ProductsParams>((ref, params) async {
  final authState = ref.watch(authProvider);

  // Wait for auth to finish loading
  if (authState.isLoading) {
    return ProductListResponse(
      recordCount: 0,
      pageCount: 0,
      pageNumber: 1,
      products: [],
    );
  }

  // Check if we have a token
  if (authState.token == null || authState.token!.isEmpty) {
    return ProductListResponse(
      recordCount: 0,
      pageCount: 0,
      pageNumber: 1,
      products: [],
    );
  }

  final api = ref.watch(apiRepositoryProvider);
  final currency = ref.watch(currentCurrencyCodeProvider);
  return api.getProducts(
    currency: params.currency ?? currency,
    pageSize: params.pageSize,
    pageNumber: params.pageNumber,
    categoryCode: params.categoryCode,
    searchQuery: params.searchQuery,
  );
});

// Parameters for products query
class ProductsParams {
  final int pageSize;
  final int pageNumber;
  final int? categoryCode;
  final String? searchQuery;
  final String? currency;

  const ProductsParams({
    this.pageSize = 20,
    this.pageNumber = 1,
    this.categoryCode,
    this.searchQuery,
    this.currency,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductsParams &&
          pageSize == other.pageSize &&
          pageNumber == other.pageNumber &&
          categoryCode == other.categoryCode &&
          searchQuery == other.searchQuery &&
          currency == other.currency;

  @override
  int get hashCode =>
      pageSize.hashCode ^
      pageNumber.hashCode ^
      (categoryCode?.hashCode ?? 0) ^
      (searchQuery?.hashCode ?? 0) ^
      (currency?.hashCode ?? 0);
}

// Single product provider
final productProvider = FutureProvider.family<Product?, String>((ref, itemCode) async {
  final hasSession = ref.watch(hasSessionProvider);
  if (!hasSession) return null;

  final api = ref.watch(apiRepositoryProvider);
  return api.getProduct(itemCode);
});

// Categories provider - waits for session
final categoriesProvider = FutureProvider<List<ItemGroup>>((ref) async {
  final authState = ref.watch(authProvider);

  // Wait for auth to finish loading
  if (authState.isLoading) {
    return [];
  }

  // Check if we have a token
  if (authState.token == null || authState.token!.isEmpty) {
    return [];
  }

  final api = ref.watch(apiRepositoryProvider);
  return api.getCategories(
    pageSize: 100,
    pageNumber: 1,
  );
});

// Categories with pagination support
final paginatedCategoriesProvider = FutureProvider.family<List<ItemGroup>, CategoriesParams>((ref, params) async {
  final hasSession = ref.watch(hasSessionProvider);
  if (!hasSession) return [];

  final api = ref.watch(apiRepositoryProvider);
  return api.getCategories(
    pageSize: params.pageSize,
    pageNumber: params.pageNumber,
  );
});

// Parameters for categories query
class CategoriesParams {
  final int pageSize;
  final int pageNumber;
  final String? queryExtension;
  final String? filterExtension;

  const CategoriesParams({
    this.pageSize = 20,
    this.pageNumber = 1,
    this.queryExtension,
    this.filterExtension,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoriesParams &&
          pageSize == other.pageSize &&
          pageNumber == other.pageNumber &&
          queryExtension == other.queryExtension &&
          filterExtension == other.filterExtension;

  @override
  int get hashCode =>
      pageSize.hashCode ^
      pageNumber.hashCode ^
      (queryExtension?.hashCode ?? 0) ^
      (filterExtension?.hashCode ?? 0);
}

// Upsells provider
final upSellsProvider = FutureProvider.family<List<Product>, List<String>>((ref, itemCodes) async {
  if (itemCodes.isEmpty) return [];
  final hasSession = ref.watch(hasSessionProvider);
  if (!hasSession) return [];

  final api = ref.watch(apiRepositoryProvider);
  return api.getUpSells(itemCodes);
});

// Cross-sells provider
final crossSellsProvider = FutureProvider.family<List<Product>, List<String>>((ref, itemCodes) async {
  if (itemCodes.isEmpty) return [];
  final hasSession = ref.watch(hasSessionProvider);
  if (!hasSession) return [];

  final api = ref.watch(apiRepositoryProvider);
  return api.getCrossSells(itemCodes);
});

// Search state notifier for debounced search
class SearchNotifier extends StateNotifier<SearchState> {
  final Ref ref;

  SearchNotifier(this.ref) : super(const SearchState());

  void setQuery(String query) {
    state = state.copyWith(query: query, isSearching: query.isNotEmpty);
  }

  Future<void> search() async {
    if (state.query.isEmpty) {
      state = state.copyWith(results: [], isSearching: false);
      return;
    }

    final hasSession = ref.read(hasSessionProvider);
    if (!hasSession) {
      state = state.copyWith(
        error: 'Session not ready',
        isLoading: false,
      );
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final api = ref.read(apiRepositoryProvider);
      final currency = ref.read(currentCurrencyCodeProvider);
      final response = await api.getProducts(
        currency: currency,
        pageSize: 50,
        searchQuery: state.query,
      );
      state = state.copyWith(
        results: response.products,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
        isLoading: false,
      );
    }
  }

  void clear() {
    state = const SearchState();
  }
}

class SearchState {
  final String query;
  final List<Product> results;
  final bool isLoading;
  final bool isSearching;
  final String? error;

  const SearchState({
    this.query = '',
    this.results = const [],
    this.isLoading = false,
    this.isSearching = false,
    this.error,
  });

  SearchState copyWith({
    String? query,
    List<Product>? results,
    bool? isLoading,
    bool? isSearching,
    String? error,
  }) {
    return SearchState(
      query: query ?? this.query,
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      isSearching: isSearching ?? this.isSearching,
      error: error,
    );
  }
}

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(ref);
});

// Featured/Home products - first page of products
final featuredProductsProvider = FutureProvider<List<Product>>((ref) async {
  final hasSession = ref.watch(hasSessionProvider);
  if (!hasSession) return [];

  final result = await ref.watch(productsProvider(const ProductsParams(pageSize: 20)).future);
  return result.products;
});

// Products by category
final productsByCategoryProvider = FutureProvider.family<List<Product>, int>((ref, categoryCode) async {
  final hasSession = ref.watch(hasSessionProvider);
  if (!hasSession) return [];

  final result = await ref.watch(productsProvider(ProductsParams(
    pageSize: 50,
    categoryCode: categoryCode,
  )).future);
  return result.products;
});
