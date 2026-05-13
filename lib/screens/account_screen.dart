import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/app_navigator.dart';
import 'package:snappyfresh/screens/account_passwords_screen.dart';
import 'package:snappyfresh/screens/my_addresses_screen.dart';
import 'package:snappyfresh/screens/help_support_screen.dart';
import 'package:snappyfresh/screens/invoices_screen.dart';
import 'package:snappyfresh/screens/orders_screen.dart';
import 'package:snappyfresh/screens/statements_screen.dart';
import 'package:snappyfresh/screens/about_screen.dart';
import 'package:snappyfresh/screens/faq_screen.dart';
import 'package:snappyfresh/screens/legal_screen.dart';
import 'package:snappyfresh/screens/payments_screen.dart';
import 'package:snappyfresh/screens/scheduled_orders_screen.dart';
import 'package:snappyfresh/screens/login_screen.dart';
import 'package:snappyfresh/widgets/switch_account_sheet.dart';
import 'package:snappyfresh/screens/favorites_screen.dart';
import 'package:snappyfresh/providers/providers.dart';
import 'package:snappyfresh/providers/favorites_provider.dart';
import 'package:snappyfresh/services/biometric_service.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen>
    with TickerProviderStateMixin {
  final BiometricService _biometricService = BiometricService();
  final ScrollController _scrollController = ScrollController();
  
  bool _isBiometricAvailable = false;
  bool _isBiometricEnabled = false;
  bool _isLoadingBiometric = true;
  bool _isLoggingOut = false;
  
  // Animation controllers
  late AnimationController _headerAnimController;
  late AnimationController _contentAnimController;
  late Animation<double> _headerFadeAnimation;
  late Animation<Offset> _headerSlideAnimation;
  
  double _scrollOffset = 0;
  static const double _expandedHeight = 160.0;
  // ignore: unused_field
  static const double _collapsedHeight = kToolbarHeight + 20;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
    _initAnimations();
    
    _scrollController.addListener(() {
      setState(() {
        _scrollOffset = _scrollController.offset;
      });
    });
  }

  void _initAnimations() {
    _headerAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _contentAnimController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _headerFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _headerAnimController,
        curve: const Interval(0, 0.6, curve: Curves.easeOut),
      ),
    );

    _headerSlideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _headerAnimController,
        curve: const Interval(0, 0.8, curve: Curves.easeOutCubic),
      ),
    );

    _headerAnimController.forward();
    _contentAnimController.forward();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _headerAnimController.dispose();
    _contentAnimController.dispose();
    super.dispose();
  }

  // Calculate opacity for expanded content based on scroll
  double get _expandedContentOpacity {
    if (_scrollOffset < 0) return 1.0;
    if (_scrollOffset > 80) return 0.0;
    return 1.0 - (_scrollOffset / 80);
  }

  // Calculate opacity for collapsed title
  double get _collapsedTitleOpacity {
    if (_scrollOffset < 60) return 0.0;
    if (_scrollOffset > 100) return 1.0;
    return (_scrollOffset - 60) / 40;
  }

  Future<void> _checkBiometricAvailability() async {
    final isAvailable = await _biometricService.isBiometricAvailable();
    final isEnabled = await ref.read(authProvider.notifier).isBiometricEnabled();

    if (mounted) {
      setState(() {
        _isBiometricAvailable = isAvailable;
        _isBiometricEnabled = isEnabled;
        _isLoadingBiometric = false;
      });
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final result = await _biometricService.authenticate(
        reason: 'Verify your identity to enable biometric login',
      );

      if (!result.success) {
        if (mounted && result.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message!),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
    }

    await ref.read(authProvider.notifier).setBiometricEnabled(value);

    if (mounted) {
      setState(() => _isBiometricEnabled = value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(value ? 'Biometric login enabled' : 'Biometric login disabled'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _buildLogoutDialog(dialogContext),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    HapticFeedback.mediumImpact();

    try {
      await ref.read(authProvider.notifier).logout();

      if (mounted) {
        ref.read(authProvider.notifier).loginAsGuest().then((success) {
          debugPrint('[Account] Guest session refresh after logout: $success');
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Logged out successfully'),
              ],
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

        AppNavigator.pushAndRemoveAll(context, const LoginScreen());
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoggingOut = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error logging out: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildLogoutDialog(BuildContext dialogContext) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.all(28),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFEF4444).withValues(alpha: 0.15),
                  const Color(0xFFDC2626).withValues(alpha: 0.1),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.logout_rounded,
              color: Color(0xFFEF4444),
              size: 36,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Log Out?',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'You will need to sign in again to access your account.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[600],
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: BorderSide(color: Colors.grey[300]!),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Log Out',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final favoritesCount = ref.watch(favoritesProvider).count;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Modern App Bar with smooth transitions
          SliverAppBar(
            expandedHeight: _expandedHeight,
            floating: false,
            pinned: true,
            elevation: 0,
            backgroundColor: AppColors.headerDark,
            surfaceTintColor: Colors.transparent,
            stretch: true,
            // Collapsed title that fades in when scrolling
            title: AnimatedOpacity(
              opacity: _collapsedTitleOpacity,
              duration: const Duration(milliseconds: 150),
              child: const Text(
                'My Account',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            actions: [
              if (!authState.isGuest)
                AnimatedOpacity(
                  opacity: _collapsedTitleOpacity,
                  duration: const Duration(milliseconds: 150),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: IconButton(
                      onPressed: _handleLogout,
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Colors.white70,
                        size: 22,
                      ),
                    ),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [
                StretchMode.zoomBackground,
                StretchMode.blurBackground,
              ],
              background: _buildExpandedHeader(authState),
            ),
          ),

          // Guest Sign In CTA
          if (authState.isGuest)
            SliverToBoxAdapter(
              child: _buildAnimatedContent(
                delay: 0,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: _buildSignInCTA(),
                ),
              ),
            ),

          // Main Content
          if (!authState.isGuest) ...[
            // My List Card
            SliverToBoxAdapter(
              child: _buildAnimatedContent(
                delay: 0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: _buildMyListCard(favoritesCount),
                ),
              ),
            ),

            // Quick Actions Grid
            SliverToBoxAdapter(
              child: _buildAnimatedContent(
                delay: 100,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _buildQuickActionsGrid(),
                ),
              ),
            ),

            // Account Settings Section
            SliverToBoxAdapter(
              child: _buildAnimatedContent(
                delay: 200,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionLabel('ACCOUNT'),
                      const SizedBox(height: 14),
                      _buildSettingsCard(),
                    ],
                  ),
                ),
              ),
            ),
          ],

          // Support Section
          SliverToBoxAdapter(
            child: _buildAnimatedContent(
              delay: authState.isGuest ? 100 : 300,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionLabel('SUPPORT'),
                    const SizedBox(height: 14),
                    _buildSupportCard(),
                  ],
                ),
              ),
            ),
          ),

          // About & Legal section
          SliverToBoxAdapter(
            child: _buildAnimatedContent(
              delay: authState.isGuest ? 250 : 450,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionLabel('ABOUT & LEGAL'),
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.withValues(alpha: 0.08)),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 6))],
                      ),
                      child: Column(
                        children: [
                          _buildSettingsItem(icon: Icons.help_outline_rounded, title: 'FAQ', subtitle: 'Frequently asked questions', color: const Color(0xFF3B82F6), onTap: () => AppNavigator.push(context, const FaqScreen())),
                          _buildDivider(),
                          _buildSettingsItem(icon: Icons.description_outlined, title: 'Terms & Conditions', subtitle: 'Our terms of service', color: const Color(0xFF8B5CF6), onTap: () => AppNavigator.push(context, const LegalScreen(type: LegalScreenType.terms))),
                          _buildDivider(),
                          _buildSettingsItem(icon: Icons.privacy_tip_outlined, title: 'Privacy Policy', subtitle: 'How we handle your data', color: const Color(0xFF06B6D4), onTap: () => AppNavigator.push(context, const LegalScreen(type: LegalScreenType.privacy))),
                          _buildDivider(),
                          _buildSettingsItem(icon: Icons.info_outlined, title: 'About SnappyFresh', subtitle: 'Our story and mission', color: AppColors.primary, onTap: () => AppNavigator.push(context, const AboutScreen())),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Store Info
          SliverToBoxAdapter(
            child: _buildAnimatedContent(
              delay: authState.isGuest ? 200 : 400,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: _buildStoreInfoCard(),
              ),
            ),
          ),

          // Bottom padding
          const SliverToBoxAdapter(
            child: SizedBox(height: 120),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedContent({required int delay, required Widget child}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 600 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildExpandedHeader(AuthState authState) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1F2937),
            Color(0xFF374151),
          ],
        ),
      ),
      child: SafeArea(
        child: Opacity(
          opacity: _expandedContentOpacity.clamp(0.0, 1.0),
          child: SlideTransition(
            position: _headerSlideAnimation,
            child: FadeTransition(
              opacity: _headerFadeAnimation,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'My Account',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (!authState.isGuest)
                          _buildLogoutButton(),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _buildProfileAvatar(authState),
                        const SizedBox(width: 16),
                        Expanded(
                          child: authState.isGuest
                              ? _buildGuestInfo()
                              : _buildUserInfo(authState),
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
    );
  }

  Widget _buildLogoutButton() {
    return GestureDetector(
      onTap: _handleLogout,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: _isLoggingOut
              ? Colors.white.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLoggingOut)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            else
              const Icon(
                Icons.logout_rounded,
                size: 15,
                color: Colors.white,
              ),
            const SizedBox(width: 8),
            Text(
              _isLoggingOut ? 'Logging out...' : 'Log Out',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileAvatar(AuthState authState) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            Colors.white.withValues(alpha: 0.9),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        authState.isGuest ? Icons.person_outline_rounded : Icons.person_rounded,
        size: 32,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildGuestInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome!',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Sign in for the full experience',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
      ],
    );
  }

  Widget _buildUserInfo(AuthState authState) {
    final user = authState.user;
    final partnersAsync = ref.watch(customerPartnersProvider);
    final partners = partnersAsync.valueOrNull ?? [];
    final hasMultiplePartners = !authState.isGuest && partners.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          user?.cardName ?? 'User',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          user?.email ?? user?.phone ?? '',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
        if (hasMultiplePartners) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => SwitchAccountSheet.show(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.swap_horiz_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Switch Account',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSignInCTA() {
    return GestureDetector(
      onTap: () => AppNavigator.push(context, const LoginScreen()),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.login_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sign In or Create Account',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Access invoices, statements & more',
                    style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMyListCard(int count) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        AppNavigator.push(context, const FavoritesScreen());
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF0F0F0)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.favorite_rounded, color: Color(0xFFEF4444), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('My List',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    count == 0 ? 'No saved items' : '$count ${count == 1 ? 'item' : 'items'} saved',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            if (count > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('$count',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFEF4444))),
              ),
              const SizedBox(width: 8),
            ],
            const Icon(Icons.chevron_right, size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }


  Widget _buildQuickActionsGrid() {
    final authState = ref.read(authProvider);
    final items = [
      _QuickAction(title: 'Track Orders', icon: Icons.local_shipping_outlined, color: const Color(0xFF10B981), onTap: () => AppNavigator.push(context, const OrdersScreen())),
      _QuickAction(title: 'My Details', icon: Icons.person_outline_rounded, color: const Color(0xFF3B82F6), onTap: () => AppNavigator.push(context, const AccountPasswordsScreen())),
      _QuickAction(title: 'Invoices', icon: Icons.receipt_long_outlined, color: AppColors.primary, onTap: () => AppNavigator.push(context, const MyOrdersScreen())),
      _QuickAction(title: 'Statements', icon: Icons.analytics_outlined, color: const Color(0xFFF59E0B), onTap: () => AppNavigator.push(context, const StatementsScreen())),
      _QuickAction(title: 'Payments', icon: Icons.payments_outlined, color: const Color(0xFFEC4899), onTap: () => AppNavigator.push(context, const PaymentsScreen())),
      _QuickAction(title: 'Addresses', icon: Icons.location_on_outlined, color: const Color(0xFF8B5CF6), onTap: () => AppNavigator.push(context, const MyAddressesScreen())),
      if (!authState.isGuest)
        _QuickAction(title: 'Schedules', icon: Icons.calendar_today_outlined, color: const Color(0xFF0EA5E9), onTap: () => AppNavigator.push(context, const ScheduledOrdersScreen())),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return Column(
            children: [
              _buildQuickActionRow(item),
              if (i < items.length - 1)
                const Divider(height: 1, indent: 54, endIndent: 0, color: Color(0xFFF5F5F5)),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQuickActionRow(_QuickAction item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          item.onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(item.icon, color: item.color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.textTertiary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Color(0xFF6B7280),
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.08),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
            spreadRadius: -2,
          ),
          BoxShadow(
            color: const Color(0xFF8B5CF6).withValues(alpha: 0.04),
            blurRadius: 40,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSettingsItem(
            icon: Icons.lock_outline_rounded,
            title: 'Account & Passwords',
            subtitle: 'Security settings',
            color: const Color(0xFF8B5CF6),
            onTap: () => AppNavigator.push(context, const AccountPasswordsScreen()),
          ),
          _buildDivider(),
          if (_isBiometricAvailable && !_isLoadingBiometric) ...[
            _buildBiometricItem(),
            _buildDivider(),
          ],
          _buildSettingsItem(
            icon: Icons.notifications_outlined,
            title: 'Notifications',
            subtitle: 'Manage alerts',
            color: const Color(0xFFF59E0B),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Notification settings coming soon'),
                  backgroundColor: AppColors.primary,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color.withValues(alpha: 0.15),
                      color.withValues(alpha: 0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: color.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[500],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.chevron_right_rounded, color: Colors.grey[400], size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBiometricItem() {
    const biometricColor = Color(0xFF10B981);
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  biometricColor.withValues(alpha: 0.15),
                  biometricColor.withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: biometricColor.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: const Icon(Icons.fingerprint, color: biometricColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Biometric Login',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (_isBiometricEnabled)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: const BoxDecoration(
                          color: biometricColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    Text(
                      _isBiometricEnabled ? 'Enabled' : 'Use fingerprint or face',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _isBiometricEnabled ? biometricColor : Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _isBiometricEnabled,
            onChanged: _toggleBiometric,
            activeTrackColor: biometricColor.withValues(alpha: 0.4),
            inactiveTrackColor: Colors.grey.withValues(alpha: 0.2),
            thumbColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return biometricColor;
              }
              return Colors.grey[400];
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.08),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
            spreadRadius: -2,
          ),
          BoxShadow(
            color: const Color(0xFF06B6D4).withValues(alpha: 0.04),
            blurRadius: 40,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSettingsItem(
            icon: Icons.help_outline_rounded,
            title: 'Help & Support',
            subtitle: 'FAQs, contact & more',
            color: const Color(0xFF06B6D4),
            onTap: () => AppNavigator.push(context, const HelpSupportScreen()),
          ),
          _buildDivider(),
          _buildSettingsItem(
            icon: Icons.info_outline_rounded,
            title: 'About SnappyFresh',
            subtitle: 'Version 1.0.0',
            color: const Color(0xFF64748B),
            onTap: () => _showAboutSheet(context),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.08),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
            spreadRadius: -2,
          ),
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 40,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primary.withValues(alpha: 0.15),
                      AppColors.primary.withValues(alpha: 0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: const Icon(Icons.store_rounded, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Store Information',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Visit us anytime',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _buildInfoRow(Icons.location_on_outlined, '185 Lorely Close, Msasa, Harare'),
          const SizedBox(height: 14),
          _buildInfoRow(Icons.access_time_rounded, 'Mon-Sun: 6:00 AM - 6:00 PM'),
          const SizedBox(height: 14),
          _buildInfoRow(Icons.language_rounded, 'snappyfresh.net'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: Colors.grey.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Icon(icon, size: 18, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Divider(height: 1, color: Colors.grey[100]),
    );
  }

  void _showAboutSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.65,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 14),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 32),
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.eco_rounded, color: Colors.white, size: 44),
            ),
            const SizedBox(height: 20),
            const Text(
              'SnappyFresh',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Version 1.0.0',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Your trusted partner for fresh groceries, dairy products, and household essentials. Delivering quality to your doorstep since 2024.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey[600],
                  height: 1.6,
                ),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                '© 2024 SnappyFresh. All rights reserved.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[400],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
