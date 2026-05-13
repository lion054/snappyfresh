import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappyfresh/models/models.dart';
import 'package:snappyfresh/providers/auth_provider.dart';

const _addressesStorageKey = 'saved_addresses';

// User profile provider
final userProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.user == null || authState.isGuest) {
    return null;
  }

  final api = ref.watch(apiRepositoryProvider);
  return api.getCustomerProfile(authState.user!.cardCode);
});

// Addresses state
class AddressesState {
  final List<DeliveryAddress> addresses;
  final bool isLoading;
  final String? error;

  const AddressesState({
    this.addresses = const [],
    this.isLoading = false,
    this.error,
  });

  AddressesState copyWith({
    List<DeliveryAddress>? addresses,
    bool? isLoading,
    String? error,
  }) {
    return AddressesState(
      addresses: addresses ?? this.addresses,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  DeliveryAddress? get defaultAddress {
    try {
      return addresses.firstWhere((a) => a.isDefault);
    } catch (_) {
      return addresses.isNotEmpty ? addresses.first : null;
    }
  }
}

// Addresses notifier with server sync, local fallback, and persistence
class AddressesNotifier extends StateNotifier<AddressesState> {
  final Ref _ref;
  int _localIdCounter = 0;

  AddressesNotifier(this._ref) : super(const AddressesState()) {
    _loadSavedAddresses();
  }

  String? get _cardCode {
    final authState = _ref.read(authProvider);
    if (authState.isAuthenticated && authState.user != null && !authState.isGuest) {
      return authState.user!.cardCode;
    }
    return null;
  }

  String _generateLocalId() {
    _localIdCounter++;
    return 'local_${DateTime.now().millisecondsSinceEpoch}_$_localIdCounter';
  }

  // Load addresses from local storage first, then fetch from server
  Future<void> _loadSavedAddresses() async {
    state = state.copyWith(isLoading: true);

    // Load from local storage first
    try {
      final prefs = await SharedPreferences.getInstance();
      final addressesJson = prefs.getString(_addressesStorageKey);
      if (addressesJson != null) {
        final addressesList = jsonDecode(addressesJson) as List<dynamic>;
        final addresses = addressesList
            .map((a) => DeliveryAddress.fromJson(a as Map<String, dynamic>))
            .toList();
        state = state.copyWith(addresses: addresses, isLoading: false);
      }
    } catch (_) {
      // Ignore local storage errors
    }

    // Then try to sync with server
    await fetchAddresses();
  }

  // Save addresses to local storage
  Future<void> _saveAddresses() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final addressesJson = jsonEncode(state.addresses.map((a) => a.toJson()).toList());
      await prefs.setString(_addressesStorageKey, addressesJson);
    } catch (_) {
      // Silently fail
    }
  }

  Future<void> fetchAddresses() async {
    final cardCode = _cardCode;
    if (cardCode == null) {
      state = state.copyWith(isLoading: false, error: null);
      return;
    }

    state = state.copyWith(isLoading: true, error: null);

    try {
      final api = _ref.read(apiRepositoryProvider);
      final serverAddresses = await api.getCustomerAddresses(cardCode);

      // Merge server addresses with any local-only addresses
      final localAddresses = state.addresses.where((a) => a.id?.startsWith('local_') == true).toList();
      final mergedAddresses = [...serverAddresses, ...localAddresses];

      state = AddressesState(addresses: mergedAddresses, isLoading: false);
      _saveAddresses();
    } catch (_) {
      state = state.copyWith(isLoading: false, error: null);
    }
  }

  Future<void> addAddress(DeliveryAddress address) async {
    state = state.copyWith(isLoading: true, error: null);

    final cardCode = _cardCode;
    DeliveryAddress newAddress;

    if (cardCode != null) {
      try {
        final api = _ref.read(apiRepositoryProvider);
        newAddress = await api.addCustomerAddress(
          cardCode: cardCode,
          address: address,
        );
      } catch (_) {
        newAddress = address.copyWith(id: _generateLocalId());
      }
    } else {
      newAddress = address.copyWith(id: _generateLocalId());
    }

    final updatedAddress = state.addresses.isEmpty
        ? newAddress.copyWith(isDefault: true)
        : newAddress;

    List<DeliveryAddress> updatedAddresses;
    if (updatedAddress.isDefault) {
      updatedAddresses = state.addresses.map((a) => a.copyWith(isDefault: false)).toList();
      updatedAddresses.add(updatedAddress);
    } else {
      updatedAddresses = [...state.addresses, updatedAddress];
    }

    state = AddressesState(addresses: updatedAddresses);
    _saveAddresses();
  }

