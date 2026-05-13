import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/models.dart';
import '../repositories/api_repository.dart';

// Secure storage for tokens
const _storage = FlutterSecureStorage();
const _tokenKey = 'auth_token';
const _userKey = 'user_data';
const _databaseKey = 'database_name';
const _biometricEnabledKey = 'biometric_enabled';
const _biometricCredentialsKey = 'biometric_credentials';

// App configuration
class AppConfig {
  static const String siteUrl = 'https://snappyfresh.net/';
  static const String verificationUrl = '${siteUrl}register/verify';
}

// API Repository provider - Uses auth token from auth state
final apiRepositoryProvider = Provider<ApiRepository>((ref) {
  final authState = ref.watch(authProvider);
  return ApiRepository(authToken: authState.token);
});

// Auth state notifier
class AuthNotifier extends StateNotifier<AuthState> {
  final Ref ref;

  AuthNotifier(this.ref) : super(const AuthState()) {
    _loadSavedAuth();
  }

  // Load saved authentication on app start
  Future<void> _loadSavedAuth() async {
    state = state.copyWith(isLoading: true);
    try {
      final token = await _storage.read(key: _tokenKey);
      final userData = await _storage.read(key: _userKey);

      if (token != null && token.isNotEmpty && userData != null) {
        // Parse saved user data (supports both JSON and legacy pipe format)
        final userJson = _parseUserJson(userData);
        if (userJson != null) {
          final user = CustomerInfo.fromJson(userJson);
          final isGuest = user.isVisitor;
          state = isGuest
              ? AuthState.guest(token: token, user: user)
              : AuthState.authenticated(token: token, user: user);

          // Try to refresh token on app start to ensure session is valid
          _tryRefreshToken();
          return;
        }
      }
    } catch (e) {
      // Only clear specific keys that might be corrupted, not everything
      // This prevents losing biometric credentials on transient errors
      debugPrint('Auth load error: $e');
      try {
        await _storage.delete(key: _tokenKey);
        await _storage.delete(key: _userKey);
      } catch (_) {
        // Storage completely unavailable - will get new guest session
      }
    }

    // No valid saved auth - automatically get a guest session
    await _initializeGuestSession();
  }

  // Try to refresh token in background to validate session
  Future<void> _tryRefreshToken() async {
    try {
      final success = await refreshToken();
      if (!success && state.token != null) {
        // Token refresh failed - session may be expired, reinitialize
        await _initializeGuestSession();
      }
    } catch (_) {
      // Silently fail - keep existing session
    }
  }

  // Initialize a guest session automatically
  Future<void> _initializeGuestSession() async {
    try {
      final api = ApiRepository();
      final response = await api.getCashCustomerSession();

      final token = response['token'] as String? ?? '';
      final customerData = response['customer'] as Map<String, dynamic>? ?? {};
      final databaseName = response['databaseName'] as String?;

      if (token.isNotEmpty) {
        final guestUser = CustomerInfo(
          cardCode: customerData['cardCode'] ?? 'GUEST',
          cardName: customerData['cardName'] ?? 'Guest User',
          currency: customerData['currency'] ?? 'USD',
          warehouse: customerData['warehouse'] ?? '',
          isVisitor: true,
          warehouseName: customerData['warehouseName'] ?? '',
        );

        // Save to secure storage for next app start
        await _storage.write(key: _tokenKey, value: token);
        await _storage.write(key: _userKey, value: _serializeUser(guestUser));
        if (databaseName != null) {
          await _storage.write(key: _databaseKey, value: databaseName);
        }

        state = AuthState.guest(token: token, user: guestUser);
      } else {
        state = const AuthState();
      }
    } catch (e) {
      state = AuthState.error('Failed to initialize session: ${e.toString()}');
    }
  }

  // Parse user data - supports JSON format and legacy pipe format for migration
  Map<String, dynamic>? _parseUserJson(String data) {
    // Try JSON format first (new format)
    try {
      final jsonData = jsonDecode(data) as Map<String, dynamic>;
      return jsonData;
    } catch (_) {}

    // Fallback to legacy pipe format for existing users
    try {
      final parts = data.split('|||');
      if (parts.length >= 6) {
        return {
          'cardCode': parts[0],
          'cardName': parts[1],
          'currency': parts[2],
          'warehouse': parts[3],
          'isVisitor': parts[4] == 'true',
          'warehouseName': parts[5],
          if (parts.length > 6 && parts[6].isNotEmpty) 'email': parts[6],
          if (parts.length > 7 && parts[7].isNotEmpty) 'phone': parts[7],
        };
      }
    } catch (_) {}
    return null;
  }

