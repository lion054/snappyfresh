import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/providers/providers.dart';
import 'package:snappyfresh/screens/innbucks_result_screen.dart';

// ---------------------------------------------------------------------------
// Payment method enum
// ---------------------------------------------------------------------------

enum _PaymentMethod { innBucks, payNow, ecocash }

extension _PaymentMethodExt on _PaymentMethod {
  String get label {
    switch (this) {
      case _PaymentMethod.innBucks:
        return 'InnBucks';
      case _PaymentMethod.payNow:
        return 'PayNow';
      case _PaymentMethod.ecocash:
        return 'Ecocash';
    }
  }

  String get description {
    switch (this) {
      case _PaymentMethod.innBucks:
        return 'Pay with your InnBucks wallet';
      case _PaymentMethod.payNow:
        return 'Pay via PayNow gateway';
      case _PaymentMethod.ecocash:
        return 'Pay with Ecocash mobile money';
    }
  }

  IconData get icon {
    switch (this) {
      case _PaymentMethod.innBucks:
        return Icons.account_balance_wallet;
      case _PaymentMethod.payNow:
        return Icons.payment;
      case _PaymentMethod.ecocash:
        return Icons.phone_android;
    }
  }

  Color get brandColor {
    switch (this) {
      case _PaymentMethod.innBucks:
        return AppColors.innBucksGreen;
      case _PaymentMethod.payNow:
        return AppColors.payNowRed;
      case _PaymentMethod.ecocash:
        return AppColors.ecocashOrange;
    }
  }

  bool get requiresPhone =>
      this == _PaymentMethod.innBucks || this == _PaymentMethod.ecocash;
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class FundWalletScreen extends ConsumerStatefulWidget {
  const FundWalletScreen({super.key});

  @override
  ConsumerState<FundWalletScreen> createState() => _FundWalletScreenState();
}

class _FundWalletScreenState extends ConsumerState<FundWalletScreen> {
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  _PaymentMethod? _selectedMethod;
  bool _isLoading = false;