  Future<void> updateAddress(DeliveryAddress address) async {
    state = state.copyWith(isLoading: true, error: null);

    final cardCode = _cardCode;
    final isLocalAddress = address.id?.startsWith('local_') == true;
    DeliveryAddress updatedAddress;

    if (cardCode != null && !isLocalAddress && address.id != null) {
      try {
        final api = _ref.read(apiRepositoryProvider);
        updatedAddress = await api.updateCustomerAddress(
          cardCode: cardCode,
          addressId: address.id!,
          address: address,
        );
      } catch (_) {
        updatedAddress = address;
      }
    } else {
      updatedAddress = address;
    }

    final updatedAddresses = state.addresses.map((a) {
      if (a.id == updatedAddress.id) {
        return updatedAddress;
      }
      if (updatedAddress.isDefault && a.isDefault) {
        return a.copyWith(isDefault: false);
      }
      return a;
    }).toList();

    state = AddressesState(addresses: updatedAddresses);
    _saveAddresses();
  }

  Future<void> removeAddress(String id) async {
    state = state.copyWith(isLoading: true, error: null);

    final cardCode = _cardCode;
    final isLocalAddress = id.startsWith('local_');

    if (cardCode != null && !isLocalAddress) {
      try {
        final api = _ref.read(apiRepositoryProvider);
        await api.deleteCustomerAddress(cardCode: cardCode, addressId: id);
      } catch (_) {
        // Continue with local delete
      }
    }

    final removedAddress = state.addresses.firstWhere((a) => a.id == id, orElse: () => state.addresses.first);
    var updatedAddresses = state.addresses.where((a) => a.id != id).toList();

    if (removedAddress.isDefault && updatedAddresses.isNotEmpty) {
      updatedAddresses = [
        updatedAddresses.first.copyWith(isDefault: true),
        ...updatedAddresses.skip(1),
      ];
    }

    state = AddressesState(addresses: updatedAddresses);
    _saveAddresses();
  }

  Future<void> setDefaultAddress(String id) async {
    state = state.copyWith(isLoading: true, error: null);

    final cardCode = _cardCode;
    final isLocalAddress = id.startsWith('local_');

    if (cardCode != null && !isLocalAddress) {
      try {
        final api = _ref.read(apiRepositoryProvider);
        await api.setDefaultAddress(cardCode: cardCode, addressId: id);
      } catch (_) {
        // Continue with local update
      }
    }

    final updatedAddresses = state.addresses.map((a) {
      return a.copyWith(isDefault: a.id == id);
    }).toList();

    state = AddressesState(addresses: updatedAddresses);
    _saveAddresses();
  }

  void addLocalAddress(DeliveryAddress address) {
    final newAddress = address.copyWith(
      id: _generateLocalId(),
      isDefault: state.addresses.isEmpty,
    );

    List<DeliveryAddress> updatedAddresses;
    if (newAddress.isDefault) {
      updatedAddresses = state.addresses.map((a) => a.copyWith(isDefault: false)).toList();
      updatedAddresses.add(newAddress);
    } else {
      updatedAddresses = [...state.addresses, newAddress];
    }

    state = AddressesState(addresses: updatedAddresses);
    _saveAddresses();
  }

  // Alias for backward compatibility
  Future<void> deleteAddress(String id) => removeAddress(id);
}

final addressesProvider = StateNotifierProvider<AddressesNotifier, AddressesState>((ref) {
  ref.listen(authProvider, (previous, next) {
    if (previous?.isAuthenticated != next.isAuthenticated ||
        previous?.user?.cardCode != next.user?.cardCode) {
      ref.invalidateSelf();
    }
  });
  return AddressesNotifier(ref);
});

// Statement filter period enum
enum StatementPeriod {
  week,
  month,
  quarter,
  year,
}

// Statements params with date range
class StatementsParams {
  final StatementPeriod period;
  final DateTime? customStartDate;
  final DateTime? customEndDate;

  const StatementsParams({
    this.period = StatementPeriod.month,
    this.customStartDate,
    this.customEndDate,
  });

  DateTime get startDate {
    if (customStartDate != null) return customStartDate!;
    final now = DateTime.now();
    switch (period) {
      case StatementPeriod.week:
        return now.subtract(const Duration(days: 7));
      case StatementPeriod.month:
        return DateTime(now.year, now.month - 1, now.day);
      case StatementPeriod.quarter:
        return DateTime(now.year, now.month - 3, now.day);
      case StatementPeriod.year:
        return DateTime(now.year - 1, now.month, now.day);
    }
  }

