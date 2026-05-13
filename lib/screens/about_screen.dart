import 'package:flutter/material.dart';
import 'package:snappyfresh/app_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── 1. Hero banner ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: SizedBox(
              height: 220,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.headerDark, Color(0xFF2E7D32)],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      // Back button row
                      Padding(
                        padding: const EdgeInsets.only(left: 8, top: 4),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                ),
                                child: const Icon(Icons.arrow_back_ios_new,
                                    size: 18, color: Colors.white),
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Image.asset('assets/logofull.png',
                          height: 80,
                          errorBuilder: (_, __, ___) => const Icon(
                              Icons.local_grocery_store,
                              size: 80,
                              color: Colors.white)),
                      const SizedBox(height: 12),
                      const Text(
                        'Fresh. Fast. Easy.',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── 2. "Why Choose Us" grid ────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(title: 'Why Choose Us'),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.1,
                    children: const [
                      _FeatureCard(
                        icon: Icons.savings_rounded,
                        title: 'Best Prices',
                        description: 'Competitive prices on all your groceries every day.',
                      ),
                      _FeatureCard(
                        icon: Icons.inventory_2_rounded,
                        title: 'Wide Range',
                        description: 'Thousands of products across every category.',
                      ),
                      _FeatureCard(
                        icon: Icons.delivery_dining_rounded,
                        title: 'Fast Delivery',
                        description: 'Same-day delivery right to your doorstep.',
                      ),
                      _FeatureCard(
                        icon: Icons.assignment_return_rounded,
                        title: 'Easy Returns',
                        description: 'Hassle-free returns within 24 hours of delivery.',
                      ),
                      _FeatureCard(
                        icon: Icons.eco_rounded,
                        title: '100% Fresh',
                        description: 'Farm-fresh produce sourced daily for you.',
                      ),
                      _FeatureCard(
                        icon: Icons.support_agent_rounded,
                        title: '24/7 Support',
                        description: 'Our team is always here whenever you need help.',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── 3. "Our Pillars" horizontal scroll ─────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 0, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(right: 16),
                    child: _SectionHeader(title: 'Our Pillars'),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 100,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: const [
                        _PillarTile(
                          icon: Icons.bolt_rounded,
                          title: 'Fast',
                          gradientColors: [
                            Color(0xFF3B82F6),
                            Color(0xFF2563EB)
                          ],
                        ),
                        SizedBox(width: 12),
                        _PillarTile(
                          icon: Icons.eco_rounded,
                          title: 'Fresh',
                          gradientColors: [
                            Color(0xFF2E7D32),
                            Color(0xFF1B5E20)
                          ],
                        ),
                        SizedBox(width: 12),
                        _PillarTile(
                          icon: Icons.check_circle_rounded,
                          title: 'Easy',
                          gradientColors: [
                            Color(0xFFF97316),
                            Color(0xFFEA580C)
                          ],
                        ),
                        SizedBox(width: 12),
                        _PillarTile(
                          icon: Icons.verified_user_rounded,
                          title: 'Safe',
                          gradientColors: [
                            Color(0xFF8B5CF6),
                            Color(0xFF7C3AED)
                          ],
                        ),
                        SizedBox(width: 16),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── 4. Mission statement ───────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 40),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  boxShadow: AppColors.cardShadow,
                  border: const Border(
                    left: BorderSide(color: AppColors.primary, width: 3),
                  ),
                ),
                child: const Text(
                  '"We believe everyone deserves access to fresh, quality groceries delivered to their doorstep."',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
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
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 22, color: AppColors.primary),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillarTile extends StatelessWidget {
  const _PillarTile({
    required this.icon,
    required this.title,
    required this.gradientColors,
  });

  final IconData icon;
  final String title;
  final List<Color> gradientColors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: Colors.white),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
