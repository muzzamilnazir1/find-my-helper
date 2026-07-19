import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../core/constants/app_colors.dart';

/// Compact star + number display used on helper cards and profile headers.
class RatingSummary extends StatelessWidget {
  final double rating;
  final int totalReviews;
  final bool showCount;
  final double starSize;
  final double fontSize;

  const RatingSummary({
    super.key,
    required this.rating,
    required this.totalReviews,
    this.showCount = true,
    this.starSize = 14,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RatingBarIndicator(
          rating:       rating,
          itemSize:     starSize,
          itemBuilder:  (_, __) =>
              const Icon(Icons.star_rounded, color: AppColors.starFilled),
          unratedColor: AppColors.starEmpty,
        ),
        const SizedBox(width: 4),
        Text(
          rating.toStringAsFixed(1),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: fontSize,
            color: AppColors.starFilled,
          ),
        ),
        if (showCount) ...[
          const SizedBox(width: 3),
          Text(
            '($totalReviews)',
            style: TextStyle(
              fontSize: fontSize - 1,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
