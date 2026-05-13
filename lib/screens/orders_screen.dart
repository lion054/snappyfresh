import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../providers/providers.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _animController;
  double _scrollOffset = 0;

  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Processing', 'Shipped', 'Delivered'];
  final int _currentPage = 1;

  double get _expandedContentOpacity {
    if (_scrollOffset < 0) return 1.0;
    if (_scrollOffset > 50) return 0.0;
    return 1.0 - (_scrollOffset / 50);
  }

  double get _collapsedTitleOpacity {
    if (_scrollOffset < 30) return 0.0;
    if (_scrollOffset > 70) return 1.0;
    return (_scrollOffset - 30) / 40;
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
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (authState.isGuest) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            _buildSliverAppBar(0),
            SliverFillRemaining(child: _buildLoginPrompt()),
          ],
        ),
      );
    }

    final invoicesParams = InvoicesParams(pageNumber: _currentPage);
    final invoicesAsync = ref.watch(invoicesProvider(invoicesParams));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: invoicesAsync.when(
        loading: () => _buildLoadingState(),
        error: (error, _) => _buildErrorState(error.toString()),
        data: (response) => _buildOrdersList(response),
      ),
    );
  }

  Widget _buildSliverAppBar(int orderCount) {
    return SliverAppBar(
      expandedHeight: 96,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleSpacing: 0,
      leading: _buildBackButton(),
      title: AnimatedOpacity(
        opacity: _collapsedTitleOpacity,
        duration: const Duration(milliseconds: 150),
        child: const Text(
          'Track Orders',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      actions: [
        AnimatedOpacity(
          opacity: _collapsedTitleOpacity,
          duration: const Duration(milliseconds: 150),
          child: Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$orderCount',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: Colors.white,
          child: SafeArea(
            child: Opacity(
              opacity: _expandedContentOpacity.clamp(0.0, 1.0),
              child: FadeTransition(
                opacity: _animController,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(60, 8, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Track Orders',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.local_shipping_rounded, size: 16, color: Color(0xFF3B82F6)),
                                SizedBox(width: 6),
                                Text(
                                  'Live',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF3B82F6),
                                  ),
                                ),
                              ],
                            ),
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
    );
  }

  Widget _buildBackButton() {
    return IconButton(
      icon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.arrow_back_ios_new, size: 18, color: AppColors.textPrimary),
      ),
      onPressed: () => Navigator.pop(context),
    );
  }

  Widget _buildLoginPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_shipping_outlined,
                size: 56,
                color: Color(0xFF3B82F6),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Sign In to Track Orders',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Please sign in to view and\ntrack your orders.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildSliverAppBar(0),
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => _buildLoadingCard(),
              childCount: 4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 16, width: 100, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(6))),
                    const SizedBox(height: 8),
                    Container(height: 12, width: 80, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(6))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 8, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(4))),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildSliverAppBar(0),
        SliverFillRemaining(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.error_outline, size: 48, color: AppColors.error),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Failed to load orders',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(error, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                  const SizedBox(height: 28),
                  ElevatedButton.icon(
                    onPressed: () => ref.invalidate(invoicesProvider(InvoicesParams(pageNumber: _currentPage))),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

  Widget _buildOrdersList(InvoicesResponse response) {
    final sortedInvoices = List<InvoiceSummary>.from(response.invoices)
      ..sort((a, b) => b.docDate.compareTo(a.docDate));

    final filteredOrders = _selectedFilter == 'All'
        ? sortedInvoices
        : sortedInvoices.where((o) => _getOrderStatus(o) == _selectedFilter).toList();

    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildSliverAppBar(response.invoices.length),

        // Minimalistic filter chips
        SliverToBoxAdapter(
          child: Container(
            height: 44,
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = _selectedFilter == filter;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _selectedFilter = filter);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        filter,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected ? AppColors.primary : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // Orders list
        if (filteredOrders.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text(
                    'No orders found',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 400 + (index * 50)),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                      return Transform.translate(
                        offset: Offset(30 * (1 - value), 0),
                        child: Opacity(opacity: value, child: child),
                      );
                    },
                    child: _buildOrderCard(filteredOrders[index]),
                  );
                },
                childCount: filteredOrders.length,
              ),
            ),
          ),
      ],
    );
  }

  String _getOrderStatus(InvoiceSummary invoice) {
    if (invoice.isPaid) return 'Delivered';
    final daysSinceOrder = DateTime.now().difference(invoice.docDate).inDays;
    if (daysSinceOrder > 3) return 'Shipped';
    return 'Processing';
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Processing':
        return const Color(0xFFF59E0B);
      case 'Shipped':
        return const Color(0xFF3B82F6);
      case 'Delivered':
        return const Color(0xFF10B981);
      default:
        return AppColors.textSecondary;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'Processing':
        return Icons.hourglass_empty_rounded;
      case 'Shipped':
        return Icons.local_shipping_rounded;
      case 'Delivered':
        return Icons.check_circle_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  double _getProgressValue(String status) {
    switch (status) {
      case 'Processing':
        return 0.33;
      case 'Shipped':
        return 0.66;
      case 'Delivered':
        return 1.0;
      default:
        return 0.0;
    }
  }

  Widget _buildOrderCard(InvoiceSummary invoice) {
    final status = _getOrderStatus(invoice);
    final statusColor = _getStatusColor(status);
    final statusIcon = _getStatusIcon(status);
    final progressValue = _getProgressValue(status);

    final formattedDate = DateFormat('MMM d, yyyy').format(invoice.docDate);

    return GestureDetector(
      onTap: () => _showOrderDetails(invoice),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(statusIcon, color: statusColor, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order #${invoice.docNum}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formattedDate,
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${invoice.docCurrency} ${invoice.docTotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progressValue,
                  backgroundColor: const Color(0xFFE5E7EB),
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildProgressLabel('Processing', progressValue >= 0.33),
                  _buildProgressLabel('Shipped', progressValue >= 0.66),
                  _buildProgressLabel('Delivered', progressValue >= 1.0),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressLabel(String label, bool isActive) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
        color: isActive ? AppColors.textPrimary : AppColors.textTertiary,
      ),
    );
  }

  void _showOrderDetails(InvoiceSummary invoice) {
    ref.read(invoiceDetailProvider(invoice.docEntry).future).then((detail) {
      if (!mounted) return;
      _showOrderBottomSheet(invoice, detail);
    }).catchError((e) {
      if (!mounted) return;
      _showOrderBottomSheet(invoice, null);
    });
  }

  void _showOrderBottomSheet(InvoiceSummary invoice, InvoiceDetail? detail) {
    final status = _getOrderStatus(invoice);
    final statusColor = _getStatusColor(status);
    final lines = detail?.documentLines ?? [];
    final progressValue = _getProgressValue(status);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.9,
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 5,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3)),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Header with gradient background
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [statusColor, statusColor.withValues(alpha: 0.8)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: statusColor.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8)),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14)),
                              child: Icon(_getStatusIcon(status), color: Colors.white, size: 26),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Order #${invoice.docNum}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5)),
                                  const SizedBox(height: 4),
                                  Text(DateFormat('MMM d, yyyy').format(invoice.docDate), style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.9))),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                              child: Text(status, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: statusColor)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Total amount display
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Order Total', style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.9))),
                                  const SizedBox(height: 4),
                                  Text('${invoice.docCurrency} ${invoice.docTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                                ],
                              ),
                              Icon(_getStatusIcon(status), color: Colors.white.withValues(alpha: 0.9), size: 40),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Order Tracking Timeline
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('DELIVERY STATUS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF6B7280), letterSpacing: 1)),
                        const SizedBox(height: 16),
                        _buildOrderTrackingTimeline(invoice, status, progressValue),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),

                  // Order Items
                  if (lines.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('ITEMS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF6B7280), letterSpacing: 1)),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                child: Text('${lines.length} items', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 2))]),
                            child: Column(
                              children: lines.asMap().entries.map((entry) {
                                final index = entry.key;
                                final line = entry.value;
                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(border: index < lines.length - 1 ? const Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1)) : null),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary.withValues(alpha: 0.1), AppColors.primary.withValues(alpha: 0.05)]), borderRadius: BorderRadius.circular(12)),
                                        child: Center(child: Text('${line.quantity.toInt()}×', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary))),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(line.itemDescription, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
                                            const SizedBox(height: 3),
                                            Text('${invoice.docCurrency} ${line.unitPrice.toStringAsFixed(2)} each', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text('${invoice.docCurrency} ${line.lineTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Order Summary
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 2))],
                      ),
                      child: Column(
                        children: [
                          _buildSummaryRow('Subtotal', '${invoice.docCurrency} ${(detail?.docTotal ?? invoice.docTotal - (detail?.vatSum ?? 0)).toStringAsFixed(2)}'),
                          if (detail != null) ...[
                            const SizedBox(height: 12),
                            _buildSummaryRow('VAT', '${invoice.docCurrency} ${detail.vatSum.toStringAsFixed(2)}'),
                            if (detail.deliveryFee > 0) ...[
                              const SizedBox(height: 12),
                              _buildSummaryRow('Delivery', '${invoice.docCurrency} ${detail.deliveryFee.toStringAsFixed(2)}'),
                            ],
                          ],
                          const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider(height: 1, color: Color(0xFFE5E7EB))),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                              Text('${invoice.docCurrency} ${invoice.docTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Action buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('Close', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          ),
                        ),
                        if (lines.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              onPressed: () => _reorderItems(context, ref, lines),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                elevation: 0,
                              ),
                              icon: const Icon(Icons.replay_rounded, size: 18),
                              label: const Text('Reorder Items', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderTrackingTimeline(InvoiceSummary invoice, String status, double progressValue) {
    final steps = [
      {'title': 'Order Placed', 'subtitle': DateFormat('MMM d, yyyy').format(invoice.docDate), 'completed': true, 'icon': Icons.shopping_bag_outlined},
      {'title': 'Processing', 'subtitle': progressValue >= 0.33 ? 'Confirmed' : 'Pending', 'completed': progressValue >= 0.33, 'icon': Icons.inventory_2_outlined},
      {'title': 'Shipped', 'subtitle': progressValue >= 0.66 ? 'In Transit' : 'Pending', 'completed': progressValue >= 0.66, 'icon': Icons.local_shipping_outlined},
      {'title': 'Delivered', 'subtitle': progressValue >= 1.0 ? 'Completed' : 'Pending', 'completed': progressValue >= 1.0, 'icon': Icons.check_circle_outline},
    ];

    return Column(
      children: steps.asMap().entries.map((entry) {
        final index = entry.key;
        final step = entry.value;
        final isCompleted = step['completed'] as bool;
        final isLast = index == steps.length - 1;
        final isCurrent = isCompleted && (isLast || !(steps[index + 1]['completed'] as bool));

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isCompleted ? (isCurrent ? AppColors.primary : const Color(0xFF10B981)) : Colors.white,
                    border: Border.all(color: isCompleted ? (isCurrent ? AppColors.primary : const Color(0xFF10B981)) : const Color(0xFFD1D5DB), width: 2),
                    shape: BoxShape.circle,
                    boxShadow: isCurrent ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 2))] : null,
                  ),
                  child: Icon(step['icon'] as IconData, color: isCompleted ? Colors.white : const Color(0xFFD1D5DB), size: 16),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: isCompleted
                          ? const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF10B981)])
                          : const LinearGradient(colors: [Color(0xFFE5E7EB), Color(0xFFE5E7EB)]),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(step['title'] as String, style: TextStyle(fontSize: 15, fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600, color: isCompleted ? AppColors.textPrimary : AppColors.textSecondary)),
                    const SizedBox(height: 2),
                    Text(step['subtitle'] as String, style: TextStyle(fontSize: 13, color: isCompleted ? (isCurrent ? AppColors.primary : AppColors.textSecondary) : const Color(0xFF9CA3AF))),
                  ],
                ),
              ),
            ),
            if (isCurrent)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: const Text('Current', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
              ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      ],
    );
  }

  void _reorderItems(BuildContext context, WidgetRef ref, List<InvoiceLine> lines) async {
    int addedCount = 0;
    int failedCount = 0;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            SizedBox(width: 12),
            Text('Adding items to cart...'),
          ],
        ),
        duration: Duration(seconds: 10),
      ),
    );

    for (final line in lines) {
      try {
        final product = await ref.read(productProvider(line.itemCode).future);
        if (product != null) {
          ref.read(cartProvider.notifier).addItem(product, quantity: line.quantity.toInt());
          addedCount++;
        } else {
          failedCount++;
        }
      } catch (_) {
        failedCount++;
      }
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (addedCount > 0) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text('$addedCount item${addedCount > 1 ? 's' : ''} added to cart${failedCount > 0 ? ' ($failedCount unavailable)' : ''}'),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not add items - products may be unavailable'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }
}
