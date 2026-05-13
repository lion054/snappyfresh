/// User and authentication related models
library;

class LoginResponse {
  final String token;
  final String tokenExpiry;
  final CustomerInfo customer;
  final String databaseName;
  final String warehouseCode;
  final List<String> roles;

  LoginResponse({
    required this.token,
    required this.tokenExpiry,
    required this.customer,
    required this.databaseName,
    required this.warehouseCode,
    required this.roles,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      token: json['token'] ?? '',
      tokenExpiry: json['tokenExpiry'] ?? '',
      customer: CustomerInfo.fromJson(json['customer'] ?? {}),
      databaseName: json['databaseName'] ?? '',
      warehouseCode: json['warehouseCode'] ?? '',
      roles: List<String>.from(json['roles'] ?? []),
    );
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'tokenExpiry': tokenExpiry,
    'customer': customer.toJson(),
    'databaseName': databaseName,
    'warehouseCode': warehouseCode,
    'roles': roles,
  };
}

class CustomerInfo {
  final String cardCode;
  final String cardName;
  final String currency;
  final String warehouse;
  final bool isVisitor;
  final String warehouseName;
  final String? email;
  final String? phone;

  CustomerInfo({
    required this.cardCode,
    required this.cardName,
    required this.currency,
    required this.warehouse,
    required this.isVisitor,
    required this.warehouseName,
    this.email,
    this.phone,
  });

  factory CustomerInfo.fromJson(Map<String, dynamic> json) {
    return CustomerInfo(
      cardCode: json['cardCode'] ?? '',
      cardName: json['cardName'] ?? '',
      currency: json['currency'] ?? 'USD',
      warehouse: json['warehouse'] ?? '',
      isVisitor: json['isVisitor'] ?? false,
      warehouseName: json['warehouseName'] ?? '',
      email: json['email'],
      phone: json['phone'],
    );
  }

  Map<String, dynamic> toJson() => {
    'cardCode': cardCode,
    'cardName': cardName,
    'currency': currency,
    'warehouse': warehouse,
    'isVisitor': isVisitor,
    'warehouseName': warehouseName,
    'email': email,
    'phone': phone,
  };

  CustomerInfo copyWith({
    String? cardCode,
    String? cardName,
    String? currency,
    String? warehouse,
    bool? isVisitor,
    String? warehouseName,
    String? email,
    String? phone,
  }) {
    return CustomerInfo(
      cardCode: cardCode ?? this.cardCode,
      cardName: cardName ?? this.cardName,
      currency: currency ?? this.currency,
      warehouse: warehouse ?? this.warehouse,
      isVisitor: isVisitor ?? this.isVisitor,
      warehouseName: warehouseName ?? this.warehouseName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
    );
  }
}

/// Authentication state for the app
class AuthState {
  final bool isAuthenticated;
  final bool isGuest;
  final String? token;
  final CustomerInfo? user;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.isAuthenticated = false,
    this.isGuest = false,
    this.token,
    this.user,
    this.isLoading = false,
    this.error,
  });

  factory AuthState.initial() => const AuthState();

  factory AuthState.loading() => const AuthState(isLoading: true);

  factory AuthState.authenticated({
    required String token,
    required CustomerInfo user,
  }) =>
      AuthState(
        isAuthenticated: true,
        isGuest: user.isVisitor,
        token: token,
        user: user,
      );

  factory AuthState.guest({
    required String token,
    required CustomerInfo user,
  }) =>
      AuthState(
        isAuthenticated: true,
        isGuest: true,
        token: token,
        user: user,
      );

  factory AuthState.error(String message) => AuthState(error: message);

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isGuest,
    String? token,
    CustomerInfo? user,
    bool? isLoading,
    String? error,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isGuest: isGuest ?? this.isGuest,
      token: token ?? this.token,
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}
