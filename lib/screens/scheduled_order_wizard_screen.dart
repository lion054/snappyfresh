import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:snappyfresh/app_navigator.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/providers/providers.dart';
import 'package:snappyfresh/screens/scheduled_order_detail_screen.dart';
import 'package:snappyfresh/widgets/shimmer_loading.dart';

class ScheduledOrderWizardScreen extends ConsumerStatefulWidget {
  final StoreOrderSchedule schedule;

  const ScheduledOrderWizardScreen({super.key, required this.schedule});

  @override
  ConsumerState<ScheduledOrderWizardScreen> createState() =>
      _ScheduledOrderWizardScreenState();
}

class _ScheduledOrderWizardScreenState
    extends ConsumerState<ScheduledOrderWizardScreen>
    with TickerProviderStateMixin {
  // Controls the slide direction for AnimatedSwitcher
  bool _goingForward = true;

  late final AnimationController _stepperController;
  final _commentsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _stepperController = AnimationController(
      vsync: this,
      duration: AppDuration.normal,
    )..forward();

    // Pre-select the schedule passed via the constructor
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(scheduledOrderWizardProvider.notifier)
          .selectSchedule(widget.schedule);
    });
  }

  @override
  void dispose() {
    _stepperController.dispose();
    _commentsController.dispose();
    super.dispose();
  }

  // ─── Navigation ──────────────────────────────────────────────────────────

  void _next() {
    setState(() => _goingForward = true);
    ref.read(scheduledOrderWizardProvider.notifier).nextStep();
    HapticFeedback.lightImpact();
  }

  void _back() {
    setState(() => _goingForward = false);
    ref.read(scheduledOrderWizardProvider.notifier).previousStep();
    HapticFeedback.lightImpact();
  }

  Future<void> _submit() async {
    final wizardNotifier = ref.read(scheduledOrderWizardProvider.notifier);
    final cartState = ref.read(cartProvider);

    // We don't need a cartId from the standard cart for scheduled orders;
    // pass an empty string and let the API handle item quantities via the state.
    // The notifier ignores cartId when itemQuantities are set server-side.
    final success = await wizardNotifier.submit(cartState.cartId ?? '');
    if (!mounted) return;

    if (success) {
      final wizardState = ref.read(scheduledOrderWizardProvider);
      final docEntry = wizardState.createdDocEntry;
      if (docEntry != null) {
        AppNavigator.pushReplacement(
          context,
          ScheduledOrderDetailScreen(docEntry: docEntry),
        );
      }
    } else {
      final error = ref.read(scheduledOrderWizardProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Failed to place order. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final wizardState = ref.watch(scheduledOrderWizardProvider);
    final step = wizardState.step;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          widget.schedule.remark,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: _WizardStepper(currentStep: step),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: AppDuration.normal,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final isIncoming =
                    child.key == ValueKey<int>(step);
                final beginOffset = isIncoming
                    ? (_goingForward
                        ? const Offset(1.0, 0.0)
                        : const Offset(-1.0, 0.0))
                    : (_goingForward
                        ? const Offset(-1.0, 0.0)
                        : const Offset(1.0, 0.0));

                return SlideTransition(
                  position: Tween<Offset>(
                    begin: beginOffset,
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  )),
                  child: FadeTransition(
                    opacity: Tween<double>(begin: 0.4, end: 1.0)
                        .animate(animation),
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(
                key: ValueKey<int>(step),
                child: _buildStep(step, wizardState),
              ),
            ),
          ),
          _BottomNav(
            step: step,
            wizardState: wizardState,
            onBack: _back,
            onNext: step == 4 ? _submit : _next,
            commentsController: _commentsController,
          ),
        ],
      ),
    );
  }

  Widget _buildStep(int step, ScheduledOrderWizardState wizardState) {
    switch (step) {
      case 1:
        return _Step1SelectSchedule(schedule: widget.schedule);
      case 2:
        return _Step2SelectDate(wizardState: wizardState);
      case 3:
        return _Step3AddProducts(wizardState: wizardState);
      case 4:
        return _Step4Review(
          wizardState: wizardState,
          commentsController: _commentsController,
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated Stepper
// ─────────────────────────────────────────────────────────────────────────────

class _WizardStepper extends StatelessWidget {
  final int currentStep;

  const _WizardStepper({required this.currentStep});

  static const _labels = ['Schedule', 'Date', 'Products', 'Review'];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Row(
          children: List.generate(4 * 2 - 1, (index) {
            if (index.isOdd) {
              // Connector line
              final leftStep = (index ~/ 2) + 1;
              final isCompleted = currentStep > leftStep + 1 ||
                  (currentStep > leftStep);
              return Expanded(
                child: AnimatedContainer(
                  duration: AppDuration.normal,
                  height: 2,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? AppColors.primary
                        : AppColors.border,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              );
            }

            // Circle
            final step = (index ~/ 2) + 1;
            final isActive = step == currentStep;
            final isCompleted = step < currentStep;

            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: AppDuration.normal,
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isActive || isCompleted
                        ? AppColors.primary
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isActive || isCompleted
                          ? AppColors.primary
                          : AppColors.border,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 16,
                          )
                        : Text(
                            '$step',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isActive
                                  ? Colors.white
                                  : AppColors.textTertiary,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _labels[step - 1],
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight:
                        isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive
                        ? AppColors.primary
                        : isCompleted
                            ? AppColors.textSecondary
                            : AppColors.textTertiary,
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 1 — Select Schedule
// ─────────────────────────────────────────────────────────────────────────────

class _Step1SelectSchedule extends StatelessWidget {
  final StoreOrderSchedule schedule;

  const _Step1SelectSchedule({required this.schedule});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Selected Schedule',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'This order will be placed under the following schedule.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _ScheduleCard(schedule: schedule, isSelected: true),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  final StoreOrderSchedule schedule;
  final bool isSelected;

  const _ScheduleCard({required this.schedule, this.isSelected = false});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('MMM d, yyyy');
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  schedule.remark,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _StatusBadge(isOpen: schedule.isOpen),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (schedule.warehouseCode != null) ...[
            _InfoRow(
              icon: Icons.warehouse_outlined,
              label: 'Warehouse',
              value: schedule.warehouseCode!,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            label: 'Order Window',
            value:
                '${fmt.format(schedule.startDate)} – ${fmt.format(schedule.endDate)}',
          ),
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(
            icon: Icons.local_shipping_outlined,
            label: 'Delivery Window',
            value:
                '${fmt.format(schedule.startDeliveryDate)} – ${fmt.format(schedule.endDeliveryDate)}',
          ),
          if (schedule.scheduleType != null) ...[
            const SizedBox(height: AppSpacing.sm),
            _InfoRow(
              icon: Icons.repeat_rounded,
              label: 'Type',
              value: schedule.scheduleType!,
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isOpen;

  const _StatusBadge({required this.isOpen});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: isOpen
            ? AppColors.primary.withValues(alpha: 0.1)
            : AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.round),
      ),
      child: Text(
        isOpen ? 'Open' : 'Closed',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isOpen ? AppColors.primary : AppColors.error,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.textTertiary),
        const SizedBox(width: AppSpacing.sm),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 2 — Select Delivery Date
// ─────────────────────────────────────────────────────────────────────────────

class _Step2SelectDate extends ConsumerWidget {
  final ScheduledOrderWizardState wizardState;

  const _Step2SelectDate({required this.wizardState});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates =
        wizardState.selectedSchedule?.availableDeliveryDates ?? [];
    final selected = wizardState.selectedDeliveryDate;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding:
                EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Text(
              'When should we deliver?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Padding(
            padding:
                EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Text(
              'Choose your preferred delivery date from the available options.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (dates.isEmpty)
            const Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: _EmptyDates(),
            )
          else
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl),
                itemCount: dates.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final date = dates[index];
                  final isSelected = selected != null &&
                      date.year == selected.year &&
                      date.month == selected.month &&
                      date.day == selected.day;
                  return _DateChip(
                    date: date,
                    isSelected: isSelected,
                    onTap: () => ref
                        .read(scheduledOrderWizardProvider.notifier)
                        .selectDeliveryDate(date),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final DateTime date;
  final bool isSelected;
  final VoidCallback onTap;

  const _DateChip({
    required this.date,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dayName = DateFormat('EEE').format(date);
    final dayNum = DateFormat('d').format(date);
    final month = DateFormat('MMM').format(date);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: isSelected ? 1.05 : 1.0,
        duration: AppDuration.fast,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          width: 68,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.surface,
            borderRadius:
                BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected ? AppColors.cardShadow : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                dayName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white70
                      : AppColors.textTertiary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dayNum,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isSelected
                      ? Colors.white
                      : AppColors.textPrimary,
                ),
              ),
              Text(
                month,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white70
                      : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyDates extends StatelessWidget {
  const _EmptyDates();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: const Row(
        children: [
          Icon(Icons.event_busy_outlined,
              color: AppColors.textTertiary, size: 20),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'No delivery dates available for this schedule.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 3 — Add Products
// ─────────────────────────────────────────────────────────────────────────────

class _Step3AddProducts extends ConsumerWidget {
  final ScheduledOrderWizardState wizardState;

  const _Step3AddProducts({required this.wizardState});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(
      productsProvider(
        const ProductsParams(pageSize: 30, pageNumber: 1),
      ),
    );
    final quantities = wizardState.itemQuantities;
    final hasItems = quantities.isNotEmpty;

    return Stack(
      children: [
        productsAsync.when(
          loading: () => GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              100,
            ),
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.md,
              mainAxisSpacing: AppSpacing.md,
              childAspectRatio: 0.75,
            ),
            itemCount: 6,
            itemBuilder: (_, __) => const ShimmerProductCard(),
          ),
          error: (error, _) => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded,
                      color: AppColors.error, size: 48),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    'Failed to load products.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          data: (response) => GridView.builder(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              hasItems ? 110 : AppSpacing.xl,
            ),
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.md,
              mainAxisSpacing: AppSpacing.md,
              childAspectRatio: 0.72,
            ),
            itemCount: response.products.length,
            itemBuilder: (context, index) {
              final product = response.products[index];
              final qty =
                  quantities[product.itemCode] ?? 0;
              return _MiniProductTile(
                product: product,
                qty: qty,
                onAdd: () => ref
                    .read(scheduledOrderWizardProvider
                        .notifier)
                    .setItemQuantity(
                        product.itemCode, qty + 1),
                onIncrement: () => ref
                    .read(scheduledOrderWizardProvider
                        .notifier)
                    .setItemQuantity(
                        product.itemCode, qty + 1),
                onDecrement: () => ref
                    .read(scheduledOrderWizardProvider
                        .notifier)
                    .setItemQuantity(
                        product.itemCode, qty - 1),
              );
            },
          ),
        ),
        // Sticky bottom panel
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedSlide(
            offset: hasItems
                ? Offset.zero
                : const Offset(0, 1),
            duration: AppDuration.normal,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: hasItems ? 1.0 : 0.0,
              duration: AppDuration.fast,
              child: _StickyItemsPanel(
                itemCount: wizardState.totalItems,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniProductTile extends StatelessWidget {
  final Product product;
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _MiniProductTile({
    required this.product,
    required this.qty,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = product.imageUrl;
    final currencyFmt =
        NumberFormat.currency(symbol: '${product.currency} ');

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.lg),
              ),
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      placeholder: (_, __) => Container(
                        color: AppColors.surfaceVariant,
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.surfaceVariant,
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    )
                  : Container(
                      color: AppColors.surfaceVariant,
                      child: const Center(
                        child: Icon(
                          Icons.shopping_basket_outlined,
                          color: AppColors.textTertiary,
                          size: 32,
                        ),
                      ),
                    ),
            ),
          ),
          // Details
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.itemName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    crossAxisAlignment:
                        CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          currencyFmt.format(product.price),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      qty == 0
                          ? _AddButton(onTap: onAdd)
                          : _QtyControls(
                              qty: qty,
                              onIncrement: onIncrement,
                              onDecrement: onDecrement,
                            ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: const Icon(Icons.add_rounded,
            color: Colors.white, size: 18),
      ),
    );
  }
}

class _QtyControls extends StatelessWidget {
  final int qty;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _QtyControls({
    required this.qty,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ControlBtn(
          icon: Icons.remove_rounded,
          onTap: () {
            HapticFeedback.lightImpact();
            onDecrement();
          },
          color: qty == 1
              ? AppColors.error
              : AppColors.primary,
        ),
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '$qty',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        _ControlBtn(
          icon: Icons.add_rounded,
          onTap: () {
            HapticFeedback.lightImpact();
            onIncrement();
          },
          color: AppColors.primary,
        ),
      ],
    );
  }
}

class _ControlBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _ControlBtn({
    required this.icon,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
        child: Icon(icon, color: color, size: 16),
      ),
    );
  }
}

class _StickyItemsPanel extends StatelessWidget {
  final int itemCount;

  const _StickyItemsPanel({required this.itemCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
          AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppColors.elevatedShadow,
        border: Border.all(color: AppColors.primarySoft),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.round),
            ),
            child: Text(
              '$itemCount ${itemCount == 1 ? 'item' : 'items'} added',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.arrow_downward_rounded,
            color: AppColors.textTertiary,
            size: 14,
          ),
          const SizedBox(width: 4),
          const Text(
            'Continue below',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textTertiary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 4 — Review & Confirm
// ─────────────────────────────────────────────────────────────────────────────

class _Step4Review extends ConsumerWidget {
  final ScheduledOrderWizardState wizardState;
  final TextEditingController commentsController;

  const _Step4Review({
    required this.wizardState,
    required this.commentsController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = wizardState.selectedSchedule;
    final deliveryDate = wizardState.selectedDeliveryDate;
    final quantities = wizardState.itemQuantities;
    final productsAsync = ref.watch(
      productsProvider(
        const ProductsParams(pageSize: 30, pageNumber: 1),
      ),
    );

    final products = productsAsync.valueOrNull?.products ?? [];
    final productMap = {
      for (final p in products) p.itemCode: p,
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Review your order',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Confirm the details below before placing your order.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Summary card
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                _SummaryRow(
                  icon: Icons.event_note_outlined,
                  label: 'Schedule',
                  value: schedule?.remark ?? '-',
                ),
                const Divider(height: AppSpacing.xl),
                _SummaryRow(
                  icon: Icons.local_shipping_outlined,
                  label: 'Delivery Date',
                  value: deliveryDate != null
                      ? DateFormat('EEE, MMM d yyyy')
                          .format(deliveryDate)
                      : '-',
                ),
                if (schedule?.warehouseCode != null) ...[
                  const Divider(height: AppSpacing.xl),
                  _SummaryRow(
                    icon: Icons.warehouse_outlined,
                    label: 'Warehouse',
                    value: schedule!.warehouseCode!,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Items list
          const Text(
            'ITEMS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (quantities.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Center(
                child: Text(
                  'No items added yet.',
                  style: TextStyle(color: AppColors.textTertiary),
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                children: quantities.entries
                    .toList()
                    .asMap()
                    .entries
                    .map((entry) {
                  final i = entry.key;
                  final itemCode = entry.value.key;
                  final qty = entry.value.value;
                  final product = productMap[itemCode];
                  final isLast =
                      i == quantities.length - 1;
                  return Column(
                    children: [
                      _ReviewItemRow(
                        itemCode: itemCode,
                        qty: qty,
                        product: product,
                      ),
                      if (!isLast)
                        const Divider(height: 1),
                    ],
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),

          // Comments
          const Text(
            'NOTES (OPTIONAL)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: commentsController,
            onChanged: (v) => ref
                .read(scheduledOrderWizardProvider.notifier)
                .setComments(v),
            maxLines: 3,
            decoration: const InputDecoration(
              hintText:
                  'Add any special instructions or notes...',
              alignLabelWithHint: true,
            ),
          ),

          if (wizardState.error != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded,
                      color: AppColors.error, size: 16),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      wizardState.error!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textTertiary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewItemRow extends StatelessWidget {
  final String itemCode;
  final int qty;
  final Product? product;

  const _ReviewItemRow({
    required this.itemCode,
    required this.qty,
    this.product,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = product?.imageUrl;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 44,
              height: 44,
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: AppColors.surfaceVariant,
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.surfaceVariant,
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          size: 18,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    )
                  : Container(
                      color: AppColors.surfaceVariant,
                      child: const Icon(
                        Icons.shopping_basket_outlined,
                        size: 20,
                        color: AppColors.textTertiary,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product?.itemName ?? itemCode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  itemCode,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.round),
            ),
            child: Text(
              'x$qty',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom Navigation Bar
// ─────────────────────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int step;
  final ScheduledOrderWizardState wizardState;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final TextEditingController commentsController;

  const _BottomNav({
    required this.step,
    required this.wizardState,
    required this.onBack,
    required this.onNext,
    required this.commentsController,
  });

  bool get _nextEnabled {
    switch (step) {
      case 1:
        return wizardState.selectedSchedule != null;
      case 2:
        return wizardState.selectedDeliveryDate != null;
      case 3:
        return true;
      case 4:
        return !wizardState.isSubmitting;
      default:
        return true;
    }
  }

  String get _nextLabel {
    if (step == 4) return 'Place Order';
    return 'Next';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: AppColors.bottomSheetShadow,
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        MediaQuery.of(context).padding.bottom + AppSpacing.lg,
      ),
      child: Row(
        children: [
          if (step > 1) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: wizardState.isSubmitting ? null : onBack,
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            flex: step > 1 ? 2 : 1,
            child: ElevatedButton(
              onPressed: _nextEnabled ? onNext : null,
              child: wizardState.isSubmitting && step == 4
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(_nextLabel),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CartState extension — safe cartId accessor
// ─────────────────────────────────────────────────────────────────────────────

extension _CartStateExt on CartState {
  String? get cartId => null;
}
