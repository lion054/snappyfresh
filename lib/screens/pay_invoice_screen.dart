import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_theme.dart';
import '../providers/providers.dart';

class PayInvoiceScreen extends ConsumerStatefulWidget {
  final int docEntry;
  final int docNum;
  final double amount;
  final String currency;

  const PayInvoiceScreen({
    super.key,
    required this.docEntry,
    required this.docNum,
    required this.amount,
    required this.currency,
  });

  @override
  ConsumerState<PayInvoiceScreen> createState() => _PayInvoiceScreenState();
}

class _PayInvoiceScreenState extends ConsumerState<PayInvoiceScreen> {
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  Timer? _pollTimer;
  int _currentStep = 0; // 0: select method, 1: enter details, 2: processing, 3: result

  @override
  void initState() {
    super.initState();
    // Initialize the invoice payment state
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(invoicePaymentProvider.notifier).setInvoice(
        docEntry: widget.docEntry,
        docNum: widget.docNum,
        amount: widget.amount,
        currency: widget.currency,
      );

      // Pre-fill phone from user profile if available
      final authState = ref.read(authProvider);
      if (authState.user?.phone != null) {
        _phoneController.text = authState.user!.phone!;
      }
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paymentState = ref.watch(invoicePaymentProvider);

    // Listen for success state
    ref.listen<InvoicePaymentState>(invoicePaymentProvider, (previous, next) {
      if (next.isSuccess && previous?.isSuccess != true) {
        setState(() => _currentStep = 3);
        _pollTimer?.cancel();
      }
      if (next.error != null && previous?.error == null) {
        _showErrorSnackbar(next.error!);
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.arrow_back_ios_new, size: 18, color: AppColors.textPrimary),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pay Invoice',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
      ),
      body: paymentState.isSuccess
          ? _buildSuccessState()
          : paymentState.isLoading
              ? _buildLoadingState()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Invoice Summary Card
                      _buildInvoiceSummary(),
                      const SizedBox(height: 24),

                      // Payment Method Selection
                      if (_currentStep == 0) ...[
                    _buildPaymentMethodSection(),
                  ],

                  // Phone Number Input (for EcoCash/InnBucks)
                  if (_currentStep == 1) ...[
                    _buildPhoneInputSection(),
                  ],

                  // Processing State (for InnBucks polling)
                  if (_currentStep == 2) ...[
                    _buildProcessingState(paymentState),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 80),
            SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            SizedBox(height: 24),
            Text(
              'Loading Invoice...',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Please wait while we fetch the invoice details',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.receipt_long, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invoice #${widget.docNum}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Amount Due',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Amount',
                  style: TextStyle(fontSize: 15, color: Colors.white),
                ),
                Text(
                  '${widget.currency} ${widget.amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodSection() {
    final paymentState = ref.watch(invoicePaymentProvider);
    final methods = [
      PaymentMethod.ecocash,
      PaymentMethod.innBucks,
      PaymentMethod.payNow,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'SELECT PAYMENT METHOD',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF6B7280),
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 14),
        ...methods.map((method) => _buildPaymentMethodCard(method, paymentState.paymentMethod == method)),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: paymentState.isProcessing ? null : _proceedToNextStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: paymentState.isProcessing
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text(
                    'Continue',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodCard(PaymentMethod method, bool isSelected) {
    final icons = {
      PaymentMethod.ecocash: Icons.phone_android,
      PaymentMethod.innBucks: Icons.qr_code_2,
      PaymentMethod.payNow: Icons.credit_card,
    };

    final colors = {
      PaymentMethod.ecocash: const Color(0xFF00A651),
      PaymentMethod.innBucks: const Color(0xFF1E88E5),
      PaymentMethod.payNow: const Color(0xFF7C3AED),
    };

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        ref.read(invoicePaymentProvider.notifier).setPaymentMethod(method);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? colors[method]! : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colors[method]!.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icons[method], color: colors[method], size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method.displayName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    method.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected ? colors[method] : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? colors[method]! : const Color(0xFFD1D5DB),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneInputSection() {
    final paymentState = ref.watch(invoicePaymentProvider);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back button
          GestureDetector(
            onTap: () => setState(() => _currentStep = 0),
            child: const Row(
              children: [
                Icon(Icons.arrow_back_ios, size: 16, color: AppColors.primary),
                SizedBox(width: 4),
                Text(
                  'Change payment method',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const Text(
            'ENTER YOUR DETAILS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6B7280),
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 14),

          // Selected method display
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Icon(
                  paymentState.paymentMethod == PaymentMethod.ecocash
                      ? Icons.phone_android
                      : paymentState.paymentMethod == PaymentMethod.innBucks
                          ? Icons.qr_code_2
                          : Icons.credit_card,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Text(
                  'Paying with ${paymentState.paymentMethod.displayName}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Phone number field (only for EcoCash and InnBucks)
          if (paymentState.paymentMethod.requiresPhoneNumber) ...[
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone Number',
                hintText: 'e.g., 0771234567',
                prefixIcon: const Icon(Icons.phone),
                filled: true,
                fillColor: const Color(0xFFF3F4F6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your phone number';
                }
                if (value.length < 10) {
                  return 'Please enter a valid phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
          ],

          // Pay button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: paymentState.isProcessing ? null : _initiatePayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: paymentState.isProcessing
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      'Pay ${widget.currency} ${widget.amount.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProcessingState(InvoicePaymentState state) {
    final isInnBucks = state.paymentMethod == PaymentMethod.innBucks;

    return Column(
      children: [
        const SizedBox(height: 40),
        if (isInnBucks && state.innBucksCode != null) ...[
          // InnBucks code display
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E88E5).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.qr_code_2, size: 48, color: Color(0xFF1E88E5)),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Enter this code in your InnBucks app',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        state.innBucksCode!,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.copy, color: AppColors.primary),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: state.innBucksCode!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Code copied to clipboard'),
                              backgroundColor: AppColors.primary,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Checking payment status... (${state.pollAttempts}/10)',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ),
          ),
        ] else ...[
          // Generic processing state
          Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppColors.cardShadow,
            ),
            child: const Column(
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                SizedBox(height: 24),
                Text(
                  'Processing Payment...',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Please wait while we process your payment',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        TextButton(
          onPressed: () {
            _pollTimer?.cancel();
            ref.read(invoicePaymentProvider.notifier).reset();
            setState(() => _currentStep = 0);
          },
          child: const Text('Cancel Payment'),
        ),
      ],
    );
  }

  Widget _buildSuccessState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle, size: 64, color: Color(0xFF10B981)),
            ),
            const SizedBox(height: 28),
            const Text(
              'Payment Successful!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Invoice #${widget.docNum} has been paid',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.currency} ${widget.amount.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: const Text(
                  'Done',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _proceedToNextStep() {
    final paymentState = ref.read(invoicePaymentProvider);

    if (paymentState.paymentMethod == PaymentMethod.payNow) {
      // PayNow doesn't need phone, go directly to payment
      _initiatePayment();
    } else {
      setState(() => _currentStep = 1);
    }
  }

  Future<void> _initiatePayment() async {
    final paymentState = ref.read(invoicePaymentProvider);
    final authState = ref.read(authProvider);

    if (paymentState.paymentMethod.requiresPhoneNumber) {
      if (!_formKey.currentState!.validate()) {
        return;
      }
    }

    final phone = _phoneController.text.trim();
    final fullName = authState.user?.cardName ?? '';
    final email = authState.user?.email ?? '';

    switch (paymentState.paymentMethod) {
      case PaymentMethod.ecocash:
        await ref.read(invoicePaymentProvider.notifier).payWithEcocash(
          phoneNumber: phone,
          fullName: fullName,
          email: email,
        );
        // Success state is handled by the listener
        break;

      case PaymentMethod.innBucks:
        setState(() => _currentStep = 2);
        final success = await ref.read(invoicePaymentProvider.notifier).initiateInnBucksPayment(
          phoneNumber: phone,
          fullName: fullName,
          email: email,
        );
        if (success) {
          _startInnBucksPolling(phone, fullName, email);
        }
        break;

      case PaymentMethod.payNow:
        setState(() => _currentStep = 2);
        final success = await ref.read(invoicePaymentProvider.notifier).initiatePayNowPayment(
          phoneNumber: phone,
          fullName: fullName,
          email: email,
        );
        if (success) {
          final result = ref.read(invoicePaymentProvider).paymentResult;
          if (result != null && result.redirectUrl.isNotEmpty) {
            final uri = Uri.parse(result.redirectUrl);
            if (await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
              // After returning, mark as complete (user should verify)
              if (mounted) {
                _showPayNowConfirmDialog();
              }
            }
          }
        }
        break;

      default:
        break;
    }
  }

  void _startInnBucksPolling(String phone, String fullName, String email) {
    int attempts = 0;
    const maxAttempts = 10;
    const pollInterval = Duration(seconds: 30);

    _pollTimer = Timer.periodic(pollInterval, (timer) async {
      attempts++;

      if (attempts > maxAttempts) {
        timer.cancel();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Payment verification timed out. Please check your InnBucks app.'),
              backgroundColor: AppColors.warning,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
          setState(() => _currentStep = 0);
        }
        return;
      }

      final success = await ref.read(invoicePaymentProvider.notifier).checkInnBucksPaymentStatus(
        phoneNumber: phone,
        fullName: fullName,
        email: email,
      );

      if (success) {
        timer.cancel();
        // Success state is handled by the listener
      }
    });
  }

  void _showPayNowConfirmDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Payment Complete?'),
        content: const Text('Did you complete the payment on the PayNow website?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _currentStep = 0);
              ref.read(invoicePaymentProvider.notifier).reset();
            },
            child: const Text('No, Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(invoicePaymentProvider.notifier).markPaymentComplete();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, Complete'),
          ),
        ],
      ),
    );
  }

  void _showErrorSnackbar(String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
