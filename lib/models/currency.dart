/// Currency models for the app
library;

class Currency {
  final String code;
  final String name;
  final String? symbol;
  final double? rate;

  Currency({
    required this.code,
    required this.name,
    this.symbol,
    this.rate,
  });

  factory Currency.fromJson(Map<String, dynamic> json) {
    return Currency(
      code: json['code'] ?? json['currCode'] ?? '',
      name: json['name'] ?? json['currName'] ?? '',
      symbol: json['symbol'] ?? json['currSymbol'],
      rate: (json['rate'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'symbol': symbol,
    'rate': rate,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Currency &&
          runtimeType == other.runtimeType &&
          code == other.code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => '$name ($code)';
}

/// Currency state for the app
class CurrencyState {
  final List<Currency> currencies;
  final Currency? selectedCurrency;
  final bool isLoading;
  final String? error;

  const CurrencyState({
    this.currencies = const [],
    this.selectedCurrency,
    this.isLoading = false,
    this.error,
  });

  factory CurrencyState.initial() => const CurrencyState();

  CurrencyState copyWith({
    List<Currency>? currencies,
    Currency? selectedCurrency,
    bool? isLoading,
    String? error,
  }) {
    return CurrencyState(
      currencies: currencies ?? this.currencies,
      selectedCurrency: selectedCurrency ?? this.selectedCurrency,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}
