import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

const _favoritesKey = 'favorites_items';

class FavoriteItem {
  final String itemCode;
  final String itemName;
  final String? imageUrl;
  final double price;
  final String currency;
  final String uomName;

  FavoriteItem({
    required this.itemCode,
    required this.itemName,
    this.imageUrl,
    required this.price,
    required this.currency,
    this.uomName = '',
  });

  factory FavoriteItem.fromJson(Map<String, dynamic> json) {
    return FavoriteItem(
      itemCode: json['itemCode'] ?? '',
      itemName: json['itemName'] ?? '',
      imageUrl: json['imageUrl'],
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] ?? 'USD',
      uomName: json['uomName'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'itemCode': itemCode,
    'itemName': itemName,
    'imageUrl': imageUrl,
    'price': price,
    'currency': currency,
    'uomName': uomName,
  };

  factory FavoriteItem.fromProduct(Product product) {
    return FavoriteItem(
      itemCode: product.itemCode,
      itemName: product.itemName,
      imageUrl: product.imageUrl,
      price: product.price,
      currency: product.currency,
      uomName: product.defaultSalesUoMName,
    );
  }
}

class FavoritesState {
  final List<FavoriteItem> items;
  final bool isLoading;
  final String? error;

  FavoritesState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  int get count => items.length;
  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;

  FavoritesState copyWith({
    List<FavoriteItem>? items,
    bool? isLoading,
    String? error,
  }) {
    return FavoritesState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class FavoritesNotifier extends StateNotifier<FavoritesState> {
  FavoritesNotifier() : super(FavoritesState(isLoading: true)) {
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favoritesJson = prefs.getString(_favoritesKey);

      if (favoritesJson != null) {
        final List<dynamic> decoded = jsonDecode(favoritesJson);
        final items = decoded
            .map((item) => FavoriteItem.fromJson(item as Map<String, dynamic>))
            .toList();
        state = FavoritesState(items: items);
      } else {
        state = FavoritesState();
      }
    } catch (e) {
      state = FavoritesState(error: e.toString());
    }
  }

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = jsonEncode(state.items.map((item) => item.toJson()).toList());
      await prefs.setString(_favoritesKey, json);
    } catch (_) {}
  }

  void addItem(Product product) {
    final exists = state.items.any((item) => item.itemCode == product.itemCode);
    if (!exists) {
      final newItem = FavoriteItem.fromProduct(product);
      state = state.copyWith(items: [...state.items, newItem]);
      _saveFavorites();
    }
  }

  void removeItem(String itemCode) {
    state = state.copyWith(
      items: state.items.where((item) => item.itemCode != itemCode).toList(),
    );
    _saveFavorites();
  }

  void removeFavorite(String itemCode) => removeItem(itemCode);

  void clearAll() {
    state = FavoritesState();
    _saveFavorites();
  }

  bool isFavorite(String itemCode) {
    return state.items.any((item) => item.itemCode == itemCode);
  }
}

final favoritesProvider = StateNotifierProvider<FavoritesNotifier, FavoritesState>((ref) {
  return FavoritesNotifier();
});
