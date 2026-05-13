import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:snappyfresh/app_theme.dart';

// ── Data ─────────────────────────────────────────────────────────────────────

class _FaqEntry {
  const _FaqEntry({required this.question, required this.answer});
  final String question;
  final String answer;
}

const List<_FaqEntry> _ordersData = [
  _FaqEntry(
    question: 'How do I track my order?',
    answer:
        'Once your order is placed, you\'ll receive updates via SMS. You can also check your order status in the app under Orders.',
  ),
  _FaqEntry(
    question: 'What are the delivery areas?',
    answer:
        'We currently deliver to Harare and surrounding areas. Check our coverage map in the app for exact zones.',
  ),
  _FaqEntry(
    question: 'Can I schedule a delivery?',
    answer:
        'Yes! Use the Scheduled Orders feature to plan your delivery in advance on specific dates.',
  ),
];

const List<_FaqEntry> _paymentsData = [
  _FaqEntry(
    question: 'What payment methods do you accept?',
    answer: 'We accept EcoCash, InnBucks, PayNow, and wallet balance payments.',
  ),
  _FaqEntry(
    question: 'How do I top up my wallet?',
    answer: 'Go to Payments tab → Fund Wallet and choose your preferred method.',
  ),
  _FaqEntry(
    question: 'Is my payment information secure?',
    answer: 'Yes. All transactions are encrypted and we never store card details.',
  ),
];

const List<_FaqEntry> _accountData = [
  _FaqEntry(
    question: 'How do I reset my password?',
    answer:
        'Tap Forgot Password on the login screen and follow the OTP verification steps.',
  ),
  _FaqEntry(
    question: 'Can I have multiple delivery addresses?',
    answer: 'Yes, you can manage addresses in Account → My Addresses.',
  ),
  _FaqEntry(
    question: 'How do I switch business accounts?',
    answer:
        'In the Account tab, tap your company name to switch between linked business accounts.',
  ),
];

const List<_FaqEntry> _promosData = [
  _FaqEntry(
    question: 'How do I apply a promo code?',
    answer: 'Enter your promo code at checkout in the promo code field.',
  ),
  _FaqEntry(
    question: 'When do promotions expire?',
    answer:
        'Expiry dates are shown on each promotion. Check the Discover tab for current offers.',
  ),
  _FaqEntry(
    question: 'Can I use multiple promos at once?',
    answer: 'Only one promo code can be applied per order.',
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  static const List<List<_FaqEntry>> _tabData = [
    _ordersData,
    _paymentsData,
    _accountData,
    _promosData,
  ];

  static const List<String> _tabLabels = [
    'Orders',
    'Payments',
    'Account',
    'Promos',
  ];

  List<_FaqEntry> get _searchResults {
    if (_query.isEmpty) return const [];
    final q = _query.toLowerCase();
    return _tabData
        .expand((list) => list)
        .where((e) =>
            e.question.toLowerCase().contains(q) ||
            e.answer.toLowerCase().contains(q))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openWhatsApp() async {
    final uri = Uri.parse('https://wa.me/263782978460');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSearching = _query.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Icon(Icons.arrow_back_ios_new,
                size: 18, color: AppColors.textPrimary),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: SizedBox(
          height: 40,
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search FAQs…',
              hintStyle: const TextStyle(
                  color: AppColors.textTertiary, fontSize: 14),
              prefixIcon: const Icon(Icons.search,
                  color: AppColors.textTertiary, size: 20),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear,
                          color: AppColors.textTertiary, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              filled: true,
              fillColor: AppColors.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.round),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.round),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.round),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ),
        bottom: isSearching
            ? null
            : TabBar(
                controller: _tabController,
                tabs: _tabLabels.map((l) => Tab(text: l)).toList(),
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: AppColors.primary,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textTertiary,
              ),
      ),
      body: Column(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.04),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: isSearching
                  ? KeyedSubtree(
                      key: const ValueKey('search'),
                      child: _buildSearchResults(),
                    )
                  : KeyedSubtree(
                      key: const ValueKey('tabs'),
                      child: TabBarView(
                        controller: _tabController,
                        children: List.generate(
                          4,
                          (i) => _FaqTabPage(entries: _tabData[i]),
                        ),
                      ),
                    ),
            ),
          ),
          _buildBottomCta(),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    final results = _searchResults;
    if (results.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 56, color: AppColors.textQuaternary),
            SizedBox(height: 12),
            Text(
              'No results found',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary),
            ),
            SizedBox(height: 4),
            Text(
              'Try different keywords',
              style: TextStyle(fontSize: 14, color: AppColors.textTertiary),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) => _FaqItem(entry: results[i]),
    );
  }

  Widget _buildBottomCta() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.support_agent_rounded,
                color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'Still need help?',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: _openWhatsApp,
            child: const Text('WhatsApp Us'),
          ),
        ],
      ),
    );
  }
}

// ── Tab page ──────────────────────────────────────────────────────────────────

class _FaqTabPage extends StatelessWidget {
  const _FaqTabPage({required this.entries});
  final List<_FaqEntry> entries;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) => _FaqItem(entry: entries[i]),
    );
  }
}

// ── FAQ item ──────────────────────────────────────────────────────────────────

class _FaqItem extends StatefulWidget {
  const _FaqItem({required this.entry});
  final _FaqEntry entry;

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _expandAnim;
  late Animation<double> _fadeAnim;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 260),
      vsync: this,
    );
    _expandAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _fadeAnim = CurvedAnimation(parent: _controller, curve: const Interval(0.3, 1.0));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _isExpanded = !_isExpanded);
    if (_isExpanded) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: AppColors.cardShadow,
            border: Border.all(
              color: Color.lerp(Colors.transparent, AppColors.primary.withValues(alpha: 0.15), _expandAnim.value)!,
              width: 1,
            ),
          ),
          clipBehavior: Clip.hardEdge,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: _toggle,
                splashColor: AppColors.primarySoft,
                highlightColor: AppColors.primarySoft.withValues(alpha: 0.5),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.entry.question,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color.lerp(AppColors.textPrimary, AppColors.primary, _expandAnim.value * 0.6),
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(
                        turns: _isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: _isExpanded ? AppColors.primary : AppColors.textTertiary,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizeTransition(
                sizeFactor: _expandAnim,
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Text(
                        widget.entry.answer,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
