import 'package:flutter/material.dart';
import 'package:snappyfresh/app_theme.dart';

enum LegalScreenType { terms, privacy }

class LegalScreen extends StatelessWidget {
  final LegalScreenType type;

  const LegalScreen({super.key, required this.type});

  String get _title =>
      type == LegalScreenType.terms ? 'Terms & Conditions' : 'Privacy Policy';

  List<_LegalSectionData> get _sections {
    if (type == LegalScreenType.terms) {
      return const [
        _LegalSectionData(
          title: 'Acceptance of Terms',
          body:
              'By accessing or using SnappyFresh, you agree to be bound by these terms. If you do not agree with any part of these terms, you may not use our service. We reserve the right to update these terms at any time with reasonable notice.',
        ),
        _LegalSectionData(
          title: 'Use of Service',
          body:
              'SnappyFresh is provided for personal, non-commercial use only. You agree not to misuse the platform, attempt to gain unauthorised access, or disrupt service availability. All content on this platform is the property of SnappyFresh and may not be reproduced without permission.',
        ),
        _LegalSectionData(
          title: 'Payment Terms',
          body:
              'All prices are displayed in the currency of your account and include applicable taxes. Payments are processed securely through our approved payment partners. Refunds are subject to our return policy and may take up to 7 business days to reflect.',
        ),
      ];
    } else {
      return const [
        _LegalSectionData(
          title: 'Information We Collect',
          body:
              'We collect information you provide when creating an account, placing orders, and using our services. This includes your name, email address, phone number, delivery addresses, and payment information. We also collect usage data to improve our platform.',
        ),
        _LegalSectionData(
          title: 'How We Use Your Data',
          body:
              'Your data is used to process orders, provide customer support, send relevant updates, and improve our services. We do not sell your personal data to third parties. Data may be shared with trusted service providers solely to fulfil your orders.',
        ),
        _LegalSectionData(
          title: 'Your Rights',
          body:
              'You have the right to access, correct, or delete your personal data at any time. To exercise these rights, contact our support team. You may also opt out of marketing communications through your account settings or by contacting us directly.',
        ),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            title: Text(
              _title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
              child: Chip(
                label: Text('Last updated: April 2025'),
                labelStyle: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
                backgroundColor: AppColors.surfaceVariant,
                side: BorderSide.none,
                padding: EdgeInsets.symmetric(horizontal: 4),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: _LegalSection(data: _sections[index]),
                  ),
                ),
                childCount: _sections.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}

class _LegalSectionData {
  final String title;
  final String body;
  const _LegalSectionData({required this.title, required this.body});
}

class _LegalSection extends StatelessWidget {
  final _LegalSectionData data;
  const _LegalSection({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.only(left: AppSpacing.md),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: AppColors.primary, width: 3),
              ),
            ),
            child: Text(
              data.body,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
