import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/models/models.dart';
import 'package:snappyfresh/providers/auth_provider.dart';
import 'package:snappyfresh/providers/cart_provider.dart';
import 'package:snappyfresh/providers/account_provider.dart';
import 'package:snappyfresh/providers/currency_provider.dart';

// Payment method enum - includes Account/Wallet
enum PaymentMethod {
  payNow,
  innBucks,
  ecocash,
  cashOnDelivery,
  account,
}

extension PaymentMethodExt on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.payNow:
        return 'PayNow';
      case PaymentMethod.innBucks:
        return 'InnBucks';
      case PaymentMethod.ecocash:
        return 'EcoCash';
      case PaymentMethod.cashOnDelivery:
        return 'Cash on Delivery';
      case PaymentMethod.account:
        return 'Account Balance';
    }
  }

  String get description {
    switch (this) {
      case PaymentMethod.payNow:
        return 'Pay securely with Visa/Mastercard';
      case PaymentMethod.innBucks:
        return 'Pay with InnBucks wallet';
      case PaymentMethod.ecocash:
        return 'Pay with EcoCash mobile money';
      case PaymentMethod.cashOnDelivery:
        return 'Pay when you receive your order';
      case PaymentMethod.account:
        return 'Pay from your account balance';
    }
  }

  String get apiValue {
    switch (this) {
      case PaymentMethod.payNow:
        return 'PayNow';
      case PaymentMethod.innBucks:
        return 'InnBucks';
      case PaymentMethod.ecocash:
        return 'Ecocash';
      case PaymentMethod.cashOnDelivery:
        return 'CashOnDelivery';
      case PaymentMethod.account:
        return 'Account';
    }
  }

  bool get requiresPhoneNumber {
    return this == PaymentMethod.ecocash || this == PaymentMethod.innBucks;
  }

  bool get isInstantPayment {
    return this != PaymentMethod.cashOnDelivery;
  }

  bool get requiresRegistration {
    return this == PaymentMethod.cashOnDelivery || this == PaymentMethod.account;
  }

  bool get availableForGuests {
    return this == PaymentMethod.payNow ||
        this == PaymentMethod.innBucks ||
        this == PaymentMethod.ecocash;
  }
}

// Orders list provider
final ordersProvider = FutureProvider<List<Order>>((ref) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.isGuest) {
    return [];
  }

  final api = ref.watch(apiRepositoryProvider);
  return api.getOrders();
});

// Single order detail provider
final orderDetailProvider = FutureProvider.family<Order, int>((ref, docEntry) async {
  final api = ref.watch(apiRepositoryProvider);
  return api.getOrder(docEntry);
});

// Account balance provider
final accountBalanceProvider = FutureProvider<double>((ref) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.isGuest || authState.user?.cardCode == null) {
    return 0.0;
  }

  try {
    final api = ref.watch(apiRepositoryProvider);
    return await api.getWalletBalance(authState.user!.cardCode);
  } catch (_) {
    return 0.0;
  }
});

// Checkout state
class CheckoutState {
  final DeliveryAddress? selectedAddress;
  final double deliveryCharge;
  final PaymentMethod selectedPaymentMethod;
  final bool isProcessing;
  final Order? completedOrder;
  final PaymentResult? paymentResult;
  final String? error;

  const CheckoutState({
    this.selectedAddress,
    this.deliveryCharge = 2.50,
    this.selectedPaymentMethod = PaymentMethod.cashOnDelivery,
    this.isProcessing = false,
    this.completedOrder,
    this.paymentResult,
    this.error,
  });

  CheckoutState copyWith({
    DeliveryAddress? selectedAddress,
    double? deliveryCharge,
    PaymentMethod? selectedPaymentMethod,
    bool? isProcessing,
    Order? completedOrder,
    PaymentResult? paymentResult,
    String? error,
    bool clearOrder = false,
    bool clearPayment = false,
  }) {
    return CheckoutState(
      selectedAddress: selectedAddress ?? this.selectedAddress,
      deliveryCharge: deliveryCharge ?? this.deliveryCharge,
      selectedPaymentMethod: selectedPaymentMethod ?? this.selectedPaymentMethod,
      isProcessing: isProcessing ?? this.isProcessing,
      completedOrder: clearOrder ? null : (completedOrder ?? this.completedOrder),
      paymentResult: clearPayment ? null : (paymentResult ?? this.paymentResult),
      error: error,
    );
  }
}

