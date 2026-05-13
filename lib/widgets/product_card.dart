import 'package:flutter/material.dart';
import 'package:snappyfresh/app_theme.dart';
import 'rating_stars.dart';

class ProductCard extends StatefulWidget {
  final String name;
  final String price;
  final String? image;
  final double rating;
  final int? reviewCount;
  final VoidCallback? onTap;
  final bool isFavorite;
  final String? oldPrice;
  final IconData? imageIcon;
  final String? discount;
  final bool isCompact;
  final double? width;
  final VoidCallback? onCompare;
  final VoidCallback? onQuickView;

  const ProductCard({
    super.key,
    required this.name,
    required this.price,
    this.image,
    this.rating = 0,
    this.reviewCount,
    this.onTap,
    this.isFavorite = false,
    this.oldPrice,
    this.imageIcon,
    this.discount,
    this.isCompact = false,
    this.width,
    this.onCompare,
    this.onQuickView,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> with SingleTickerProviderStateMixin {
  late AnimationController _hoverController;
  late Animation<double> _elevationAnimation;
  late Animation<double> _scaleAnimation;
  bool _isFavored = false;
  bool _isAdded = false;
  bool _showQuickViewOverlay = false;

  @override
  void initState() {
    super.initState();
    _isFavored = widget.isFavorite;
    _hoverController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _elevationAnimation = Tween<double>(begin: 4, end: 12).animate(
      CurvedAnimation(parent: _hoverController, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _hoverController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  void _toggleFavorite() {
    setState(() {
      _isFavored = !_isFavored;
    });
  }

  void _toggleAdded() {
    setState(() {
      _isAdded = !_isAdded;
    });
  }

  void _handleLongPress() {
    if (widget.onQuickView != null) {
      setState(() => _showQuickViewOverlay = true);
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _showQuickViewOverlay = false);
      });
      widget.onQuickView!();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onQuickView != null ? _handleLongPress : null,
      onTapDown: (_) => _hoverController.forward(),
      onTapUp: (_) => _hoverController.reverse(),
      onTapCancel: () => _hoverController.reverse(),
      child: MouseRegion(
        onEnter: (_) => _hoverController.forward(),
        onExit: (_) => _hoverController.reverse(),
        child: AnimatedBuilder(
          animation: _elevationAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                width: widget.width,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      blurRadius: _elevationAnimation.value * 2,
                      offset: Offset(0, _elevationAnimation.value / 2),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image Container with premium interactions
                    Expanded(
                      flex: widget.isCompact ? 2 : 3,
                      child: Stack(
                        children: [
                          Container(
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(AppRadius.xl),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(AppRadius.xl),
                              ),
                              child: widget.image != null
                                  ? Image.asset(
                                      widget.image!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) {
                                        return _buildIconPlaceholder();
                                      },
                                    )
                                  : widget.imageIcon != null
                                      ? _buildIconPlaceholder()
                                      : const Icon(Icons.image_not_supported, size: 40),
                            ),
                          ),
                          // Discount Badge with animation
                          if (widget.discount != null)
                            Positioned(
                              top: 12,
                              left: 12,
                              child: ScaleTransition(
                                scale: const AlwaysStoppedAnimation(1.0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        AppColors.secondary,
                                        Color(0xFFFF8E8E),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(AppRadius.lg),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.secondary.withValues(alpha: 0.3),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    '-${widget.discount}%',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          // Favorite Button
                          Positioned(
                            top: 12,
                            right: 12,
                            child: GestureDetector(
                              onTap: _toggleFavorite,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: _isFavored ? AppColors.error : Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.12),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _isFavored ? Icons.favorite : Icons.favorite_outline,
                                  color: _isFavored ? Colors.white : Colors.grey.shade400,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          // Compare Button
                          if (widget.onCompare != null)
                            Positioned(
                              bottom: 10,
                              left: 10,
                              child: GestureDetector(
                                onTap: widget.onCompare,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.compare_arrows_rounded,
                                    color: AppColors.primary,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                          // Quick View overlay on long-press
                          if (_showQuickViewOverlay)
                            Positioned.fill(
                              child: AnimatedOpacity(
                                opacity: _showQuickViewOverlay ? 1.0 : 0.0,
                                duration: const Duration(milliseconds: 200),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(AppRadius.xl),
                                    ),
                                  ),
                                  child: const Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.visibility_outlined, color: Colors.white, size: 28),
                                        SizedBox(height: 6),
                                        Text(
                                          'Quick View',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Product Info
                    Expanded(
                      flex: widget.isCompact ? 1 : 2,
                      child: Padding(
                        padding: EdgeInsets.all(widget.isCompact ? 12 : 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Product Name with rating
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.name,
                                  maxLines: widget.isCompact ? 1 : 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: widget.isCompact ? 12 : 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    height: 1.2,
                                  ),
                                ),
                                if (widget.rating > 0) ...[
                                  const SizedBox(height: 5),
                                  RatingStars.compact(
                                    rating: widget.rating,
                                    reviewCount: widget.reviewCount,
                                  ),
                                ],
                              ],
                            ),
                            // Price and Add Button
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            widget.price,
                                            style: TextStyle(
                                              fontSize: widget.isCompact ? 14 : 17,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          if (widget.oldPrice != null) ...[
                                            const SizedBox(width: 6),
                                            Text(
                                              widget.oldPrice!,
                                              style: TextStyle(
                                                fontSize: widget.isCompact ? 10 : 11,
                                                decoration: TextDecoration.lineThrough,
                                                color: AppColors.textTertiary,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: _toggleAdded,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: _isAdded ? AppColors.primary : AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(AppRadius.md),
                                      boxShadow: _isAdded
                                          ? [
                                              BoxShadow(
                                                color: AppColors.primary.withValues(alpha: 0.3),
                                                blurRadius: 8,
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Icon(
                                      _isAdded ? Icons.check : Icons.add,
                                      color: _isAdded ? Colors.white : AppColors.primary,
                                      size: 18,
                                    ),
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
          },
        ),
      ),
    );
  }

  Widget _buildIconPlaceholder() {
    return Center(
      child: Icon(
        widget.imageIcon ?? Icons.shopping_bag_outlined,
        size: widget.isCompact ? 36 : 48,
        color: AppColors.primary.withValues(alpha: 0.6),
      ),
    );
  }
}
