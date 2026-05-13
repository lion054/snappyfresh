import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

class RatingStars extends StatelessWidget {
  final double rating;
  final int? reviewCount;
  final double size;
  final bool showCount;

  const RatingStars({
    super.key,
    required this.rating,
    this.reviewCount,
    this.size = 14,
    this.showCount = true,
  });

  const RatingStars.compact({
    super.key,
    required this.rating,
    this.reviewCount,
  })  : size = 12,
        showCount = false;

  const RatingStars.detailed({
    super.key,
    required this.rating,
    this.reviewCount,
  })  : size = 18,
        showCount = true;

  static const Color _starColor = Color(0xFFFCD34D);

  @override
  Widget build(BuildContext context) {
    if (rating <= 0) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RatingBarIndicator(
          rating: rating.clamp(0.0, 5.0),
          itemBuilder: (context, _) => const Icon(
            Icons.star_rounded,
            color: _starColor,
          ),
          unratedColor: _starColor.withValues(alpha: 0.25),
          itemCount: 5,
          itemSize: size,
          direction: Axis.horizontal,
        ),
        if (showCount && reviewCount != null && reviewCount! > 0) ...[
          const SizedBox(width: 4),
          Text(
            '(${reviewCount!})',
            style: TextStyle(
              fontSize: size - 2,
              color: const Color(0xFF9CA3AF),
              height: 1,
            ),
          ),
        ] else if (showCount && rating > 0) ...[
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: TextStyle(
              fontSize: size - 1,
              color: const Color(0xFF6B7280),
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
        ],
      ],
    );
  }
}
