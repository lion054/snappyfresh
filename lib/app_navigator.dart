import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_theme.dart';

/// App-wide navigation helper with smooth, premium page transitions
class AppNavigator {
  /// Push a new screen with a smooth slide transition
  static Future<T?> push<T>(BuildContext context, Widget screen, {bool haptic = true}) {
    if (haptic) HapticFeedback.lightImpact();
    return Navigator.of(context).push<T>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            )),
            child: FadeTransition(
              opacity: Tween<double>(begin: 0.5, end: 1.0).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOut),
              ),
              child: child,
            ),
          );
        },
        transitionDuration: AppDuration.normal,
        reverseTransitionDuration: AppDuration.fast,
      ),
    );
  }

  /// Push with a fade and scale transition (for modals/dialogs)
  static Future<T?> pushModal<T>(BuildContext context, Widget screen) {
    HapticFeedback.lightImpact();
    return Navigator.of(context).push<T>(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.5),
        barrierDismissible: true,
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
            ),
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
        transitionDuration: AppDuration.slow,
        reverseTransitionDuration: AppDuration.fast,
      ),
    );
  }

  /// Push with a bottom-to-top slide (for bottom sheets that need navigation)
  static Future<T?> pushBottomSheet<T>(BuildContext context, Widget screen) {
    HapticFeedback.lightImpact();
    return Navigator.of(context).push<T>(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.5),
        barrierDismissible: true,
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.0, 1.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
        transitionDuration: AppDuration.slow,
        reverseTransitionDuration: AppDuration.normal,
      ),
    );
  }

  /// Push replacement with a fade transition
  static Future<T?> pushReplacement<T, TO>(BuildContext context, Widget screen) {
    HapticFeedback.lightImpact();
    return Navigator.of(context).pushReplacement<T, TO>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
            child: child,
          );
        },
        transitionDuration: AppDuration.normal,
      ),
    );
  }

  /// Push replacement with a scale transition (for success/completion screens)
  static Future<T?> pushReplacementWithScale<T, TO>(BuildContext context, Widget screen) {
    HapticFeedback.mediumImpact();
    return Navigator.of(context).pushReplacement<T, TO>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.elasticOut),
            ),
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
        transitionDuration: AppDuration.slower,
      ),
    );
  }

  /// Pop the current screen
  static void pop<T>(BuildContext context, [T? result]) {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(result);
  }

  /// Pop until a specific route
  static void popUntil(BuildContext context, RoutePredicate predicate) {
    HapticFeedback.lightImpact();
    Navigator.of(context).popUntil(predicate);
  }

  /// Pop to first route
  static void popToFirst(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// Push and remove all previous routes with fade
  static Future<T?> pushAndRemoveAll<T>(BuildContext context, Widget screen) {
    HapticFeedback.mediumImpact();
    return Navigator.of(context).pushAndRemoveUntil<T>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
            child: child,
          );
        },
        transitionDuration: AppDuration.normal,
      ),
      (route) => false,
    );
  }

  /// Push and remove all with a celebration-style transition (for login success, etc.)
  static Future<T?> pushAndRemoveAllWithCelebration<T>(BuildContext context, Widget screen) {
    HapticFeedback.heavyImpact();
    return Navigator.of(context).pushAndRemoveUntil<T>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            scale: Tween<double>(begin: 0.0, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.elasticOut),
            ),
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 800),
      ),
      (route) => false,
    );
  }

  /// Check if can pop
  static bool canPop(BuildContext context) {
    return Navigator.of(context).canPop();
  }

  /// Maybe pop (pops if possible, returns whether it popped)
  static Future<bool> maybePop<T>(BuildContext context, [T? result]) {
    return Navigator.of(context).maybePop(result);
  }
}

/// Custom page route with shared element transitions
class SharedAxisPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;
  final SharedAxisTransitionType transitionType;

  SharedAxisPageRoute({
    required this.page,
    this.transitionType = SharedAxisTransitionType.horizontal,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            Offset begin;
            switch (transitionType) {
              case SharedAxisTransitionType.horizontal:
                begin = const Offset(1.0, 0.0);
                break;
              case SharedAxisTransitionType.vertical:
                begin = const Offset(0.0, 1.0);
                break;
              case SharedAxisTransitionType.scaled:
                return ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1.0).animate(
                    CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
                  ),
                  child: FadeTransition(opacity: animation, child: child),
                );
            }

            return SlideTransition(
              position: Tween<Offset>(begin: begin, end: Offset.zero).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: FadeTransition(
                opacity: Tween<double>(begin: 0.5, end: 1.0).animate(animation),
                child: child,
              ),
            );
          },
          transitionDuration: AppDuration.normal,
          reverseTransitionDuration: AppDuration.fast,
        );
}

enum SharedAxisTransitionType {
  horizontal,
  vertical,
  scaled,
}