  static const List<double> _quickAmounts = [5, 10, 25, 50, 100, 500];

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onAmountChanged);
  }

  void _onAmountChanged() => setState(() {});

  @override
  void dispose() {
    _amountController
      ..removeListener(_onAmountChanged)
      ..dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // ---- helpers ----

  double get _parsedAmount =>
      double.tryParse(_amountController.text) ?? 0.0;

  bool get _canProceed =>
      _parsedAmount > 0 && _selectedMethod != null && !_isLoading;

  String _formatAmount(double v) =>
      '\$ ${v.toStringAsFixed(2)}';

  // ---- proceed ----

  Future<void> _proceed() async {
    if (!_canProceed) return;
    if (_selectedMethod!.requiresPhone &&
        (_phoneController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a phone number.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authState = ref.read(authProvider);
      final api = ref.read(apiRepositoryProvider);
      final amount = _parsedAmount;
      final cardCode = authState.user?.cardCode ?? '';
      final email = authState.user?.email ?? '';
      final fullName = authState.user?.cardName ?? '';
      final phone = _phoneController.text.trim();

      switch (_selectedMethod!) {
        case _PaymentMethod.innBucks:
          final result = await api.initiateIncomingPaymentInnBucks(
            cardCode: cardCode,
            docCurrency: 'USD',
            transferSum: amount,
            returnUrl: 'https://snappyfresh.co.zw/payment/return',
            paymentPhoneNumber: phone,
            paymentFullName: fullName,
            email: email,
          );
          if (!mounted) return;
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => InnBucksResultScreen(
                paymentCode: result.paymentCode,
                paymentReference: result.paymentReference ?? '',
              ),
            ),
          );

        case _PaymentMethod.payNow:
          await api.initiateIncomingPaymentPayNow(
            cardCode: cardCode,
            docCurrency: 'USD',
            transferSum: amount,
            returnUrl: 'https://snappyfresh.co.zw/payment/return',
            paymentPhoneNumber: phone,
            paymentFullName: fullName,
            email: email,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Redirecting to PayNow...')),
          );

        case _PaymentMethod.ecocash:
          await api.createIncomingPayment(
            cardCode: cardCode,
            docCurrency: 'USD',
            transferSum: amount,
            paymentMethod: 'Ecocash',
            paymentPhoneNumber: phone,
            paymentFullName: fullName,
            email: email,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Payment initiated successfully!'),
            ),
          );
          Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ---- build ----

  @override
  Widget build(BuildContext context) {
    final displayAmount = _parsedAmount > 0
        ? _formatAmount(_parsedAmount)
        : '\$ 0.00';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fund Wallet'),
        backgroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ---- Dynamic amount display ----
                    Center(
                      child: Text(
                        displayAmount,
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          letterSpacing: -1,
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    // ---- Amount input (hidden label, visible field) ----
                    TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d{0,2}')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Enter amount',
                        prefixText: '\$ ',
                      ),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // ---- Quick amount chips ----
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _quickAmounts.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(width: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final amount = _quickAmounts[index];
                          final isSelected = _parsedAmount == amount;
                          return GestureDetector(
                            onTap: () {
                              _amountController.text =
                                  amount == amount.truncate()
                                      ? amount.toInt().toString()
                                      : amount.toString();
                            },
                            child: AnimatedContainer(
                              duration: AppDuration.fast,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.surfaceVariant,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.round),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                '\$${amount.toInt()}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: AppSpacing.xxxl),

                    // ---- Payment method label ----
                    const Text(
                      'PAYMENT METHOD',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 1,
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // ---- Payment method cards ----
                    ...List.generate(_PaymentMethod.values.length, (i) {
                      final method = _PaymentMethod.values[i];
                      final isSelected = _selectedMethod == method;
                      return Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _PaymentMethodCard(
                          method: method,
                          isSelected: isSelected,
                          onTap: () =>
                              setState(() => _selectedMethod = method),
                        ),
                      );
                    }),

                    // ---- Phone field (AnimatedSize, InnBucks / Ecocash only) ----
                    AnimatedSize(
                      duration: AppDuration.normal,
                      curve: Curves.easeInOut,
                      child: _selectedMethod?.requiresPhone == true
                          ? Padding(
                              padding: const EdgeInsets.only(
                                  top: AppSpacing.sm,
                                  bottom: AppSpacing.md),
                              child: TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: InputDecoration(
                                  labelText: 'Phone number',
                                  hintText: '07X XXX XXXX',
                                  prefixIcon: Icon(
                                    Icons.phone,
                                    color: _selectedMethod?.brandColor ??
                                        AppColors.textTertiary,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),

            // ---- Proceed button ----
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxl,
                  AppSpacing.md,
                  AppSpacing.xxl,
                  AppSpacing.xxl,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _canProceed ? _proceed : null,
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Proceed to Pay'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Payment method card widget
// ---------------------------------------------------------------------------

class _PaymentMethodCard extends StatelessWidget {
  final _PaymentMethod method;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentMethodCard({
    required this.method,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDuration.fast,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Row(
              children: [
                // Left colour stripe
                Container(
                  width: 6,
                  height: 72,
                  color: method.brandColor,
                ),

                const SizedBox(width: AppSpacing.lg),

                // Icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: method.brandColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(method.icon, color: method.brandColor, size: 24),
                ),

                const SizedBox(width: AppSpacing.md),

                // Name + description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        method.label,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        method.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: AppSpacing.lg),
              ],
            ),

            // Checkmark badge (top-right)
            Positioned(
              top: 8,
              right: 10,
              child: AnimatedOpacity(
                opacity: isSelected ? 1.0 : 0.0,
                duration: AppDuration.fast,
                child: const Icon(
                  Icons.check_circle,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