  // Serialize user to JSON format
  String _serializeUser(CustomerInfo user) {
    return jsonEncode({
      'cardCode': user.cardCode,
      'cardName': user.cardName,
      'currency': user.currency,
      'warehouse': user.warehouse,
      'isVisitor': user.isVisitor,
      'warehouseName': user.warehouseName,
      'email': user.email,
      'phone': user.phone,
    });
  }

  // Get saved database name for login
  Future<String?> _getSavedDatabaseName() async {
    return await _storage.read(key: _databaseKey);
  }

  // Login with username/email and password (matches web version)
  Future<bool> login(String username, String password) async {
    state = AuthState.loading();
    try {
      final api = ApiRepository();

      // Get saved database name if available
      String? savedDbName = await _getSavedDatabaseName();

      // If no database name saved, fetch guest session first to get it
      // This matches the web version behavior
      if (savedDbName == null || savedDbName.isEmpty) {
        try {
          final guestResponse = await api.getCashCustomerSession();
          savedDbName = guestResponse['databaseName'] as String?;
          if (savedDbName != null && savedDbName.isNotEmpty) {
            await _storage.write(key: _databaseKey, value: savedDbName);
          }
        } catch (_) {
          // Continue without database name - API might not require it
        }
      }

      final response = await api.login(
        username: username,
        password: password,
        companyDB: savedDbName,
      );

      // Save to secure storage
      await _storage.write(key: _tokenKey, value: response.token);
      await _storage.write(key: _userKey, value: _serializeUser(response.customer));
      await _storage.write(key: _databaseKey, value: response.databaseName);

      state = AuthState.authenticated(
        token: response.token,
        user: response.customer,
      );
      return true;
    } catch (e) {
      state = AuthState.error(e.toString());
      return false;
    }
  }

  Future<void> updateFromLoginResponse(LoginResponse response) async {
    await _storage.write(key: _tokenKey, value: response.token);
    await _storage.write(key: _userKey, value: _serializeUser(response.customer));
    await _storage.write(key: _databaseKey, value: response.databaseName);
    state = AuthState.authenticated(token: response.token, user: response.customer);
  }

  /// Step 1: Register external user - sends verification email
  /// This matches the web version's two-step registration process
  Future<bool> registerExternalUser({
    required String email,
    required String password,
  }) async {
    state = AuthState.loading();
    try {
      final api = ApiRepository();
      await api.registerExternalUser(
        email: email,
        password: password,
        verificationUrl: AppConfig.verificationUrl,
      );

      // Registration successful - user needs to verify email
      // Keep the current guest session active
      await _initializeGuestSession();
      return true;
    } catch (e) {
      state = AuthState.error(e.toString());
      return false;
    }
  }

  /// Verify registration with email token
  Future<bool> verifyRegistration({
    required String email,
    required String token,
  }) async {
    state = AuthState.loading();
    try {
      final api = ApiRepository();
      await api.verifyRegistration(email: email, token: token);
      await _initializeGuestSession();
      return true;
    } catch (e) {
      state = AuthState.error(e.toString());
      return false;
    }
  }

