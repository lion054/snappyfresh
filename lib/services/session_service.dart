import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_error_dialog.dart';
import '../screens/login_screen.dart';
import '../app_navigator.dart';

/// Global key for accessing navigator without context
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Session validation result
enum SessionStatus {
  valid,
  expired,
  invalid,
  noSession,
}

/// Service to manage session validation and intercepting auth errors
class SessionService {
  static SessionService? _instance;
  static SessionService get instance => _instance ??= SessionService._();

  SessionService._();

  // Track if we're already showing a session dialog to prevent duplicates
  bool _isShowingSessionDialog = false;

  // Last session check timestamp
  DateTime? _lastSessionCheck;

  // Minimum interval between session checks (30 minutes - reduced frequency)
  static const Duration _sessionCheckInterval = Duration(minutes: 30);

  /// Check if we should validate the session
  bool get shouldCheckSession {
    if (_lastSessionCheck == null) return true;
    return DateTime.now().difference(_lastSessionCheck!) > _sessionCheckInterval;
  }

  /// Mark session as checked
  void markSessionChecked() {
    _lastSessionCheck = DateTime.now();
  }

  /// Handle 401 Unauthorized error - attempt refresh first, then show dialog
  Future<void> handleSessionExpired(BuildContext context, WidgetRef ref) async {
    if (_isShowingSessionDialog) return;

    // Try to refresh the token first before showing logout dialog
    final authState = ref.read(authProvider);
    if (authState.token != null) {
      final refreshed = await ref.read(authProvider.notifier).refreshToken();
      if (refreshed) {
        // Token refreshed successfully - no need to show dialog
        markSessionChecked();
        return;
      }
    }

    // Check if context is still valid after async operation
    if (!context.mounted) return;

    _isShowingSessionDialog = true;

    try {
      await showAuthErrorDialog(
        context,
        message: 'Your session has expired. Please login again to continue.',
        isSessionExpired: true,
        onRetry: () {
          // Navigate to login screen
          _navigateToLogin(context, ref);
        },
      );
    } finally {
      _isShowingSessionDialog = false;
    }
  }

  /// Handle network errors
  Future<void> handleNetworkError(
    BuildContext context, {
    VoidCallback? onRetry,
  }) async {
    await showNetworkErrorDialog(context, onRetry: onRetry);
  }

  /// Handle server errors
  Future<void> handleServerError(
    BuildContext context, {
    VoidCallback? onRetry,
    String? details,
  }) async {
    await showServerErrorDialog(context, onRetry: onRetry, details: details);
  }

  /// Handle any API error with automatic type detection
  Future<void> handleApiError(
    BuildContext context,
    WidgetRef ref,
    dynamic error, {
    VoidCallback? onRetry,
  }) async {
    final errorMessage = error.toString();

    // Check for session expiration
    if (errorMessage.contains('401') ||
        errorMessage.contains('Unauthorized') ||
        errorMessage.contains('login again')) {
      await handleSessionExpired(context, ref);
      return;
    }

    // Check for network errors
    if (errorMessage.contains('SocketException') ||
        errorMessage.contains('Network is unreachable') ||
        errorMessage.contains('Connection refused')) {
      await handleNetworkError(context, onRetry: onRetry);
      return;
    }

    // Check for timeout
    if (errorMessage.contains('TimeoutException') ||
        errorMessage.contains('timed out')) {
      await showTimeoutErrorDialog(context, onRetry: onRetry);
      return;
    }

    // Check for server errors
    if (errorMessage.contains('500') ||
        errorMessage.contains('Server error') ||
        errorMessage.contains('Service unavailable')) {
      await handleServerError(context, onRetry: onRetry);
      return;
    }

    // Generic error
    await showAppErrorDialog(
      context,
      message: errorMessage,
      onRetry: onRetry,
    );
  }

  /// Navigate to login and clear auth state
  void _navigateToLogin(BuildContext context, WidgetRef ref) {
    // Logout to clear any stale data
    ref.read(authProvider.notifier).logout();

    // Navigate to login
    AppNavigator.pushAndRemoveAll(context, const LoginScreen());
  }

  /// Wrap an async operation with automatic error handling
  Future<T?> safeApiCall<T>(
    BuildContext context,
    WidgetRef ref,
    Future<T> Function() apiCall, {
    VoidCallback? onRetry,
    bool showLoading = false,
  }) async {
    try {
      return await apiCall();
    } catch (e) {
      if (context.mounted) {
        await handleApiError(context, ref, e, onRetry: onRetry);
      }
      return null;
    }
  }
}

/// Provider for session service
final sessionServiceProvider = Provider<SessionService>((ref) {
  return SessionService.instance;
});

/// Mixin for widgets that need session validation
mixin SessionValidationMixin<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  /// Validate session on widget init
  @override
  void initState() {
    super.initState();
    _validateSessionIfNeeded();
  }

  /// Check session validity
  Future<void> _validateSessionIfNeeded() async {
    final sessionService = ref.read(sessionServiceProvider);

    if (!sessionService.shouldCheckSession) return;

    final authState = ref.read(authProvider);
    if (authState.token == null || authState.token!.isEmpty) {
      // No session - try to initialize guest
      await ref.read(authProvider.notifier).ensureSession();
    } else {
      // Try to refresh token to validate session
      final success = await ref.read(authProvider.notifier).refreshToken();
      if (!success && authState.isAuthenticated) {
        // Token refresh failed for authenticated user
        if (mounted) {
          await sessionService.handleSessionExpired(context, ref);
        }
      }
    }

    sessionService.markSessionChecked();
  }

  /// Wrapper for API calls with automatic error handling
  Future<R?> safeApiCall<R>(
    Future<R> Function() apiCall, {
    VoidCallback? onRetry,
  }) async {
    return SessionService.instance.safeApiCall(
      context,
      ref,
      apiCall,
      onRetry: onRetry,
    );
  }
}

/// Extension on WidgetRef for easy error handling
extension SafeApiCallExtension on WidgetRef {
  /// Execute an API call with automatic error handling
  Future<T?> safeApiCall<T>(
    BuildContext context,
    Future<T> Function() apiCall, {
    VoidCallback? onRetry,
  }) async {
    return SessionService.instance.safeApiCall(
      context,
      this,
      apiCall,
      onRetry: onRetry,
    );
  }
}
