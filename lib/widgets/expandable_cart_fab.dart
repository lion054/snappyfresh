import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:snappyfresh/app_navigator.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/screens/login_screen.dart';
import 'package:snappyfresh/screens/checkout_screen.dart';
import 'package:snappyfresh/providers/providers.dart';

class ExpandableCartFAB extends ConsumerStatefulWidget {
  final bool showOnEmptyCart;
  final EdgeInsets position;

  const ExpandableCartFAB({
    super.key,
    this.showOnEmptyCart = false,
    this.position = const EdgeInsets.only(right: 16, bottom: 16),
  });

  @override
  ConsumerState<ExpandableCartFAB> createState() => _ExpandableCartFABState();
}

class _ExpandableCartFABState extends ConsumerState<ExpandableCartFAB>
    with TickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _expandController;
  late AnimationController _bounceController;

  late Animation<double> _expandAnimation;
  late Animation<double> _fabScaleAnimation;
  late Animation<double> _backdropAnimation;
  late Animation<double> _contentOpacity;
  late Animation<double> _bounceAnimation;

  final TextEditingController _promoController = TextEditingController();
  String? _appliedPromoCode;
  DateTime? _lastEventTime;

  static const _primaryColor = Color(0xFF2E7D32);

  @override
  void initState() {
    super.initState();

    _expandController = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );

    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _bounceAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.18), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.18, end: 0.97), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.97, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _bounceController, curve: Curves.easeOut));

    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _fabScaleAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _expandController,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
      ),
    );

    _backdropAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _expandController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _contentOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _expandController,
        curve: const Interval(0.25, 1.0, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void dispose() {
    _expandController.dispose();
    _bounceController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  void _toggleExpand() {
    HapticFeedback.mediumImpact();
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _expandController.forward();
      } else {
        _expandController.reverse();
      }
    });
  }

  void _collapse() {
    if (_isExpanded) {
      setState(() {
        _isExpanded = false;
        _expandController.reverse();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);
    final screenSize = MediaQuery.of(context).size;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    final cartEvent = ref.watch(cartUpdateEventProvider);
    if (cartEvent != null && cartEvent.timestamp != _lastEventTime && !_isExpanded) {
      _lastEventTime = cartEvent.timestamp;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _bounceController.forward(from: 0);
          HapticFeedback.lightImpact();
        }
      });
    }

    if (cartState.isEmpty && !widget.showOnEmptyCart) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        if (_isExpanded)
          AnimatedBuilder(
            animation: _backdropAnimation,
            builder: (context, child) => GestureDetector(
              onTap: _collapse,
              child: Container(
                color: Colors.black.withValues(alpha: 0.5 * _backdropAnimation.value),
                width: screenSize.width,
                height: screenSize.height,
              ),
            ),
          ),

        // Expanded panel
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedBuilder(
            animation: _expandAnimation,
            builder: (context, child) {
              final panelHeight = screenSize.height * 0.82;
              return Transform.translate(
                offset: Offset(0, panelHeight * (1 - _expandAnimation.value)),
                child: Opacity(
                  opacity: _contentOpacity.value,
                  child: _buildPanel(cartState, panelHeight, bottomPadding),
                ),
              );
            },
          ),
        ),

        // FAB button
        Positioned(
          right: widget.position.right,
          bottom: widget.position.bottom + bottomPadding,
          child: AnimatedBuilder(
            animation: Listenable.merge([_fabScaleAnimation, _bounceAnimation]),
            builder: (context, child) => Transform.scale(
              scale: _fabScaleAnimation.value * _bounceAnimation.value,
              child: _buildFAB(cartState),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFAB(CartState cartState) {
    return GestureDetector(
      onTap: cartState.isNotEmpty ? _toggleExpand : null,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: _primaryColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: _primaryColor.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Center(
              child: Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 24),
            ),
            if (cartState.itemCount > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    cartState.itemCount > 99 ? '99+' : '${cartState.itemCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPanel(CartState cartState, double panelHeight, double bottomPadding) {
    return Container(
      height: panelHeight,
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // Handle + header
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0), width: 1)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Your Cart',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${cartState.itemCount} item${cartState.itemCount != 1 ? 's' : ''} · \$${cartState.total.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _collapse,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.close, color: AppColors.textSecondary, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Scrollable content
          Expanded(
            child: cartState.isEmpty
                ? _buildEmptyCart()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      // Items
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFF0F0F0)),
                        ),
                        child: Column(
                          children: cartState.items.asMap().entries.map((entry) {
                            final item = entry.value;
                            final isLast = entry.key == cartState.items.length - 1;
                            return Column(
                              children: [
                                _buildCartItem(item),
                                if (!isLast)
                                  const Divider(height: 1, indent: 64, endIndent: 12, color: Color(0xFFF0F0F0)),
                              ],
                            );
                          }).toList(),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Promo
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFF0F0F0)),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            const Icon(Icons.local_offer_outlined, size: 16, color: AppColors.textTertiary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _promoController,
                                style: const TextStyle(fontSize: 13),
                                decoration: InputDecoration(
                                  hintText: _appliedPromoCode ?? 'Promo code',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: _appliedPromoCode != null ? _primaryColor : AppColors.textTertiary,
                                    fontWeight: _appliedPromoCode != null ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                  isDense: true,
                                ),
                                enabled: _appliedPromoCode == null,
                              ),
                            ),
                            TextButton(
                              onPressed: _applyPromoCode,
                              style: TextButton.styleFrom(
                                foregroundColor: _appliedPromoCode != null ? AppColors.error : _primaryColor,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                _appliedPromoCode != null ? 'Remove' : 'Apply',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Summary
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFF0F0F0)),
                        ),
                        child: _buildPriceSummary(cartState),
                      ),

                      const SizedBox(height: 10),
                    ],
                  ),
          ),

          // Checkout button
          if (cartState.isNotEmpty)
            Container(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + bottomPadding),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF0F0F0), width: 1)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _handleCheckout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Checkout',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '\$${cartState.total.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCartItem(CartItem item) {
    return Dismissible(
      key: Key(item.itemCode),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _removeItem(item),
      background: Container(
        color: const Color(0xFFFEF2F2),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Color(0xFFEF4444), size: 20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            // Image
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: item.image != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: item.image!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => const Center(child: CircularProgressIndicator(strokeWidth: 1.5)),
                        errorWidget: (_, __, ___) => const Icon(Icons.shopping_bag, color: _primaryColor, size: 22),
                      ),
                    )
                  : const Icon(Icons.shopping_bag, color: _primaryColor, size: 22),
            ),
            const SizedBox(width: 10),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.itemName,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '\$${item.unitPrice.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _primaryColor),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Quantity controls
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildQtyBtn(
                    icon: item.quantity == 1 ? Icons.delete_outline : Icons.remove,
                    color: item.quantity == 1 ? AppColors.error : AppColors.textSecondary,
                    onTap: () => _updateQuantity(item, -1),
                  ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 28),
                    alignment: Alignment.center,
                    child: Text(
                      '${item.quantity}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                  ),
                  _buildQtyBtn(
                    icon: Icons.add,
                    color: _primaryColor,
                    onTap: () => _updateQuantity(item, 1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQtyBtn({required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.shopping_bag_outlined, size: 40, color: _primaryColor),
            ),
            const SizedBox(height: 20),
            const Text('Cart is empty', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            const Text('Add items to get started', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _collapse,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              child: const Text('Browse Products', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceSummary(CartState cartState) {
    final discount = _appliedPromoCode != null ? 5.0 : 0.0;
    final total = cartState.total - discount;

    return Column(
      children: [
        _buildPriceRow('Subtotal', '\$${cartState.subtotal.toStringAsFixed(2)}'),
        const SizedBox(height: 8),
        _buildPriceRow('Delivery', '\$${cartState.deliveryFee.toStringAsFixed(2)}'),
        if (_appliedPromoCode != null) ...[
          const SizedBox(height: 8),
          _buildPriceRow('Discount', '-\$${discount.toStringAsFixed(2)}', isDiscount: true),
        ],
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Divider(height: 1, color: Color(0xFFF0F0F0)),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Total', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            Text('\$${total.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _primaryColor)),
          ],
        ),
      ],
    );
  }

  Widget _buildPriceRow(String label, String value, {bool isDiscount = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        Text(value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDiscount ? _primaryColor : AppColors.textPrimary,
            )),
      ],
    );
  }

  void _updateQuantity(CartItem item, int delta) {
    final newQuantity = item.quantity + delta;
    if (newQuantity <= 0) {
      ref.read(cartProvider.notifier).removeItem(item.itemCode);
      _showSnackBar('${item.itemName} removed');
    } else {
      ref.read(cartProvider.notifier).updateQuantity(item.itemCode, newQuantity);
    }
  }

  void _removeItem(CartItem item) {
    ref.read(cartProvider.notifier).removeItem(item.itemCode);
    _showSnackBar('${item.itemName} removed');
  }

  void _applyPromoCode() {
    if (_appliedPromoCode != null) {
      setState(() {
        _appliedPromoCode = null;
        _promoController.clear();
      });
      _showSnackBar('Promo code removed');
    } else {
      final code = _promoController.text.trim().toUpperCase();
      if (code.isEmpty) {
        _showSnackBar('Please enter a promo code', isError: true);
        return;
      }
      const validCodes = ['FRESH10', 'SAVE20', 'WELCOME'];
      if (validCodes.contains(code)) {
        setState(() {
          _appliedPromoCode = code;
          _promoController.clear();
        });
        HapticFeedback.mediumImpact();
        _showSnackBar('Promo code "$code" applied!');
      } else {
        _showSnackBar('Invalid promo code', isError: true);
      }
    }
  }

  void _handleCheckout() {
    final authState = ref.read(authProvider);
    if (authState.isGuest) {
      _showLoginPrompt();
    } else {
      _collapse();
      AppNavigator.push(context, const CheckoutScreen());
    }
  }

  void _showLoginPrompt() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: const Color(0xFFD1D5DB), borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            const Icon(Icons.lock_outline, size: 36, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            const Text('Sign In Required',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            const Text('Please sign in to complete your order',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _collapse();
                  AppNavigator.push(context, const LoginScreen());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: const Text('Sign In', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Continue Shopping',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : _primaryColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(milliseconds: 2000),
      ),
    );
  }
}
