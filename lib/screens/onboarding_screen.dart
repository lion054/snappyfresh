import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math' as math;
import '../app_navigator.dart';
import '../main_navigation.dart';
import 'login_screen.dart';
import '../providers/providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  bool _isSkipping = false;
  late PageController _pageController;
  int _currentPage = 0;
  late AnimationController _floatingController;
  late AnimationController _pulseController;

  final List<OnboardingPageData> pages = [
    OnboardingPageData(
      title: 'Farm Fresh\nTo Your Door',
      subtitle: 'Freshness Guaranteed',
      description:
          'Hand-picked dairy, fruits & vegetables delivered straight from local farms to your doorstep.',
      icon: Icons.eco_rounded,
      secondaryIcon: Icons.local_florist_rounded,
      tertiaryIcon: Icons.water_drop_rounded,
      gradientColors: [const Color(0xFF4CAF50), const Color(0xFF81C784)],
      accentColor: const Color(0xFF2E7D32),
      illustrationElements: ['🥛', '🧀', '🥬', '🍎', '🥕'],
    ),
    OnboardingPageData(
      title: 'Lightning Fast\nDelivery',
      subtitle: 'In a Snap!',
      description:
          'Get your groceries delivered in as little as 30 minutes. Fresh products, right on time.',
      icon: Icons.bolt_rounded,
      secondaryIcon: Icons.schedule_rounded,
      tertiaryIcon: Icons.speed_rounded,
      gradientColors: [const Color(0xFFFF9800), const Color(0xFFFFB74D)],
      accentColor: const Color(0xFFE65100),
      illustrationElements: ['⚡', '🚀', '📦', '🛵', '✨'],
    ),
    OnboardingPageData(
      title: 'Best Prices\nEvery Day',
      subtitle: 'Save More',
      description:
          'Enjoy exclusive deals, weekly specials, and loyalty rewards on all your favorite products.',
      icon: Icons.savings_rounded,
      secondaryIcon: Icons.local_offer_rounded,
      tertiaryIcon: Icons.star_rounded,
      gradientColors: [const Color(0xFF9C27B0), const Color(0xFFBA68C8)],
      accentColor: const Color(0xFF6A1B9A),
      illustrationElements: ['💰', '🏷️', '⭐', '🎁', '💎'],
    ),
    OnboardingPageData(
      title: 'Easy & Secure\nCheckout',
      subtitle: 'Shop with Confidence',
      description:
          'Multiple payment options including EcoCash, card payments, and cash on delivery.',
      icon: Icons.verified_user_rounded,
      secondaryIcon: Icons.credit_card_rounded,
      tertiaryIcon: Icons.smartphone_rounded,
      gradientColors: [const Color(0xFF2196F3), const Color(0xFF64B5F6)],
      accentColor: const Color(0xFF1565C0),
      illustrationElements: ['🔒', '💳', '📱', '✅', '🛡️'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _floatingController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Size available for future responsive layouts
    // ignore: unused_local_variable
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              Colors.grey.shade50,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Logo & Skip Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Logo
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.shopping_basket_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Snappy',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF4CAF50),
                                height: 1.1,
                              ),
                            ),
                            Text(
                              'Fresh',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    // Skip button
                    TextButton(
                      onPressed: _isSkipping ? null : _handleSkip,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      child: _isSkipping
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.grey.shade400,
                                ),
                              ),
                            )
                          : Text(
                              'Skip',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                    ),
                  ],
                ),
              ),

              // Page Content
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemCount: pages.length,
                  itemBuilder: (context, index) {
                    return OnboardingPageView(
                      page: pages[index],
                      floatingController: _floatingController,
                      pulseController: _pulseController,
                      isActive: _currentPage == index,
                    );
                  },
                ),
              ),

              // Bottom Section
              Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 20,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Page Indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(pages.length, (index) {
                        final isActive = _currentPage == index;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          width: isActive ? 32 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            gradient: isActive
                                ? LinearGradient(
                                    colors: pages[_currentPage].gradientColors,
                                  )
                                : null,
                            color: isActive ? null : Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: isActive
                                ? [
                                    BoxShadow(
                                      color: pages[_currentPage]
                                          .gradientColors[0]
                                          .withValues(alpha: 0.4),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 28),

                    // Action Buttons
                    Row(
                      children: [
                        // Browse as Guest
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isSkipping ? null : _handleSkip,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(
                                color: Colors.grey.shade300,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              'Browse',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Next / Get Started Button
                        Expanded(
                          flex: 2,
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              final isLastPage = _currentPage == pages.length - 1;
                              return Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: pages[_currentPage]
                                          .gradientColors[0]
                                          .withValues(alpha: isLastPage ? 0.4 + (_pulseController.value * 0.2) : 0.3),
                                      blurRadius: isLastPage ? 16 : 12,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: child,
                              );
                            },
                            child: ElevatedButton(
                              onPressed: _handleNext,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ).copyWith(
                                backgroundColor: WidgetStateProperty.all(Colors.transparent),
                              ),
                              child: Ink(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: pages[_currentPage].gradientColors,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Container(
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _currentPage == pages.length - 1
                                            ? 'Get Started'
                                            : 'Next',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(
                                        _currentPage == pages.length - 1
                                            ? Icons.arrow_forward_rounded
                                            : Icons.chevron_right_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleNext() {
    if (_currentPage == pages.length - 1) {
      AppNavigator.pushReplacement(context, const LoginScreen());
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _handleSkip() async {
    setState(() => _isSkipping = true);

    final success = await ref.read(authProvider.notifier).loginAsGuest();

    if (mounted) {
      setState(() => _isSkipping = false);

      if (success) {
        AppNavigator.pushReplacement(context, const MainNavigation());
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.wifi_off_rounded, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text('Browsing in offline mode'),
                ),
              ],
            ),
            backgroundColor: Colors.orange.shade600,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        AppNavigator.pushReplacement(context, const MainNavigation());
      }
    }
  }
}

class OnboardingPageData {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final IconData secondaryIcon;
  final IconData tertiaryIcon;
  final List<Color> gradientColors;
  final Color accentColor;
  final List<String> illustrationElements;

  OnboardingPageData({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.secondaryIcon,
    required this.tertiaryIcon,
    required this.gradientColors,
    required this.accentColor,
    required this.illustrationElements,
  });
}

class OnboardingPageView extends StatelessWidget {
  final OnboardingPageData page;
  final AnimationController floatingController;
  final AnimationController pulseController;
  final bool isActive;

  const OnboardingPageView({
    super.key,
    required this.page,
    required this.floatingController,
    required this.pulseController,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          // Illustration Area
          Expanded(
            flex: 5,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background Circles
                AnimatedBuilder(
                  animation: pulseController,
                  builder: (context, child) {
                    return Container(
                      width: 280 + (pulseController.value * 20),
                      height: 280 + (pulseController.value * 20),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: page.gradientColors[1].withValues(alpha: 0.1),
                      ),
                    );
                  },
                ),
                Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: page.gradientColors[0].withValues(alpha: 0.15),
                  ),
                ),

                // Floating Elements
                ...List.generate(page.illustrationElements.length, (index) {
                  final angle = (index * 2 * math.pi / page.illustrationElements.length);
                  const radius = 130.0;
                  return AnimatedBuilder(
                    animation: floatingController,
                    builder: (context, child) {
                      final offset = math.sin(floatingController.value * math.pi + index) * 10;
                      return Positioned(
                        left: 140 + math.cos(angle) * radius + offset,
                        top: 140 + math.sin(angle) * radius + offset,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 500),
                          opacity: isActive ? 1.0 : 0.0,
                          child: Text(
                            page.illustrationElements[index],
                            style: TextStyle(fontSize: 28 + (index % 3) * 6.0),
                          ),
                        ),
                      );
                    },
                  );
                }),

                // Main Icon
                AnimatedBuilder(
                  animation: floatingController,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, math.sin(floatingController.value * math.pi) * 8),
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: page.gradientColors,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: page.gradientColors[0].withValues(alpha: 0.4),
                              blurRadius: 30,
                              offset: const Offset(0, 15),
                            ),
                          ],
                        ),
                        child: Icon(
                          page.icon,
                          size: 64,
                          color: Colors.white,
                        ),
                      ),
                    );
                  },
                ),

                // Secondary Icons
                Positioned(
                  right: 40,
                  top: 60,
                  child: AnimatedBuilder(
                    animation: floatingController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          math.cos(floatingController.value * math.pi) * 5,
                          math.sin(floatingController.value * math.pi) * 5,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 15,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Icon(
                            page.secondaryIcon,
                            color: page.gradientColors[0],
                            size: 28,
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Positioned(
                  left: 30,
                  bottom: 80,
                  child: AnimatedBuilder(
                    animation: floatingController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          math.sin(floatingController.value * math.pi) * 5,
                          math.cos(floatingController.value * math.pi) * 5,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 15,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Icon(
                            page.tertiaryIcon,
                            color: page.accentColor,
                            size: 24,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Text Content
          Expanded(
            flex: 3,
            child: Column(
              children: [
                // Subtitle Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        page.gradientColors[0].withValues(alpha: 0.15),
                        page.gradientColors[1].withValues(alpha: 0.15),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    page.subtitle,
                    style: TextStyle(
                      color: page.accentColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Title
                Text(
                  page.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                    height: 1.2,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 16),
                // Description
                Text(
                  page.description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