  DateTime get endDate => customEndDate ?? DateTime.now();

  String get periodLabel {
    switch (period) {
      case StatementPeriod.week:
        return 'This Week';
      case StatementPeriod.month:
        return 'This Month';
      case StatementPeriod.quarter:
        return 'This Quarter';
      case StatementPeriod.year:
        return 'This Year';
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatementsParams &&
          period == other.period &&
          customStartDate == other.customStartDate &&
          customEndDate == other.customEndDate;

  @override
  int get hashCode => period.hashCode ^ customStartDate.hashCode ^ customEndDate.hashCode;
}

// Account statements provider
final statementsProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.user == null || authState.isGuest) {
    return null;
  }

  final api = ref.watch(apiRepositoryProvider);
  return api.getAccountStatements(cardCode: authState.user!.cardCode);
});

// Statements provider with date filter
final filteredStatementsProvider = FutureProvider.family<Map<String, dynamic>?, StatementsParams>((ref, params) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.user == null || authState.isGuest) {
    return null;
  }

  final api = ref.watch(apiRepositoryProvider);
  return api.getAccountStatements(
    cardCode: authState.user!.cardCode,
    startDate: params.startDate,
    endDate: params.endDate,
  );
});

// Payment history provider with pagination
class PaymentHistoryParams {
  final int pageSize;
  final int pageNumber;

  const PaymentHistoryParams({
    this.pageSize = 20,
    this.pageNumber = 1,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaymentHistoryParams &&
          pageSize == other.pageSize &&
          pageNumber == other.pageNumber;

  @override
  int get hashCode => pageSize.hashCode ^ pageNumber.hashCode;
}

final paymentHistoryProvider = FutureProvider.family<PaymentHistoryResponse, PaymentHistoryParams>((ref, params) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.isGuest) {
    return PaymentHistoryResponse.empty();
  }

  final api = ref.watch(apiRepositoryProvider);
  final data = await api.getPaymentHistory(
    pageSize: params.pageSize,
    pageNumber: params.pageNumber,
  );

  return PaymentHistoryResponse.fromJson(data);
});

// Payment history response model
class PaymentHistoryResponse {
  final int recordCount;
  final int pageCount;
  final int pageNumber;
  final List<PaymentRecord> payments;

  PaymentHistoryResponse({
    required this.recordCount,
    required this.pageCount,
    required this.pageNumber,
    required this.payments,
  });

  factory PaymentHistoryResponse.empty() => PaymentHistoryResponse(
    recordCount: 0,
    pageCount: 0,
    pageNumber: 1,
    payments: [],
  );

  factory PaymentHistoryResponse.fromJson(Map<String, dynamic> json) {
    final values = json['values'] as List<dynamic>? ?? [];
    return PaymentHistoryResponse(
      recordCount: json['recordCount'] ?? 0,
      pageCount: json['pageCount'] ?? 0,
      pageNumber: json['pageNumber'] ?? 1,
      payments: values.map((v) => PaymentRecord.fromJson(v as Map<String, dynamic>)).toList(),
    );
  }
}

// Payment record model
class PaymentRecord {
  final int docEntry;
  final int docNum;
  final DateTime docDate;
  final String docCurrency;
  final double transferSum;
  final String? paymentMethod;
  final String? paymentReference;
  final String? cardCode;
  final String? cardName;
  final String? status;

  PaymentRecord({
    required this.docEntry,
    required this.docNum,
    required this.docDate,
    required this.docCurrency,
    required this.transferSum,
    this.paymentMethod,
    this.paymentReference,
    this.cardCode,
    this.cardName,
    this.status,
  });

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      docEntry: json['docEntry'] ?? json['DocEntry'] ?? 0,
      docNum: json['docNum'] ?? json['DocNum'] ?? 0,
      docDate: DateTime.tryParse(json['docDate'] ?? json['DocDate'] ?? '') ?? DateTime.now(),
      docCurrency: json['docCurrency'] ?? json['DocCurrency'] ?? 'USD',
      transferSum: (json['transferSum'] ?? json['TransferSum'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: json['paymentMethod'] ?? json['uPaymentMethod'] ?? json['U_PaymentMethod'],
      paymentReference: json['paymentReference'] ?? json['uPaymentReference'] ?? json['U_PaymentReference'],
      cardCode: json['cardCode'] ?? json['CardCode'],
      cardName: json['cardName'] ?? json['CardName'],
      status: json['documentStatus'] ?? json['DocumentStatus'] ?? json['status'],
    );
  }

