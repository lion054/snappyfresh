import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

const _cartStorageKey = 'cart_items';

// Cart update event for FAB animation
class CartUpdateEvent {
  final String? itemName;
  final DateTime timestamp;

  CartUpdateEvent({this.itemName}) : timestamp = DateTime.now();
}

// Provider to track cart updates for animations
final cartUpdateEventProvider = StateProvider<CartUpdateEvent?>((ref) => null);

// Cart state notifier with persistence
class CartNotifier extends StateNotifier<CartState> {
  final Ref ref;

  CartNotifier(this.ref) : super(CartState.initial()) {
    _loadSavedCart();
  }

  // Load cart from SharedPreferences on init
  Future<void> _loadSavedCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartJson = prefs.getString(_cartStorageKey);
      if (cartJson != null) {
        final cartData = jsonDecode(cartJson) as List<dynamic>;
        final items = cartData
            .map((item) => _cartItemFromJson(item as Map<String, dynamic>))
            .whereType<CartItem>()
            .toList();
        if (items.isNotEmpty) {
          state = state.copyWith(items: items);
        }
      }
    } catch (_) {
      // Silently fail - start with empty cart
    }
  }

  // Save cart to SharedPreferences
  Future<void> _saveCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartData = state.items.map((item) => _cartItemToJson(item)).toList();
      await prefs.setString(_cartStorageKey, jsonEncode(cartData));
    } catch (_) {
      // Silently fail
    }
  }

  // Convert CartItem to JSON for storage
  Map<String, dynamic> _cartItemToJson(CartItem item) {
    return {
      'itemCode': item.itemCode,
      'itemName': item.itemName,
      'image': item.image,
      'quantity': item.quantity,
      'warehouseCode': item.warehouseCode,
      'salesVatGroup': item.salesVatGroup,
      'salesVatRate': item.salesVatRate,
      'uom': {
        'uomEntry': item.uom.uomEntry,
        'uomName': item.uom.uomName,
        'price': item.uom.price,
        'inStock': item.uom.inStock,
        'inventoryQuantityFactor': item.uom.inventoryQuantityFactor,
        'currency': item.uom.currency,
        'isPricingUOM': item.uom.isPricingUOM,
        'isInventoryOM': item.uom.isInventoryUOM,
        'uomQuantity': item.uom.uomQuantity,
      },
    };
  }

  // Convert JSON to CartItem
  CartItem? _cartItemFromJson(Map<String, dynamic> json) {
    try {
      final uomJson = json['uom'] as Map<String, dynamic>;
      return CartItem(
        itemCode: json['itemCode'] ?? '',
        itemName: json['itemName'] ?? '',
        image: json['image'],
        quantity: json['quantity'] ?? 1,
        warehouseCode: json['warehouseCode'] ?? 'DEFAULT',
        salesVatGroup: json['salesVatGroup'],
        salesVatRate: (json['salesVatRate'] as num?)?.toDouble(),
        uom: UnitOfMeasure(
          uomEntry: uomJson['uomEntry'] ?? 0,
          uomName: uomJson['uomName'] ?? 'Unit',
          price: (uomJson['price'] as num?)?.toDouble() ?? 0.0,
          inStock: (uomJson['inStock'] as num?)?.toDouble() ?? 0.0,
          inventoryQuantityFactor: (uomJson['inventoryQuantityFactor'] as num?)?.toDouble() ?? 1.0,
          currency: uomJson['currency'] ?? 'USD',
          isPricingUOM: uomJson['isPricingUOM'] ?? true,
          isInventoryUOM: uomJson['isInventoryOM'] ?? true,
          uomQuantity: (uomJson['uomQuantity'] as num?)?.toDouble() ?? 1.0,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  // Add item to cart
  void addItem(Product product, {int quantity = 1, UnitOfMeasure? uom}) {
    final existingIndex = state.items.indexWhere((item) => item.itemCode == product.itemCode);

    if (existingIndex >= 0) {
      // Update existing item quantity
      final existingItem = state.items[existingIndex];
      final updatedItem = existingItem.copyWith(
        quantity: existingItem.quantity + quantity,
      );
      final updatedItems = [...state.items];
      updatedItems[existingIndex] = updatedItem;
      state = state.copyWith(items: updatedItems);
    } else {
      // Add new item
      final newItem = CartItem.fromProduct(product, quantity: quantity, uom: uom);
      state = state.copyWith(items: [...state.items, newItem]);
    }

    // Trigger cart update event for FAB animation
    ref.read(cartUpdateEventProvider.notifier).state = CartUpdateEvent(itemName: product.itemName);

    // Persist cart
    _saveCart();
  }

  // Update item quantity
  void updateQuantity(String itemCode, int quantity) {
    if (quantity <= 0) {
      removeItem(itemCode);
      return;
    }

    final updatedItems = state.items.map((item) {
      if (item.itemCode == itemCode) {
        return item.copyWith(quantity: quantity);
      }
      return item;
    }).toList();

    state = state.copyWith(items: updatedItems);
    _saveCart();
  }

  // Increment item quantity
  void incrementQuantity(String itemCode) {
    final item = state.findItem(itemCode);
    if (item != null) {
      updateQuantity(itemCode, item.quantity + 1);
    }
  }

  // Decrement item quantity
  void decrementQuantity(String itemCode) {
    final item = state.findItem(itemCode);
    if (item != null) {
      updateQuantity(itemCode, item.quantity - 1);
    }
  }

  // Remove item from cart
  void removeItem(String itemCode) {
    final updatedItems = state.items.where((item) => item.itemCode != itemCode).toList();
    state = state.copyWith(items: updatedItems);
    _saveCart();
  }

  // Clear all items
  void clearCart() {
    state = CartState.initial();
    _saveCart();
  }

  // Check if item is in cart
  bool hasItem(String itemCode) => state.hasItem(itemCode);

  // Get item quantity
  int getQuantity(String itemCode) {
    final item = state.findItem(itemCode);
    return item?.quantity ?? 0;
  }
}

// Main cart provider
final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref);
});

// Convenience providers
final cartItemsProvider = Provider<List<CartItem>>((ref) {
  return ref.watch(cartProvider).items;
});

final cartItemCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).itemCount;
});

final cartSubtotalProvider = Provider<double>((ref) {
  return ref.watch(cartProvider).subtotal;
});

final cartTotalProvider = Provider<double>((ref) {
  return ref.watch(cartProvider).total;
});

final cartIsEmptyProvider = Provider<bool>((ref) {
  return ref.watch(cartProvider).isEmpty;
});

// Check if specific item is in cart
final itemInCartProvider = Provider.family<bool, String>((ref, itemCode) {
  return ref.watch(cartProvider).hasItem(itemCode);
});

// Get quantity of specific item in cart
final itemQuantityProvider = Provider.family<int, String>((ref, itemCode) {
  final item = ref.watch(cartProvider).findItem(itemCode);
  return item?.quantity ?? 0;
});
