import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Error types for categorizing and styling errors
enum AppErrorType {
  network,      // No internet, timeout
  auth,         // Login failed, session expired
  server,       // 500 errors, service unavailable
  validation,   // Bad input, form errors
  notFound,     // 404 errors
  generic,      // Unknown errors
}

/// Beautiful, modern error dialog for consistent error handling across the app
class AppErrorDialog extends StatefulWidget {
  final String title;
  final String message;
  final AppErrorType errorType;
  final String? details;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;
  final String retryLabel;
  final String dismissLabel;
  final bool showRetry;

  const AppErrorDialog({
    super.key,
    required this.title,
    required this.message,
    this.errorType = AppErrorType.generic,
    this.details,
    this.onRetry,
    this.onDismiss,
    this.retryLabel = 'Try Again',
    this.dismissLabel = 'Dismiss',
    this.showRetry = true,
  });

  @override
  State<AppErrorDialog> createState() => _AppErrorDialogState();
}

class _AppErrorDialogState extends State<AppErrorDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _iconBounceAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.5)),
    );

    _iconBounceAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 0.8, curve: Curves.elasticOut),
      ),
    );

    _controller.forward();
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _primaryColor {
    switch (widget.errorType) {
      case AppErrorType.network:
        return const Color(0xFF6366F1); // Indigo
      case AppErrorType.auth:
        return const Color(0xFFF59E0B); // Amber
      case AppErrorType.server:
        return const Color(0xFFEF4444); // Red
      case AppErrorType.validation:
        return const Color(0xFFF97316); // Orange
      case AppErrorType.notFound:
        return const Color(0xFF8B5CF6); // Purple
      case AppErrorType.generic:
        return const Color(0xFFEF4444); // Red
    }
  }

  Color get _lightColor => _primaryColor.withValues(alpha: 0.1);

  IconData get _icon {
    switch (widget.errorType) {
      case AppErrorType.network:
        return Icons.wifi_off_rounded;
      case AppErrorType.auth:
        return Icons.lock_outline_rounded;
      case AppErrorType.server:
        return Icons.cloud_off_rounded;
      case AppErrorType.validation:
        return Icons.error_outline_rounded;
      case AppErrorType.notFound:
        return Icons.search_off_rounded;
      case AppErrorType.generic:
        return Icons.warning_amber_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 380),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: _primaryColor.withValues(alpha: 0.15),
                      blurRadius: 40,
                      offset: const Offset(0, 20),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Colored top accent bar
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: _primaryColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                      child: Column(
                        children: [
                          // Animated Icon
                          ScaleTransition(
                            scale: _iconBounceAnimation,
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: _lightColor,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _icon,
                                size: 40,
                                color: _primaryColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Title
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A1A),
                              letterSpacing: -0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          // Message
                          Text(
                            widget.message,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: Colors.grey[600],
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          // Details (if any)
                          if (widget.details != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9FAFB),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFE5E7EB),
                                ),
                              ),
                              child: Text(
                                widget.details!,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey[700],
                                  fontFamily: 'monospace',
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                          const SizedBox(height: 28),
                          // Buttons
                          Row(
                            children: [
                              // Dismiss button
                              Expanded(
                                child: TextButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    widget.onDismiss?.call();
                                  },
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    foregroundColor: Colors.grey[600],
                                  ),
                                  child: Text(
                                    widget.dismissLabel,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              if (widget.showRetry && widget.onRetry != null) ...[
                                const SizedBox(width: 12),
                                // Retry button
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      widget.onRetry?.call();
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _primaryColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: Text(
                                      widget.retryLabel,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Show a network error dialog
Future<void> showNetworkErrorDialog(
  BuildContext context, {
  VoidCallback? onRetry,
  String? customMessage,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, anim1, anim2) {
      return AppErrorDialog(
        title: 'Connection Failed',
        message: customMessage ?? 'Please check your internet connection and try again.',
        errorType: AppErrorType.network,
        onRetry: onRetry,
      );
    },
  );
}

/// Show an authentication error dialog
Future<void> showAuthErrorDialog(
  BuildContext context, {
  required String message,
  VoidCallback? onRetry,
  bool isSessionExpired = false,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, anim1, anim2) {
      return AppErrorDialog(
        title: isSessionExpired ? 'Session Expired' : 'Login Failed',
        message: message,
        errorType: AppErrorType.auth,
        onRetry: onRetry,
        retryLabel: isSessionExpired ? 'Login Again' : 'Try Again',
      );
    },
  );
}

/// Show a server error dialog
Future<void> showServerErrorDialog(
  BuildContext context, {
  VoidCallback? onRetry,
  String? details,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, anim1, anim2) {
      return AppErrorDialog(
        title: 'Service Unavailable',
        message: 'Our servers are experiencing issues. Please try again later.',
        errorType: AppErrorType.server,
        details: details,
        onRetry: onRetry,
      );
    },
  );
}

/// Show a timeout error dialog
Future<void> showTimeoutErrorDialog(
  BuildContext context, {
  VoidCallback? onRetry,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, anim1, anim2) {
      return AppErrorDialog(
        title: 'Request Timeout',
        message: 'The server took too long to respond. Please check your connection and try again.',
        errorType: AppErrorType.network,
        onRetry: onRetry,
      );
    },
  );
}

/// Show a validation error dialog
Future<void> showValidationErrorDialog(
  BuildContext context, {
  required String message,
  String? details,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, anim1, anim2) {
      return AppErrorDialog(
        title: 'Validation Error',
        message: message,
        errorType: AppErrorType.validation,
        details: details,
        showRetry: false,
      );
    },
  );
}

/// Show a generic error dialog with automatic type detection
Future<void> showAppErrorDialog(
  BuildContext context, {
  required String message,
  String? title,
  String? details,
  VoidCallback? onRetry,
  bool showRetry = true,
}) {
  // Detect error type from message
  AppErrorType errorType = AppErrorType.generic;
  String displayTitle = title ?? 'Error';
  String displayMessage = message;

  // Clean up common error prefixes
  if (message.contains('SocketException') ||
      message.contains('Connection refused') ||
      message.contains('Network is unreachable') ||
      message.contains('No internet')) {
    errorType = AppErrorType.network;
    displayTitle = 'No Connection';
    displayMessage = 'Please check your internet connection and try again.';
  } else if (message.contains('TimeoutException') ||
             message.contains('timed out')) {
    errorType = AppErrorType.network;
    displayTitle = 'Request Timeout';
    displayMessage = 'The request took too long. Please try again.';
  } else if (message.contains('401') ||
             message.contains('Unauthorized') ||
             message.contains('session expired') ||
             message.contains('login again')) {
    errorType = AppErrorType.auth;
    displayTitle = 'Session Expired';
    displayMessage = 'Please login again to continue.';
  } else if (message.contains('404') || message.contains('not found')) {
    errorType = AppErrorType.notFound;
    displayTitle = 'Not Found';
    displayMessage = 'The requested resource was not found.';
  } else if (message.contains('500') ||
             message.contains('Server error') ||
             message.contains('Service unavailable')) {
    errorType = AppErrorType.server;
    displayTitle = 'Server Error';
    displayMessage = 'Something went wrong on our end. Please try again later.';
  } else if (message.contains('Invalid') ||
             message.contains('Bad request') ||
             message.contains('validation')) {
    errorType = AppErrorType.validation;
    displayTitle = 'Invalid Input';
  }

  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, anim1, anim2) {
      return AppErrorDialog(
        title: displayTitle,
        message: displayMessage,
        errorType: errorType,
        details: details,
        onRetry: onRetry,
        showRetry: showRetry,
      );
    },
  );
}

/// Extension to show errors easily from any widget
extension ErrorDialogExtension on BuildContext {
  Future<void> showError(
    String message, {
    String? title,
    VoidCallback? onRetry,
  }) {
    return showAppErrorDialog(
      this,
      message: message,
      title: title,
      onRetry: onRetry,
    );
  }

  Future<void> showNetworkError({VoidCallback? onRetry}) {
    return showNetworkErrorDialog(this, onRetry: onRetry);
  }

  Future<void> showSessionExpiredError(VoidCallback onLogin) {
    return showAuthErrorDialog(
      this,
      message: 'Your session has expired. Please login again to continue.',
      isSessionExpired: true,
      onRetry: onLogin,
    );
  }
}
