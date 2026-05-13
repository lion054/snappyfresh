import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/models/models.dart';
import 'package:snappyfresh/providers/cart_provider.dart';
import 'package:snappyfresh/providers/compare_provider.dart';

class ComparisonScreen extends ConsumerStatefulWidget {
  const ComparisonScreen({super.key});

  @override
  ConsumerState<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends ConsumerState<ComparisonScreen>
    with TickerProviderStateMixin {
  late List<AnimationController> _columnControllers;
  late List<Animation<double>> _fadeAnims;
  late List<Animation<Offset>> _slideAnims;

  static const _attrs = [
    _CompareAttr('Price', Icons.attach_money_rounded),
    _CompareAttr('Category', Icons.category_outlined),
    _CompareAttr('In Stock', Icons.inventory_2_outlined),
    _CompareAttr('Unit', Icons.straighten_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _columnControllers = List.generate(
      4,
      (i) => AnimationController(
        duration: AppDuration.slow + Duration(milliseconds: i * 80),
        vsync: this,
      ),
    );
    _fadeAnims = _columnControllers
        .map((c) => CurvedAnimation(parent: c, curve: Curves.easeOut))
        .toList();
    _slideAnims = _columnControllers
        .map((c) => Tween<Offset>(
              begin: const Offset(0, 0.2),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: c, curve: Curves.easeOutCubic)))
        .toList();

    // Stagger column entrance
    for (int i = 0; i < _columnControllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 60), () {
        if (mounted) _columnControllers[i].forward();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _columnControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compareState = ref.watch(compareProvider);
    final products = compareState.products;
    final screenWidth = MediaQuery.of(context).size.width;
    final emptySlots = (4 - products.length).clamp(0, 3);
    final colCount = products.length + 1; // +1 for label col
    final totalCols = colCount + emptySlots;
    final colWidth = screenWidth / totalCols.clamp(3, 5);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Compare Products',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (products.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(compareProvider.notifier).clearAll(),
              child: const Text('Clear All',
                  style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
      body: products.isEmpty
          ? _buildEmptyState()
          : SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: SizedBox(
                  width: colWidth * totalCols,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product header row
                      _buildHeaderRow(products, colWidth, emptySlots),
                      const SizedBox(height: 8),
                      // Attribute rows
                      ..._attrs.asMap().entries.map((entry) {
                        return _buildAttrRow(
                          entry.value,
                          products,
                          colWidth,
                          entry.key.isOdd,
                        );
                      }),
                      const SizedBox(height: 24),
                      // Add to cart row
                      _buildAddToCartRow(products, colWidth),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildHeaderRow(List<Product> products, double colWidth, int emptySlots) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label column
          SizedBox(
            width: colWidth,
            child: const Text(
              'Product',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textTertiary,
              ),
            ),
          ),
          ...products.asMap().entries.map((entry) {
            final i = entry.key;
            final p = entry.value;
            final animIdx = i.clamp(0, 3);
            return FadeTransition(
              opacity: _fadeAnims[animIdx],
              child: SlideTransition(
                position: _slideAnims[animIdx],
                child: SizedBox(
                  width: colWidth,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      children: [
                        // Image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          child: Container(
                            width: colWidth - 16,
                            height: 90,
                            color: AppColors.surfaceVariant,
                            child: p.imageUrl != null
                                ? CachedNetworkImage(
                                    imageUrl: p.imageUrl!,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, __, ___) => const Icon(
                                      Icons.shopping_bag_outlined,
                                      color: AppColors.textTertiary,
                                    ),
                                  )
                                : const Icon(
                                    Icons.shopping_bag_outlined,
                                    color: AppColors.textTertiary,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          p.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Remove button
                        GestureDetector(
                          onTap: () => ref
                              .read(compareProvider.notifier)
                              .removeProduct(p.itemCode),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          // Empty slot placeholders
          ...List.generate(emptySlots, (_) {
            return SizedBox(
              width: colWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  children: [
                    Container(
                      width: colWidth - 16,
                      height: 90,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: AppColors.border,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, color: AppColors.textTertiary, size: 24),
                          SizedBox(height: 4),
                          Text(
                            'Add a\nproduct',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textTertiary,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAttrRow(
      _CompareAttr attr, List<Product> products, double colWidth, bool shaded) {
    final values = products.map((p) => _getAttrValue(attr, p)).toList();
    final bestIdx = _getBestValueIndex(attr, products);

    return Container(
      color: shaded ? AppColors.surfaceVariant : Colors.white,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.md),
      child: Row(
        children: [
          // Label
          SizedBox(
            width: colWidth,
            child: Row(
              children: [
                Icon(attr.icon, size: 16, color: AppColors.textTertiary),
                const SizedBox(width: 6),
                Text(
                  attr.label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          ...values.asMap().entries.map((entry) {
            final i = entry.key;
            final val = entry.value;
            final isBest = bestIdx == i;
            return SizedBox(
              width: colWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      val,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isBest ? FontWeight.w800 : FontWeight.w500,
                        color: isBest
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                    if (isBest) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAddToCartRow(List<Product> products, double colWidth) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          SizedBox(width: colWidth),
          ...products.map((p) => SizedBox(
                width: colWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ElevatedButton(
                    onPressed: () {
                      ref.read(cartProvider.notifier).addItem(p);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${p.name} added to cart'),
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Add',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.compare_arrows_rounded,
              size: 40,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Text(
            'Nothing to Compare',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Tap the compare icon on any product\nto add it here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  String _getAttrValue(_CompareAttr attr, Product p) {
    switch (attr.label) {
      case 'Price':
        return '${p.currency} ${p.price.toStringAsFixed(2)}';
      case 'Category':
        return p.itemsGroupCode.toString();
      case 'In Stock':
        return p.isInStock ? 'Yes' : 'No';
      case 'Unit':
        return p.defaultSalesUoMName;
      default:
        return '-';
    }
  }

  int? _getBestValueIndex(_CompareAttr attr, List<Product> products) {
    if (products.isEmpty) return null;
    switch (attr.label) {
      case 'Price':
        // Lowest price is best
        double min = double.infinity;
        int? idx;
        for (int i = 0; i < products.length; i++) {
          if (products[i].price < min) {
            min = products[i].price;
            idx = i;
          }
        }
        return idx;
      case 'In Stock':
        final inStockIdx = products.indexWhere((p) => p.isInStock);
        return inStockIdx >= 0 ? inStockIdx : null;
      default:
        return null;
    }
  }
}

class _CompareAttr {
  final String label;
  final IconData icon;
  const _CompareAttr(this.label, this.icon);
}