// Checkout result
class CheckoutResult {
  final Order? order;
  final PaymentResult? paymentResult;
  final String? cartId;

  CheckoutResult({this.order, this.paymentResult, this.cartId});
}

// Checkout notifier
class CheckoutNotifier extends StateNotifier<CheckoutState> {
  final Ref ref;

  CheckoutNotifier(this.ref) : super(const CheckoutState());

  void setDeliveryAddress(DeliveryAddress address) {
    state = state.copyWith(selectedAddress: address);
  }

  void setPaymentMethod(PaymentMethod method) {
    state = state.copyWith(selectedPaymentMethod: method);
  }

  void setDeliveryCharge(double charge) {
    state = state.copyWith(deliveryCharge: charge);
  }

  /// Process checkout - matches Angular cart.component.ts flow exactly
  /// Flow: previewCart -> get cartId -> createOrder with cartId
  Future<CheckoutResult?> processCheckout({
    required DeliveryAddress billingAddress,
    required DeliveryAddress shippingAddress,
    String? comments,
    String? paymentPhoneNumber,
    String? suburb,
  }) async {
    final authState = ref.read(authProvider);
    final cartState = ref.read(cartProvider);

    if (!authState.isAuthenticated || authState.user == null) {
      state = state.copyWith(error: 'Please login to complete your order');
      return null;
    }

    if (cartState.isEmpty) {
      state = state.copyWith(error: 'Your cart is empty');
      return null;
    }

    final paymentMethod = state.selectedPaymentMethod;

    if (paymentMethod.requiresRegistration && authState.isGuest) {
      state = state.copyWith(
        error: '${paymentMethod.displayName} is only available for registered users. Please login or register.',
      );
      return null;
    }

    state = state.copyWith(isProcessing: true, error: null);

    try {
      final api = ref.read(apiRepositoryProvider);

      // Get phone number - Angular uses e164Number format
      final phone = paymentPhoneNumber ?? shippingAddress.phoneNumber ?? '';
      // Build full name like Angular: firstName + lastName (no space in between in Angular)
      final firstName = billingAddress.firstName ?? shippingAddress.firstName ?? '';
      final lastName = billingAddress.lastName ?? shippingAddress.lastName ?? '';
      final fullName = '$firstName$lastName';
      final currency = ref.read(currentCurrencyCodeProvider);

      print('=== CHECKOUT: Step 1 - Preview Cart ===');
      print('Items count: ${cartState.items.length}');
      print('Payment method: ${paymentMethod.apiValue}');
      print('Currency: $currency');
      print('Phone: $phone');
      print('Full name: $fullName');
      print('Suburb: $suburb');

      // Step 1: Preview cart to get cartId
      // Matches Angular: POST /StoreInvoices/Carts
      Map<String, dynamic> previewResult;
      try {
        previewResult = await api.previewCartForCheckout(
          items: cartState.items,
          billingAddress: billingAddress,
          shippingAddress: shippingAddress,
          paymentMethod: paymentMethod.apiValue,
          paymentPhoneNumber: phone,
          paymentFullName: fullName,
          returnUrl: 'https://snappyfresh.app/payment-callback',
          comments: comments ?? '',
          docCurrency: currency,
          suburb: suburb,
        );
        print('Preview result keys: ${previewResult.keys.toList()}');
        print('Preview cartId: ${previewResult['cartId']}');
      } catch (e) {
        print('Preview cart failed: $e');
        throw Exception('Failed to preview cart: $e');
      }

      final cartId = previewResult['cartId'] as String?;
      if (cartId == null || cartId.isEmpty) {
        print('ERROR: No cartId in preview result');
        print('Full preview result: $previewResult');
        throw Exception('Failed to create cart preview - no cartId returned. Server response: ${previewResult.keys.join(', ')}');
      }

      print('=== CHECKOUT: Step 2 - Create Order ===');
      print('Cart ID: $cartId');
      print('Payment method: $paymentMethod');

      // Step 2: Create order based on payment method
      Order? order;
      PaymentResult? paymentResult;

      try {
        switch (paymentMethod) {
          case PaymentMethod.cashOnDelivery:
          case PaymentMethod.ecocash:
          case PaymentMethod.account:
            print('Calling createOrderFromCart...');
            order = await api.createOrderFromCart(cartId: cartId);
            print('Order created: docEntry=${order.docEntry}, docNum=${order.docNum}');
            break;

          case PaymentMethod.innBucks:
            print('Calling createOrderInnBucks...');
            final innBucksResult = await api.createOrderInnBucks(cartId: cartId);
            print('InnBucks result keys: ${innBucksResult.keys.toList()}');
            paymentResult = PaymentResult.fromJson(innBucksResult);
            if (innBucksResult.containsKey('docEntry') || innBucksResult.containsKey('docNum')) {
              order = Order.fromJson(innBucksResult);
              print('Order from InnBucks: docEntry=${order.docEntry}');
            }
            break;

          case PaymentMethod.payNow:
            print('Calling createOrderPayNow...');
            final payNowResult = await api.createOrderPayNow(cartId: cartId);
            print('PayNow result keys: ${payNowResult.keys.toList()}');
            paymentResult = PaymentResult.fromJson(payNowResult);
            if (payNowResult.containsKey('docEntry') || payNowResult.containsKey('docNum')) {
              order = Order.fromJson(payNowResult);
              print('Order from PayNow: docEntry=${order.docEntry}');
            }
            break;
        }
      } catch (e) {
        print('Create order failed: $e');
        throw Exception('Order creation failed: $e');
      }

      // Clear cart after successful order creation
      ref.read(cartProvider.notifier).clearCart();

      if (paymentMethod == PaymentMethod.account) {
        ref.invalidate(accountBalanceProvider);
      }

      state = state.copyWith(
        isProcessing: false,
        completedOrder: order,
        paymentResult: paymentResult,
      );

      print('=== CHECKOUT: Success ===');
      return CheckoutResult(
        order: order,
        paymentResult: paymentResult,
        cartId: cartId,
      );
    } catch (e) {
      print('=== CHECKOUT: Error ===');
      print('Error: $e');
      state = state.copyWith(
        isProcessing: false,
        error: e.toString(),
      );
      return null;
    }
  }

