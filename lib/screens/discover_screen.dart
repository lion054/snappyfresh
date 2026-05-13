import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/app_navigator.dart';
import 'package:snappyfresh/screens/barcode_scanner_screen.dart';
import 'package:snappyfresh/screens/category_detail_screen.dart';
import 'package:snappyfresh/providers/providers.dart';
import 'package:snappyfresh/widgets/filter_bottom_sheet.dart';
import 'package:snappyfresh/widgets/compare_badge.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _animController;
  double _scrollOffset = 0;

  // Delivery hours: 8am - 7pm
  static const int _deliveryStartHour = 8;
  static const int _deliveryEndHour = 19; // 7pm

  // Get delivery time labels based on current time
  // Express delivery: Always show 60 MIN as per business requirement
  String get _expressDeliveryLabel {
    return '60 MIN';
  }

  String get _scheduledDeliveryLabel {
    final now = DateTime.now();

    // Determine base time for delivery slot calculation
    DateTime baseTime;
    if (now.hour >= 18) {
      // After 6pm - schedule for next day starting at 8am
      baseTime = DateTime(now.year, now.month, now.day + 1, _deliveryStartHour);
    } else if (now.hour < _deliveryStartHour) {
      // Before 8am - schedule from 8am today
      baseTime = DateTime(now.year, now.month, now.day, _deliveryStartHour);
    } else {
      // During delivery hours - schedule 2-3 hours from now
      baseTime = now;
    }

    // Calculate delivery window (2-3 hours from base time)
    var deliveryStart = baseTime.add(const Duration(hours: 2));
    var deliveryEnd = baseTime.add(const Duration(hours: 3));

    // Clamp to delivery hours (8am - 7pm)
    if (deliveryStart.hour < _deliveryStartHour) {
      deliveryStart = DateTime(deliveryStart.year, deliveryStart.month, deliveryStart.day, _deliveryStartHour);
      deliveryEnd = deliveryStart.add(const Duration(hours: 1));
    }
    if (deliveryEnd.hour > _deliveryEndHour) {
      deliveryEnd = DateTime(deliveryEnd.year, deliveryEnd.month, deliveryEnd.day, _deliveryEndHour);
    }
    if (deliveryStart.hour >= _deliveryEndHour) {
      // If start is past closing, show next day 8-9am
      deliveryStart = DateTime(deliveryStart.year, deliveryStart.month, deliveryStart.day + 1, _deliveryStartHour);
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

  // Calculate opacity for expanded content based on scroll
  double get _expandedContentOpacity {
    if (_scrollOffset < 0) return 1.0;
    if (_scrollOffset > 60) return 0.0;
    return 1.0 - (_scrollOffset / 60);
  }

  // Calculate opacity for collapsed title
  double get _collapsedTitleOpacity {
    if (_scrollOffset < 40) return 0.0;
    if (_scrollOffset > 80) return 1.0;
    return (_scrollOffset - 40) / 40;
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();

    _scrollController.addListener(() {
      setState(() {
        _scrollOffset = _scrollController.offset;
      });
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final filters = ref.watch(productFiltersProvider);

    // Debug: Check auth state
    final authState = ref.watch(authProvider);
    final hasSession = ref.watch(hasSessionProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        slivers: [
          // App Bar with smooth transitions
          SliverAppBar(
            expandedHeight: 96,
            floating: false,
            pinned: true,
            elevation: 0,
            backgroundColor: AppColors.headerDark,
            surfaceTintColor: Colors.transparent,
            stretch: true,
            // Collapsed title that fades in when scrolling
            title: AnimatedOpacity(
              opacity: _collapsedTitleOpacity,
              duration: const Duration(milliseconds: 150),
              child: const Text(
                'Discover',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            actions: [
              // Show delivery badge when collapsed
              AnimatedOpacity(
                opacity: _collapsedTitleOpacity,
                duration: const Duration(milliseconds: 150),
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: _buildCompactDeliveryBadge(
                    icon: Icons.delivery_dining,
                    label: _expressDeliveryLabel,
                    isActive: true,
                  ),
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
                    opacity: _expandedContentOpacity.clamp(0.0, 1.0),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: FadeTransition(
                        opacity: _animController,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.1),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                            parent: _animController,
                            curve: Curves.easeOutCubic,
                          )),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Discover',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Row(
                                children: [
                                  _buildDeliveryBadge(
                                    icon: Icons.delivery_dining,
                                    label: _expressDeliveryLabel,
                                    isActive: true,
                                  ),
                                  const SizedBox(width: 8),
                                  _buildDeliveryBadge(
                                    icon: Icons.schedule,
                                    label: _scheduledDeliveryLabel,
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
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Container(
                color: AppColors.primary,
                child: _buildSearchBar(context),
              ),
            ),
          ),

          // Active filter chips
          if (filters.activeCount > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (filters.sortBy != SortOption.relevance)
                      _buildFilterChip(
                        label: filters.sortBy.label,
                        onRemove: () => ref.read(productFiltersProvider.notifier).updateSortBy(SortOption.relevance),
                      ),
                    if (filters.category != null)
                      _buildFilterChip(
                        label: 'Category',
                        onRemove: () => ref.read(productFiltersProvider.notifier).updateCategory(null),
                      ),
                    if (filters.inStock == true)
                      _buildFilterChip(
                        label: 'In Stock',
                        onRemove: () => ref.read(productFiltersProvider.notifier).toggleInStock(false),
                      ),
                    if (filters.rating != null)
                      _buildFilterChip(
                        label: '${filters.rating}★+',
                        onRemove: () => ref.read(productFiltersProvider.notifier).updateRating(null),
                      ),
                    for (final vendor in filters.vendors)
                      _buildFilterChip(
                        label: vendor,
                        onRemove: () => ref.read(productFiltersProvider.notifier).toggleVendor(vendor),
                      ),
                    ActionChip(
                      label: const Text('Clear All'),
                      labelStyle: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                      backgroundColor: AppColors.error.withValues(alpha: 0.08),
                      side: BorderSide(color: AppColors.error.withValues(alpha: 0.2)),
                      onPressed: () => ref.read(productFiltersProvider.notifier).clearAll(),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
            ),

          // Categories List from API
          categoriesAsync.when(
            loading: () => SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      hasSession ? 'Loading categories...' : 'Initializing session...',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    if (!hasSession) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Token: ${authState.token?.substring(0, 20) ?? "null"}...',
                        style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            error: (error, stack) => SliverFillRemaining(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: AppColors.error),
                      const SizedBox(height: 12),
                      const Text(
                        'Could not load categories',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Show actual error for debugging
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          error.toString(),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red.shade700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Show session info for debugging
                      Text(
                        'Session: ${hasSession ? "Ready" : "Not ready"}\n'
                        'Token: ${authState.token != null ? "Present (${authState.token!.length} chars)" : "Missing"}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textTertiary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            onPressed: () => ref.invalidate(categoriesProvider),
                            child: const Text('Retry'),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () {
                              // Force refresh session and categories
                              ref.read(authProvider.notifier).loginAsGuest().then((_) {
                                ref.invalidate(categoriesProvider);
                              });
                            },
                            child: const Text('Refresh Session'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            data: (categories) {
              if (categories.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.category_outlined, size: 48, color: AppColors.textTertiary),
                        const SizedBox(height: 12),
                        const Text(
                          'No categories available',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Debug info
                        Text(
                          'Session: ${hasSession ? "Ready" : "Not ready"}\n'
                          'Token: ${authState.token != null ? "Present" : "Missing"}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () => ref.invalidate(categoriesProvider),
                          child: const Text('Refresh'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final category = categories[index];
                      // Add staggered animation for each item
                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: 400 + (index * 50)),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) {
                          return Transform.translate(
                            offset: Offset(30 * (1 - value), 0),
                            child: Opacity(
                              opacity: value,
                              child: child,
                            ),
                          );
                        },
                        child: _buildApiCategoryItem(context, category),
                      );
                    },
                    childCount: categories.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
          const CompareBadge(),
        ],
      ),
    );
  }

  Widget _buildApiCategoryItem(BuildContext context, ItemGroup category) {
    // Assign a color based on the group code
    final colors = [
      const Color(0xFF3498DB),
      const Color(0xFF2ECC71),
      const Color(0xFFE74C3C),
      const Color(0xFFE67E22),
      const Color(0xFF9B59B6),
      const Color(0xFF795548),
      const Color(0xFFF39C12),
      const Color(0xFF27AE60),
      const Color(0xFF00BCD4),
      const Color(0xFFDC2626),
      const Color(0xFFEC4899),
      const Color(0xFF10B981),
    ];
    final color = colors[category.groupCode % colors.length];

    // Assign an icon based on category name keywords
    IconData icon = Icons.category;
    final name = category.groupName.toLowerCase();
    if (name.contains('dairy') || name.contains('milk') || name.contains('cheese')) {
      icon = Icons.egg;
    } else if (name.contains('fruit') || name.contains('vegetable') || name.contains('fresh')) {
      icon = Icons.apple;
    } else if (name.contains('meat') || name.contains('poultry') || name.contains('chicken')) {
      icon = Icons.restaurant_menu;
    } else if (name.contains('bakery') || name.contains('bread')) {
      icon = Icons.bakery_dining;
    } else if (name.contains('beverage') || name.contains('drink') || name.contains('juice')) {
      icon = Icons.local_cafe;
    } else if (name.contains('snack') || name.contains('chip') || name.contains('candy')) {
      icon = Icons.cookie;
    } else if (name.contains('frozen')) {
      icon = Icons.ac_unit;
    } else if (name.contains('household') || name.contains('cleaning')) {
      icon = Icons.cleaning_services;
    } else if (name.contains('personal') || name.contains('beauty') || name.contains('health')) {
      icon = Icons.spa;
    } else if (name.contains('baby')) {
      icon = Icons.child_care;
    } else if (name.contains('pet')) {
      icon = Icons.pets;
    } else if (name.contains('cereal') || name.contains('breakfast')) {
      icon = Icons.breakfast_dining;
    }

    return _buildCategoryItem(
      context,
      icon: icon,
      label: category.groupName,
      color: color,
      groupCode: category.groupCode,
    );
  }

  Widget _buildCompactDeliveryBadge({
    required IconData icon,
    required String label,
    required bool isActive,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.primary
            : Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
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
        color: isActive
            ? AppColors.primary
            : Colors.white.withValues(alpha: 0.15),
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

  Widget _buildSearchBar(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16),
            child: Icon(
              Icons.search,
              color: AppColors.textTertiary,
              size: 22,
            ),
          ),
          const Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search products and brands',
                hintStyle: TextStyle(
                  color: AppColors.textTertiary,
                  fontSize: 14,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
            ),
          ),
          // Filters button
          Consumer(
            builder: (context, ref, _) {
              final count = ref.watch(productFiltersProvider).activeCount;
              return GestureDetector(
                onTap: () => FilterBottomSheet.show(
                  context,
                  allProducts: const [],
                  categories: ref.read(categoriesProvider).valueOrNull ?? const [],
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: count > 0 ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: count > 0 ? Colors.white : AppColors.textSecondary,
                      ),
                      if (count > 0) ...[
                        const SizedBox(width: 4),
                        Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          // Barcode scanner
          GestureDetector(
            onTap: () {
              AppNavigator.push(context, const BarcodeScannerScreen());
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: AppColors.textSecondary,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({required String label, required VoidCallback onRemove}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              onRemove();
            },
            child: const Icon(Icons.close_rounded, size: 16, color: AppColors.primaryDark),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    int? groupCode,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _navigateToCategory(context, label, color, icon, groupCode),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Category icon with background
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                // Category name
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                // Arrow
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textTertiary,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToCategory(BuildContext context, String category, Color color, IconData icon, int? groupCode) {
    AppNavigator.push(
      context,
      CategoryDetailScreen(
        categoryName: category,
        categoryColor: color,
        categoryIcon: icon,
        categoryCode: groupCode,
      ),
    );
  }

}
