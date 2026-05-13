// Business partner model for multi-account switching

class BusinessPartner {
  final String cardCode;
  final String cardName;
  final String? code;

  BusinessPartner({
    required this.cardCode,
    required this.cardName,
    this.code,
  });

  String get displayName => cardName.isNotEmpty ? cardName : cardCode;

  String get initial =>
      cardName.isNotEmpty ? cardName[0].toUpperCase() : (cardCode.isNotEmpty ? cardCode[0].toUpperCase() : '?');

  factory BusinessPartner.fromJson(Map<String, dynamic> json) {
    final cardCode = json['u_CardCode'] ?? json['U_CardCode'] ?? json['cardCode'] ?? json['code'] ?? json['Code'] ?? '';
    final cardName = json['u_CardName'] ?? json['U_CardName'] ?? json['cardName'] ?? json['name'] ?? json['Name'] ?? '';
    return BusinessPartner(
      cardCode: cardCode.toString(),
      cardName: cardName.toString(),
      code: json['lineId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'cardCode': cardCode,
    'cardName': cardName,
    'code': code,
  };
}
