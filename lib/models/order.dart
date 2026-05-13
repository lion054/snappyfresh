// Order and invoice related models

class Order {
  final int docEntry;
  final int docNum;
  final String cardCode;
  final String cardName;
  final DateTime docDate;
  final DateTime? docDueDate;
  final double docTotal;
  final double? vatSum;
  final double? discountPercent;
  final double? discountSum;
  final String docCurrency;
  final String status;
  final String? paymentMethod;
  final String? paymentReference;
  final List<OrderLine> lines;
  final List<AdditionalExpense> additionalExpenses;
  final DeliveryInfo? billingAddress;
  final DeliveryInfo? shippingAddress;
  final String? comments;

  Order({
    required this.docEntry,
    required this.docNum,
    required this.cardCode,
    required this.cardName,
    required this.docDate,
    this.docDueDate,
    required this.docTotal,
    this.vatSum,
    this.discountPercent,
    this.discountSum,
    required this.docCurrency,
    required this.status,
    this.paymentMethod,
    this.paymentReference,
    required this.lines,
    this.additionalExpenses = const [],
    this.billingAddress,
    this.shippingAddress,
    this.comments,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      docEntry: json['docEntry'] ?? 0,
      docNum: json['docNum'] ?? 0,
      cardCode: json['cardCode'] ?? '',
      cardName: json['cardName'] ?? '',
      docDate: DateTime.tryParse(json['docDate'] ?? '') ?? DateTime.now(),
      docDueDate: json['docDueDate'] != null ? DateTime.tryParse(json['docDueDate']) : null,
      docTotal: (json['docTotal'] as num?)?.toDouble() ?? 0.0,
      vatSum: (json['vatSum'] as num?)?.toDouble(),
      discountPercent: (json['discountPercent'] as num?)?.toDouble(),
      discountSum: (json['discountSum'] as num?)?.toDouble(),
      docCurrency: json['docCurrency'] ?? 'USD',
      status: json['documentStatus'] ?? json['status'] ?? 'Open',
      paymentMethod: json['paymentMethod'] ?? json['u_PaymentMethod'],
      paymentReference: json['paymentReference'] ?? json['u_PaymentReference'],
      lines: (json['documentLines'] as List<dynamic>?)
              ?.map((l) => OrderLine.fromJson(l as Map<String, dynamic>))
              .toList() ??
          [],
      additionalExpenses: (json['additionalExpenses'] as List<dynamic>?)
              ?.map((e) => AdditionalExpense.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      billingAddress: json['billToAddress'] != null
          ? DeliveryInfo.fromJson(json['billToAddress'])
          : (json['deliveryAddress'] != null ? DeliveryInfo.fromJson(json['deliveryAddress']) : null),
      shippingAddress: json['shipToAddress'] != null
          ? DeliveryInfo.fromJson(json['shipToAddress'])
          : null,
      comments: json['comments'],
    );
  }

  bool get isPaid => status.toLowerCase() == 'paid' || status.toLowerCase() == 'closed';
  bool get isPending => status.toLowerCase() == 'open' || status.toLowerCase() == 'pending';
  bool get isOverdue => status.toLowerCase() == 'overdue';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  // Computed totals
  double get subtotal => lines.fold(0.0, (sum, line) => sum + line.lineTotal);
  double get deliveryFee => additionalExpenses.fold(0.0, (sum, e) => sum + e.lineTotal);
  double get totalVat => vatSum ?? 0.0;

  // Alias for lines to match common naming convention
  List<OrderLine> get documentLines => lines;
  // Backward compatibility
  DeliveryInfo? get deliveryInfo => shippingAddress ?? billingAddress;
}

// Additional expense (e.g., delivery fee)
class AdditionalExpense {
  final int lineNum;
  final String expenseCode;
  final String expenseName;
  final double lineTotal;
  final double lineTotalAfterVAT;
  final String? vatGroup;
  final double? vatRate;

  AdditionalExpense({
    required this.lineNum,
    required this.expenseCode,
    required this.expenseName,
    required this.lineTotal,
    required this.lineTotalAfterVAT,
    this.vatGroup,
    this.vatRate,
  });

