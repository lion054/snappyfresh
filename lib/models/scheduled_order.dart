// Models for scheduled delivery orders

class StoreOrderSchedule {
  final int docEntry;
  final int docNum;
  final String remark;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime startDeliveryDate;
  final DateTime endDeliveryDate;
  final String status;
  final List<DateTime> availableDeliveryDates;
  final String? scheduleType;
  final String? warehouseCode;

  StoreOrderSchedule({
    required this.docEntry,
    required this.docNum,
    required this.remark,
    required this.startDate,
    required this.endDate,
    required this.startDeliveryDate,
    required this.endDeliveryDate,
    required this.status,
    required this.availableDeliveryDates,
    this.scheduleType,
    this.warehouseCode,
  });

  bool get isOpen => status == 'Open';

  bool get isOrderWindowActive {
    final now = DateTime.now();
    return now.isAfter(startDate) && now.isBefore(endDate);
  }

  Duration get timeUntilClose => endDate.difference(DateTime.now());

  factory StoreOrderSchedule.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return DateTime.now();
      }
    }

    List<DateTime> dates = [];
    final rawDates = json['availableDeliveryDates'] as List<dynamic>?;
    if (rawDates != null) {
      dates = rawDates.map((d) => parseDate(d)).toList();
    }

    return StoreOrderSchedule(
      docEntry: json['docEntry'] ?? 0,
      docNum: json['docNum'] ?? 0,
      remark: json['remark'] ?? json['name'] ?? '',
      startDate: parseDate(json['startDate']),
      endDate: parseDate(json['endDate']),
      startDeliveryDate: parseDate(json['startDeliveryDate']),
      endDeliveryDate: parseDate(json['endDeliveryDate']),
      status: json['status'] ?? 'Closed',
      availableDeliveryDates: dates,
      scheduleType: json['scheduleType'],
      warehouseCode: json['warehouseCode'],
    );
  }
}

class ScheduledOrder {
  final int docNum;
  final int docEntry;
  final String status;
  final String paymentStatus;
  final String? paymentMethod;
  final String cardName;
  final DateTime? deliveryDate;
  final double total;
  final double amountPaid;
  final String currency;
  final List<ScheduledOrderLine> lines;
  final String? comments;

  ScheduledOrder({
    required this.docNum,
    required this.docEntry,
    required this.status,
    required this.paymentStatus,
    this.paymentMethod,
    required this.cardName,
    this.deliveryDate,
    required this.total,
    required this.amountPaid,
    required this.currency,
    required this.lines,
    this.comments,
  });

  bool get isPaid => paymentStatus == 'Paid' || status == 'InvoicedAndPaid' || status == 'OrderedAndPaid';
  bool get isPending => paymentStatus == 'Pending';
  int get itemCount => lines.length;

  factory ScheduledOrder.fromJson(Map<String, dynamic> json) {
    DateTime? deliveryDate;
    final rawDate = json['deliveryDate'];
    if (rawDate != null) {
      try { deliveryDate = DateTime.parse(rawDate.toString()); } catch (_) {}
    }

    return ScheduledOrder(
      docNum: json['docNum'] ?? 0,
      docEntry: json['docEntry'] ?? 0,
      status: json['status'] ?? 'Ordered',
      paymentStatus: json['paymentStatus'] ?? 'Pending',
      paymentMethod: json['paymentMethod'],
      cardName: json['cardName'] ?? '',
      deliveryDate: deliveryDate,
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] ?? 'USD',
      lines: (json['lines'] as List<dynamic>?)
              ?.map((l) => ScheduledOrderLine.fromJson(l as Map<String, dynamic>))
              .toList() ??
          [],
      comments: json['comments'],
    );
  }
}

class ScheduledOrderLine {
  final int lineNum;
  final String itemCode;
  final String itemDescription;
  final double quantity;
  final double price;
  final double lineTotal;
  final int? uomEntry;
  final String? warehouseCode;

  ScheduledOrderLine({
    required this.lineNum,
    required this.itemCode,
    required this.itemDescription,
    required this.quantity,
    required this.price,
    required this.lineTotal,
    this.uomEntry,
    this.warehouseCode,
  });

  factory ScheduledOrderLine.fromJson(Map<String, dynamic> json) {
    return ScheduledOrderLine(
      lineNum: json['lineNum'] ?? 0,
      itemCode: json['itemCode'] ?? '',
      itemDescription: json['itemDescription'] ?? json['itemName'] ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0.0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ??
          ((json['quantity'] as num?)?.toDouble() ?? 0.0) *
              ((json['price'] as num?)?.toDouble() ?? 0.0),
      uomEntry: json['uomEntry'],
      warehouseCode: json['warehouseCode'],
    );
  }
}
