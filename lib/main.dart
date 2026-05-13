import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/splash_screen.dart';
import 'app_theme.dart';
import 'providers/auth_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Set system UI overlay style for premium feel
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.surface,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  // Lock to portrait for consistent UX
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Enable edge-to-edge
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
    overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
  );

  runApp(const ProviderScope(child: SnappyFreshApp()));
}

class SnappyFreshApp extends ConsumerStatefulWidget {
  const SnappyFreshApp({super.key});

  @override
  ConsumerState<SnappyFreshApp> createState() => _SnappyFreshAppState();
}

class _SnappyFreshAppState extends ConsumerState<SnappyFreshApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // Refresh token when app comes back to foreground
      _refreshSessionOnResume();
    }
  }

  Future<void> _refreshSessionOnResume() async {
    final authState = ref.read(authProvider);
    // Only refresh if user is authenticated (not guest)
    if (authState.isAuthenticated && !authState.isGuest) {
      await ref.read(authProvider.notifier).refreshToken();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get the base theme
    final baseTheme = AppTheme.lightTheme;

    // Apply Google Fonts (Inter for premium, clean look)
    final textTheme = GoogleFonts.interTextTheme(baseTheme.textTheme);

    return MaterialApp(
      title: 'SnappyFresh',
      debugShowCheckedModeBanner: false,

      // Apply the premium theme with Google Fonts
      theme: baseTheme.copyWith(
        textTheme: textTheme.copyWith(
          // Display styles - Hero headlines
          displayLarge: textTheme.displayLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -1.5,
            height: 1.1,
          ),
          displayMedium: textTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -1,
            height: 1.15,
          ),
          displaySmall: textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            height: 1.2,
          ),
          // Headline styles - Section headers
          headlineLarge: textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
          headlineMedium: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          headlineSmall: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          // Title styles - Card titles, list items
          titleLarge: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
          titleMedium: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          titleSmall: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          // Body styles - Main content
          bodyLarge: textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
          bodyMedium: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
          bodySmall: textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
          // Label styles - Buttons, tags, captions
          labelLarge: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
          labelMedium: textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
          labelSmall: textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
      ),

      // Premium page transitions and text scaling
      builder: (context, child) {
        // Update system UI based on theme brightness
        final brightness = Theme.of(context).brightness;
        SystemChrome.setSystemUIOverlayStyle(
          brightness == Brightness.dark
              ? SystemUiOverlayStyle.light.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                )
              : SystemUiOverlayStyle.dark.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                ),
        );

        return MediaQuery(
          // Prevent system font scaling from breaking layouts
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.noScaling,
          ),
          child: ScrollConfiguration(
            // Apply bouncing physics globally
            behavior: _PremiumScrollBehavior(),
            child: child!,
          ),
        );
      },

      home: const SplashScreen(),
    );
  }
}

/// Custom scroll behavior with bouncing physics
class _PremiumScrollBehavior extends ScrollBehavior {
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Remove the glow effect on Android
    return child;
  }
}