  /// Step 2: Complete customer registration (after verification)
  Future<bool> registerCompleteCustomer({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    state = AuthState.loading();
    try {
      final api = ApiRepository();
      await api.registerCompleteCustomer(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        phone: phone,
      );

      // Auto-login after completing registration
      return await login(email, password);
    } catch (e) {
      state = AuthState.error(e.toString());
      return false;
    }
  }

  // Login as guest - fetches cash customer session from API
  Future<bool> loginAsGuest() async {
    state = AuthState.loading();
    try {
      final api = ApiRepository();
      final response = await api.getCashCustomerSession();

      final token = response['token'] as String? ?? '';
      final customerData = response['customer'] as Map<String, dynamic>? ?? {};
      final databaseName = response['databaseName'] as String?;

      // Validate we got a token
      if (token.isEmpty) {
        throw ApiException('Failed to get guest session token');
      }

      // Create guest customer info
      final guestUser = CustomerInfo(
        cardCode: customerData['cardCode'] ?? 'GUEST',
        cardName: customerData['cardName'] ?? 'Guest User',
        currency: customerData['currency'] ?? 'USD',
        warehouse: customerData['warehouse'] ?? '',
        isVisitor: true,
        warehouseName: customerData['warehouseName'] ?? '',
      );

      // Save to secure storage
      await _storage.write(key: _tokenKey, value: token);
      await _storage.write(key: _userKey, value: _serializeUser(guestUser));
      if (databaseName != null) {
        await _storage.write(key: _databaseKey, value: databaseName);
      }

      state = AuthState.guest(token: token, user: guestUser);
      return true;
    } catch (e) {
      state = AuthState.error('Failed to connect: ${e.toString()}');
      return false;
    }
  }

  // Logout - clears saved auth and returns to guest session
  Future<void> logout() async {
    await _storage.deleteAll();
    // After logout, get a new guest session so app remains functional
    await _initializeGuestSession();
  }

  // Request password reset
  Future<bool> forgotPassword(String email) async {
    try {
      final api = ApiRepository();
      await api.forgotPassword(email: email);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  // Reset password with OTP
  Future<bool> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final api = ApiRepository();
      await api.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  // Change password for authenticated user
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (state.user == null || state.token == null) {
      state = state.copyWith(error: 'Not authenticated');
      return false;
    }

    try {
      final api = ApiRepository(authToken: state.token);
      await api.changePassword(
        cardCode: state.user!.cardCode,
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  // Refresh authentication token
  Future<bool> refreshToken() async {
    if (state.token == null) return false;

    try {
      final api = ApiRepository(authToken: state.token);
      final response = await api.refreshToken();

      final newToken = response['token'] as String?;
      if (newToken != null && newToken.isNotEmpty) {
        await _storage.write(key: _tokenKey, value: newToken);
        state = state.copyWith(token: newToken);
        return true;
      }
      return false;
    } catch (e) {
      // Token refresh failed - user may need to re-login
      return false;
    }
  }

  // Ensure we have a valid session (guest or authenticated)
  Future<bool> ensureSession() async {
    if (state.token != null && state.token!.isNotEmpty) {
      return true;
    }
    return await loginAsGuest();
  }

  // Clear error
  void clearError() {
    state = state.copyWith(error: null);
  }

  // Check if biometric login is enabled
  Future<bool> isBiometricEnabled() async {
    final enabled = await _storage.read(key: _biometricEnabledKey);
    return enabled == 'true';
  }

  // Enable or disable biometric login
  Future<void> setBiometricEnabled(bool enabled) async {
    if (enabled) {
      await _storage.write(key: _biometricEnabledKey, value: 'true');
      // Store current credentials for biometric login
      if (state.user != null && state.token != null) {
        final credentials = jsonEncode({
          'token': state.token,
          'user': state.user!.toJson(),
        });
        await _storage.write(key: _biometricCredentialsKey, value: credentials);
      }
    } else {
      await _storage.delete(key: _biometricEnabledKey);
      await _storage.delete(key: _biometricCredentialsKey);
    }
  }

  // Login using biometric authentication (restores saved session)
  Future<bool> loginWithBiometric() async {
    try {
      final credentials = await _storage.read(key: _biometricCredentialsKey);
      if (credentials == null) return false;

      final data = jsonDecode(credentials) as Map<String, dynamic>;
      final token = data['token'] as String?;
      final userData = data['user'] as Map<String, dynamic>?;

      if (token == null || userData == null) return false;

      final user = CustomerInfo.fromJson(userData);

      // Save to regular storage keys
      await _storage.write(key: _tokenKey, value: token);
      await _storage.write(key: _userKey, value: _serializeUser(user));

      state = AuthState.authenticated(token: token, user: user);

      // Try to refresh the token to ensure it's still valid
      final refreshed = await refreshToken();
      if (!refreshed) {
        // Token expired, clear biometric and require re-login
        await setBiometricEnabled(false);
        await _initializeGuestSession();
        return false;
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  // Check if biometric credentials are stored
  Future<bool> hasBiometricCredentials() async {
    final credentials = await _storage.read(key: _biometricCredentialsKey);
    return credentials != null && credentials.isNotEmpty;
  }
}

// Main auth provider
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

// Convenience providers
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isAuthenticated;
});

final isGuestProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isGuest;
});

final currentUserProvider = Provider<CustomerInfo?>((ref) {
  return ref.watch(authProvider).user;
});

final authTokenProvider = Provider<String?>((ref) {
  return ref.watch(authProvider).token;
});

// Provider to check if session is ready (has token)
final hasSessionProvider = Provider<bool>((ref) {
  final token = ref.watch(authProvider).token;
  return token != null && token.isNotEmpty;
});

// Provider to check if auth is still loading
final isAuthLoadingProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isLoading;
});
