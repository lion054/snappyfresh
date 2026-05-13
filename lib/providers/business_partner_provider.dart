import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/models/models.dart';
import 'package:snappyfresh/providers/auth_provider.dart';
import 'package:snappyfresh/providers/cart_provider.dart';
import 'package:snappyfresh/providers/product_provider.dart';
import 'package:snappyfresh/providers/account_provider.dart';
import 'package:snappyfresh/providers/order_provider.dart';
import 'package:snappyfresh/providers/scheduled_order_provider.dart';
import 'package:snappyfresh/providers/favorites_provider.dart';

final customerPartnersProvider =
    FutureProvider<List<BusinessPartner>>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.isGuest || authState.token == null) return [];
  final api = ref.watch(apiRepositoryProvider);
  return api.getCustomerPartners();
});

class SwitchPartnerState {
  final bool isSwitching;
  final String? error;
  final bool success;

  const SwitchPartnerState({
    this.isSwitching = false,
    this.error,
    this.success = false,
  });

  SwitchPartnerState copyWith({
    bool? isSwitching,
    String? error,
    bool clearError = false,
    bool? success,
  }) {
    return SwitchPartnerState(
      isSwitching: isSwitching ?? this.isSwitching,
      error: clearError ? null : (error ?? this.error),
      success: success ?? this.success,
    );
  }
}

final switchPartnerProvider = StateNotifierProvider.autoDispose<
    SwitchPartnerNotifier, SwitchPartnerState>((ref) {
  return SwitchPartnerNotifier(ref);
});

class SwitchPartnerNotifier extends StateNotifier<SwitchPartnerState> {
  final Ref _ref;

  SwitchPartnerNotifier(this._ref) : super(const SwitchPartnerState());

  Future<bool> switchTo(String cardCode) async {
    state = state.copyWith(isSwitching: true, clearError: true);
    try {
      final api = _ref.read(apiRepositoryProvider);
      final response = await api.switchBusinessPartner(cardCode);

      // 1. Persist new token + user identity
      await _ref.read(authProvider.notifier).updateFromLoginResponse(response);

      // 2. Clear cart — different account = different pricing tier & items
      _ref.read(cartProvider.notifier).clearCart();

      // 3. Clear account-specific favorites
      _ref.read(favoritesProvider.notifier).clearAll();

      // 4. Invalidate every customer-scoped cache so stale data
      //    from the previous account never surfaces under the new one.
      //    Products are intentionally included — pricing tiers differ per customer type.
      _ref
        ..invalidate(customerPartnersProvider)
        ..invalidate(productsProvider)
        ..invalidate(categoriesProvider)
        ..invalidate(featuredProductsProvider)
        ..invalidate(userProfileProvider)
        ..invalidate(walletBalanceProvider)
        ..invalidate(ordersProvider)
        ..invalidate(accountBalanceProvider)
        ..invalidate(addressesProvider)
        ..invalidate(statementsProvider)
        ..invalidate(paymentHistoryProvider)
        ..invalidate(invoicesProvider)
        ..invalidate(incomingPaymentsProvider)
        ..invalidate(storeOrderSchedulesProvider)
        ..invalidate(scheduledOrdersProvider);

      state = state.copyWith(isSwitching: false, success: true);
      return true;
    } catch (e) {
      state = state.copyWith(isSwitching: false, error: e.toString());
      return false;
    }
  }
}
