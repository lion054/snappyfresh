import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/models/models.dart';

final compareProvider =
    StateNotifierProvider<CompareNotifier, CompareState>((ref) {
  return CompareNotifier();
});

class CompareNotifier extends StateNotifier<CompareState> {
  CompareNotifier() : super(CompareState.empty());

  void addProduct(Product p) => state = state.addProduct(p);

  void removeProduct(String itemCode) => state = state.removeProduct(itemCode);

  void clearAll() => state = CompareState.empty();
}