  bool get isConfirmed => status?.toLowerCase() == 'closed' || status?.toLowerCase() == 'confirmed';
  bool get isPending => status?.toLowerCase() == 'open' || status?.toLowerCase() == 'pending';

  // Alias for backward compatibility
  double get docTotal => transferSum;
}

// Default address provider
final defaultAddressProvider = Provider<DeliveryAddress?>((ref) {
  return ref.watch(addressesProvider).defaultAddress;
});

// Wallet balance data model
class WalletBalance {
  final double balance;
  final String currency;
  final double totalSpent;
  final double totalCredits;
  final List<Map<String, dynamic>> recentTransactions;

  const WalletBalance({
    this.balance = 0.0,
    this.currency = 'USD',
    this.totalSpent = 0.0,
    this.totalCredits = 0.0,
    this.recentTransactions = const [],
  });

  factory WalletBalance.fromStatements(Map<String, dynamic> data) {
    final closingBalance = (data['closingBalance'] as num?)?.toDouble() ?? 0.0;
    final currency = data['currency'] as String? ?? 'USD';

    final lines = data['lines'] as List<dynamic>? ?? [];
    final transactions = lines.map((line) {
      final lineMap = line as Map<String, dynamic>;
      final debit = (lineMap['debit'] as num?)?.toDouble() ?? 0.0;
      final credit = (lineMap['credit'] as num?)?.toDouble() ?? 0.0;
      return {
        'type': credit > 0 ? 'credit' : 'debit',
        'title': lineMap['remarks'] ?? lineMap['description'] ?? 'Transaction',
        'description': lineMap['remarks'] ?? lineMap['description'] ?? '',
        'date': lineMap['docDate'] ?? lineMap['date'] ?? '',
        'amount': credit > 0 ? credit : debit,
      };
    }).toList();

    double totalSpent = 0.0;
    double totalCredits = 0.0;
    for (final line in lines) {
      final lineMap = line as Map<String, dynamic>;
      totalSpent += (lineMap['debit'] as num?)?.toDouble() ?? 0.0;
      totalCredits += (lineMap['credit'] as num?)?.toDouble() ?? 0.0;
    }

    return WalletBalance(
      balance: closingBalance,
      currency: currency,
      totalSpent: totalSpent,
      totalCredits: totalCredits,
      recentTransactions: transactions.take(10).toList().cast<Map<String, dynamic>>(),
    );
  }
}

// Wallet balance provider
final walletBalanceProvider = FutureProvider<WalletBalance?>((ref) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.user == null || authState.isGuest) {
    return null;
  }

  try {
    final api = ref.watch(apiRepositoryProvider);
    final data = await api.getAccountStatements(cardCode: authState.user!.cardCode);
    return WalletBalance.fromStatements(data);
  } catch (_) {
    return const WalletBalance();
  }
});

// ==================== INVOICES ====================

class InvoicesParams {
  final int pageSize;
  final int pageNumber;

  const InvoicesParams({
    this.pageSize = 20,
    this.pageNumber = 1,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoicesParams &&
          pageSize == other.pageSize &&
          pageNumber == other.pageNumber;

  @override
  int get hashCode => pageSize.hashCode ^ pageNumber.hashCode;
}

// Invoices list provider with pagination
final invoicesProvider = FutureProvider.family<InvoicesResponse, InvoicesParams>((ref, params) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.isGuest) {
    return InvoicesResponse.empty();
  }

  final api = ref.watch(apiRepositoryProvider);
  final data = await api.getInvoicesWithPagination(
    pageSize: params.pageSize,
    pageNumber: params.pageNumber,
  );

  return InvoicesResponse.fromJson(data);
});

// Single invoice detail provider
final invoiceDetailProvider = FutureProvider.family<InvoiceDetail?, int>((ref, docEntry) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.isGuest) {
    return null;
  }

  final api = ref.watch(apiRepositoryProvider);
  final data = await api.getInvoiceDetail(docEntry);
  return InvoiceDetail.fromJson(data);
});

// Invoices response model
class InvoicesResponse {
  final int recordCount;
  final int pageCount;
  final int pageNumber;
  final List<InvoiceSummary> invoices;

