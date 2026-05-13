import 'package:flutter/material.dart';
import 'package:snappyfresh/app_theme.dart';

/// A reusable empty state widget with customizable illustration, title, and action.
class EmptyState extends StatelessWidget {
  final EmptyStateType type;
  final String? title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? customIcon;

  const EmptyState({
    super.key,
    required this.type,
    this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.customIcon,
  });

  @override
  Widget build(BuildContext context) {
    final config = _getConfig();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustrated icon
            _buildIllustration(config),
            const SizedBox(height: 28),

            // Title
            Text(
              title ?? config.defaultTitle,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),

            // Subtitle
            Text(
              subtitle ?? config.defaultSubtitle,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),

            // Action button
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: config.color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                icon: Icon(config.actionIcon, size: 20),
                label: Text(
                  actionLabel!,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIllustration(_EmptyStateConfig config) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Background circles for depth
        Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            color: config.color.withValues(alpha: 0.05),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            color: config.color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
        ),
        // Main icon container
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: config.color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: customIcon ??
              Icon(
                config.icon,
                size: 48,
                color: config.color,
              ),
        ),
        // Decorative elements
        if (type == EmptyStateType.cart) ...[
          Positioned(
            top: 10,
            right: 20,
            child: _buildSparkle(config.color, 8),
          ),
          Positioned(
            bottom: 20,
            left: 15,
            child: _buildSparkle(config.color, 6),
          ),
        ],
        if (type == EmptyStateType.search) ...[
          Positioned(
            top: 15,
            left: 25,
            child: Icon(
              Icons.search,
              size: 16,
              color: config.color.withValues(alpha: 0.4),
            ),
          ),
        ],
        if (type == EmptyStateType.orders) ...[
          Positioned(
            top: 20,
            right: 25,
            child: Icon(
              Icons.local_shipping_outlined,
              size: 18,
              color: config.color.withValues(alpha: 0.4),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSparkle(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.6),
        shape: BoxShape.circle,
      ),
    );
  }

  _EmptyStateConfig _getConfig() {
    switch (type) {
      case EmptyStateType.cart:
        return const _EmptyStateConfig(
          icon: Icons.shopping_cart_outlined,
          color: AppColors.primary,
          defaultTitle: 'Your cart is empty',
          defaultSubtitle: 'Looks like you haven\'t added any items yet.\nStart shopping to fill your cart!',
          actionIcon: Icons.shopping_bag_outlined,
        );
      case EmptyStateType.search:
        return const _EmptyStateConfig(
          icon: Icons.search_off_rounded,
          color: Color(0xFF8B5CF6),
          defaultTitle: 'No results found',
          defaultSubtitle: 'We couldn\'t find what you\'re looking for.\nTry a different search term.',
          actionIcon: Icons.refresh,
        );
      case EmptyStateType.orders:
        return const _EmptyStateConfig(
          icon: Icons.receipt_long_outlined,
          color: Color(0xFF3B82F6),
          defaultTitle: 'No orders yet',
          defaultSubtitle: 'Your order history will appear here\nonce you make your first purchase.',
          actionIcon: Icons.shopping_bag_outlined,
        );
      case EmptyStateType.favorites:
        return const _EmptyStateConfig(
          icon: Icons.favorite_border_rounded,
          color: Color(0xFFEC4899),
          defaultTitle: 'No favorites yet',
          defaultSubtitle: 'Start adding products to your favorites\nto see them here.',
          actionIcon: Icons.explore_outlined,
        );
      case EmptyStateType.notifications:
        return const _EmptyStateConfig(
          icon: Icons.notifications_none_rounded,
          color: Color(0xFFF59E0B),
          defaultTitle: 'No notifications',
          defaultSubtitle: 'You\'re all caught up!\nNew notifications will appear here.',
          actionIcon: Icons.refresh,
        );
      case EmptyStateType.addresses:
        return const _EmptyStateConfig(
          icon: Icons.location_off_outlined,
          color: Color(0xFF10B981),
          defaultTitle: 'No addresses saved',
          defaultSubtitle: 'Add a delivery address to\nspeed up your checkout.',
          actionIcon: Icons.add_location_alt_outlined,
        );
      case EmptyStateType.generic:
        return const _EmptyStateConfig(
          icon: Icons.inbox_outlined,
          color: AppColors.textSecondary,
          defaultTitle: 'Nothing here',
          defaultSubtitle: 'There\'s nothing to show at the moment.',
          actionIcon: Icons.refresh,
        );
    }
  }
}

/// Types of empty states available
enum EmptyStateType {
  cart,
  search,
  orders,
  favorites,
  notifications,
  addresses,
  generic,
}

class _EmptyStateConfig {
  final IconData icon;
  final Color color;
  final String defaultTitle;
  final String defaultSubtitle;
  final IconData actionIcon;

  const _EmptyStateConfig({
    required this.icon,
    required this.color,
    required this.defaultTitle,
    required this.defaultSubtitle,
    required this.actionIcon,
  });
}
