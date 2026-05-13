import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/app_navigator.dart';
import 'package:snappyfresh/screens/barcode_scanner_screen.dart';
import 'package:snappyfresh/screens/category_detail_screen.dart';
import 'package:snappyfresh/screens/discover_screen.dart';
import 'package:snappyfresh/screens/product_detail_screen.dart';
import 'package:snappyfresh/screens/products_view_all_screen.dart';
import 'package:snappyfresh/screens/search_screen.dart';
import 'package:snappyfresh/screens/favorites_screen.dart';
import 'package:snappyfresh/screens/orders_screen.dart';
import 'package:snappyfresh/providers/providers.dart';
import 'package:snappyfresh/screens/vendor_directory_screen.dart';
import 'package:snappyfresh/services/session_service.dart';
import 'package:snappyfresh/widgets/compare_badge.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin, SessionValidationMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _headerAnimController;
  late AnimationController _bannerController;
  late PageController _bannerPageController;
  double _scrollOffset = 0;
  int _currentBannerIndex = 0;

  // Flash deals countdown — resets daily at midnight
  late Duration _flashDealsRemaining;
  Timer? _flashTimer;

  // Banner data with images
  final List<Map<String, dynamic>> _banners = [
    {
      'image': 'assets/yomilk-store-master/public/assets/images/fruits-min.jpg',
      'title': 'Fresh Produce',
      'subtitle': 'Farm fresh fruits & vegetables',
      'discount': 'Up to 40% OFF',
      'categoryName': 'Fruits & Vegetables',
      'categoryColor': const Color(0xFF059669),
      'categoryIcon': Icons.eco_rounded,
    },
    {
      'image': 'assets/yomilk-store-master/public/assets/images/dairy.jpg',
      'title': 'Dairy & Eggs',
      'subtitle': 'Premium quality dairy products',
      'discount': 'Fresh Daily',
      'categoryName': 'Dairy',
      'categoryColor': const Color(0xFF2563EB),
      'categoryIcon': Icons.egg_alt_rounded,
    },
    {
      'image': 'assets/yomilk-store-master/public/assets/images/bread.jpg',
      'title': 'Bakery Fresh',
      'subtitle': 'Artisan breads & pastries',
      'discount': 'Baked Today',
      'categoryName': 'Bakery',
      'categoryColor': const Color(0xFFD97706),
      'categoryIcon': Icons.bakery_dining_rounded,
    },
  ];

  @override
  void initState() {
    super.initState();
    _headerAnimController = AnimationController(
      duration: AppDuration.slow,
      vsync: this,
    )..forward();

    _bannerController = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    )..repeat();

    _bannerPageController = PageController(viewportFraction: 0.9);

    _bannerController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _nextBanner();
        _bannerController.reset();
        _bannerController.forward();
      }
    });

    _scrollController.addListener(() {
      setState(() {
        _scrollOffset = _scrollController.offset;
      });
    });

    // Flash deals countdown — counts down to midnight
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _flashDealsRemaining = midnight.difference(now);
    _flashTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          final secs = _flashDealsRemaining.inSeconds - 1;
          _flashDealsRemaining = secs > 0 ? Duration(seconds: secs) : Duration.zero;
        });
      }
    });
  }

  void _nextBanner() {
    if (_bannerPageController.hasClients) {
      final nextPage = (_currentBannerIndex + 1) % _banners.length;
      _bannerPageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    _scrollController.dispose();
    _headerAnimController.dispose();
    _bannerController.dispose();
    _bannerPageController.dispose();
    super.dispose();
  }

  double get _collapsedTitleOpacity {
    if (_scrollOffset < 40) return 0.0;
    if (_scrollOffset > 80) return 1.0;
    return (_scrollOffset - 40) / 40;
  }

  Future<void> _onRefresh() async {
    ref.invalidate(categoriesProvider);
    ref.invalidate(productsProvider(const ProductsParams(pageSize: 20)));
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          RefreshIndicator(
        onRefresh: _onRefresh,
        color: AppColors.primary,
        backgroundColor: Colors.white,
        displacement: 60,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(child: _buildPromoBannerCarousel()),
            SliverToBoxAdapter(child: _buildQuickActions()),
            SliverToBoxAdapter(child: _buildCategoriesSection()),
            SliverToBoxAdapter(child: _buildFlashDealsSection()),
            SliverToBoxAdapter(child: _buildFeaturedProductsSection()),
            SliverToBoxAdapter(child: _buildPopularProductsSection()),
            SliverToBoxAdapter(child: _buildBrandsSection()),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
          const CompareBadge(),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 96,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: AppColors.headerDark,
      surfaceTintColor: Colors.transparent,
      stretch: true,
      title: AnimatedOpacity(
        opacity: _collapsedTitleOpacity,
        duration: const Duration(milliseconds: 150),
        child: const Text(
          'SnappyFresh',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      actions: [
        AnimatedOpacity(
          opacity: _collapsedTitleOpacity,
          duration: const Duration(milliseconds: 150),
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _buildCompactDeliveryBadge(),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [
          StretchMode.zoomBackground,
          StretchMode.blurBackground,
        ],
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.headerDark,
                AppColors.primary,
              ],
            ),
          ),
          child: SafeArea(
            child: Opacity(
              opacity: (1.0 - _collapsedTitleOpacity).clamp(0.0, 1.0),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getGreeting(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'SnappyFresh',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        _buildDeliveryBadge(
                          icon: Icons.delivery_dining,
                          label: '60 MIN',
                          isActive: true,
                        ),
                        const SizedBox(width: 8),
                        _buildDeliveryBadge(
                          icon: Icons.schedule,
                          label: _getScheduledDeliveryLabel(),
                          isActive: false,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          color: AppColors.primary,
          child: _buildSearchBar(),
        ),
      ),
    );
  }

  String _getScheduledDeliveryLabel() {
    final now = DateTime.now();
    const deliveryStartHour = 8;
    const deliveryEndHour = 19;

    DateTime baseTime;
    if (now.hour >= 18) {
      baseTime = DateTime(now.year, now.month, now.day + 1, deliveryStartHour);
    } else if (now.hour < deliveryStartHour) {
      baseTime = DateTime(now.year, now.month, now.day, deliveryStartHour);
    } else {
      baseTime = now;
    }

    var deliveryStart = baseTime.add(const Duration(hours: 2));
    var deliveryEnd = baseTime.add(const Duration(hours: 3));

    if (deliveryStart.hour < deliveryStartHour) {
      deliveryStart = DateTime(deliveryStart.year, deliveryStart.month, deliveryStart.day, deliveryStartHour);
      deliveryEnd = deliveryStart.add(const Duration(hours: 1));
    }
    if (deliveryEnd.hour > deliveryEndHour) {
      deliveryEnd = DateTime(deliveryEnd.year, deliveryEnd.month, deliveryEnd.day, deliveryEndHour);
    }
    if (deliveryStart.hour >= deliveryEndHour) {
      deliveryStart = DateTime(deliveryStart.year, deliveryStart.month, deliveryStart.day + 1, deliveryStartHour);
      deliveryEnd = deliveryStart.add(const Duration(hours: 1));
    }

    String formatHour(DateTime time) {
      final hour = time.hour;
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '$displayHour $period';
    }

    return '${formatHour(deliveryStart).split(' ')[0]}-${formatHour(deliveryEnd)}';
  }

  Widget _buildCompactDeliveryBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delivery_dining, size: 12, color: Colors.white),
          SizedBox(width: 4),
          Text(
            '60 MIN',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryBadge({
    required IconData icon,
    required String label,
    required bool isActive,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary : Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.9),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 12),
            child: Icon(
              Icons.search,
              color: AppColors.textTertiary,
              size: 18,
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                AppNavigator.push(context, const SearchScreen());
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                child: const Text(
                  'Search products and brands',
                  style: TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              AppNavigator.push(context, const BarcodeScannerScreen());
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: AppColors.textSecondary,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromoBannerCarousel() {
    return Column(
      children: [
        const SizedBox(height: 8),
        SizedBox(
          height: 136,
          child: PageView.builder(
            controller: _bannerPageController,
            onPageChanged: (index) {
              setState(() => _currentBannerIndex = index);
            },
            itemCount: _banners.length,
            itemBuilder: (context, index) {
              final banner = _banners[index];
              return _buildPromoBanner(banner, index);
            },
          ),
        ),
        const SizedBox(height: 8),
        // Page indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _banners.length,
            (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _currentBannerIndex == index ? 16 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: _currentBannerIndex == index
                    ? AppColors.primary
                    : Colors.grey[300],
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildPromoBanner(Map<String, dynamic> banner, int index) {
    final imagePath = banner['image'] as String;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        // Navigate to category
        AppNavigator.push(
          context,
          CategoryDetailScreen(
            categoryName: banner['categoryName'] as String,
            categoryColor: banner['categoryColor'] as Color,
            categoryIcon: banner['categoryIcon'] as IconData,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Background image
              Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback gradient if image fails to load
                  return Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primary,
                          AppColors.primary.withValues(alpha: 0.8),
                        ],
                      ),
                    ),
                  );
                },
              ),
              // Gradient overlay for text readability
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withValues(alpha: 0.6),
                      Colors.black.withValues(alpha: 0.3),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Discount badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        banner['discount'] as String,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      banner['title'] as String,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      banner['subtitle'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Shop Now button
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Shop Now',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward_rounded, size: 12, color: AppColors.textPrimary),
                        ],
                      ),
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

  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _buildQuickActionItem(
            icon: Icons.percent_rounded,
            label: 'Offers',
            color: const Color(0xFFEF4444),
            onTap: () => AppNavigator.push(context, const DiscoverScreen()),
          ),
          const SizedBox(width: 12),
          _buildQuickActionItem(
            icon: Icons.replay_rounded,
            label: 'Buy Again',
            color: const Color(0xFF3B82F6),
            onTap: () => AppNavigator.push(context, const OrdersScreen()),
          ),
          const SizedBox(width: 12),
          _buildQuickActionItem(
            icon: Icons.favorite_rounded,
            label: 'Wishlist',
            color: const Color(0xFFEC4899),
            onTap: () => AppNavigator.push(context, const FavoritesScreen()),
          ),
          const SizedBox(width: 12),
          _buildQuickActionItem(
            icon: Icons.receipt_long_rounded,
            label: 'Orders',
            color: const Color(0xFF8B5CF6),
            onTap: () => AppNavigator.push(context, const OrdersScreen()),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoriesSection() {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Shop by Category',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                    letterSpacing: -0.2,
                  ),
                ),
                GestureDetector(
                  onTap: () => AppNavigator.push(context, const DiscoverScreen()),
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          categoriesAsync.when(
            loading: () => _buildCategoryShimmer(),
            error: (_, __) => _buildCategoryError(),
            data: (categories) {
              if (categories.isEmpty) return _buildCategoryError();
              return SizedBox(
                height: 88,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: categories.take(8).length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final colorData = _getCategoryStyle(category.groupName, index);
                    return _buildCategoryItem(
                      name: category.groupName,
                      icon: colorData['icon'] as IconData,
                      color: colorData['color'] as Color,
                      bgColor: colorData['bgColor'] as Color,
                      groupCode: category.groupCode,
                      index: index,
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryShimmer() {
    return SizedBox(
      height: 88,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: 6,
        itemBuilder: (context, index) {
          return Container(
            width: 64,
            margin: const EdgeInsets.only(right: 10),
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 44,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryError() {
    return Container(
      height: 110,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Center(
        child: GestureDetector(
          onTap: () => ref.invalidate(categoriesProvider),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.refresh_rounded, color: Colors.grey[400], size: 28),
              const SizedBox(height: 8),
              Text(
                'Tap to retry',
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryItem({
    required String name,
    required IconData icon,
    required Color color,
    required Color bgColor,
    int? groupCode,
    required int index,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(opacity: value, child: child),
        );
      },
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          AppNavigator.push(
            context,
            CategoryDetailScreen(
              categoryName: name,
              categoryColor: color,
              categoryIcon: icon,
              categoryCode: groupCode,
            ),
          );
        },
        child: Container(
          width: 64,
          margin: const EdgeInsets.only(right: 10),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> _getCategoryStyle(String name, int index) {
    final lowerName = name.toLowerCase();

    if (lowerName.contains('dairy') || lowerName.contains('milk')) {
      return {
        'icon': Icons.egg_alt_rounded,
        'color': const Color(0xFF92400E),
        'bgColor': const Color(0xFFFEF3C7)
      };
    } else if (lowerName.contains('fruit') || lowerName.contains('vegetable')) {
      return {
        'icon': Icons.eco_rounded,
        'color': const Color(0xFF059669),
        'bgColor': const Color(0xFFD1FAE5)
      };
    } else if (lowerName.contains('meat')) {
      return {
        'icon': Icons.restaurant_menu_rounded,
        'color': Colors.white,
        'bgColor': const Color(0xFFEF4444)
      };
    } else if (lowerName.contains('beverage') || lowerName.contains('drink')) {
      return {
        'icon': Icons.local_drink_rounded,
        'color': const Color(0xFF7C3AED),
        'bgColor': const Color(0xFFEDE9FE)
      };
    } else if (lowerName.contains('snack')) {
      return {
        'icon': Icons.cookie_rounded,
        'color': const Color(0xFFEC4899),
        'bgColor': const Color(0xFFFCE7F3)
      };
    } else if (lowerName.contains('bakery') || lowerName.contains('bread')) {
      return {
        'icon': Icons.bakery_dining_rounded,
        'color': const Color(0xFFD97706),
        'bgColor': const Color(0xFFFEF3C7)
      };
    } else if (lowerName.contains('frozen')) {
      return {
        'icon': Icons.ac_unit_rounded,
        'color': const Color(0xFF0EA5E9),
        'bgColor': const Color(0xFFE0F2FE)
      };
    }

    final defaults = [
      {'icon': Icons.shopping_bag_rounded, 'color': const Color(0xFF6366F1), 'bgColor': const Color(0xFFE0E7FF)},
      {'icon': Icons.inventory_2_rounded, 'color': const Color(0xFF059669), 'bgColor': const Color(0xFFD1FAE5)},
      {'icon': Icons.local_offer_rounded, 'color': const Color(0xFFEC4899), 'bgColor': const Color(0xFFFCE7F3)},
      {'icon': Icons.category_rounded, 'color': const Color(0xFF7C3AED), 'bgColor': const Color(0xFFEDE9FE)},
    ];
    return defaults[index % defaults.length];
  }

  Widget _buildFlashDealsSection() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFFF6B6B).withValues(alpha: 0.08),
            const Color(0xFFFFE66D).withValues(alpha: 0.08),
          ],
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Flash Deals',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'ENDS IN',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _buildTimerBox(_flashDealsRemaining.inHours.remainder(24).toString().padLeft(2, '0')),
                          const Text(' : ', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFEF4444))),
                          _buildTimerBox(_flashDealsRemaining.inMinutes.remainder(60).toString().padLeft(2, '0')),
                          const Text(' : ', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFEF4444))),
                          _buildTimerBox(_flashDealsRemaining.inSeconds.remainder(60).toString().padLeft(2, '0')),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => AppNavigator.push(
                    context,
                    const ProductsViewAllScreen(title: 'Flash Deals'),
                  ),
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildProductsHorizontalList(sectionIndex: 0),
        ],
      ),
    );
  }

  Widget _buildTimerBox(String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        value,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _buildFeaturedProductsSection() {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Featured Products',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                GestureDetector(
                  onTap: () => AppNavigator.push(
                    context,
                    const ProductsViewAllScreen(title: 'Featured Products'),
                  ),
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildProductsHorizontalList(sectionIndex: 1),
        ],
      ),
    );
  }

  Widget _buildPopularProductsSection() {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Popular Now',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                GestureDetector(
                  onTap: () => AppNavigator.push(
                    context,
                    const ProductsViewAllScreen(title: 'Popular Now'),
                  ),
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildProductsHorizontalList(sectionIndex: 2),
        ],
      ),
    );
  }

  Widget _buildBrandsSection() {
    const vendors = Vendor.allVendors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              const Text(
                'Our Brands',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => AppNavigator.push(context, const VendorDirectoryScreen()),
                child: const Text(
                  'See All',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: vendors.length,
            itemBuilder: (context, index) {
              final vendor = vendors[index];
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 300 + index * 50),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 10 * (1 - value)),
                    child: child,
                  ),
                ),
                child: GestureDetector(
                  onTap: () => AppNavigator.push(context, const VendorDirectoryScreen()),
                  child: Container(
                    width: 68,
                    margin: EdgeInsets.only(right: index < vendors.length - 1 ? 10 : 0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: AppColors.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              vendor.name.isNotEmpty ? vendor.name[0].toUpperCase() : '?',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          vendor.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductsHorizontalList({required int sectionIndex}) {
    final productsAsync = ref.watch(productsProvider(const ProductsParams(pageSize: 20)));

    return productsAsync.when(
      loading: () => _buildProductShimmer(),
      error: (error, _) => _buildProductError(() {
        ref.invalidate(productsProvider(const ProductsParams(pageSize: 20)));
      }),
      data: (response) {
        final products = response.products;
        if (products.isEmpty) {
          return const SizedBox(
            height: 200,
            child: Center(child: Text('No products available')),
          );
        }

        final start = sectionIndex * 5;
        final sectionProducts = products.skip(start).take(5).toList();

        if (sectionProducts.isEmpty) {
          return const SizedBox.shrink();
        }

        return SizedBox(
          height: 210,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: sectionProducts.length,
            itemBuilder: (context, index) {
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 300 + (index * 50)),
                curve: Curves.easeOutBack,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(20 * (1 - value), 0),
                    child: Opacity(opacity: value, child: child),
                  );
                },
                child: _buildModernProductCard(sectionProducts[index]),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildProductShimmer() {
    return SizedBox(
      height: 210,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: 4,
        itemBuilder: (context, index) {
          return Container(
            width: 145,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Column(
              children: [
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 90,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 50,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductError(VoidCallback onRetry) {
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.error_outline_rounded, color: Colors.grey[400], size: 32),
            ),
            const SizedBox(height: 12),
            Text(
              'Failed to load products',
              style: TextStyle(color: Colors.grey[600], fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 6),
                    Text(
                      'Retry',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernProductCard(Product product) {
    final imageUrl = product.pictures.isNotEmpty
        ? product.pictures.first
        : (product.image.isNotEmpty ? product.image : null);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        final productMap = {
          'name': product.itemName,
          'price': product.price,
          'itemCode': product.itemCode,
          'icon': Icons.shopping_bag,
          'image': imageUrl,
          'product': product,
        };
        AppNavigator.push(context, ProductDetailScreen(product: productMap));
      },
      child: Container(
        width: 145,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: imageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: imageUrl,
                                fit: BoxFit.contain,
                                placeholder: (_, __) => const Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                errorWidget: (_, __, ___) => Icon(
                                  Icons.shopping_bag_rounded,
                                  size: 48,
                                  color: Colors.grey[400],
                                ),
                              )
                            : Icon(
                                Icons.shopping_bag_rounded,
                                size: 48,
                                color: Colors.grey[400],
                              ),
                      ),
                    ),
                    // Add button
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          ref.read(cartProvider.notifier).addItem(product);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.add_rounded, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                    // Out of stock badge
                    if (!product.isInStock)
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Out of Stock',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.itemName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A),
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '\$${product.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        if (product.defaultUom.uomName.isNotEmpty)
                          Text(
                            '/${product.defaultUom.uomName}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[500],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

