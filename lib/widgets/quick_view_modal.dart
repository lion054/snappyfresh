import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/app_navigator.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/models/models.dart';
import 'package:snappyfresh/providers/cart_provider.dart';
import 'package:snappyfresh/screens/product_detail_screen.dart';

class QuickViewModal extends ConsumerStatefulWidget {
  final Product product;

  const QuickViewModal({super.key, required this.product});

  static Future<void> show(BuildContext context, Product product) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UncontrolledProviderScope(
        container: ProviderScope.containerOf(context),
        child: QuickViewModal(product: product),
      ),
    );
  }

  @override
  ConsumerState<QuickViewModal> createState() => _QuickViewModalState();
}

class _QuickViewModalState extends ConsumerState<QuickViewModal> {
  UnitOfMeasure? _selectedUom;
  int _quantity = 1;
  int _imageIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedUom = widget.product.defaultUom;
  }

  double get _price => _selectedUom?.price ?? widget.product.price;
  String get _currency => widget.product.currency;
  List<String> get _images => widget.product.pictures.isNotEmpty
      ? widget.product.pictures
      : (widget.product.image.isNotEmpty ? [widget.product.image] : []);

  void _addToCart() {
    HapticFeedback.mediumImpact();
    ref.read(cartProvider.notifier).addItem(
          widget.product,
          quantity: _quantity,
          uom: _selectedUom,
        );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.product.name} added to cart'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _viewFullDetails() {
    Navigator.of(context).pop();
    AppNavigator.push(
      context,
      ProductDetailScreen(
        product: {
          'name': widget.product.name,
          'price': widget.product.price,
          'image': widget.product.imageUrl ?? '',
          'product': widget.product,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Drag handle
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.zero,
                  children: [
                    // Image carousel
                    _buildImageSection(),
                    // Product info
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Name + stock
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  widget.product.name,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _buildStockChip(),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          // Price
                          Text(
                            '$_currency ${_price.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          if (widget.product.uoMs.length > 1) ...[
                            const SizedBox(height: AppSpacing.lg),
                            _buildUomSelector(),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          _buildQuantityRow(),
                          const SizedBox(height: AppSpacing.xl),
                          // Add to cart button
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: widget.product.isInStock ? _addToCart : null,
                              icon: const Icon(Icons.shopping_cart_outlined),
                              label: Text(
                                'Add to Cart — $_currency ${(_price * _quantity).toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                ),
                                elevation: 0,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          // View full details
                          SizedBox(
                            width: double.infinity,
                            child: TextButton.icon(
                              onPressed: _viewFullDetails,
                              icon: const Icon(Icons.open_in_full_rounded, size: 16),
                              label: const Text(
                                'View Full Details',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildImageSection() {
    if (_images.isEmpty) {
      return Container(
        height: 250,
        color: AppColors.surfaceVariant,
        child: const Center(
          child: Icon(Icons.shopping_bag_outlined, size: 60, color: AppColors.textTertiary),
        ),
      );
    }

    return SizedBox(
      height: 250,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: _images.length,
            onPageChanged: (i) => setState(() => _imageIndex = i),
            itemBuilder: (context, i) => CachedNetworkImage(
              imageUrl: _images[i],
              fit: BoxFit.cover,
              width: double.infinity,
              placeholder: (_, __) => Container(color: AppColors.surfaceVariant),
              errorWidget: (_, __, ___) => Container(
                color: AppColors.surfaceVariant,
                child: const Icon(Icons.shopping_bag_outlined,
                    size: 60, color: AppColors.textTertiary),
              ),
            ),
          ),
          if (_images.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_images.length, (i) {
                  return AnimatedContainer(
                    duration: AppDuration.fast,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _imageIndex == i ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _imageIndex == i ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStockChip() {
    final inStock = widget.product.isInStock;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: inStock
            ? AppColors.primary.withValues(alpha: 0.1)
            : AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.round),
      ),
      child: Text(
        inStock ? 'In Stock' : 'Out of Stock',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: inStock ? AppColors.primary : AppColors.error,
        ),
      ),
    );
  }

  Widget _buildUomSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Unit',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: 8,
          children: widget.product.uoMs.map((uom) {
            final selected = _selectedUom?.uomEntry == uom.uomEntry;
            return GestureDetector(
              onTap: () => setState(() => _selectedUom = uom),
              child: AnimatedContainer(
                duration: AppDuration.fast,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.round),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  uom.uomName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildQuantityRow() {
    return Row(
      children: [
        const Text(
          'Quantity',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              _QtyButton(
                icon: Icons.remove,
                onTap: _quantity > 1
                    ? () => setState(() => _quantity--)
                    : null,
              ),
              SizedBox(
                width: 40,
                child: Text(
                  '$_quantity',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _QtyButton(
                icon: Icons.add,
                onTap: () => setState(() => _quantity++),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _QtyButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: onTap != null ? AppColors.primary : AppColors.border,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }
}