  InvoicesResponse({
    required this.recordCount,
    required this.pageCount,
    required this.pageNumber,
    required this.invoices,
  });

  factory InvoicesResponse.empty() => InvoicesResponse(
    recordCount: 0,
    pageCount: 0,
    pageNumber: 1,
    invoices: [],
  );

  factory InvoicesResponse.fromJson(Map<String, dynamic> json) {
    final values = json['values'] as List<dynamic>? ?? [];
    return InvoicesResponse(
      recordCount: json['recordCount'] ?? 0,
      pageCount: json['pageCount'] ?? 0,
      pageNumber: json['pageNumber'] ?? 1,
      invoices: values.map((v) => InvoiceSummary.fromJson(v as Map<String, dynamic>)).toList(),
    );
  }
}

// Invoice summary for list view
class InvoiceSummary {
  final int docEntry;
  final int docNum;
  final DateTime docDate;
  final String docCurrency;
  final String docStatus;
  final double docTotal;
  final double paidToDate;
  final double vatSum;
  final String? trackingNumber;

  InvoiceSummary({
    required this.docEntry,
    required this.docNum,
    required this.docDate,
    required this.docCurrency,
    required this.docStatus,
    required this.docTotal,
    required this.paidToDate,
    required this.vatSum,
    this.trackingNumber,
  });

  factory InvoiceSummary.fromJson(Map<String, dynamic> json) {
    return InvoiceSummary(
      docEntry: json['docEntry'] ?? json['DocEntry'] ?? 0,
      docNum: json['docNum'] ?? json['DocNum'] ?? 0,
      docDate: DateTime.tryParse(json['docDate'] ?? json['DocDate'] ?? '') ?? DateTime.now(),
      docCurrency: json['docCurrency'] ?? json['DocCurrency'] ?? 'USD',
      docStatus: json['documentStatus'] ?? json['DocumentStatus'] ?? json['docStatus'] ?? 'Open',
      docTotal: (json['docTotal'] ?? json['DocTotal'] as num?)?.toDouble() ?? 0.0,
      paidToDate: (json['paidToDate'] ?? json['PaidToDate'] as num?)?.toDouble() ?? 0.0,
      vatSum: (json['vatSum'] ?? json['VatSum'] as num?)?.toDouble() ?? 0.0,
      trackingNumber: json['trackingNumber'] ?? json['TrackingNumber'],
    );
  }

  bool get isPaid => paidToDate >= docTotal;
  double get balance => docTotal - paidToDate;

  // Alias for backward compatibility
  DateTime get docDueDate => docDate;
}

// Invoice detail for single view
class InvoiceDetail {
  final int docEntry;
  final int docNum;
  final DateTime docDate;
  final String docCurrency;
  final String docStatus;
  final double docTotal;
  final double paidToDate;
  final double vatSum;
  final String? trackingNumber;
  final List<InvoiceLine> lines;
  final List<InvoiceExpense> expenses;
  final String? cardCode;
  final String? cardName;

  InvoiceDetail({
    required this.docEntry,
    required this.docNum,
    required this.docDate,
    required this.docCurrency,
    required this.docStatus,
    required this.docTotal,
    required this.paidToDate,
    required this.vatSum,
    this.trackingNumber,
    required this.lines,
    required this.expenses,
    this.cardCode,
    this.cardName,
  });

  factory InvoiceDetail.fromJson(Map<String, dynamic> json) {
    final documentLines = json['documentLines'] as List<dynamic>? ?? [];
    final additionalExpenses = json['documentAdditionalExpenses'] as List<dynamic>? ?? [];

    return InvoiceDetail(
      docEntry: json['docEntry'] ?? 0,
      docNum: json['docNum'] ?? 0,
      docDate: DateTime.tryParse(json['docDate'] ?? '') ?? DateTime.now(),
      docCurrency: json['docCurrency'] ?? 'USD',
      docStatus: json['documentStatus'] ?? json['docStatus'] ?? 'Open',
      docTotal: (json['docTotal'] as num?)?.toDouble() ?? 0.0,
      paidToDate: (json['paidToDate'] as num?)?.toDouble() ?? 0.0,
      vatSum: (json['vatSum'] as num?)?.toDouble() ?? 0.0,
      trackingNumber: json['trackingNumber'],
      lines: documentLines.map((l) => InvoiceLine.fromJson(l as Map<String, dynamic>)).toList(),
      expenses: additionalExpenses.map((e) => InvoiceExpense.fromJson(e as Map<String, dynamic>)).toList(),
      cardCode: json['cardCode'],
      cardName: json['cardName'],
    );
  }

