import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../app_navigator.dart';
import '../app_theme.dart';
import '../providers/providers.dart';
import 'fund_wallet_screen.dart';
import 'statements_screen.dart';

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _animController;
  double _scrollOffset = 0;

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
    _animController = AnimationController(duration: const Duration(milliseconds: 600), vsync: this)..forward();
    _scrollController.addListener(() => setState(() => _scrollOffset = _scrollController.offset));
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
          slivers: [_buildSliverAppBar(null), SliverFillRemaining(child: _buildLoginPrompt())],
        ),
      );
    }

    final walletAsync = ref.watch(walletBalanceProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverAppBar(walletAsync),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: walletAsync.when(
                loading: () => _buildWalletCard(isLoading: true),
                error: (_, __) => _buildWalletCard(balance: 0.0, currency: 'USD'),
                data: (wallet) => _buildWalletCard(balance: wallet?.balance ?? 0.0, currency: wallet?.currency ?? 'USD'),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
              child: Row(
                children: [
                  Container(width: 4, height: 18, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 10),
                  const Text('PAYMENT HISTORY', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF6B7280), letterSpacing: 1)),
                ],
              ),
            ),
          ),
          _buildPaymentHistorySection(),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(AsyncValue<WalletBalance?>? walletAsync) {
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
        child: const Text('Wallet & Payments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      actions: [
        AnimatedOpacity(
          opacity: _collapsedTitleOpacity,
          duration: const Duration(milliseconds: 150),
          child: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.history, size: 20, color: AppColors.textPrimary),
            ),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatementsScreen())),
          ),
        ),
        const SizedBox(width: 8),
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
                          const Expanded(child: Text('Wallet & Payments', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: -0.3))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(color: const Color(0xFF10B981).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(24)),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.account_balance_wallet_rounded, size: 16, color: Color(0xFF10B981)),
                                SizedBox(width: 6),
                                Text('Active', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF10B981))),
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
        decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(12)),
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
            Container(padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: const Color(0xFF10B981).withValues(alpha: 0.1), shape: BoxShape.circle), child: const Icon(Icons.account_balance_wallet_outlined, size: 56, color: Color(0xFF10B981))),
            const SizedBox(height: 28),
            const Text('Sign In to View Wallet', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 10),
            const Text('Please sign in to view your wallet\nand payment history.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildWalletCard({double balance = 0.0, String currency = 'USD', bool isLoading = false}) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.headerDark, AppColors.headerDarker]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.headerDark.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Stack(
        children: [
          Positioned(right: -20, top: -20, child: Icon(Icons.account_balance_wallet_rounded, size: 140, color: Colors.white.withValues(alpha: 0.05))),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('SnappyFresh Wallet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                        SizedBox(height: 2),
                        Text('Available Balance', style: TextStyle(fontSize: 13, color: Colors.white70)),
                      ]),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                isLoading
                    ? Container(height: 40, width: 150, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)))
                    : Text('$currency ${balance.toStringAsFixed(2)}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.8)),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: _buildWalletAction(icon: Icons.add_rounded, label: 'Top Up', onTap: () => AppNavigator.push(context, const FundWalletScreen()))),
                    const SizedBox(width: 12),
                    Expanded(child: _buildWalletAction(icon: Icons.history_rounded, label: 'Statement', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatementsScreen())))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletAction({required IconData icon, required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: () { HapticFeedback.lightImpact(); onTap(); },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withValues(alpha: 0.2))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 8), Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white))]),
      ),
    );
  }

  Widget _buildPaymentHistorySection() {
    final paymentHistoryAsync = ref.watch(paymentHistoryProvider(const PaymentHistoryParams()));

    return paymentHistoryAsync.when(
      loading: () => SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 20), sliver: SliverList(delegate: SliverChildBuilderDelegate((context, index) => _buildPaymentHistoryLoadingItem(), childCount: 3))),
      error: (error, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 16, offset: const Offset(0, 4))]),
            child: Column(
              children: [
                const Icon(Icons.error_outline, size: 48, color: AppColors.textTertiary),
                const SizedBox(height: 16),
                const Text('Failed to load payment history', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                Text(error.toString(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                const SizedBox(height: 20),
                ElevatedButton(onPressed: () => ref.invalidate(paymentHistoryProvider(const PaymentHistoryParams())), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text('Retry')),
              ],
            ),
          ),
        ),
      ),
      data: (response) {
        if (response.payments.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(36),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 16, offset: const Offset(0, 4))]),
                child: Column(
                  children: [
                    Container(padding: const EdgeInsets.all(20), decoration: const BoxDecoration(color: Color(0xFFF3F4F6), shape: BoxShape.circle), child: const Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.textTertiary)),
                    const SizedBox(height: 20),
                    const Text('No Payments Yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    const Text('Your payment history will appear here', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 400 + (index * 50)),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) => Transform.translate(offset: Offset(30 * (1 - value), 0), child: Opacity(opacity: value, child: child)),
                  child: _buildPaymentHistoryItem(response.payments[index]),
                );
              },
              childCount: response.payments.length,
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaymentHistoryLoadingItem() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 12, offset: const Offset(0, 3))]),
      child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(12))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(height: 16, width: 120, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(6))), const SizedBox(height: 8), Container(height: 12, width: 80, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(6)))])),
      ]),
    );
  }

  Widget _buildPaymentHistoryItem(PaymentRecord payment) {
    final formattedDate = DateFormat('MMM d, yyyy').format(payment.docDate);

    final isCredit = payment.docTotal < 0;
    final color = isCredit ? const Color(0xFF10B981) : const Color(0xFF3B82F6);
    final displayName = (payment.cardName?.isNotEmpty ?? false) ? payment.cardName! : 'Payment #${payment.docNum}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 12, offset: const Offset(0, 3))]),
      child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(isCredit ? Icons.add_circle_outline : Icons.payment_rounded, color: color, size: 24)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(displayName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis), const SizedBox(height: 4), Text(formattedDate, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))])),
        Text('${payment.docCurrency} ${payment.docTotal.abs().toStringAsFixed(2)}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
      ]),
    );
  }
}
