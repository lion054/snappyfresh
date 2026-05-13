import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

// API configuration
class ApiConfig {
  static const String baseUrl = 'https://yomilk.erpona.com:8092/api/';
  static const Duration timeout = Duration(seconds: 30);
  static const String defaultCurrency = 'USD';
  // Default VAT group used when server requires a VAT group on payments
  static const String defaultVatGroup = 'O3';
}

// API Repository - handles all API interactions
class ApiRepository {
  final String? authToken;
  final Duration timeout;

  ApiRepository({
    this.authToken,
    this.timeout = ApiConfig.timeout,
  });

  // Create new instance with token
  ApiRepository withToken(String token) {
    return ApiRepository(authToken: token, timeout: timeout);
  }

  // Build HTTP headers
  Map<String, String> _buildHeaders({bool includeAuth = true}) {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    
    if (includeAuth && authToken != null && authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $authToken';
    }
    
    return headers;
  }

  // Handle HTTP response
  dynamic _handleResponse(http.Response response) {
    // Check if response is HTML (error page) instead of JSON
    final body = response.body;
    if (body.trimLeft().startsWith('<!DOCTYPE') || body.trimLeft().startsWith('<html')) {
      throw ApiException('Service unavailable - please try again later', code: response.statusCode);
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body.isEmpty) return null;
      try {
        return jsonDecode(body);
      } on FormatException {
        throw ApiException('Invalid response from server', code: response.statusCode);
      }
    } else if (response.statusCode == 401) {
      throw ApiException('Unauthorized - Please login again', code: 401);
    } else if (response.statusCode == 404) {
      // Try to parse any error details from the body
      String errorDetail = 'Resource not found';
      if (body.isNotEmpty) {
        try {
          final errorBody = jsonDecode(body);
          if (errorBody is Map<String, dynamic>) {
            errorDetail = errorBody['message'] ?? errorBody['Message'] ?? errorBody['error'] ?? 'Resource not found';
          }
        } catch (_) {
          // If not JSON, include the raw body (truncated)
          errorDetail = 'Resource not found: ${body.length > 100 ? body.substring(0, 100) : body}';
        }
      }
      throw ApiException(errorDetail, code: 404);
    } else if (response.statusCode == 400) {
      try {
        final errorBody = jsonDecode(body);

        // Try different error message formats
        String errorMessage = 'Bad request';
        if (errorBody is Map<String, dynamic>) {
          // Check for various error message formats
          errorMessage = errorBody['message']
              ?? errorBody['Message']
              ?? errorBody['error']
              ?? errorBody['Error']
              ?? errorBody['title']
              ?? errorBody['Title']
              ?? 'Bad request';

          // Check for validation errors
          if (errorBody.containsKey('errors')) {
            final errors = errorBody['errors'];
            if (errors is Map) {
              final errorMessages = <String>[];
              errors.forEach((key, value) {
                if (value is List) {
                  errorMessages.add('$key: ${value.join(", ")}');
                } else {
                  errorMessages.add('$key: $value');
                }
              });
              if (errorMessages.isNotEmpty) {
                errorMessage = errorMessages.join('; ');
              }
            }
          }

          // Check for SAP B1 specific error format
          if (errorBody.containsKey('odata.error')) {
            final odataError = errorBody['odata.error'];
            errorMessage = odataError['message']?['value'] ?? errorMessage;
          }
        }

        // Include the full parsed error body in the exception so callers can present detailed validation info
        throw ApiException('$errorMessage: ${jsonEncode(errorBody)}', code: 400);
      } on FormatException {
        throw ApiException('Bad request: $body', code: 400);
      }
    } else {
      throw ApiException('Server error: ${response.statusCode}', code: response.statusCode);
    }
  }

  // ==================== AUTHENTICATION ====================

  Future<LoginResponse> login({
    required String username,
    required String password,
    String? companyDB,
  }) async {
    final payload = {
      'username': username,
      'password': password,
      if (companyDB != null) 'companyDB': companyDB,
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}Auths/Login/BusinessPartners'),
          headers: _buildHeaders(includeAuth: false),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return LoginResponse.fromJson(data);
  }

  /// Step 1: Register external user (sends verification email)
  Future<void> registerExternalUser({
    required String email,
    required String password,
    required String verificationUrl,
  }) async {
    final payload = {
      'email': email,
      'password': password,
      'verificationUrl': verificationUrl,
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}ExternalUsers/Register'),
          headers: _buildHeaders(includeAuth: false),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    _handleResponse(response);
  }

  /// Verify user registration with email token
  Future<void> verifyRegistration({
    required String email,
    required String token,
  }) async {
    final queryParams = {
      'email': email,
      'token': token,
    };

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}ExternalUsers/Verify').replace(queryParameters: queryParams),
          headers: _buildHeaders(includeAuth: false),
        )
        .timeout(timeout);

    _handleResponse(response);
  }

  /// Step 2: Complete customer registration (after verification)
  Future<Map<String, dynamic>> registerCompleteCustomer({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    final payload = {
      'email': email,
      'password': password,
      if (firstName != null) 'firstName': firstName,
      if (lastName != null) 'lastName': lastName,
      if (phone != null) 'phoneNumber': phone,
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/StoreCustomers/Register'),
          headers: _buildHeaders(includeAuth: false),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getCashCustomerSession() async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}Auths/CashCustomer/Session'),
          headers: _buildHeaders(includeAuth: false),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return data;
  }

  Future<void> forgotPassword({required String email}) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}ExternalUsers/ResetPassword/GetOtp'),
          headers: _buildHeaders(includeAuth: false),
          body: jsonEncode({'emailAddress': email}),
        )
        .timeout(timeout);

    _handleResponse(response);
  }

  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}ExternalUsers/ResetPassword'),
          headers: _buildHeaders(includeAuth: false),
          body: jsonEncode({
            'email': email,
            'otp': otp,
            'newPassword': newPassword,
            'confirmNewPassword': newPassword,
          }),
        )
        .timeout(timeout);

    _handleResponse(response);
  }

  Future<void> changePassword({
    required String cardCode,
    required String oldPassword,
    required String newPassword,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode/ChangePassword'),
          headers: _buildHeaders(),
          body: jsonEncode({
            'oldPassword': oldPassword,
            'newPassword': newPassword,
            'confirmNewPassword': newPassword,
          }),
        )
        .timeout(timeout);

    _handleResponse(response);
  }

  /// Refresh authentication token
  Future<Map<String, dynamic>> refreshToken() async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}auth/refresh'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  // ==================== CURRENCY ====================

  /// Get available currencies for selection
  Future<List<Currency>> getCurrencies() async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}Currencies/ChooseLists'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    final values = data['values'] as List<dynamic>? ?? [];
    return values.map((v) => Currency.fromJson(v as Map<String, dynamic>)).toList();
  }

  // ==================== PRODUCTS ====================

  Future<ProductListResponse> getProducts({
    String currency = ApiConfig.defaultCurrency,
    int pageSize = 20,
    int pageNumber = 1,
    int? categoryCode,
    String? searchQuery,
  }) async {
    String filterExtension = '';
    if (categoryCode != null) {
      filterExtension = '\$filter=ItemsGroupCode eq $categoryCode';
    }
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final searchFilter = "contains(ItemName,'$searchQuery')";
      filterExtension = filterExtension.isEmpty
          ? '\$filter=$searchFilter'
          : '$filterExtension and $searchFilter';
    }

    final queryParams = {
      'currency': currency,
      'pageSize': pageSize.toString(),
      'pageNumber': pageNumber.toString(),
      if (filterExtension.isNotEmpty) 'filterExtension': filterExtension,
    };

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreItems').replace(queryParameters: queryParams),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return ProductListResponse.fromJson(data);
  }

  Future<Product?> getProduct(String itemCode) async {
    final filterExtension = "\$filter=ItemCode eq '$itemCode'";
    final queryParams = {'filterExtension': filterExtension};

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreItems').replace(queryParameters: queryParams),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    final result = ProductListResponse.fromJson(data);
    return result.products.isNotEmpty ? result.products.first : null;
  }

  // ==================== CATEGORIES ====================

  Future<List<ItemGroup>> getCategories({int pageSize = 100, int pageNumber = 1}) async {
    final queryParams = {
      'queryExtension': '',
      'pageSize': pageSize.toString(),
      'pageNumber': pageNumber.toString(),
      'filterExtension': '',
    };

    final url = Uri.parse('${ApiConfig.baseUrl}StoreItemGroups').replace(queryParameters: queryParams);

    final response = await http
        .get(
          url,
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);

    List<dynamic> values;
    if (data is List) {
      // API returned a list directly
      values = data;
    } else if (data is Map<String, dynamic>) {
      // API returned a map with values key
      values = data['values'] as List<dynamic>? ?? [];
    } else {
      values = [];
    }

    return values.map((v) => ItemGroup.fromJson(v as Map<String, dynamic>)).toList();
  }

  Future<List<Product>> getUpSells(List<String> itemCodes) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreItems/Upsells'),
          headers: _buildHeaders(),
          body: jsonEncode({'itemCodes': itemCodes}),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    final values = data['values'] as List<dynamic>? ?? [];
    return values.map((v) => Product.fromJson(v as Map<String, dynamic>)).toList();
  }

  Future<List<Product>> getCrossSells(List<String> itemCodes) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreItems/CrossSells'),
          headers: _buildHeaders(),
          body: jsonEncode({'itemCodes': itemCodes}),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    final values = data['values'] as List<dynamic>? ?? [];
    return values.map((v) => Product.fromJson(v as Map<String, dynamic>)).toList();
  }

  // ==================== CART ====================

  Future<Map<String, dynamic>> previewCart(List<CartItem> items) async {
    final payload = {
      'items': items.map((item) => item.toJson()).toList(),
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/Carts'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  // ==================== ORDERS ====================

  /// Step 1: Preview cart and get cartId
  /// Matches Angular: POST /StoreInvoices/Carts
  /// Angular payload format from cart.component.ts previewOrder() function
  Future<Map<String, dynamic>> previewCartForCheckout({
    required List<CartItem> items,
    required DeliveryAddress billingAddress,
    required DeliveryAddress shippingAddress,
    required String paymentMethod,
    String? paymentPhoneNumber,
    String? paymentFullName,
    String? returnUrl,
    String docCurrency = 'USD',
    String? comments,
    String? suburb,
  }) async {
    // Build document lines EXACTLY matching Angular format
    // From Angular cart.component.ts lines 638-652
    final List<Map<String, dynamic>> documentLines = [];
    for (int index = 0; index < items.length; index++) {
      final item = items[index];
      documentLines.add({
        'lineNum': index,
        'itemCode': item.itemCode,
        'itemDescription': item.itemName,
        'quantity': item.quantity,
        'priceAfterVAT': item.uom.price,
        'warehouseCode': item.warehouseCode.isNotEmpty ? item.warehouseCode : '01',
        'vatGroup': item.salesVatGroup ?? 'O3',
        'vatRate': item.salesVatRate ?? 0,
        'text': null,
        'uoMEntry': item.uom.uomEntry,
        'uoMCode': null,
      });
    }

    // Build billing address EXACTLY matching Angular format
    // From Angular cart.component.ts lines 743-758
    final billToAddress = {
      'firstName': billingAddress.firstName ?? '',
      'secondName': '',
      'lastName': billingAddress.lastName ?? '',
      'companyName': '',
      'addressLine1': billingAddress.streetAddress,
      'addressLine2': '',
      'suburb': suburb ?? billingAddress.label ?? billingAddress.city,
      'city': billingAddress.city,
      'country': billingAddress.state ?? 'ZW',
      'phoneNumber': paymentPhoneNumber ?? billingAddress.phoneNumber ?? '',
      'latitude': '',
      'longitude': '',
      'countryCode': billingAddress.state ?? 'ZW',
      'countryName': billingAddress.state ?? 'ZW',
    };

    // Build shipping address EXACTLY matching Angular format
    // From Angular cart.component.ts lines 765-780
    final shipToAddress = {
      'firstName': shippingAddress.firstName ?? '',
      'secondName': '',
      'lastName': shippingAddress.lastName ?? '',
      'companyName': '',
      'addressLine1': shippingAddress.streetAddress,
      'addressLine2': '',
      'suburb': suburb ?? shippingAddress.label ?? shippingAddress.city,
      'city': shippingAddress.city,
      'country': 'ZW',
      'phoneNumber': paymentPhoneNumber ?? shippingAddress.phoneNumber ?? '',
      'latitude': '',
      'longitude': '',
      'countryCode': shippingAddress.state ?? 'ZW',
      'countryName': shippingAddress.state ?? 'ZW',
    };

    // Build payload EXACTLY matching Angular format
    // From Angular cart.component.ts lines 785-796
    final payload = {
      'docCurrency': docCurrency,
      'comments': comments ?? '',
      'paymentReference': '',
      'paymentMethod': paymentMethod,
      'documentLines': documentLines,
      'billToAddress': billToAddress,
      'shipToAddress': shipToAddress,
      'paymentPhoneNumber': paymentPhoneNumber ?? '',
      'paymentFullName': paymentFullName ?? '',
      'returnUrl': returnUrl ?? 'https://snappyfresh.app/payment-callback',
    };

    // Debug: Log the payload being sent
    print('=== CHECKOUT PREVIEW CART DEBUG ===');
    print('Endpoint: ${ApiConfig.baseUrl}StoreInvoices/Carts');
    print('Auth Token present: ${authToken != null && authToken!.isNotEmpty}');
    print('Document lines count: ${documentLines.length}');
    if (documentLines.isNotEmpty) {
      print('First item: ${jsonEncode(documentLines.first)}');
    }
    print('Bill address: ${jsonEncode(billToAddress)}');
    print('Payment method: $paymentMethod');
    print('Full Payload: ${jsonEncode(payload)}');

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/Carts'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    print('Response status: ${response.statusCode}');
    print('Response body: ${response.body}');
    print('=== END PREVIEW CART DEBUG ===');

    final data = _handleResponse(response) as Map<String, dynamic>;
    return data;
  }

  /// Step 2: Create order using cartId (for Cash/EcoCash)
  Future<Order> createOrderFromCart({
    required String cartId,
  }) async {
    final payload = {
      'cartId': cartId,
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return Order.fromJson(data);
  }

  /// Step 2 Alternative: Create order with InnBucks payment
  Future<Map<String, dynamic>> createOrderInnBucks({
    required String cartId,
  }) async {
    final payload = {
      'cartId': cartId,
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/InnBucks/GetPaymentCode'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Step 2 Alternative: Create order with PayNow payment
  /// Matches Angular: POST /StoreInvoices/PayNow/InitiatePayment with { cartId }
  /// Returns: { redirectLink, pollUrl, ... }
  Future<Map<String, dynamic>> createOrderPayNow({
    required String cartId,
  }) async {
    final payload = {
      'cartId': cartId,
    };

    print('=== PAYNOW ORDER DEBUG ===');
    print('Endpoint: ${ApiConfig.baseUrl}StoreInvoices/PayNow/InitiatePayment');
    print('Payload: ${jsonEncode(payload)}');

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/PayNow/InitiatePayment'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    print('Response status: ${response.statusCode}');
    print('Response body: ${response.body}');
    print('=== END PAYNOW ORDER DEBUG ===');

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Check InnBucks transaction status
  Future<Map<String, dynamic>> enquireInnBucksCode({
    required String reference,
    required String code,
  }) async {
    final payload = {
      'reference': reference,
      'code': code,
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}InnBucks/EnquireCode'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Finalize order after InnBucks payment is confirmed
  /// This is called after the InnBucks payment is claimed to actually create the order
  Future<Order> finalizeOrderFromInvoice(Map<String, dynamic> invoiceData) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices'),
          headers: _buildHeaders(),
          body: jsonEncode(invoiceData),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return Order.fromJson(data);
  }

  Future<List<Order>> getOrders({int pageSize = 20, int pageNumber = 1}) async {
    final queryParams = {
      'queryExtension': '',
      'pageSize': pageSize.toString(),
      'pageNumber': pageNumber.toString(),
      'filterExtension': '',
    };

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices').replace(queryParameters: queryParams),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    final values = data['values'] as List<dynamic>? ?? [];
    return values.map((o) => Order.fromJson(o as Map<String, dynamic>)).toList();
  }

  Future<Order> getOrder(int docEntry) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/$docEntry'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return Order.fromJson(data);
  }

  // ==================== WALLET ====================

  Future<double> getWalletBalance(String cardCode) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode/Balance'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    if (data is num) return data.toDouble();
    if (data is Map) return (data['balance'] as num?)?.toDouble() ?? 0.0;
    return 0.0;
  }

  Future<List<Map<String, dynamic>>> getWalletTransactions(String cardCode, {int pageSize = 20, int pageNumber = 1}) async {
    final queryParams = {
      'pageSize': pageSize.toString(),
      'pageNumber': pageNumber.toString(),
    };

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode/Transactions').replace(queryParameters: queryParams),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    if (data is List) return List<Map<String, dynamic>>.from(data);
    if (data is Map) {
      final values = data['values'] as List<dynamic>? ?? [];
      return List<Map<String, dynamic>>.from(values);
    }
    return [];
  }

  // ==================== PAYMENTS ====================

  /// Get available payment methods
  Future<List<ApiPaymentMethod>> getPaymentMethods() async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}PaymentMethods'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    List<dynamic> items;
    if (data is List) {
      items = data;
    } else if (data is Map) {
      items = data['values'] ?? data['items'] ?? [];
    } else {
      items = [];
    }
    return items.map((p) => ApiPaymentMethod.fromJson(p as Map<String, dynamic>)).toList();
  }

  /// Initiate PayNow payment
  Future<PaymentResult> initiatePayNow({
    required String cardCode,
    required String docCurrency,
    required double docTotal,
    required String returnUrl,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
    String? docEntry,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/PayNow/InitiatePayment'),
          headers: _buildHeaders(),
          body: jsonEncode({
            'cardCode': cardCode,
            'docCurrency': docCurrency,
            'docTotal': docTotal,
            'paymentMethod': 'PayNow',
            'returnUrl': returnUrl,
            'paymentPhoneNumber': paymentPhoneNumber,
            'paymentFullName': paymentFullName,
            'email': email,
            if (docEntry != null) 'docEntry': docEntry,
          }),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return PaymentResult.fromJson(data);
  }

  /// Initiate InnBucks payment
  Future<PaymentResult> initiateInnBucks({
    required String cardCode,
    required String docCurrency,
    required double docTotal,
    required String returnUrl,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
    String? docEntry,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/InnBucks/GetPaymentCode'),
          headers: _buildHeaders(),
          body: jsonEncode({
            'cardCode': cardCode,
            'docCurrency': docCurrency,
            'docTotal': docTotal,
            'paymentMethod': 'InnBucks',
            'returnUrl': returnUrl,
            'paymentPhoneNumber': paymentPhoneNumber,
            'paymentFullName': paymentFullName,
            'email': email,
            if (docEntry != null) 'docEntry': docEntry,
          }),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return PaymentResult.fromJson(data);
  }

  /// Pay with wallet balance
  Future<PaymentResult> payWithWallet({
    required String cardCode,
    required String docCurrency,
    required double docTotal,
    String? docEntry,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/Wallet/Pay'),
          headers: _buildHeaders(),
          body: jsonEncode({
            'cardCode': cardCode,
            'docCurrency': docCurrency,
            'docTotal': docTotal,
            'paymentMethod': 'Wallet',
            if (docEntry != null) 'docEntry': docEntry,
          }),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return PaymentResult.fromJson(data);
  }

  /// Create incoming payment (for wallet top-up or invoice payment)
  Future<Map<String, dynamic>> createIncomingPayment({
    required String cardCode,
    required String docCurrency,
    required double transferSum,
    required String paymentMethod,
    String? paymentReference,
    String? paymentPhoneNumber,
    String? paymentFullName,
    String? email,
    String? paymentCode,
    String? returnUrl,
    List<Map<String, dynamic>>? paymentInvoices,
  }) async {
    final payload = {
      'cardCode': cardCode,
      'docCurrency': docCurrency,
      'paymentReference': paymentReference ?? '',
      'paymentCode': paymentCode ?? '',
      'transferSum': transferSum,
      'paymentPhoneNumber': paymentPhoneNumber ?? '',
      'paymentFullName': paymentFullName ?? '',
      'email': email ?? '',
      'returnUrl': returnUrl ?? '',
      'paymentMethod': paymentMethod,
      'paymentInvoices': paymentInvoices ?? [],
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Initiate PayNow for wallet top-up
  Future<PaymentResult> initiateIncomingPaymentPayNow({
    required String cardCode,
    required String docCurrency,
    required double transferSum,
    required String returnUrl,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments/PayNow/InitiatePayment'),
          headers: _buildHeaders(),
          body: jsonEncode({
            'cardCode': cardCode,
            'docCurrency': docCurrency,
            'paymentReference': '',
            'paymentCode': '',
            'transferSum': transferSum,
            'paymentPhoneNumber': paymentPhoneNumber,
            'paymentFullName': paymentFullName,
            'email': email,
            'returnUrl': returnUrl,
            'paymentMethod': 'PayNow',
            'paymentInvoices': [],
          }),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return PaymentResult.fromJson(data);
  }

  /// Initiate InnBucks for wallet top-up
  Future<PaymentResult> initiateIncomingPaymentInnBucks({
    required String cardCode,
    required String docCurrency,
    required double transferSum,
    required String returnUrl,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments/InnBucks/GetPaymentCode'),
          headers: _buildHeaders(),
          body: jsonEncode({
            'cardCode': cardCode,
            'docCurrency': docCurrency,
            'paymentReference': '',
            'paymentCode': '',
            'transferSum': transferSum,
            'paymentPhoneNumber': paymentPhoneNumber,
            'paymentFullName': paymentFullName,
            'email': email,
            'returnUrl': returnUrl,
            'paymentMethod': 'InnBucks',
            'paymentInvoices': [],
          }),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return PaymentResult.fromJson(data);
  }

  /// Get single incoming payment by docEntry
  Future<Map<String, dynamic>> getSingleIncomingPayment(int docEntry) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments/$docEntry'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Get paginated list of incoming payments with metadata
  Future<Map<String, dynamic>> getIncomingPaymentsWithPagination({
    int pageSize = 20,
    int pageNumber = 1,
  }) async {
    final queryParams = {
      'pageSize': pageSize.toString(),
      'pageNumber': pageNumber.toString(),
    };

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments').replace(queryParameters: queryParams),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  // ==================== INVOICES (Detailed) ====================

  /// Get paginated list of invoices with metadata
  Future<Map<String, dynamic>> getInvoicesWithPagination({
    int pageSize = 20,
    int pageNumber = 1,
    String? filterExtension,
  }) async {
    final queryParams = {
      'queryExtension': '',
      'pageSize': pageSize.toString(),
      'pageNumber': pageNumber.toString(),
      'filterExtension': filterExtension ?? '',
    };

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices').replace(queryParameters: queryParams),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Get single invoice by docEntry (detailed)
  Future<Map<String, dynamic>> getInvoiceDetail(int docEntry) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/$docEntry'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Get invoice PDF URL
  Future<String> getInvoicePdfUrl(int docEntry) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/$docEntry/Pdf'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    if (data is Map<String, dynamic>) {
      return data['url'] ?? data['pdfUrl'] ?? data['Url'] ?? data['PdfUrl'] ?? '';
    }
    return '';
  }

  // ==================== ADDRESSES ====================

  /// Get customer addresses from server
  Future<List<DeliveryAddress>> getCustomerAddresses(String cardCode) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode/Addresses'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    if (data is List) {
      return data.map((a) => DeliveryAddress.fromJson(a as Map<String, dynamic>)).toList();
    }
    final values = (data as Map<String, dynamic>)['values'] as List<dynamic>? ?? [];
    return values.map((a) => DeliveryAddress.fromJson(a as Map<String, dynamic>)).toList();
  }

  /// Add a new address to customer profile
  Future<DeliveryAddress> addCustomerAddress({
    required String cardCode,
    required DeliveryAddress address,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode/Addresses'),
          headers: _buildHeaders(),
          body: jsonEncode(address.toJson()),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return DeliveryAddress.fromJson(data);
  }

  /// Update an existing address
  Future<DeliveryAddress> updateCustomerAddress({
    required String cardCode,
    required String addressId,
    required DeliveryAddress address,
  }) async {
    final response = await http
        .patch(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode/Addresses/$addressId'),
          headers: _buildHeaders(),
          body: jsonEncode(address.toJson()),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return DeliveryAddress.fromJson(data);
  }

  /// Delete an address
  Future<void> deleteCustomerAddress({
    required String cardCode,
    required String addressId,
  }) async {
    final response = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode/Addresses/$addressId'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    _handleResponse(response);
  }

  /// Set default address
  Future<void> setDefaultAddress({
    required String cardCode,
    required String addressId,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode/Addresses/$addressId/SetDefault'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    _handleResponse(response);
  }

  // ==================== DELIVERY ====================

  /// Get delivery zones with geolocation data
  Future<List<DeliveryZone>> getDeliveryZones() async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}DeliveryZones'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    List<dynamic> items;
    if (data is List) {
      items = data;
    } else if (data is Map) {
      items = data['values'] ?? data['items'] ?? [];
    } else {
      items = [];
    }
    return items.map((z) => DeliveryZone.fromJson(z as Map<String, dynamic>)).toList();
  }

  /// Get delivery places (without geolocation) - Country/City/Suburb structure
  /// Matches Angular: GET /DeliveryZones/Places
  Future<List<Country>> getDeliveryPlaces() async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}DeliveryZones/Places'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    List<dynamic> items;
    if (data is List) {
      items = data;
    } else if (data is Map) {
      items = data['values'] ?? data['items'] ?? [];
    } else {
      items = [];
    }
    return items.map((c) => Country.fromJson(c as Map<String, dynamic>)).toList();
  }

  /// Get delivery locations with geolocation data
  /// Matches Angular: GET /DeliveryZones/Locations
  Future<List<Country>> getDeliveryLocations() async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}DeliveryZones/Locations'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    List<dynamic> items;
    if (data is List) {
      items = data;
    } else if (data is Map) {
      items = data['values'] ?? data['items'] ?? [];
    } else {
      items = [];
    }
    return items.map((c) => Country.fromJson(c as Map<String, dynamic>)).toList();
  }

  /// Get business partner details
  /// Matches Angular: GET /StoreBusinessPartners/{cardCode}
  Future<BusinessPartnerDetails> getBusinessPartnerDetails(String cardCode) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return BusinessPartnerDetails.fromJson(data);
  }

  /// Get delivery charges
  Future<List<DeliveryCharge>> getDeliveryCharges() async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}DeliveryCharges'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    List<dynamic> items;
    if (data is List) {
      items = data;
    } else if (data is Map) {
      items = data['values'] ?? data['items'] ?? [];
    } else {
      items = [];
    }
    return items.map((c) => DeliveryCharge.fromJson(c as Map<String, dynamic>)).toList();
  }

  // ==================== CUSTOMER PROFILE ====================

  /// Get customer profile
  Future<Map<String, dynamic>> getCustomerProfile(String cardCode) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/$cardCode'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Get account statements with date range
  Future<Map<String, dynamic>> getAccountStatements({
    required String cardCode,
    DateTime? startDate,
    DateTime? endDate,
    String currency = 'local',
  }) async {
    // Default to last 30 days if not specified
    final now = DateTime.now();
    final start = startDate ?? now.subtract(const Duration(days: 30));
    final end = endDate ?? now;

    final body = {
      'startDate': start.toIso8601String(),
      'endDate': end.toIso8601String(),
      'currency': currency,
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreJournalEntries/BusinessPartners/$cardCode/GetStatements'),
          headers: _buildHeaders(),
          body: jsonEncode(body),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return data;
  }

  /// Get payment history
  Future<Map<String, dynamic>> getPaymentHistory({
    int pageSize = 20,
    int pageNumber = 1,
  }) async {
    final queryParams = {
      'pageSize': pageSize.toString(),
      'pageNumber': pageNumber.toString(),
    };

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments').replace(queryParameters: queryParams),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  // ==================== ORDER PAYMENTS ====================

  /// Initiate InnBucks payment for order
  Future<PaymentResult> initiateOrderInnBucks({
    required String cardCode,
    required String docCurrency,
    required double transferSum,
    required String returnUrl,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
    String? docEntry,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/InnBucks/GetPaymentCode'),
          headers: _buildHeaders(),
          body: jsonEncode({
            'cardCode': cardCode,
            'docCurrency': docCurrency,
            'transferSum': transferSum,
            'paymentMethod': 'InnBucks',
            'returnUrl': returnUrl,
            'paymentPhoneNumber': paymentPhoneNumber,
            'paymentFullName': paymentFullName,
            'email': email,
            if (docEntry != null) 'docEntry': docEntry,
          }),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return PaymentResult.fromJson(data);
  }

  /// Initiate PayNow payment for order
  Future<PaymentResult> initiateOrderPayNow({
    required String cardCode,
    required String docCurrency,
    required double transferSum,
    required String returnUrl,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
    String? docEntry,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/PayNow/InitiatePayment'),
          headers: _buildHeaders(),
          body: jsonEncode({
            'cardCode': cardCode,
            'docCurrency': docCurrency,
            'transferSum': transferSum,
            'paymentMethod': 'PayNow',
            'returnUrl': returnUrl,
            'paymentPhoneNumber': paymentPhoneNumber,
            'paymentFullName': paymentFullName,
            'email': email,
            if (docEntry != null) 'docEntry': docEntry,
          }),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return PaymentResult.fromJson(data);
  }

  /// Check InnBucks payment status
  Future<PaymentStatus> checkInnBucksStatus({
    required String reference,
    required String code,
  }) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreInvoices/InnBucks/CheckStatus').replace(
            queryParameters: {
              'reference': reference,
              'code': code,
            },
          ),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return PaymentStatus.fromJson(data);
  }

  /// Check PayNow payment status
  Future<PaymentStatus> checkPayNowStatus(String pollUrl) async {
    final response = await http
        .get(
          Uri.parse(pollUrl),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return PaymentStatus.fromJson(data);
  }

  // ==================== INVOICE PAYMENT ====================

  /// Pay an invoice with EcoCash (creates incoming payment)
  Future<Map<String, dynamic>> payInvoiceEcocash({
    required String cardCode,
    required String docCurrency,
    required double transferSum,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
    required Map<String, dynamic> invoice,
    String? returnUrl,
  }) async {
    final payload = {
      'cardCode': cardCode,
      'docCurrency': docCurrency,
      'paymentReference': '',
      'paymentCode': '',
      'paymentPhoneNumber': paymentPhoneNumber,
      'paymentFullName': paymentFullName,
      'email': email,
      'transferSum': transferSum,
      'paymentMethod': 'Ecocash',
      'returnUrl': returnUrl ?? '',
      'paymentInvoices': [invoice],
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Pay an invoice with InnBucks (get QR code first)
  Future<Map<String, dynamic>> payInvoiceInnBucks({
    required String cardCode,
    required String docCurrency,
    required double transferSum,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
    required Map<String, dynamic> invoice,
    String? returnUrl,
  }) async {
    final payload = {
      'cardCode': cardCode,
      'docCurrency': docCurrency,
      'paymentReference': '',
      'paymentCode': '',
      'paymentPhoneNumber': paymentPhoneNumber,
      'paymentFullName': paymentFullName,
      'email': email,
      'transferSum': transferSum,
      'paymentMethod': 'InnBucks',
      'returnUrl': returnUrl ?? '',
      'paymentInvoices': [invoice],
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments/InnBucks/GetPaymentCode'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Pay an invoice with PayNow (get redirect URL)
  Future<Map<String, dynamic>> payInvoicePayNow({
    required String cardCode,
    required String docCurrency,
    required double transferSum,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
    required Map<String, dynamic> invoice,
    String? returnUrl,
  }) async {
    final payload = {
      'cardCode': cardCode,
      'docCurrency': docCurrency,
      'paymentReference': '',
      'paymentCode': '',
      'paymentPhoneNumber': paymentPhoneNumber,
      'paymentFullName': paymentFullName,
      'email': email,
      'transferSum': transferSum,
      'paymentMethod': 'PayNow',
      'returnUrl': returnUrl ?? '',
      'paymentInvoices': [invoice],
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments/PayNow/InitiatePayment'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  /// Finalize invoice payment after InnBucks is claimed
  Future<Map<String, dynamic>> finalizeInvoicePayment({
    required String cardCode,
    required String docCurrency,
    required double transferSum,
    required String paymentReference,
    required String paymentCode,
    required String paymentPhoneNumber,
    required String paymentFullName,
    required String email,
    required String paymentMethod,
    required Map<String, dynamic> invoice,
  }) async {
    final payload = {
      'cardCode': cardCode,
      'docCurrency': docCurrency,
      'paymentReference': paymentReference,
      'paymentCode': paymentCode,
      'paymentPhoneNumber': paymentPhoneNumber,
      'paymentFullName': paymentFullName,
      'email': email,
      'transferSum': transferSum,
      'paymentMethod': paymentMethod,
      'returnUrl': '',
      'paymentInvoices': [invoice],
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreIncomingPayments'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    return _handleResponse(response) as Map<String, dynamic>;
  }

  // ==================== SCHEDULED ORDERS ====================

  Future<List<StoreOrderSchedule>> getStoreOrderSchedules() async {
    // Mirror web fallback chain: Available → all schedules
    for (final path in [
      'StoreOrderSchedules/Available',
      'StoreOrderSchedules',
    ]) {
      try {
        final r = await http
            .get(Uri.parse('${ApiConfig.baseUrl}$path'), headers: _buildHeaders())
            .timeout(timeout);
        if (r.statusCode < 400) {
          final data = _handleResponse(r);
          List<dynamic> values;
          if (data is List) {
            values = data;
          } else if (data is Map<String, dynamic>) {
            values = data['values'] as List<dynamic>?
                ?? data['data'] as List<dynamic>?
                ?? data['schedules'] as List<dynamic>?
                ?? [];
          } else {
            values = [];
          }
          return values
              .map((v) => StoreOrderSchedule.fromJson(v as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }
    return [];
  }

  Future<List<ScheduledOrder>> getScheduledOrders({int pageSize = 20, int pageNumber = 1}) async {
    final queryParams = {
      'pageSize': pageSize.toString(),
      'pageNumber': pageNumber.toString(),
    };

    // Mirror web fallback chain: StoreScheduledOrders → ScheduledOrders
    for (final path in ['StoreScheduledOrders', 'ScheduledOrders']) {
      try {
        final r = await http
            .get(
              Uri.parse('${ApiConfig.baseUrl}$path').replace(queryParameters: queryParams),
              headers: _buildHeaders(),
            )
            .timeout(timeout);
        if (r.statusCode < 400) {
          final data = _handleResponse(r);
          List<dynamic> values;
          if (data is List) {
            values = data;
          } else if (data is Map<String, dynamic>) {
            values = data['values'] as List<dynamic>?
                ?? data['data'] as List<dynamic>?
                ?? data['orders'] as List<dynamic>?
                ?? [];
          } else {
            values = [];
          }
          return values
              .map((v) => ScheduledOrder.fromJson(v as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }
    return [];
  }

  Future<ScheduledOrder> getScheduledOrder(int docEntry) async {
    // Mirror web: StoreScheduledOrders/{id} → ScheduledOrders/{id}
    for (final path in [
      'StoreScheduledOrders/$docEntry',
      'ScheduledOrders/$docEntry',
    ]) {
      try {
        final r = await http
            .get(Uri.parse('${ApiConfig.baseUrl}$path'), headers: _buildHeaders())
            .timeout(timeout);
        if (r.statusCode < 400) {
          final data = _handleResponse(r) as Map<String, dynamic>;
          return ScheduledOrder.fromJson(data);
        }
      } catch (_) {}
    }
    throw ApiException('Scheduled order $docEntry not found');
  }

  /// Creates a scheduled order using the web two-step flow:
  /// 1. POST StoreScheduledOrders/Cart  — builds & prices the cart
  /// 2. POST StoreScheduledOrders/Order — converts cart to order
  /// Falls back to the legacy single-step POST ScheduledOrders endpoint.
  Future<ScheduledOrder> createScheduledOrder({
    required String cartId,
    required DateTime deliveryDate,
    required int scheduleDocEntry,
    String? comments,
  }) async {
    // Step 1 — create/price the cart
    String resolvedCartId = cartId;
    try {
      final cartPayload = {
        'CartId': cartId,
        'ScheduleDocEntry': scheduleDocEntry,
        'DeliveryDate': deliveryDate.toIso8601String(),
        if (comments != null && comments.isNotEmpty) 'Comments': comments,
      };
      final cartResponse = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}StoreScheduledOrders/Cart'),
            headers: _buildHeaders(),
            body: jsonEncode(cartPayload),
          )
          .timeout(timeout);
      if (cartResponse.statusCode < 400) {
        final cartData = _handleResponse(cartResponse);
        if (cartData is Map<String, dynamic>) {
          resolvedCartId = (cartData['CartId'] ?? cartData['cartId'] ?? cartId).toString();
        }

        // Step 2 — place the order
        final orderPayload = {
          'CartId': resolvedCartId,
          'ScheduleDocEntry': scheduleDocEntry,
          'DeliveryDate': deliveryDate.toIso8601String(),
          if (comments != null && comments.isNotEmpty) 'Comments': comments,
        };
        final orderResponse = await http
            .post(
              Uri.parse('${ApiConfig.baseUrl}StoreScheduledOrders/Order'),
              headers: _buildHeaders(),
              body: jsonEncode(orderPayload),
            )
            .timeout(timeout);
        if (orderResponse.statusCode < 400) {
          final orderData = _handleResponse(orderResponse) as Map<String, dynamic>;
          return ScheduledOrder.fromJson(orderData);
        }
      }
    } catch (_) {}

    // Legacy fallback — single-step endpoint
    final payload = {
      'cartId': cartId,
      'deliveryDate': deliveryDate.toIso8601String(),
      'scheduleDocEntry': scheduleDocEntry,
      if (comments != null && comments.isNotEmpty) 'comments': comments,
    };
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}ScheduledOrders'),
          headers: _buildHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(timeout);
    final data = _handleResponse(response) as Map<String, dynamic>;
    return ScheduledOrder.fromJson(data);
  }

  // ==================== BUSINESS PARTNERS ====================

  Future<List<BusinessPartner>> getCustomerPartners() async {
    // Try primary endpoint (matches web app)
    try {
      final r = await http
          .get(Uri.parse('${ApiConfig.baseUrl}ExternalUsers/BusinessPartners'), headers: _buildHeaders())
          .timeout(timeout);
      if (r.statusCode < 400) {
        final data = _handleResponse(r);
        final values = data is List ? data : <dynamic>[];
        return values
            .map((v) => BusinessPartner.fromJson(v as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    // Fallback endpoint
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/CustomerPartners'),
          headers: _buildHeaders(),
        )
        .timeout(timeout);

    final data = _handleResponse(response);
    List<dynamic> values;
    if (data is List) {
      values = data;
    } else if (data is Map<String, dynamic>) {
      values = data['value'] as List<dynamic>?
          ?? data['values'] as List<dynamic>?
          ?? [];
    } else {
      values = [];
    }
    return values.map((v) => BusinessPartner.fromJson(v as Map<String, dynamic>)).toList();
  }

  Future<LoginResponse> switchBusinessPartner(String cardCode) async {
    // Primary: GET endpoint (matches web app — Auths/BusinessPartners/{cardCode}/Switch)
    try {
      final r = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}Auths/BusinessPartners/$cardCode/Switch'),
            headers: _buildHeaders(),
          )
          .timeout(timeout);
      if (r.statusCode < 400) {
        final data = _handleResponse(r) as Map<String, dynamic>;
        return LoginResponse.fromJson(data);
      }
    } catch (_) {}

    // Fallback: POST endpoint
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}StoreBusinessPartners/CustomerPartners/Switch/$cardCode'),
          headers: _buildHeaders(),
          body: jsonEncode({}),
        )
        .timeout(timeout);

    final data = _handleResponse(response) as Map<String, dynamic>;
    return LoginResponse.fromJson(data);
  }
}

// API Exception class
class ApiException implements Exception {
  final String message;
  final int? code;

  ApiException(this.message, {this.code});

  @override
  String toString() => message;

  bool get isUnauthorized => code == 401;
  bool get isNotFound => code == 404;
  bool get isBadRequest => code == 400;
}