  bool get isPaid => paidToDate >= docTotal;
  double get balance => docTotal - paidToDate;

  double get deliveryFee {
    return expenses.fold(0.0, (sum, e) => sum + e.lineGross);
  }

  double get subtotal => docTotal - vatSum - deliveryFee;

  // Alias for backward compatibility
  List<InvoiceLine> get documentLines => lines;
}

class InvoiceLine {
  final int lineNum;
  final String itemCode;
  final String itemDescription;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final String? uomCode;

  InvoiceLine({
    required this.lineNum,
    required this.itemCode,
    required this.itemDescription,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.uomCode,
  });

  factory InvoiceLine.fromJson(Map<String, dynamic> json) {
    return InvoiceLine(
      lineNum: json['lineNum'] ?? 0,
      itemCode: json['itemCode'] ?? '',
      itemDescription: json['itemDescription'] ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0.0,
      uomCode: json['uomCode'],
    );
  }
}

class InvoiceExpense {
  final String remarks;
  final double lineGross;

  InvoiceExpense({
    required this.remarks,
    required this.lineGross,
  });

  factory InvoiceExpense.fromJson(Map<String, dynamic> json) {
    return InvoiceExpense(
      remarks: json['remarks'] ?? json['Remarks'] ?? 'Delivery',
      lineGross: (json['lineGross'] ?? json['LineGross'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

// ==================== INCOMING PAYMENTS (Wallet) ====================

class IncomingPaymentsParams {
  final int pageSize;
  final int pageNumber;

  const IncomingPaymentsParams({
    this.pageSize = 20,
    this.pageNumber = 1,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IncomingPaymentsParams &&
          pageSize == other.pageSize &&
          pageNumber == other.pageNumber;

  @override
  int get hashCode => pageSize.hashCode ^ pageNumber.hashCode;
}

// Incoming payments list provider
final incomingPaymentsProvider = FutureProvider.family<IncomingPaymentsResponse, IncomingPaymentsParams>((ref, params) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.isGuest) {
    return IncomingPaymentsResponse.empty();
  }

  final api = ref.watch(apiRepositoryProvider);
  final data = await api.getIncomingPaymentsWithPagination(
    pageSize: params.pageSize,
    pageNumber: params.pageNumber,
  );

  return IncomingPaymentsResponse.fromJson(data);
});

class IncomingPaymentsResponse {
  final int recordCount;
  final int pageCount;
  final int pageNumber;
  final List<IncomingPayment> payments;

  IncomingPaymentsResponse({
    required this.recordCount,
    required this.pageCount,
    required this.pageNumber,
    required this.payments,
  });

  factory IncomingPaymentsResponse.empty() => IncomingPaymentsResponse(
    recordCount: 0,
    pageCount: 0,
    pageNumber: 1,
    payments: [],
  );

  factory IncomingPaymentsResponse.fromJson(Map<String, dynamic> json) {
    final values = json['values'] as List<dynamic>? ?? [];
    return IncomingPaymentsResponse(
      recordCount: json['recordCount'] ?? 0,
      pageCount: json['pageCount'] ?? 0,
      pageNumber: json['pageNumber'] ?? 1,
      payments: values.map((v) => IncomingPayment.fromJson(v as Map<String, dynamic>)).toList(),
    );
  }
}

class IncomingPayment {
  final int docEntry;
  final int docNum;
  final DateTime docDate;
  final String docCurrency;
  final double transferSum;
  final String? paymentMethod;
  final String? paymentReference;

  IncomingPayment({
    required this.docEntry,
    required this.docNum,
    required this.docDate,
    required this.docCurrency,
    required this.transferSum,
    this.paymentMethod,
    this.paymentReference,
  });

  factory IncomingPayment.fromJson(Map<String, dynamic> json) {
    return IncomingPayment(
      docEntry: json['docEntry'] ?? json['DocEntry'] ?? 0,
      docNum: json['docNum'] ?? json['DocNum'] ?? 0,
      docDate: DateTime.tryParse(json['docDate'] ?? json['DocDate'] ?? '') ?? DateTime.now(),
      docCurrency: json['docCurrency'] ?? json['DocCurrency'] ?? 'USD',
      transferSum: (json['transferSum'] ?? json['SumApplied'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: json['paymentMethod'],
      paymentReference: json['paymentReference'],
    );
  }
}
