import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/app_navigator.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/providers/compare_provider.dart';
import 'package:snappyfresh/screens/comparison_screen.dart';

class CompareBadge extends ConsumerStatefulWidget {
  const CompareBadge({super.key});

  @override
  ConsumerState<CompareBadge> createState() => _CompareBadgeState();
}

class _CompareBadgeState extends ConsumerState<CompareBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _bounceController;
  late Animation<double> _scaleAnimation;
  int _prevCount = 0;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compareState = ref.watch(compareProvider);
    final count = compareState.count;

    if (count > _prevCount && count > 0) {
      _bounceController.reset();
      _bounceController.forward();
    } else if (count == 0 && _prevCount > 0) {
      _bounceController.reverse();
    } else if (count > 0 && !_bounceController.isCompleted) {
      _bounceController.forward();
    }
    _prevCount = count;

    // Keep widget in tree during exit animation; hide after animation completes
    if (count == 0 && _bounceController.isDismissed) return const SizedBox.shrink();

    return Positioned(
      bottom: 90,
      left: 0,
      right: 0,
      child: Center(
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: GestureDetector(
            onTap: () => AppNavigator.push(context, const ComparisonScreen()),
            onLongPress: () {
              HapticFeedback.heavyImpact();
              _bounceController.reverse().then((_) {
                ref.read(compareProvider.notifier).clearAll();
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.round),
                boxShadow: AppColors.coloredShadow(AppColors.primary),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.compare_arrows_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Comparing ($count)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