  factory AdditionalExpense.fromJson(Map<String, dynamic> json) {
    return AdditionalExpense(
      lineNum: json['lineNum'] ?? 0,
      expenseCode: json['expenseCode'] ?? json['ExpenseCode'] ?? '',
      expenseName: json['expenseName'] ?? json['ExpenseName'] ?? 'Additional Expense',
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0.0,
      lineTotalAfterVAT: (json['lineTotalAfterVAT'] as num?)?.toDouble() ??
                         (json['lineTotal'] as num?)?.toDouble() ?? 0.0,
      vatGroup: json['vatGroup'] ?? json['TaxCode'],
      vatRate: (json['vatRate'] as num?)?.toDouble(),
    );
  }
}

class OrderLine {
  final int lineNum;
  final String itemCode;
  final String itemName;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final String currency;
  final int uomEntry;
  final String uomName;

  OrderLine({
    required this.lineNum,
    required this.itemCode,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    required this.currency,
    required this.uomEntry,
    required this.uomName,
  });

  factory OrderLine.fromJson(Map<String, dynamic> json) {
    return OrderLine(
      lineNum: json['lineNum'] ?? 0,
      itemCode: json['itemCode'] ?? '',
      itemName: json['itemDescription'] ?? json['itemName'] ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] ?? 'USD',
      uomEntry: json['uomEntry'] ?? 0,
      uomName: json['uomCode'] ?? json['uomName'] ?? '',
    );
  }

  // Alias getters for common naming conventions
  String get itemDescription => itemName;
  double get price => unitPrice;
}

class DeliveryInfo {
  final String? firstName;
  final String? lastName;
  final String streetAddress;
  final String city;
  final String? state;
  final String postalCode;
  final String? phoneNumber;
  final double? latitude;
  final double? longitude;
  final String? instructions;

  DeliveryInfo({
    this.firstName,
    this.lastName,
    required this.streetAddress,
    required this.city,
    this.state,
    required this.postalCode,
    this.phoneNumber,
    this.latitude,
    this.longitude,
    this.instructions,
  });

  factory DeliveryInfo.fromJson(Map<String, dynamic> json) {
    return DeliveryInfo(
      firstName: json['firstName'],
      lastName: json['lastName'],
      streetAddress: json['streetAddress'] ?? '',
      city: json['city'] ?? '',
      state: json['state'],
      postalCode: json['postalCode'] ?? '',
      phoneNumber: json['phoneNumber'],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      instructions: json['instructions'],
    );
  }

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'lastName': lastName,
    'streetAddress': streetAddress,
    'city': city,
    'state': state,
    'postalCode': postalCode,
    'phoneNumber': phoneNumber,
    'latitude': latitude,
    'longitude': longitude,
    'instructions': instructions,
  };

  String get fullName => [firstName, lastName].where((s) => s != null && s.isNotEmpty).join(' ');

  String get fullAddress => [streetAddress, city, state, postalCode]
      .where((s) => s != null && s.isNotEmpty)
      .join(', ');
}

// API Payment method model (different from the local enum)
class ApiPaymentMethod {
  final String code;
  final String name;
  final String? description;
  final bool isActive;

  ApiPaymentMethod({
    required this.code,
    required this.name,
    this.description,
    this.isActive = true,
  });

  factory ApiPaymentMethod.fromJson(Map<String, dynamic> json) {
    return ApiPaymentMethod(
      code: json['code'] ?? json['Code'] ?? '',
      name: json['name'] ?? json['Name'] ?? '',
      description: json['description'] ?? json['Description'],
      isActive: json['isActive'] ?? json['IsActive'] ?? true,
    );
  }
}

// Payment models
class PaymentResult {
  final String paymentCode;
  final String redirectUrl;
  final String pollUrl;
  final String status;
  final String? paymentReference;
  final Map<String, dynamic>? payment;
  final Map<String, dynamic>? invoice;

  PaymentResult({
    required this.paymentCode,
    required this.redirectUrl,
    required this.pollUrl,
    required this.status,
    this.paymentReference,
    this.payment,
    this.invoice,
  });

  factory PaymentResult.fromJson(Map<String, dynamic> json) {
    // Handle nested payment/invoice objects from InnBucks/PayNow responses
    final paymentData = json['payment'] as Map<String, dynamic>?;
    final invoiceData = json['invoice'] as Map<String, dynamic>?;

    return PaymentResult(
      paymentCode: json['code'] ?? json['paymentCode'] ?? '',
      redirectUrl: json['redirectLink'] ?? json['redirectUrl'] ?? json['browserUrl'] ?? '',
      pollUrl: json['pollUrl'] ?? json['checkUrl'] ?? '',
      status: json['status'] ?? 'Pending',
      paymentReference: paymentData?['paymentReference'] ?? invoiceData?['paymentReference'] ?? json['paymentReference'],
      payment: paymentData,
      invoice: invoiceData,
    );
  }

