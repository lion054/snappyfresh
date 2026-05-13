import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import 'auth_provider.dart';

/// State for delivery places (countries, cities, suburbs)
class DeliveryPlacesState {
  final List<Country> countries;
  final Country? selectedCountry;
  final City? selectedCity;
  final Suburb? selectedSuburb;
  final bool isLoading;
  final String? error;

  const DeliveryPlacesState({
    this.countries = const [],
    this.selectedCountry,
    this.selectedCity,
    this.selectedSuburb,
    this.isLoading = false,
    this.error,
  });

  List<City> get cities => selectedCountry?.cities ?? [];
  List<Suburb> get suburbs => selectedCity?.suburbs ?? [];

  DeliveryPlacesState copyWith({
    List<Country>? countries,
    Country? selectedCountry,
    City? selectedCity,
    Suburb? selectedSuburb,
    bool? isLoading,
    String? error,
    bool clearCountry = false,
    bool clearCity = false,
    bool clearSuburb = false,
  }) {
    return DeliveryPlacesState(
      countries: countries ?? this.countries,
      selectedCountry: clearCountry ? null : (selectedCountry ?? this.selectedCountry),
      selectedCity: clearCity ? null : (selectedCity ?? this.selectedCity),
      selectedSuburb: clearSuburb ? null : (selectedSuburb ?? this.selectedSuburb),
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Notifier for delivery places
class DeliveryPlacesNotifier extends StateNotifier<DeliveryPlacesState> {
  final Ref ref;

  DeliveryPlacesNotifier(this.ref) : super(const DeliveryPlacesState());

  /// Fetch delivery places from API
  Future<void> fetchDeliveryPlaces() async {
    if (state.countries.isNotEmpty) return; // Already loaded

    state = state.copyWith(isLoading: true, error: null);

    try {
      final api = ref.read(apiRepositoryProvider);
      final countries = await api.getDeliveryPlaces();

      // Set default selections if available
      Country? defaultCountry;
      City? defaultCity;

      if (countries.isNotEmpty) {
        defaultCountry = countries.first;
        if (defaultCountry.cities.isNotEmpty) {
          defaultCity = defaultCountry.cities.first;
        }
      }

      state = state.copyWith(
        countries: countries,
        selectedCountry: defaultCountry,
        selectedCity: defaultCity,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Select a country and update cities
  void selectCountry(Country country) {
    state = state.copyWith(
      selectedCountry: country,
      clearCity: true,
      clearSuburb: true,
    );

    // Auto-select first city if available
    if (country.cities.isNotEmpty) {
      selectCity(country.cities.first);
    }
  }

  /// Select a country by code
  void selectCountryByCode(String countryCode) {
    final country = state.countries.firstWhere(
      (c) => c.countryCode == countryCode,
      orElse: () => state.countries.first,
    );
    selectCountry(country);
  }

  /// Select a city and update suburbs
  void selectCity(City city) {
    state = state.copyWith(
      selectedCity: city,
      clearSuburb: true,
    );
  }

  /// Select a city by name
  void selectCityByName(String cityName) {
    final city = state.cities.firstWhere(
      (c) => c.name == cityName,
      orElse: () => state.cities.first,
    );
    selectCity(city);
  }

  /// Select a suburb
  void selectSuburb(Suburb suburb) {
    state = state.copyWith(selectedSuburb: suburb);
  }

  /// Select a suburb by name
  void selectSuburbByName(String suburbName) {
    final suburb = state.suburbs.firstWhere(
      (s) => s.name == suburbName,
      orElse: () => state.suburbs.isNotEmpty ? state.suburbs.first : Suburb(name: suburbName),
    );
    selectSuburb(suburb);
  }

  /// Reset selections
  void reset() {
    state = const DeliveryPlacesState();
  }
}

/// Provider for delivery places state (with selection tracking)
final deliveryPlacesStateProvider = StateNotifierProvider<DeliveryPlacesNotifier, DeliveryPlacesState>((ref) {
  return DeliveryPlacesNotifier(ref);
});

/// Provider to fetch delivery places on demand (use deliveryPlacesProvider from order_provider for simple list)
final deliveryPlacesFutureProvider = FutureProvider<List<Country>>((ref) async {
  final api = ref.watch(apiRepositoryProvider);
  return api.getDeliveryPlaces();
});

/// State for business partner details
class BusinessPartnerState {
  final BusinessPartnerDetails? details;
  final bool isLoading;
  final String? error;

  const BusinessPartnerState({
    this.details,
    this.isLoading = false,
    this.error,
  });

  BusinessPartnerState copyWith({
    BusinessPartnerDetails? details,
    bool? isLoading,
    String? error,
  }) {
    return BusinessPartnerState(
      details: details ?? this.details,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Notifier for business partner details
class BusinessPartnerNotifier extends StateNotifier<BusinessPartnerState> {
  final Ref ref;

  BusinessPartnerNotifier(this.ref) : super(const BusinessPartnerState());

  /// Fetch business partner details
  Future<void> fetchDetails() async {
    final authState = ref.read(authProvider);
    if (!authState.isAuthenticated || authState.user == null) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final api = ref.read(apiRepositoryProvider);
      final details = await api.getBusinessPartnerDetails(authState.user!.cardCode);
      state = state.copyWith(details: details, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void reset() {
    state = const BusinessPartnerState();
  }
}

/// Provider for business partner details
final businessPartnerProvider = StateNotifierProvider<BusinessPartnerNotifier, BusinessPartnerState>((ref) {
  return BusinessPartnerNotifier(ref);
});