  Future<PaymentStatus?> checkPaymentStatus({
    required String method,
    String? pollUrl,
    String? reference,
    String? code,
  }) async {
    try {
      final api = ref.read(apiRepositoryProvider);

      if (method == 'InnBucks' && reference != null && code != null) {
        final result = await api.enquireInnBucksCode(reference: reference, code: code);
        return PaymentStatus.fromJson(result);
      } else if (pollUrl != null) {
        return await api.checkPayNowStatus(pollUrl);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  void reset() {
    state = const CheckoutState();
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final checkoutProvider = StateNotifierProvider<CheckoutNotifier, CheckoutState>((ref) {
  return CheckoutNotifier(ref);
});

// Delivery zones provider
final deliveryZonesProvider = FutureProvider<List<DeliveryZone>>((ref) async {
  final api = ref.watch(apiRepositoryProvider);
  return api.getDeliveryZones();
});

// Delivery places provider - returns Country/City/Suburb structure
// Matches Angular: GET /DeliveryZones/Places
final deliveryPlacesProvider = FutureProvider<List<Country>>((ref) async {
  final api = ref.watch(apiRepositoryProvider);
  return api.getDeliveryPlaces();
});

// Delivery charges provider
final deliveryChargesProvider = FutureProvider<List<DeliveryCharge>>((ref) async {
  final api = ref.watch(apiRepositoryProvider);
  return api.getDeliveryCharges();
});

// ==================== INVOICE PAYMENT ====================

// Invoice payment state
class InvoicePaymentState {
  final int? docEntry;
  final int? docNum;
  final double amount;
  final String currency;
  final PaymentMethod paymentMethod;
  final bool isProcessing;
  final bool isLoading;
  final bool isSuccess;
  final String? error;
  final PaymentResult? paymentResult;
  final String? innBucksCode;
  final String? innBucksReference;
  final int pollAttempts;
  final Map<String, dynamic>? rawInvoice; // The full invoice object from API

  const InvoicePaymentState({
    this.docEntry,
    this.docNum,
    this.amount = 0.0,
    this.currency = 'USD',
    this.paymentMethod = PaymentMethod.ecocash,
    this.isProcessing = false,
    this.isLoading = false,
    this.isSuccess = false,
    this.error,
    this.paymentResult,
    this.innBucksCode,
    this.innBucksReference,
    this.pollAttempts = 0,
    this.rawInvoice,
  });

  bool get isReady => rawInvoice != null && !isLoading;

  InvoicePaymentState copyWith({
    int? docEntry,
    int? docNum,
    double? amount,
    String? currency,
    PaymentMethod? paymentMethod,
    bool? isProcessing,
    bool? isLoading,
    bool? isSuccess,
    String? error,
    PaymentResult? paymentResult,
    String? innBucksCode,
    String? innBucksReference,
    int? pollAttempts,
    Map<String, dynamic>? rawInvoice,
    bool clearError = false,
    bool clearPaymentResult = false,
  }) {
    return InvoicePaymentState(
      docEntry: docEntry ?? this.docEntry,
      docNum: docNum ?? this.docNum,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isProcessing: isProcessing ?? this.isProcessing,
      isLoading: isLoading ?? this.isLoading,
      isSuccess: isSuccess ?? this.isSuccess,
      error: clearError ? null : (error ?? this.error),
      paymentResult: clearPaymentResult ? null : (paymentResult ?? this.paymentResult),
      innBucksCode: innBucksCode ?? this.innBucksCode,
      innBucksReference: innBucksReference ?? this.innBucksReference,
      pollAttempts: pollAttempts ?? this.pollAttempts,
      rawInvoice: rawInvoice ?? this.rawInvoice,
    );
  }
}

// Invoice payment notifier
class InvoicePaymentNotifier extends StateNotifier<InvoicePaymentState> {
  final Ref ref;

  InvoicePaymentNotifier(this.ref) : super(const InvoicePaymentState());

  /// Initialize with invoice info and fetch the full invoice detail
  Future<void> setInvoice({
    required int docEntry,
    required int docNum,
    required double amount,
    required String currency,
  }) async {
    state = InvoicePaymentState(
      docEntry: docEntry,
      docNum: docNum,
      amount: amount,
      currency: currency,
      isLoading: true,
    );

    // Fetch the full invoice detail from API
    try {
      final api = ref.read(apiRepositoryProvider);
      final rawInvoice = await api.getInvoiceDetail(docEntry);
      state = state.copyWith(
        rawInvoice: rawInvoice,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load invoice details: ${e.toString()}',
      );
    }
  }

  void setPaymentMethod(PaymentMethod method) {
    state = state.copyWith(paymentMethod: method);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void reset() {
    state = const InvoicePaymentState();
  }

  /// Pay invoice with EcoCash
  Future<bool> payWithEcocash({
    required String phoneNumber,
    required String fullName,
    required String email,
  }) async {
    final authState = ref.read(authProvider);
    if (!authState.isAuthenticated || authState.user == null) {
      state = state.copyWith(error: 'Please login to make a payment');
      return false;
    }

    if (state.rawInvoice == null) {
      state = state.copyWith(error: 'Invoice not loaded. Please try again.');
      return false;
    }

    state = state.copyWith(isProcessing: true, clearError: true);

    try {
      final api = ref.read(apiRepositoryProvider);
      await api.payInvoiceEcocash(
        cardCode: authState.user!.cardCode,
        docCurrency: state.currency,
        transferSum: state.amount,
        paymentPhoneNumber: phoneNumber,
        paymentFullName: fullName,
        email: email,
        invoice: state.rawInvoice!,
      );

      state = state.copyWith(
        isProcessing: false,
        isSuccess: true,
      );

      // Refresh invoices list
      ref.invalidate(invoicesProvider);

      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Pay invoice with InnBucks - Step 1: Get QR code
  Future<bool> initiateInnBucksPayment({
    required String phoneNumber,
    required String fullName,
    required String email,
  }) async {
    final authState = ref.read(authProvider);
    if (!authState.isAuthenticated || authState.user == null) {
      state = state.copyWith(error: 'Please login to make a payment');
      return false;
    }

    if (state.rawInvoice == null) {
      state = state.copyWith(error: 'Invoice not loaded. Please try again.');
      return false;
    }

    state = state.copyWith(isProcessing: true, clearError: true, pollAttempts: 0);

    try {
      final api = ref.read(apiRepositoryProvider);
      final result = await api.payInvoiceInnBucks(
        cardCode: authState.user!.cardCode,
        docCurrency: state.currency,
        transferSum: state.amount,
        paymentPhoneNumber: phoneNumber,
        paymentFullName: fullName,
        email: email,
        invoice: state.rawInvoice!,
      );

      final paymentResult = PaymentResult.fromJson(result);
      final code = result['code'] as String?;
      final payment = result['payment'] as Map<String, dynamic>?;
      final reference = payment?['paymentReference'] as String?;

      state = state.copyWith(
        isProcessing: false,
        paymentResult: paymentResult,
        innBucksCode: code ?? paymentResult.paymentCode,
        innBucksReference: reference ?? paymentResult.paymentReference,
      );

      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Poll InnBucks payment status
  Future<bool> checkInnBucksPaymentStatus({
    required String phoneNumber,
    required String fullName,
    required String email,
  }) async {
    if (state.innBucksCode == null || state.innBucksReference == null) {
      state = state.copyWith(error: 'Missing payment code or reference');
      return false;
    }

    if (state.rawInvoice == null) {
      state = state.copyWith(error: 'Invoice not loaded. Please try again.');
      return false;
    }

    final authState = ref.read(authProvider);
    if (!authState.isAuthenticated || authState.user == null) {
      return false;
    }

    try {
      final api = ref.read(apiRepositoryProvider);
      final result = await api.enquireInnBucksCode(
        reference: state.innBucksReference!,
        code: state.innBucksCode!,
      );

      final status = (result['status'] as String?)?.toLowerCase() ?? '';

      if (status == 'claimed') {
        // Payment successful - finalize
        await api.finalizeInvoicePayment(
          cardCode: authState.user!.cardCode,
          docCurrency: state.currency,
          transferSum: state.amount,
          paymentReference: state.innBucksReference!,
          paymentCode: state.innBucksCode!,
          paymentPhoneNumber: phoneNumber,
          paymentFullName: fullName,
          email: email,
          paymentMethod: 'InnBucks',
          invoice: state.rawInvoice!,
        );

        state = state.copyWith(
          isSuccess: true,
          isProcessing: false,
        );

        // Refresh invoices list
        ref.invalidate(invoicesProvider);

        return true;
      }

      // Increment poll attempts
      state = state.copyWith(pollAttempts: state.pollAttempts + 1);
      return false;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  /// Pay invoice with PayNow - Get redirect URL
  Future<bool> initiatePayNowPayment({
    required String phoneNumber,
    required String fullName,
    required String email,
    String returnUrl = 'snappyfresh://payment-callback',
  }) async {
    final authState = ref.read(authProvider);
    if (!authState.isAuthenticated || authState.user == null) {
      state = state.copyWith(error: 'Please login to make a payment');
      return false;
    }

    if (state.rawInvoice == null) {
      state = state.copyWith(error: 'Invoice not loaded. Please try again.');
      return false;
    }

    state = state.copyWith(isProcessing: true, clearError: true);

    try {
      final api = ref.read(apiRepositoryProvider);
      final result = await api.payInvoicePayNow(
        cardCode: authState.user!.cardCode,
        docCurrency: state.currency,
        transferSum: state.amount,
        paymentPhoneNumber: phoneNumber,
        paymentFullName: fullName,
        email: email,
        invoice: state.rawInvoice!,
        returnUrl: returnUrl,
      );

      final paymentResult = PaymentResult.fromJson(result);

      state = state.copyWith(
        isProcessing: false,
        paymentResult: paymentResult,
      );

      return true;
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Mark payment as complete (for PayNow after return)
  void markPaymentComplete() {
    state = state.copyWith(isSuccess: true);
    ref.invalidate(invoicesProvider);
  }
}

// Invoice payment provider
final invoicePaymentProvider = StateNotifierProvider<InvoicePaymentNotifier, InvoicePaymentState>((ref) {
  return InvoicePaymentNotifier(ref);
});

