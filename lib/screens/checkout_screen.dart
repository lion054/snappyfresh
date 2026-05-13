import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../app_theme.dart';
import '../providers/providers.dart';

enum CheckoutStep { address, payment, processing, success, failed }

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  CheckoutStep _currentStep = CheckoutStep.address;
  DeliveryAddress? _selectedBillingAddress;
  DeliveryAddress? _selectedShippingAddress;
  bool _sameAsShipping = true;
  PaymentMethod _selectedPaymentMethod = PaymentMethod.cashOnDelivery;
  // ignore: unused_field
  bool _isProcessing = false;
  // ignore: unused_field
  Order? _createdOrder;
  PaymentResult? _paymentResult;
  String? _errorMessage;
  // ignore: unused_field
  String? _cartId;

  // Form controllers - matching Angular checkout form
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressLine1Controller = TextEditingController();
  final TextEditingController _addressLine2Controller = TextEditingController();

  // Delivery zones data
  List<Country> _countries = [];
  Country? _selectedCountry;
  City? _selectedCity;
  Suburb? _selectedSuburb;
  bool _isLoadingPlaces = true;

  int _pollAttempts = 0;
  static const int maxPollAttempts = 10;
  // ignore: unused_field
  WebViewController? _webViewController;
  bool _isScheduledDelivery = false;
  DateTime? _scheduledDate;
  TimeOfDay? _scheduledTime;

  static const List<TimeOfDay> _deliveryTimeSlots = [
    TimeOfDay(hour: 8, minute: 0),
    TimeOfDay(hour: 9, minute: 0),
    TimeOfDay(hour: 10, minute: 0),
    TimeOfDay(hour: 11, minute: 0),
    TimeOfDay(hour: 12, minute: 0),
    TimeOfDay(hour: 13, minute: 0),
    TimeOfDay(hour: 14, minute: 0),
    TimeOfDay(hour: 15, minute: 0),
    TimeOfDay(hour: 16, minute: 0),
    TimeOfDay(hour: 17, minute: 0),
    TimeOfDay(hour: 18, minute: 0),
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDeliveryPlaces();
      _initializeUserDetails();
    });
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressLine1Controller.dispose();
    _addressLine2Controller.dispose();
    _animController.dispose();
    super.dispose();
  }

  /// Load delivery places from API (Country/City/Suburb)
  Future<void> _loadDeliveryPlaces() async {
    try {
      final api = ref.read(apiRepositoryProvider);
      final countries = await api.getDeliveryPlaces();

      if (!mounted) return;

      setState(() {
        _countries = countries;
        _isLoadingPlaces = false;

        // Set defaults like Angular does
        if (_countries.isNotEmpty) {
          _selectedCountry = _countries.first;
          if (_selectedCountry!.cities.isNotEmpty) {
            _selectedCity = _selectedCountry!.cities.first;
          }
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingPlaces = false);
      }
    }
  }

  /// Initialize user details from auth state and business partner
  void _initializeUserDetails() {
    final authState = ref.read(authProvider);
    if (authState.user != null) {
      final user = authState.user!;

      // Pre-fill form from user data
      if (user.cardName.isNotEmpty) {
        final parts = user.cardName.split(' ');
        if (parts.isNotEmpty) _firstNameController.text = parts.first;
        if (parts.length > 1) _lastNameController.text = parts.sublist(1).join(' ');
      }

      if (user.email?.isNotEmpty == true) {
        _emailController.text = user.email!;
      }

      if (user.phone?.isNotEmpty == true) {
        _phoneController.text = user.phone!;
      }

      // Fetch business partner details for more info
      _fetchBusinessPartnerDetails(user.cardCode);
    }
  }

  /// Fetch business partner details to pre-fill address
  Future<void> _fetchBusinessPartnerDetails(String cardCode) async {
    try {
      final api = ref.read(apiRepositoryProvider);
      final details = await api.getBusinessPartnerDetails(cardCode);

      if (!mounted) return;

      // Pre-fill from business partner if available
      if (details.emailAddress?.isNotEmpty == true && _emailController.text.isEmpty) {
        _emailController.text = details.emailAddress!;
      }

      if (details.phone1?.isNotEmpty == true && _phoneController.text.isEmpty) {
        _phoneController.text = details.phone1!;
      }

      // If there are BP addresses, try to use them
      if (details.bpAddresses.isNotEmpty) {
        final firstAddress = details.bpAddresses.first;
        if (firstAddress.street?.isNotEmpty == true) {
          _addressLine1Controller.text = firstAddress.street!;
        }
        if (firstAddress.block?.isNotEmpty == true) {
          _addressLine2Controller.text = firstAddress.block!;
        }

        // Try to match city from delivery places
        if (firstAddress.city?.isNotEmpty == true && _countries.isNotEmpty) {
          _selectCityByName(firstAddress.city!);
        }
      }
    } catch (e) {
      // Ignore errors - just don't pre-fill
    }
  }

  /// Select city by name and update suburbs
  void _selectCityByName(String cityName) {
    for (final country in _countries) {
      for (final city in country.cities) {
        if (city.name.toLowerCase() == cityName.toLowerCase()) {
          setState(() {
            _selectedCountry = country;
            _selectedCity = city;
            _selectedSuburb = null;
          });
          return;
        }
      }
    }
  }

  /// Build address from form fields
  DeliveryAddress _buildAddressFromForm() {
    return DeliveryAddress(
      firstName: _firstNameController.text,
      lastName: _lastNameController.text,
      streetAddress: _addressLine1Controller.text,
      city: _selectedCity?.name ?? '',
      state: _selectedCountry?.countryCode ?? 'ZW',
      postalCode: '',
      phoneNumber: _phoneController.text,
      label: _selectedSuburb?.name ?? _selectedCity?.name ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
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
          onPressed: () => _handleBack(),
        ),
        title: Text(
          _getStepTitle(),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          if (_currentStep != CheckoutStep.success &&
              _currentStep != CheckoutStep.processing &&
              _currentStep != CheckoutStep.failed)
            _buildStepIndicator(),
          Expanded(child: _buildStepContent()),
        ],
      ),
    );
  }

  String _getStepTitle() {
    switch (_currentStep) {
      case CheckoutStep.address:
        return 'Delivery Address';
      case CheckoutStep.payment:
        return 'Payment Method';
      case CheckoutStep.processing:
        return 'Processing';
      case CheckoutStep.success:
        return 'Order Confirmed';
      case CheckoutStep.failed:
        return 'Order Failed';
    }
  }

  void _handleBack() {
    switch (_currentStep) {
      case CheckoutStep.address:
        Navigator.pop(context);
        break;
      case CheckoutStep.payment:
        setState(() => _currentStep = CheckoutStep.address);
        break;
      case CheckoutStep.processing:
        break;
      case CheckoutStep.success:
        Navigator.pop(context);
        ref.read(checkoutProvider.notifier).reset();
        break;
      case CheckoutStep.failed:
        setState(() {
          _currentStep = CheckoutStep.payment;
          _errorMessage = null;
        });
        break;
    }
  }

  Widget _buildStepIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          _buildStepDot(1, 'Address', _currentStep.index >= 0),
          Expanded(child: _buildStepLine(_currentStep.index >= 1)),
          _buildStepDot(2, 'Payment', _currentStep.index >= 1),
          Expanded(child: _buildStepLine(_currentStep.index >= 2)),
          _buildStepDot(3, 'Confirm', _currentStep.index >= 2),
        ],
      ),
    );
  }

  Widget _buildStepDot(int step, String label, bool isActive) {
    final isCompleted = _currentStep.index > step - 1;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            gradient: isActive
                ? LinearGradient(colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.8)])
                : null,
            color: isActive ? null : const Color(0xFFF3F4F6),
            shape: BoxShape.circle,
            boxShadow: isActive
                ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 2))]
                : null,
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : Text(
                    '$step',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isActive ? Colors.white : AppColors.textTertiary,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isActive ? AppColors.primary : AppColors.textTertiary,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine(bool isActive) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: 3,
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary : const Color(0xFFE5E7EB),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case CheckoutStep.address:
        return _buildAddressStep();
      case CheckoutStep.payment:
        return _buildPaymentStep();
      case CheckoutStep.processing:
        return _buildProcessingStep();
      case CheckoutStep.success:
        return _buildSuccessStep();
      case CheckoutStep.failed:
        return _buildFailedStep();
    }
  }

  Widget _buildAddressStep() {
    final cartState = ref.watch(cartProvider);

    // Check if form is valid for continue button
    final isFormValid = _firstNameController.text.isNotEmpty &&
        _lastNameController.text.isNotEmpty &&
        _phoneController.text.isNotEmpty &&
        _addressLine1Controller.text.isNotEmpty &&
        _selectedCity != null;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: FadeTransition(
              opacity: _animController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildOrderSummaryCard(cartState),
                  const SizedBox(height: 24),

                  // Personal Details Section
                  _buildSectionHeader('Personal Details', Icons.person_outline),
                  const SizedBox(height: 14),
                  _buildPersonalDetailsCard(),
                  const SizedBox(height: 24),

                  // Address Section
                  _buildSectionHeader('Delivery Address', Icons.local_shipping_outlined),
                  const SizedBox(height: 14),
                  _buildAddressFormCard(),
                  const SizedBox(height: 24),

                  // Delivery Schedule Section
                  _buildDeliveryScheduleCard(),
                ],
              ),
            ),
          ),
        ),
        _buildContinueButton(
          label: 'Continue to Payment',
          onPressed: isFormValid
              ? () {
                  // Build address from form and set it
                  _selectedShippingAddress = _buildAddressFromForm();
                  _selectedBillingAddress = _selectedShippingAddress;
                  setState(() => _currentStep = CheckoutStep.payment);
                }
              : null,
        ),
      ],
    );
  }

  Widget _buildPersonalDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _firstNameController,
                  label: 'First Name',
                  icon: Icons.person_outline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _lastNameController,
                  label: 'Last Name',
                  icon: Icons.person_outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _emailController,
            label: 'Email',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _phoneController,
            label: 'Mobile Number',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
        ],
      ),
    );
  }

  Widget _buildAddressFormCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: _isLoadingPlaces
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          : Column(
              children: [
                _buildTextField(
                  controller: _addressLine1Controller,
                  label: 'Address Line 1',
                  icon: Icons.home_outlined,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _addressLine2Controller,
                  label: 'Address Line 2 (Optional)',
                  icon: Icons.home_outlined,
                ),
                const SizedBox(height: 16),

                // Country Dropdown
                _buildDropdownField<Country>(
                  label: 'Country',
                  icon: Icons.public,
                  value: _selectedCountry,
                  items: _countries,
                  itemLabel: (c) => c.countryName.isNotEmpty ? c.countryName : c.countryCode,
                  onChanged: (country) {
                    if (country != null) {
                      setState(() {
                        _selectedCountry = country;
                        _selectedCity = country.cities.isNotEmpty ? country.cities.first : null;
                        _selectedSuburb = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // City Dropdown
                _buildDropdownField<City>(
                  label: 'City',
                  icon: Icons.location_city,
                  value: _selectedCity,
                  items: _selectedCountry?.cities ?? [],
                  itemLabel: (c) => c.name,
                  onChanged: (city) {
                    if (city != null) {
                      setState(() {
                        _selectedCity = city;
                        _selectedSuburb = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Suburb Dropdown
                _buildDropdownField<Suburb>(
                  label: 'Suburb',
                  icon: Icons.map_outlined,
                  value: _selectedSuburb,
                  items: _selectedCity?.suburbs ?? [],
                  itemLabel: (s) => s.name,
                  onChanged: (suburb) {
                    setState(() {
                      _selectedSuburb = suburb;
                    });
                  },
                ),
              ],
            ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildDropdownField<T>({
    required String label,
    required IconData icon,
    required T? value,
    required List<T> items,
    required String Function(T) itemLabel,
    required void Function(T?) onChanged,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: items.contains(value) ? value : null,
      items: items
          .map((item) => DropdownMenuItem<T>(
                value: item,
                child: Text(itemLabel(item)),
              ))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, {VoidCallback? onAdd}) {
    return Row(
      children: [
        Container(width: 4, height: 18, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 10),
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF6B7280), letterSpacing: 1))),
        if (onAdd != null)
          GestureDetector(
            onTap: onAdd,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 16, color: AppColors.primary),
                  SizedBox(width: 4),
                  Text('Add New', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOrderSummaryCard(CartState cartState) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.headerDark, AppColors.headerDarker],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: AppColors.headerDark.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                const Text('Order Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                  child: Text('${cartState.itemCount} items', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildSummaryRow('Subtotal', '\$${cartState.subtotal.toStringAsFixed(2)}', Colors.white70),
            const SizedBox(height: 8),
            _buildSummaryRow('Delivery', '\$${cartState.deliveryFee.toStringAsFixed(2)}', Colors.white70),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Divider(color: Colors.white.withValues(alpha: 0.2)),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                Text('\$${cartState.total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 14, color: color)),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }

  // ignore: unused_element
  Widget _buildNoAddressCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB), style: BorderStyle.solid),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.location_off_outlined, size: 36, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          const Text('No addresses saved', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text('Add an address to continue', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _buildAddressCard(DeliveryAddress address, {required bool isShipping}) {
    final isSelected = isShipping ? _selectedShippingAddress?.id == address.id : _selectedBillingAddress?.id == address.id;
    
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() {
          if (isShipping) {
            _selectedShippingAddress = address;
            if (_sameAsShipping) _selectedBillingAddress = address;
          } else {
            _selectedBillingAddress = address;
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? AppColors.primary : const Color(0xFFE5E7EB), width: isSelected ? 2 : 1),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                address.label?.toLowerCase() == 'home' ? Icons.home_rounded : Icons.business_rounded,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(address.label ?? 'Address', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      if (address.isDefault) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                          child: const Text('Default', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.primary)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${address.street}${address.city.isNotEmpty ? ', ${address.city}' : ''}',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? AppColors.primary : const Color(0xFFD1D5DB), width: 2),
              ),
              child: isSelected ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    );
  }

  // ignore: unused_element
  Widget _buildBillingCheckbox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 3))],
      ),
      child: Row(
        children: [
          Transform.scale(
            scale: 1.2,
            child: Checkbox(
              value: _sameAsShipping,
              onChanged: (value) {
                HapticFeedback.lightImpact();
                setState(() {
                  _sameAsShipping = value ?? true;
                  if (_sameAsShipping) _selectedBillingAddress = _selectedShippingAddress;
                });
              },
              activeColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
          ),
          const Expanded(child: Text('Billing address same as shipping', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textPrimary))),
        ],
      ),
    );
  }

  Widget _buildDeliveryScheduleCard() {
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.schedule, color: Color(0xFF8B5CF6), size: 22),
              ),
              const SizedBox(width: 14),
              const Expanded(child: Text('Schedule Delivery', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
              Switch(
                value: _isScheduledDelivery,
                onChanged: (value) {
                  HapticFeedback.lightImpact();
                  setState(() => _isScheduledDelivery = value);
                },
                activeThumbColor: const Color(0xFF8B5CF6),
              ),
            ],
          ),
          if (_isScheduledDelivery) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _buildDateTimePicker(
                    icon: Icons.calendar_today,
                    label: _scheduledDate != null ? '${_scheduledDate!.day}/${_scheduledDate!.month}/${_scheduledDate!.year}' : 'Select Date',
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().add(const Duration(days: 1)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                      );
                      if (date != null) setState(() => _scheduledDate = date);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDateTimePicker(
                    icon: Icons.access_time,
                    label: _scheduledTime != null ? _scheduledTime!.format(context) : 'Select Time',
                    onTap: () => _showTimeSlotPicker(),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateTimePicker({required IconData icon, required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
          ],
        ),
      ),
    );
  }

  void _showTimeSlotPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 14),
            Container(width: 44, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Select Time Slot', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            ),
            SizedBox(
              height: 200,
              child: ListView.builder(
                itemCount: _deliveryTimeSlots.length,
                itemBuilder: (context, index) {
                  final slot = _deliveryTimeSlots[index];
                  return ListTile(
                    leading: const Icon(Icons.access_time, color: AppColors.primary),
                    title: Text(slot.format(context)),
                    onTap: () {
                      setState(() => _scheduledTime = slot);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentStep() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader('Payment Method', Icons.payment_outlined),
                const SizedBox(height: 14),
                _buildWalletPaymentOption(),
                _buildPaymentOptionWithImage(PaymentMethod.cashOnDelivery, 'Cash on Delivery', 'assets/cash.jpeg', AppColors.primary),
                _buildPaymentOptionWithImage(PaymentMethod.ecocash, 'EcoCash', 'assets/ecocash.jpeg', const Color(0xFF00A651)),
                _buildPaymentOptionWithImage(PaymentMethod.innBucks, 'InnBucks', 'assets/innbucks.jpeg', const Color(0xFF0066CC)),
                _buildPaymentOptionWithImage(PaymentMethod.payNow, 'PayNow', 'assets/paynow.png', const Color(0xFF8B5CF6)),
                if (_selectedPaymentMethod == PaymentMethod.ecocash || _selectedPaymentMethod == PaymentMethod.innBucks) ...[
                  const SizedBox(height: 20),
                  _buildPhoneInputCard(),
                ],
              ],
            ),
          ),
        ),
        _buildContinueButton(
          label: 'Place Order',
          onPressed: () => _processOrder(),
        ),
      ],
    );
  }

  Widget _buildWalletPaymentOption() {
    final walletAsync = ref.watch(walletBalanceProvider);
    final isSelected = _selectedPaymentMethod == PaymentMethod.account;
    const color = AppColors.headerDark;

    return walletAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (wallet) {
        if (wallet == null || wallet.balance <= 0) return const SizedBox.shrink();

        final cartState = ref.watch(cartProvider);
        final hasEnoughBalance = wallet.balance >= cartState.total;

        return GestureDetector(
          onTap: hasEnoughBalance
              ? () {
                  HapticFeedback.lightImpact();
                  setState(() => _selectedPaymentMethod = PaymentMethod.account);
                }
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? color : const Color(0xFFE5E7EB),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 3))],
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.headerDark, AppColors.headerDarker],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('SnappyFresh Wallet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            'Balance: ${wallet.currency} ${wallet.balance.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: hasEnoughBalance ? const Color(0xFF10B981) : AppColors.error,
                            ),
                          ),
                          if (!hasEnoughBalance) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Insufficient',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.error),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isSelected ? color : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(color: isSelected ? color : const Color(0xFFD1D5DB), width: 2),
                  ),
                  child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaymentOptionWithImage(PaymentMethod method, String label, String imagePath, Color color) {
    final isSelected = _selectedPaymentMethod == method;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => _selectedPaymentMethod = method);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? color : const Color(0xFFE5E7EB), width: isSelected ? 2 : 1),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.payment,
                    color: color,
                    size: 24,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    _getPaymentDescription(method),
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected ? color : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? color : const Color(0xFFD1D5DB), width: 2),
              ),
              child: isSelected ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    );
  }

  String _getPaymentDescription(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cashOnDelivery:
        return 'Pay when you receive your order';
      case PaymentMethod.ecocash:
        return 'Pay via EcoCash mobile money';
      case PaymentMethod.innBucks:
        return 'Pay via InnBucks wallet';
      case PaymentMethod.payNow:
        return 'Pay online with card or bank';
      case PaymentMethod.account:
        return 'Pay from your account balance';
    }
  }

  Widget _buildPhoneInputCard() {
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
          const Text('Phone Number', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              hintText: 'Enter your phone number',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
              prefixIcon: const Icon(Icons.phone_outlined, color: AppColors.textTertiary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProcessingStep() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3),
            ),
            const SizedBox(height: 32),
            const Text('Processing Order...', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            const SizedBox(height: 12),
            const Text('Please wait while we process your order', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessStep() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(color: const Color(0xFF10B981).withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_rounded, size: 72, color: Color(0xFF10B981)),
            ),
            const SizedBox(height: 32),
            const Text('Order Confirmed!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 12),
            const Text('Your order has been placed successfully', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ref.read(checkoutProvider.notifier).reset();
                  ref.read(cartProvider.notifier).clearCart();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Continue Shopping', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFailedStep() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.error_outline_rounded, size: 72, color: AppColors.error),
            ),
            const SizedBox(height: 32),
            const Text('Order Failed', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 12),
            Text(_errorMessage ?? 'Something went wrong', textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: AppColors.textSecondary)),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => setState(() {
                  _currentStep = CheckoutStep.payment;
                  _errorMessage = null;
                }),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Try Again', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContinueButton({required String label, VoidCallback? onPressed}) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: onPressed != null ? () {
            HapticFeedback.lightImpact();
            onPressed();
          } : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
            disabledBackgroundColor: Colors.grey[300],
          ),
          child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Future<void> _processOrder() async {
    if (_selectedShippingAddress == null) {
      setState(() {
        _errorMessage = 'Please select a shipping address';
        _currentStep = CheckoutStep.failed;
      });
      return;
    }

    // Validate phone number for payment methods that require it
    if (_selectedPaymentMethod.requiresPhoneNumber && _phoneController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your phone number for ${_selectedPaymentMethod.displayName}';
        _currentStep = CheckoutStep.failed;
      });
      return;
    }

    setState(() {
      _currentStep = CheckoutStep.processing;
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final checkoutNotifier = ref.read(checkoutProvider.notifier);

      // Set the payment method in the checkout provider
      checkoutNotifier.setPaymentMethod(_selectedPaymentMethod);

      // Process the checkout - pass suburb from the form dropdown
      // Angular uses suburb from the checkout form (billSuburb/shipSuburb)
      final shippingSuburb = _selectedSuburb?.name ?? _selectedCity?.name ?? _selectedShippingAddress!.city;

      final result = await checkoutNotifier.processCheckout(
        billingAddress: _sameAsShipping ? _selectedShippingAddress! : (_selectedBillingAddress ?? _selectedShippingAddress!),
        shippingAddress: _selectedShippingAddress!,
        comments: _isScheduledDelivery && _scheduledDate != null
            ? 'Scheduled delivery: ${_scheduledDate!.day}/${_scheduledDate!.month}/${_scheduledDate!.year}${_scheduledTime != null ? ' at ${_scheduledTime!.format(context)}' : ''}'
            : null,
        paymentPhoneNumber: _phoneController.text.isNotEmpty ? _phoneController.text : null,
        suburb: shippingSuburb,
      );

      if (!mounted) return;

      if (result != null) {
        _createdOrder = result.order;
        _paymentResult = result.paymentResult;
        _cartId = result.cartId;

        // Handle payment result based on payment method
        if (_paymentResult != null) {
          if (_selectedPaymentMethod == PaymentMethod.payNow && _paymentResult!.redirectUrl.isNotEmpty) {
            // Show PayNow redirect WebView - matching Angular: window.open(response.redirectLink, "_blank")
            await _showPaymentWebView(_paymentResult!.redirectUrl);
            // After PayNow WebView closes, show success
          } else if (_selectedPaymentMethod == PaymentMethod.innBucks && _paymentResult!.paymentCode.isNotEmpty) {
            // Show InnBucks code dialog and poll for status
            await _showInnBucksCodeDialog(_paymentResult!.paymentCode);
            return; // Don't show success yet - wait for polling
          }
        }

        // EcoCash: Show pending dialog to inform user to approve payment on their phone
        // The API sends payment request to user's phone during order creation
        // Angular shows loading spinner with "Please complete your order on your mobile device"
        if (_selectedPaymentMethod == PaymentMethod.ecocash) {
          await _showEcoCashPendingDialog();
          return; // Dialog handles navigation to success/failed
        }

        // Cash on Delivery and Account payments are handled server-side
        // Show success immediately after order creation

        setState(() {
          _currentStep = CheckoutStep.success;
          _isProcessing = false;
        });
      } else {
        final checkoutState = ref.read(checkoutProvider);
        setState(() {
          _errorMessage = checkoutState.error ?? 'Failed to process order';
          _currentStep = CheckoutStep.failed;
          _isProcessing = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _currentStep = CheckoutStep.failed;
        _isProcessing = false;
      });
    }
  }

  Future<void> _showPaymentWebView(String url) async {
    if (!mounted) return;

    // PayNow brand color
    const payNowColor = Color(0xFF1E88E5);

    // Create and configure WebViewController before showing dialog
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            debugPrint('PayNow loading: $url');
          },
          onPageFinished: (String url) {
            debugPrint('PayNow loaded: $url');
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('PayNow error: ${error.description}');
          },
        ),
      )
      ..loadRequest(Uri.parse(url));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.92,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: payNowColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/paynow.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.payment_rounded,
                          color: payNowColor,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PayNow',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        Text(
                          'Complete your payment securely',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFF3F4F6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF6B7280),
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            // Divider
            Container(
              height: 1,
              color: const Color(0xFFF3F4F6),
            ),
            // WebView
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                child: WebViewWidget(controller: controller),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showInnBucksCodeDialog(String code) async {
    if (!mounted) return;

    // InnBucks brand colors
    const innBucksOrange = Color(0xFFFF6B00);
    const innBucksDark = Color(0xFF1A1A1A);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 24),
                // InnBucks logo/icon
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        innBucksOrange,
                        innBucksOrange.withValues(alpha: 0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: innBucksOrange.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/innbucks.jpeg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'InnBucks Payment',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: innBucksDark,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter this code in your InnBucks app\nor dial *569#',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                // Code display
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: innBucksOrange.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Your Code',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        code,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: innBucksOrange,
                          letterSpacing: 6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Confirm button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _pollInnBucksPayment();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: innBucksOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'I\'ve Entered the Code',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Cancel button
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() {
                      _errorMessage = 'Payment cancelled';
                      _currentStep = CheckoutStep.failed;
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey[500],
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pollInnBucksPayment() async {
    if (_paymentResult == null) return;

    _pollAttempts = 0;

    while (_pollAttempts < maxPollAttempts && mounted) {
      await Future.delayed(const Duration(seconds: 3));
      _pollAttempts++;

      try {
        final checkoutNotifier = ref.read(checkoutProvider.notifier);
        final status = await checkoutNotifier.checkPaymentStatus(
          method: 'InnBucks',
          reference: _paymentResult!.paymentReference,
          code: _paymentResult!.paymentCode,
        );

        if (status != null && (status.isPaid || status.isClaimed)) {
          // Payment confirmed - now finalize the order by calling the API
          // This matches the web version which calls createOrderApi(response.invoice) after InnBucks is claimed
          if (_paymentResult!.invoice != null) {
            try {
              final api = ref.read(apiRepositoryProvider);
              final order = await api.finalizeOrderFromInvoice(_paymentResult!.invoice!);
              if (mounted) {
                setState(() {
                  _createdOrder = order;
                  _currentStep = CheckoutStep.success;
                });
              }
            } catch (e) {
              if (mounted) {
                setState(() {
                  _errorMessage = 'Payment received but failed to create order: $e';
                  _currentStep = CheckoutStep.failed;
                });
              }
            }
          } else {
            // No invoice data available, just show success (order was already created)
            if (mounted) {
              setState(() => _currentStep = CheckoutStep.success);
            }
          }
          return;
        }
      } catch (_) {
        // Continue polling
      }
    }

    // If we've exhausted all attempts
    if (mounted && _currentStep != CheckoutStep.success) {
      setState(() {
        _errorMessage = 'Payment verification timed out. Please check your InnBucks app.';
        _currentStep = CheckoutStep.failed;
      });
    }
  }

  Future<void> _showEcoCashPendingDialog() async {
    if (!mounted) return;

    // EcoCash brand colors
    const ecocashGreen = Color(0xFF00A651);
    const ecocashDark = Color(0xFF1A1A1A);

    final phoneNumber = _phoneController.text;
    final cartState = ref.read(cartProvider);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 24),
                // EcoCash logo/icon
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        ecocashGreen,
                        ecocashGreen.withValues(alpha: 0.85),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: ecocashGreen.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/ecocash.jpeg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.phone_android_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Approve Payment',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: ecocashDark,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'A payment request has been sent to',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  phoneNumber.isNotEmpty ? phoneNumber : 'your EcoCash number',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ecocashDark,
                  ),
                ),
                const SizedBox(height: 20),
                // Amount display
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: ecocashGreen.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: ecocashGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.phone_iphone_rounded,
                          color: ecocashGreen,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Enter your PIN',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Check your phone for the prompt',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: ecocashDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '\$${cartState.total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: ecocashGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Confirm button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      setState(() {
                        _currentStep = CheckoutStep.success;
                        _isProcessing = false;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ecocashGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'I\'ve Approved',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Cancel button
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() {
                      _errorMessage = 'Payment cancelled';
                      _currentStep = CheckoutStep.failed;
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey[500],
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
