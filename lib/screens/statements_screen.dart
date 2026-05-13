import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../providers/providers.dart';

class StatementsScreen extends ConsumerStatefulWidget {
  const StatementsScreen({super.key});

  @override
  ConsumerState<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends ConsumerState<StatementsScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _animController;
  double _scrollOffset = 0;
  StatementPeriod _selectedPeriod = StatementPeriod.month;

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
            _buildSliverAppBar(),
            SliverFillRemaining(child: _buildLoginPrompt()),
          ],
        ),
      );
    }

    final params = StatementsParams(period: _selectedPeriod);
    final statementsAsync = ref.watch(filteredStatementsProvider(params));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: statementsAsync.when(
        loading: () => _buildContent(null, isLoading: true),
        error: (error, _) => _buildContent(null, error: error.toString()),
        data: (data) => _buildContent(data),
      ),
    );
  }

  Widget _buildSliverAppBar() {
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
          'Account Statement',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
      ),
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
                              'Account Statement',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: -0.3),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.analytics_rounded, size: 16, color: Color(0xFF8B5CF6)),
                                SizedBox(width: 6),
                                Text('Live', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF8B5CF6))),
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
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.analytics_outlined, size: 56, color: Color(0xFF8B5CF6)),
            ),
            const SizedBox(height: 28),
            const Text('Sign In to View Statement', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 10),
            const Text('Please sign in to view your account\nstatement and transactions.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic>? data, {bool isLoading = false, String? error}) {
    final openingBalance = (data?['openingBalance'] ?? data?['OpeningBalance'] as num?)?.toDouble() ?? 0.0;
    final closingBalance = (data?['closingBalance'] ?? data?['ClosingBalance'] as num?)?.toDouble() ?? 0.0;
    final currency = data?['currency'] ?? data?['Currency'] as String? ?? 'USD';
    final lines = data?['lines'] ?? data?['Lines'] as List? ?? [];

    double totalDebits = 0.0;
    double totalCredits = 0.0;
    int transactionCount = 0;

    final transactions = <Map<String, dynamic>>[];
    for (final line in lines) {
      final lineMap = line as Map<String, dynamic>;
      final debit = (lineMap['debit'] ?? lineMap['Debit'] as num?)?.toDouble() ?? 0.0;
      final credit = (lineMap['credit'] ?? lineMap['Credit'] as num?)?.toDouble() ?? 0.0;

      totalDebits += debit;
      totalCredits += credit;
      if (debit > 0 || credit > 0) transactionCount++;

      transactions.add({
        'type': credit > 0 ? 'credit' : 'debit',
        'title': lineMap['remarks'] ?? lineMap['Remarks'] ?? lineMap['description'] ?? lineMap['Description'] ?? lineMap['memo'] ?? lineMap['Memo'] ?? 'Transaction',
        'date': lineMap['docDate'] ?? lineMap['DocDate'] ?? lineMap['dueDate'] ?? lineMap['DueDate'] ?? '',
        'amount': credit > 0 ? credit : debit,
        'refNumber': lineMap['refNumber'] ?? lineMap['RefNumber'] ?? lineMap['docNum']?.toString() ?? lineMap['DocNum']?.toString() ?? '',
        'balance': (lineMap['balance'] ?? lineMap['Balance'] ?? lineMap['runningBalance'] ?? lineMap['RunningBalance'] as num?)?.toDouble() ?? 0.0,
      });
    }

    transactions.sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));

    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildSliverAppBar(),

        // Period filter chips
        SliverToBoxAdapter(
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildPeriodChip(StatementPeriod.week, 'Week'),
                const SizedBox(width: 10),
                _buildPeriodChip(StatementPeriod.month, 'Month'),
                const SizedBox(width: 10),
                _buildPeriodChip(StatementPeriod.quarter, 'Quarter'),
                const SizedBox(width: 10),
                _buildPeriodChip(StatementPeriod.year, 'Year'),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 20)),

        // Balance cards
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _buildBalanceCard(title: 'Opening Balance', value: isLoading ? '...' : '$currency ${openingBalance.toStringAsFixed(2)}', icon: Icons.account_balance_wallet_outlined, color: const Color(0xFF3B82F6))),
                    const SizedBox(width: 12),
                    Expanded(child: _buildBalanceCard(title: 'Current Balance', value: isLoading ? '...' : '$currency ${closingBalance.toStringAsFixed(2)}', icon: Icons.account_balance, color: closingBalance >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildBalanceCard(title: 'Total Debits', value: isLoading ? '...' : '$currency ${totalDebits.toStringAsFixed(2)}', icon: Icons.arrow_upward_rounded, color: const Color(0xFFEF4444))),
                    const SizedBox(width: 12),
                    Expanded(child: _buildBalanceCard(title: 'Total Credits', value: isLoading ? '...' : '$currency ${totalCredits.toStringAsFixed(2)}', icon: Icons.arrow_downward_rounded, color: const Color(0xFF10B981))),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 28)),

        // Transactions header
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(width: 4, height: 18, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 10),
                const Text('TRANSACTIONS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF6B7280), letterSpacing: 1)),
                const Spacer(),
                if (!isLoading)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(20)),
                    child: Text('$transactionCount', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                  ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 14)),

        // Error state
        if (error != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, size: 40, color: AppColors.error),
                    const SizedBox(height: 12),
                    Text(error, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ),
          )
        else if (isLoading)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(delegate: SliverChildBuilderDelegate((context, index) => _buildLoadingTransactionItem(), childCount: 5)),
          )
        else if (transactions.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                children: [
                  Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text('No transactions found', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey[500])),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 400 + (index * 40)),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => Transform.translate(offset: Offset(30 * (1 - value), 0), child: Opacity(opacity: value, child: child)),
                    child: _buildTransactionItem(transactions[index], currency),
                  );
                },
                childCount: transactions.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPeriodChip(StatementPeriod period, String label) {
    final isSelected = _selectedPeriod == period;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => _selectedPeriod = period);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isSelected ? AppColors.primary : const Color(0xFFE5E7EB)),
          boxShadow: isSelected ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 2))] : null,
        ),
        child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }

  Widget _buildBalanceCard({required String title, required String value, required IconData icon, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(fontSize: 13, color: AppColors.textTertiary)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildLoadingTransactionItem() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 12, offset: const Offset(0, 3))],
      ),
      child: Row(
        children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(12))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 16, width: 120, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(6))),
                const SizedBox(height: 8),
                Container(height: 12, width: 80, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(6))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(Map<String, dynamic> transaction, String currency) {
    final type = transaction['type'] as String? ?? 'debit';
    final isCredit = type == 'credit';
    final title = transaction['title'] as String? ?? 'Transaction';
    final date = transaction['date'] as String? ?? '';
    final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
    final refNumber = transaction['refNumber'] as String? ?? '';
    final balance = (transaction['balance'] as num?)?.toDouble() ?? 0.0;

    String formattedDate = date;
    try {
      if (date.isNotEmpty) {
        final dateTime = DateTime.parse(date);
        formattedDate = DateFormat('MMM d, yyyy').format(dateTime);
      }
    } catch (_) {}

    final color = isCredit ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 12, offset: const Offset(0, 3))],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(formattedDate, style: const TextStyle(fontSize: 12, color: AppColors.textTertiary)),
                    if (refNumber.isNotEmpty) ...[
                      const Text(' • ', style: TextStyle(color: AppColors.textTertiary)),
                      Text('Ref: $refNumber', style: const TextStyle(fontSize: 12, color: AppColors.textTertiary)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${isCredit ? '+' : '-'}$currency ${amount.toStringAsFixed(2)}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
              if (balance != 0) Text('Bal: $currency ${balance.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, color: AppColors.textTertiary)),
            ],
          ),
        ],
      ),
    );
  }
}
