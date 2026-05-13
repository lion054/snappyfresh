import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/providers/providers.dart';
import 'package:snappyfresh/providers/favorites_provider.dart';
import 'package:snappyfresh/widgets/expandable_cart_fab.dart';
import 'package:snappyfresh/widgets/product_carousel.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _animController;
  
  int _quantity = 1;
  int _currentImageIndex = 0;
  Map<String, dynamic>? _selectedBackupProduct;
  UnitOfMeasure? _selectedUom;
  double _scrollOffset = 0;

  Product? get _apiProduct => widget.product['product'] as Product?;
  String get _productName => _apiProduct?.itemName ?? widget.product['name'] as String? ?? 'Product';
  double get _productPrice => _selectedUom?.price ?? _apiProduct?.price ?? (widget.product['price'] as num?)?.toDouble() ?? 0.0;
  String get _productDescription => _apiProduct?.description ?? 'Fresh quality product';
  List<String> get _productImages => _apiProduct?.pictures ?? [];
  String? get _productImage => widget.product['image'] as String? ?? (_productImages.isNotEmpty ? _productImages.first : (_apiProduct?.image.isNotEmpty == true ? _apiProduct!.image : null));
  List<UnitOfMeasure> get _availableUoms => _apiProduct?.uoMs ?? [];
  bool get _isInStock => _apiProduct?.isInStock ?? true;

  double get _headerOpacity {
    if (_scrollOffset < 200) return 0.0;
    if (_scrollOffset > 280) return 1.0;
    return (_scrollOffset - 200) / 80;
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();

    _scrollController.addListener(() {
      setState(() => _scrollOffset = _scrollController.offset);
    });

    if (_apiProduct != null && _apiProduct!.uoMs.isNotEmpty) {
      _selectedUom = _apiProduct!.defaultUom;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              // App Bar with Image
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                elevation: 0,
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 12)],
                    ),
                    child: const Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 18),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                title: AnimatedOpacity(
                  opacity: _headerOpacity,
                  duration: const Duration(milliseconds: 150),
                  child: Text(
                    _productName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                actions: [
                  _buildFavoriteButton(),
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 12)],
                      ),
                      child: const Icon(Icons.share_outlined, color: AppColors.textPrimary, size: 18),
                    ),
                    onPressed: () => _shareProduct(),
                  ),
                  const SizedBox(width: 8),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    children: [
                      // Product Image Gallery
                      PageView.builder(
                        itemCount: _productImages.isNotEmpty ? _productImages.length : 1,
                        onPageChanged: (index) => setState(() => _currentImageIndex = index),
                        itemBuilder: (context, index) {
                          final imageUrl = _productImages.isNotEmpty ? _productImages[index] : _productImage;
                          return Container(
                            color: const Color(0xFFF8FAFC),
                            padding: const EdgeInsets.all(32),
                            child: imageUrl != null
                                ? CachedNetworkImage(
                                    imageUrl: imageUrl,
                                    fit: BoxFit.contain,
                                    placeholder: (_, __) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                    errorWidget: (_, __, ___) => const Icon(Icons.shopping_bag_outlined, size: 120, color: AppColors.textTertiary),
                                  )
                                : const Icon(Icons.shopping_bag_outlined, size: 120, color: AppColors.textTertiary),
                          );
                        },
                      ),
                      // Zoom button
                      Positioned(
                        left: 20,
                        bottom: 70,
                        child: GestureDetector(
                          onTap: () => _showImageZoom(),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 12)],
                            ),
                            child: const Icon(Icons.zoom_in_rounded, color: AppColors.textSecondary, size: 22),
                          ),
                        ),
                      ),
                      // Page indicators
                      if (_productImages.length > 1)
                        Positioned(
                          bottom: 24,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_productImages.length, (index) {
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: _currentImageIndex == index ? 24 : 8,
                                height: 8,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: _currentImageIndex == index ? AppColors.primary : const Color(0xFFD1D5DB),
                                ),
                              );
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Product Info
              SliverToBoxAdapter(
                child: FadeTransition(
                  opacity: _animController,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Product Name and Delivery Badge
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                _productName,
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.3, letterSpacing: -0.3),
                              ),
                            ),
                            const SizedBox(width: 14),
                            _buildDeliveryBadge(),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Price
                        _buildPrice(_productPrice),
                        const SizedBox(height: 14),

                        // Unit of Measure Selector
                        if (_availableUoms.length > 1) ...[
                          _buildUomSelector(),
                          const SizedBox(height: 14),
                        ],

                        // Stock Status
                        if (!_isInStock)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.warning_amber_rounded, size: 20, color: AppColors.error),
                                SizedBox(width: 8),
                                Text('Out of Stock', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600, fontSize: 14)),
                              ],
                            ),
                          ),

                        const SizedBox(height: 18),

                        // Description
                        if (_productDescription.isNotEmpty) ...[
                          const Text('Description', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              _productDescription,
                              style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.6),
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // Backup Product Section
              SliverToBoxAdapter(child: _buildBackupProductSection()),

              // Related Products Section
              SliverToBoxAdapter(child: _buildRelatedProductsSection()),

              // Product Information Section
              SliverToBoxAdapter(child: _buildProductInfoSection()),

              // Cross-sells: You May Also Like
              if (_apiProduct != null)
                SliverToBoxAdapter(
                  child: ProductCarousel(
                    title: 'You May Also Like',
                    subtitle: 'Customers also bought these',
                    products: ref.watch(crossSellsProvider([_apiProduct!.itemCode])),
                    onAddToCart: (p) => ref.read(cartProvider.notifier).addItem(p),
                  ),
                ),

              // Upsells: Frequently Bought Together
              if (_apiProduct != null)
                SliverToBoxAdapter(
                  child: ProductCarousel(
                    title: 'Frequently Bought Together',
                    products: ref.watch(upSellsProvider([_apiProduct!.itemCode])),
                    onAddToCart: (p) => ref.read(cartProvider.notifier).addItem(p),
                  ),
                ),

              // Bottom spacing
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),

          // Fixed Bottom Add Button
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.of(context).padding.bottom),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, -4))],
              ),
              child: Row(
                children: [
                  // Quantity Controls
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _quantity > 1 ? () {
                              HapticFeedback.lightImpact();
                              setState(() => _quantity--);
                            } : null,
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Icon(Icons.remove, color: _quantity > 1 ? AppColors.primary : const Color(0xFFD1D5DB), size: 20),
                            ),
                          ),
                        ),
                        Container(
                          width: 36,
                          alignment: Alignment.center,
                          child: Text('$_quantity', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setState(() => _quantity++);
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: const Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(Icons.add, color: AppColors.primary, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Add to Basket Button
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isInStock ? () => _addToBasket() : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                        disabledBackgroundColor: Colors.grey[300],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.shopping_bag_outlined, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            _isInStock ? 'Add to Basket' : 'Out of Stock',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Expandable Cart FAB
          const ExpandableCartFAB(position: EdgeInsets.only(right: 16, bottom: 120)),
        ],
      ),
    );
  }

  Widget _buildFavoriteButton() {
    final favoritesState = ref.watch(favoritesProvider);
    final isFavorite = _apiProduct != null && favoritesState.items.any((item) => item.itemCode == _apiProduct!.itemCode);

    return IconButton(
      icon: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 12)],
        ),
        child: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          color: isFavorite ? AppColors.error : AppColors.textPrimary,
          size: 18,
        ),
      ),
      onPressed: () {
        HapticFeedback.lightImpact();
        if (_apiProduct != null) {
          if (isFavorite) {
            ref.read(favoritesProvider.notifier).removeItem(_apiProduct!.itemCode);
          } else {
            ref.read(favoritesProvider.notifier).addItem(_apiProduct!);
          }
        }
      },
    );
  }

  Widget _buildDeliveryBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.2)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_shipping_outlined, size: 16, color: Color(0xFF10B981)),
          SizedBox(width: 6),
          Text('Express', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF10B981))),
        ],
      ),
    );
  }

  Widget _buildPrice(double price) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '\$${price.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          if (_selectedUom != null) ...[
            const SizedBox(width: 8),
            Text('/ ${_selectedUom!.uomName}', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          ],
        ],
      ),
    );
  }

  Widget _buildUomSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: _availableUoms.map((uom) {
          final isSelected = _selectedUom?.uomEntry == uom.uomEntry;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() => _selectedUom = uom);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isSelected ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8)] : null,
                ),
                child: Column(
                  children: [
                    Text(
                      uom.uomName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '\$${uom.price.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isSelected ? AppColors.textPrimary : AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBackupProductSection() {
    if (_apiProduct == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: GestureDetector(
        onTap: () => _showBackupProductPicker(),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _selectedBackupProduct != null ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _selectedBackupProduct != null ? const Color(0xFF10B981).withValues(alpha: 0.5) : const Color(0xFFFCD34D).withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              if (_selectedBackupProduct != null) ...[
                // Show selected backup product
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: (_selectedBackupProduct!['image'] as String?)?.isNotEmpty == true
                      ? CachedNetworkImage(
                          imageUrl: _selectedBackupProduct!['image'] as String,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(
                            width: 44,
                            height: 44,
                            color: Colors.white,
                            child: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF10B981), size: 24),
                          ),
                        )
                      : Container(
                          width: 44,
                          height: 44,
                          color: Colors.white,
                          child: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF10B981), size: 24),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Backup Selected', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF059669))),
                      const SizedBox(height: 2),
                      Text(_selectedBackupProduct!['name'] as String? ?? 'Product', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF065F46)), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _selectedBackupProduct = null),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.8), shape: BoxShape.circle),
                    child: const Icon(Icons.close, color: Color(0xFF059669), size: 18),
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.swap_horiz_rounded, color: Color(0xFFF59E0B), size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Backup Product', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF92400E))),
                      SizedBox(height: 2),
                      Text('Tap to select an alternative', style: TextStyle(fontSize: 12, color: Color(0xFFB45309))),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFFB45309)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showBackupProductPicker() {
    if (_apiProduct == null) return;

    final categoryCode = _apiProduct!.itemsGroupCode;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 5,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3)),
            ),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Select Backup Product', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            ),
            Expanded(
              child: Consumer(
                builder: (context, ref, _) {
                  final productsAsync = ref.watch(productsByCategoryProvider(categoryCode));

                  return productsAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (_, __) => const Center(child: Text('Failed to load products')),
                    data: (products) {
                      final backupProducts = products.where((p) => p.itemCode != _apiProduct!.itemCode).toList();

                      if (backupProducts.isEmpty) {
                        return const Center(child: Text('No backup products available'));
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: backupProducts.length,
                        itemBuilder: (context, index) {
                          final product = backupProducts[index];
                          final isSelected = _selectedBackupProduct != null && _selectedBackupProduct!['itemCode'] == product.itemCode;

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedBackupProduct = {
                                  'itemCode': product.itemCode,
                                  'name': product.itemName,
                                  'image': product.image,
                                  'price': product.price,
                                  'product': product,
                                };
                              });
                              Navigator.pop(context);
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(14),
                                border: isSelected ? Border.all(color: AppColors.primary, width: 2) : null,
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: product.image.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: product.image,
                                            width: 56,
                                            height: 56,
                                            fit: BoxFit.cover,
                                            errorWidget: (_, __, ___) => Container(
                                              width: 56,
                                              height: 56,
                                              color: const Color(0xFFE5E7EB),
                                              child: const Icon(Icons.shopping_bag_outlined, color: AppColors.textTertiary),
                                            ),
                                          )
                                        : Container(
                                            width: 56,
                                            height: 56,
                                            color: const Color(0xFFE5E7EB),
                                            child: const Icon(Icons.shopping_bag_outlined, color: AppColors.textTertiary),
                                          ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(product.itemName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 4),
                                        Text('${product.currency} ${product.price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                                      child: const Icon(Icons.check, color: Colors.white, size: 16),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRelatedProductsSection() {
    if (_apiProduct == null) return const SizedBox.shrink();

    final categoryCode = _apiProduct!.itemsGroupCode;
    final relatedProductsAsync = ref.watch(productsByCategoryProvider(categoryCode));

    return relatedProductsAsync.when(
      loading: () => _buildRelatedProductsLoading(),
      error: (_, __) => const SizedBox.shrink(),
      data: (products) {
        // Filter out the current product and limit to 10 items
        final relatedProducts = products
            .where((p) => p.itemCode != _apiProduct!.itemCode)
            .take(10)
            .toList();

        if (relatedProducts.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Row(
                children: [
                  Container(width: 4, height: 18, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 10),
                  const Text('RELATED PRODUCTS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF6B7280), letterSpacing: 1)),
                ],
              ),
            ),
            SizedBox(
              height: 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const BouncingScrollPhysics(),
                itemCount: relatedProducts.length,
                itemBuilder: (context, index) {
                  final product = relatedProducts[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductDetailScreen(
                            product: {'product': product, 'name': product.itemName, 'image': product.image, 'price': product.price},
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: 150,
                      margin: const EdgeInsets.only(right: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 3))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                              ),
                              child: product.image.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                      child: CachedNetworkImage(
                                        imageUrl: product.image,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        placeholder: (_, __) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                        errorWidget: (_, __, ___) => const Center(child: Icon(Icons.shopping_bag_outlined, size: 40, color: AppColors.textTertiary)),
                                      ),
                                    )
                                  : const Center(child: Icon(Icons.shopping_bag_outlined, size: 40, color: AppColors.textTertiary)),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(product.itemName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Text('${product.currency} ${product.price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRelatedProductsLoading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: Row(
            children: [
              Container(width: 4, height: 18, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 10),
              const Text('RELATED PRODUCTS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF6B7280), letterSpacing: 1)),
            ],
          ),
        ),
        SizedBox(
          height: 200,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            itemBuilder: (context, index) {
              return Container(
                width: 150,
                margin: const EdgeInsets.only(right: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(width: 100, height: 14, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(4))),
                          const SizedBox(height: 6),
                          Container(width: 60, height: 14, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(4))),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductInfoSection() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 4, height: 18, decoration: BoxDecoration(color: const Color(0xFF8B5CF6), borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 10),
              const Text('PRODUCT DETAILS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF6B7280), letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 3))],
            ),
            child: Column(
              children: [
                _buildInfoRow(Icons.qr_code, 'SKU', _apiProduct?.itemCode ?? 'N/A'),
                _buildDivider(),
                _buildInfoRow(Icons.category_outlined, 'Category', 'General'),
                _buildDivider(),
                _buildInfoRow(Icons.inventory_2_outlined, 'Stock', _isInStock ? 'In Stock' : 'Out of Stock', color: _isInStock ? AppColors.success : AppColors.error),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppColors.textSecondary, size: 20),
          ),
          const SizedBox(width: 14),
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          const Spacer(),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color ?? AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 1, color: Colors.grey.withValues(alpha: 0.1)),
    );
  }

  void _addToBasket() {
    HapticFeedback.mediumImpact();
    if (_apiProduct != null) {
      // Add all items at once with the correct quantity
      // Cart FAB bounce animation provides visual feedback
      ref.read(cartProvider.notifier).addItem(_apiProduct!, quantity: _quantity, uom: _selectedUom);
    }
  }

  void _shareProduct() {
    Share.share('Check out $_productName on SnappyFresh! \$${_productPrice.toStringAsFixed(2)}');
  }

  void _showImageZoom() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: _productImage != null
                      ? CachedNetworkImage(imageUrl: _productImage!, fit: BoxFit.contain)
                      : const Icon(Icons.shopping_bag_outlined, size: 200, color: AppColors.textTertiary),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
