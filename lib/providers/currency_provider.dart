import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import 'auth_provider.dart';

const _selectedCurrencyKey = 'selected_currency';

/// Currency state notifier for managing currency selection
class CurrencyNotifier extends StateNotifier<CurrencyState> {
  final Ref ref;

  CurrencyNotifier(this.ref) : super(const CurrencyState()) {
    _loadSavedCurrency();
  }

  Future<void> _loadSavedCurrency() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCode = prefs.getString(_selectedCurrencyKey);
      if (savedCode != null) {
        state = state.copyWith(
          selectedCurrency: Currency(code: savedCode, name: savedCode),
        );
      }
    } catch (_) {}
  }

  /// Fetch available currencies from API
  Future<void> fetchCurrencies() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final api = ref.read(apiRepositoryProvider);
      final currencies = await api.getCurrencies();

      // If no currency selected, use the first one or customer's currency
      Currency? selected = state.selectedCurrency;
      if (selected == null && currencies.isNotEmpty) {
        final user = ref.read(currentUserProvider);
        if (user != null) {
          selected = currencies.firstWhere(
            (c) => c.code == user.currency,
            orElse: () => currencies.first,
          );
        } else {
          selected = currencies.first;
        }
      }

      state = state.copyWith(
        currencies: currencies,
        selectedCurrency: selected,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Set selected currency and persist
  Future<void> setSelectedCurrency(Currency currency) async {
    state = state.copyWith(selectedCurrency: currency);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_selectedCurrencyKey, currency.code);
    } catch (_) {}
  }

  /// Get currency code for API requests
  String get currentCurrencyCode {
    return state.selectedCurrency?.code ??
           ref.read(currentUserProvider)?.currency ??
           'USD';
  }
}

/// Main currency provider
final currencyProvider = StateNotifierProvider<CurrencyNotifier, CurrencyState>((ref) {
  return CurrencyNotifier(ref);
});

/// Provider for fetching currencies list
final currenciesListProvider = FutureProvider<List<Currency>>((ref) async {
  final api = ref.watch(apiRepositoryProvider);
  return api.getCurrencies();
});

/// Provider for currently selected currency
final selectedCurrencyProvider = Provider<Currency?>((ref) {
  return ref.watch(currencyProvider).selectedCurrency;
});

/// Provider for current currency code (for API requests)
final currentCurrencyCodeProvider = Provider<String>((ref) {
  final currencyState = ref.watch(currencyProvider);
  final user = ref.watch(currentUserProvider);
  return currencyState.selectedCurrency?.code ?? user?.currency ?? 'USD';
});
