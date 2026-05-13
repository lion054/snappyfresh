import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/providers/providers.dart';

class ScheduledOrderDetailScreen extends ConsumerWidget {
  final int docEntry;

  const ScheduledOrderDetailScreen({super.key, required this.docEntry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(scheduledOrderDetailProvider(docEntry));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: orderAsync.when(
        loading: () => _buildLoading(),
        error: (error, _) => _buildError(context, ref, error),
        data: (order) => _OrderDetailBody(order: order),
      ),
    );
  }

  Widget _buildLoading() {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 130,
          pinned: true,
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: AppColors.primary,
          leading: const _BackButton(onWhite: false),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, __) => const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.md),
                child: _ShimmerBox(height: 80),
              ),
              childCount: 5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object error) {
    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          pinned: true,
          elevation: 0,
          backgroundColor: AppColors.primary,
          leading: _BackButton(onWhite: false),
          title: Text(
            'Order Detail',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SliverFillRemaining(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Text(
                    'Failed to load order',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  ElevatedButton.icon(
                    onPressed: () =>
                        ref.invalidate(scheduledOrderDetailProvider(docEntry)),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md)),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Main body — built once data is available
// ---------------------------------------------------------------------------

class _OrderDetailBody extends StatelessWidget {
  final ScheduledOrder order;

  const _OrderDetailBody({required this.order});

  Color get _statusColor {
    switch (order.status) {
      case 'Ordered':
        return const Color(0xFF3B82F6);
      case 'Invoiced':
        return const Color(0xFFF97316);
      case 'InvoicedAndPaid':
      case 'OrderedAndPaid':
        return AppColors.primary;
      default:
        return AppColors.textTertiary;
    }
  }

  String get _statusLabel {
    switch (order.status) {
      case 'Ordered':
        return 'Ordered';
      case 'Invoiced':
        return 'Invoiced';
      case 'InvoicedAndPaid':
        return 'Paid';
      case 'OrderedAndPaid':
        return 'Paid';
      default:
        return order.status;
    }
  }

  String get _paymentLabel {
    switch (order.paymentStatus) {
      case 'Paid':
        return 'Paid';
      case 'Partial':
        return 'Partial';
      case 'Pending':
        return 'Pending';
      default:
        return order.paymentStatus;
    }
  }

  Color get _paymentColor {
    switch (order.paymentStatus) {
      case 'Paid':
        return AppColors.primary;
      case 'Partial':
        return const Color(0xFFF59E0B);
      case 'Pending':
        return const Color(0xFF3B82F6);
      default:
        return AppColors.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── SliverAppBar ────────────────────────────────────────────────────
        SliverAppBar(
          expandedHeight: 130,
          pinned: true,
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: statusColor,
          leading: const _BackButton(onWhite: false),
          title: Text(
            'Order #${order.docNum}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    statusColor,
                    Color.lerp(statusColor, Colors.black, 0.25) ?? statusColor,
                  ],
                ),
              ),
            ),
          ),
        ),

        // ── Content ─────────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Section 0: Hero card
                _AnimatedSection(
                  index: 0,
                  child: _HeroCard(order: order, statusColor: statusColor, statusLabel: _statusLabel),
                ),
                const SizedBox(height: AppSpacing.md),

                // Section 1: Stats row
                _AnimatedSection(
                  index: 1,
                  child: _StatsRow(
                    order: order,
                    statusLabel: _statusLabel,
                    statusColor: statusColor,
                    paymentLabel: _paymentLabel,
                    paymentColor: _paymentColor,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Section 2: Items header
                _AnimatedSection(
                  index: 2,
                  child: Row(
                    children: [
                      const Text(
                        'ORDER ITEMS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius:
                              BorderRadius.circular(AppRadius.round),
                        ),
                        child: Text(
                          '${order.itemCount} items',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Section 3: Items list
                _AnimatedSection(
                  index: 3,
                  child: _ItemsCard(order: order),
                ),
                const SizedBox(height: AppSpacing.md),

                // Section 4: Total breakdown
                _AnimatedSection(
                  index: 4,
                  child: _TotalBreakdownCard(order: order),
                ),

                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Hero card
// ---------------------------------------------------------------------------

class _HeroCard extends StatelessWidget {
  final ScheduledOrder order;
  final Color statusColor;
  final String statusLabel;

  const _HeroCard({
    required this.order,
    required this.statusColor,
    required this.statusLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            statusColor,
            Color.lerp(statusColor, Colors.black, 0.2) ?? statusColor,
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppColors.coloredShadow(statusColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${order.docNum}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order.cardName,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Status badge pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.round),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          if (order.deliveryDate != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 15,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('EEE, MMM d yyyy').format(order.deliveryDate!),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4-stat chips row
// ---------------------------------------------------------------------------

class _StatsRow extends StatelessWidget {
  final ScheduledOrder order;
  final String statusLabel;
  final Color statusColor;
  final String paymentLabel;
  final Color paymentColor;

  const _StatsRow({
    required this.order,
    required this.statusLabel,
    required this.statusColor,
    required this.paymentLabel,
    required this.paymentColor,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFmt = NumberFormat.currency(
      symbol: '${order.currency} ',
      decimalDigits: 2,
    );

    return Row(
      children: [
        Expanded(
          child: _StatChip(
            icon: Icons.receipt_long_rounded,
            iconColor: statusColor,
            label: 'Status',
            value: statusLabel,
            valueColor: statusColor,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatChip(
            icon: Icons.payment_rounded,
            iconColor: paymentColor,
            label: 'Payment',
            value: paymentLabel,
            valueColor: paymentColor,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatChip(
            icon: Icons.shopping_basket_outlined,
            iconColor: AppColors.primary,
            label: 'Items',
            value: '${order.itemCount}',
            valueColor: AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatChip(
            icon: Icons.attach_money_rounded,
            iconColor: AppColors.primary,
            label: 'Total',
            value: currencyFmt.format(order.total),
            valueColor: AppColors.primary,
            valueFontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;
  final double valueFontSize;

  const _StatChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
    this.valueFontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppColors.cardShadow,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textTertiary,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: valueFontSize,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Items card
// ---------------------------------------------------------------------------

class _ItemsCard extends StatelessWidget {
  final ScheduledOrder order;

  const _ItemsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppColors.cardShadow,
        border: Border.all(color: AppColors.border),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: order.lines.length,
        itemBuilder: (context, index) {
          final line = order.lines[index];
          final isLast = index == order.lines.length - 1;
          return _OrderLineRow(
            line: line,
            currency: order.currency,
            isLast: isLast,
          );
        },
      ),
    );
  }
}

class _OrderLineRow extends StatelessWidget {
  final ScheduledOrderLine line;
  final String currency;
  final bool isLast;

  const _OrderLineRow({
    required this.line,
    required this.currency,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final qty = line.quantity % 1 == 0
        ? line.quantity.toInt().toString()
        : line.quantity.toStringAsFixed(2);

    return Container(
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
                bottom: BorderSide(color: AppColors.border, width: 1),
              ),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quantity badge
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Center(
              child: Text(
                '$qty×',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Description + code
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.itemDescription,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  line.itemCode,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$currency ${line.price.toStringAsFixed(2)} each',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          // Line total
          Text(
            '$currency ${line.lineTotal.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Total breakdown card
// ---------------------------------------------------------------------------

class _TotalBreakdownCard extends StatelessWidget {
  final ScheduledOrder order;

  const _TotalBreakdownCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final subtotal =
        order.lines.fold(0.0, (sum, line) => sum + line.lineTotal);
    final currency = order.currency;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppColors.cardShadow,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ORDER SUMMARY',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SummaryRow(
            label: 'Subtotal',
            value: '$currency ${subtotal.toStringAsFixed(2)}',
          ),
          if (order.amountPaid > 0 && !order.isPaid) ...[
            const SizedBox(height: AppSpacing.md),
            _SummaryRow(
              label: 'Amount Paid',
              value: '$currency ${order.amountPaid.toStringAsFixed(2)}',
              valueColor: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.md),
            _SummaryRow(
              label: 'Balance Due',
              value:
                  '$currency ${(order.total - order.amountPaid).toStringAsFixed(2)}',
              valueColor: AppColors.error,
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(
              height: 1,
              color: AppColors.border,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '$currency ${order.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          if (order.isPaid) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_rounded,
                      size: 16, color: AppColors.primary),
                  SizedBox(width: 6),
                  Text(
                    'Fully Paid',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Staggered entrance animation wrapper
// ---------------------------------------------------------------------------

class _AnimatedSection extends StatelessWidget {
  final int index;
  final Widget child;

  const _AnimatedSection({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + (index * 50)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1.0 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// Back button helper
// ---------------------------------------------------------------------------

class _BackButton extends StatelessWidget {
  final bool onWhite;

  const _BackButton({required this.onWhite});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        Icons.arrow_back_ios_new_rounded,
        size: 20,
        color: onWhite ? AppColors.textPrimary : Colors.white,
      ),
      onPressed: () => Navigator.of(context).pop(),
    );
  }
}

// ---------------------------------------------------------------------------
// Shimmer placeholder
// ---------------------------------------------------------------------------

class _ShimmerBox extends StatefulWidget {
  final double height;

  const _ShimmerBox({required this.height});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        return Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: Color.lerp(
              AppColors.surfaceVariant,
              AppColors.border,
              _animation.value,
            ),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
        );
      },
    );
  }
}
