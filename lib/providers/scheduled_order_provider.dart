import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/models/models.dart';
import 'package:snappyfresh/providers/auth_provider.dart';

final storeOrderSchedulesProvider =
    FutureProvider<List<StoreOrderSchedule>>((ref) async {
  final hasSession = ref.watch(hasSessionProvider);
  if (!hasSession) return [];
  final api = ref.watch(apiRepositoryProvider);
  return api.getStoreOrderSchedules();
});

final scheduledOrdersProvider =
    FutureProvider.family<List<ScheduledOrder>, int>((ref, page) async {
  final hasSession = ref.watch(hasSessionProvider);
  if (!hasSession) return [];
  final api = ref.watch(apiRepositoryProvider);
  return api.getScheduledOrders(pageSize: 20, pageNumber: page);
});

final scheduledOrderDetailProvider =
    FutureProvider.family<ScheduledOrder, int>((ref, docEntry) async {
  final api = ref.watch(apiRepositoryProvider);
  return api.getScheduledOrder(docEntry);
});

// Wizard state
class ScheduledOrderWizardState {
  final int step;
  final StoreOrderSchedule? selectedSchedule;
  final DateTime? selectedDeliveryDate;
  final Map<String, int> itemQuantities; // itemCode → qty
  final String comments;
  final bool isSubmitting;
  final String? error;
  final int? createdDocEntry;

  const ScheduledOrderWizardState({
    this.step = 1,
    this.selectedSchedule,
    this.selectedDeliveryDate,
    this.itemQuantities = const {},
    this.comments = '',
    this.isSubmitting = false,
    this.error,
    this.createdDocEntry,
  });

  ScheduledOrderWizardState copyWith({
    int? step,
    StoreOrderSchedule? selectedSchedule,
    bool clearSchedule = false,
    DateTime? selectedDeliveryDate,
    bool clearDeliveryDate = false,
    Map<String, int>? itemQuantities,
    String? comments,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
    int? createdDocEntry,
  }) {
    return ScheduledOrderWizardState(
      step: step ?? this.step,
      selectedSchedule:
          clearSchedule ? null : (selectedSchedule ?? this.selectedSchedule),
      selectedDeliveryDate: clearDeliveryDate
          ? null
          : (selectedDeliveryDate ?? this.selectedDeliveryDate),
      itemQuantities: itemQuantities ?? this.itemQuantities,
      comments: comments ?? this.comments,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
      createdDocEntry: createdDocEntry ?? this.createdDocEntry,
    );
  }

  int get totalItems =>
      itemQuantities.values.fold(0, (sum, qty) => sum + qty);
}

final scheduledOrderWizardProvider = StateNotifierProvider.autoDispose<
    ScheduledOrderWizardNotifier, ScheduledOrderWizardState>((ref) {
  return ScheduledOrderWizardNotifier(ref);
});

class ScheduledOrderWizardNotifier
    extends StateNotifier<ScheduledOrderWizardState> {
  final Ref _ref;

  ScheduledOrderWizardNotifier(this._ref)
      : super(const ScheduledOrderWizardState());

  void selectSchedule(StoreOrderSchedule schedule) {
    state = state.copyWith(selectedSchedule: schedule);
  }

  void selectDeliveryDate(DateTime date) {
    state = state.copyWith(selectedDeliveryDate: date);
  }

  void setItemQuantity(String itemCode, int qty) {
    final updated = Map<String, int>.from(state.itemQuantities);
    if (qty <= 0) {
      updated.remove(itemCode);
    } else {
      updated[itemCode] = qty;
    }
    state = state.copyWith(itemQuantities: updated);
  }

  void setComments(String comments) {
    state = state.copyWith(comments: comments);
  }

  void nextStep() {
    if (state.step < 4) state = state.copyWith(step: state.step + 1);
  }

  void previousStep() {
    if (state.step > 1) state = state.copyWith(step: state.step - 1);
  }

  Future<bool> submit(String cartId) async {
    if (state.selectedSchedule == null || state.selectedDeliveryDate == null) {
      state = state.copyWith(error: 'Please complete all required fields.');
      return false;
    }
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final api = _ref.read(apiRepositoryProvider);
      final result = await api.createScheduledOrder(
        cartId: cartId,
        deliveryDate: state.selectedDeliveryDate!,
        scheduleDocEntry: state.selectedSchedule!.docEntry,
        comments: state.comments.isEmpty ? null : state.comments,
      );
      state = state.copyWith(isSubmitting: false, createdDocEntry: result.docEntry);
      return true;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
      return false;
    }
  }
}