  // Helper to check if this is an InnBucks payment (has code)
  bool get isInnBucks => paymentCode.isNotEmpty;

  // Helper to check if this is a PayNow payment (has redirect URL)
  bool get isPayNow => redirectUrl.isNotEmpty;
}

class PaymentStatus {
  final String status;
  final double amount;
  final String currency;
  final String reference;
  final bool isPaid;
  final bool isClaimed;

  PaymentStatus({
    required this.status,
    required this.amount,
    required this.currency,
    required this.reference,
    required this.isPaid,
    this.isClaimed = false,
  });

  factory PaymentStatus.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] ?? '').toString().toLowerCase();
    return PaymentStatus(
      status: json['status'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] ?? 'USD',
      reference: json['reference'] ?? json['paynowreference'] ?? '',
      isPaid: status == 'paid' || status == 'success',
      isClaimed: status == 'claimed',
    );
  }
}

/// Cart preview from server - used to show final prices before order submission
class CartPreview {
  final String cartId;
  final double docTotal;
  final double subtotal;
  final double vatSum;
  final String docCurrency;
  final List<CartPreviewLine> documentLines;
  final List<AdditionalExpense> additionalExpenses;
  final String? paymentMethod;

  CartPreview({
    required this.cartId,
    required this.docTotal,
    required this.subtotal,
    required this.vatSum,
    required this.docCurrency,
    required this.documentLines,
    this.additionalExpenses = const [],
    this.paymentMethod,
  });

  factory CartPreview.fromJson(Map<String, dynamic> json) {
    final lines = (json['documentLines'] as List<dynamic>?)
        ?.map((l) => CartPreviewLine.fromJson(l as Map<String, dynamic>))
        .toList() ?? [];

    // Calculate subtotal from lines if not provided
    final calculatedSubtotal = lines.fold(0.0, (sum, line) => sum + line.lineTotal);

    return CartPreview(
      cartId: json['cartId'] ?? '',
      docTotal: (json['docTotal'] as num?)?.toDouble() ?? 0.0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? calculatedSubtotal,
      vatSum: (json['vatSum'] as num?)?.toDouble() ?? 0.0,
      docCurrency: json['docCurrency'] ?? 'USD',
      documentLines: lines,
      additionalExpenses: (json['additionalExpenses'] as List<dynamic>?)
          ?.map((e) => AdditionalExpense.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],
      paymentMethod: json['paymentMethod'],
    );
  }

  double get deliveryFee => additionalExpenses.fold(0.0, (sum, e) => sum + e.lineTotalAfterVAT);
  int get itemCount => documentLines.fold(0, (sum, line) => sum + line.quantity);
}

/// Cart preview line item
class CartPreviewLine {
  final int lineNum;
  final String itemCode;
  final String itemDescription;
  final int quantity;
  final double priceAfterVAT;
  final double lineTotal;
  final double lineTotalAfterVAT;
  final String? vatGroup;
  final double? vatRate;
  final int? uomEntry;
  final String? uomCode;

  CartPreviewLine({
    required this.lineNum,
    required this.itemCode,
    required this.itemDescription,
    required this.quantity,
    required this.priceAfterVAT,
    required this.lineTotal,
    required this.lineTotalAfterVAT,
    this.vatGroup,
    this.vatRate,
    this.uomEntry,
    this.uomCode,
  });

  factory CartPreviewLine.fromJson(Map<String, dynamic> json) {
    final priceAfterVat = (json['priceAfterVAT'] as num?)?.toDouble() ??
                          (json['unitPrice'] as num?)?.toDouble() ?? 0.0;
    final qty = (json['quantity'] as num?)?.toInt() ?? 1;
    final lineTotal = (json['lineTotal'] as num?)?.toDouble() ?? (priceAfterVat * qty);

    return CartPreviewLine(
      lineNum: json['lineNum'] ?? 0,
      itemCode: json['itemCode'] ?? '',
      itemDescription: json['itemDescription'] ?? json['itemName'] ?? '',
      quantity: qty,
      priceAfterVAT: priceAfterVat,
      lineTotal: lineTotal,
      lineTotalAfterVAT: (json['lineTotalAfterVAT'] as num?)?.toDouble() ?? lineTotal,
      vatGroup: json['vatGroup'],
      vatRate: (json['vatRate'] as num?)?.toDouble(),
      uomEntry: json['uoMEntry'] ?? json['uomEntry'],
      uomCode: json['uoMCode'] ?? json['uomCode'],
    );
  }
}
