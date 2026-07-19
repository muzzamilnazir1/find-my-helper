import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../core/constants/app_colors.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../../../services/services.dart';

class HelperReviewsScreen extends ConsumerWidget {
  final String helperId;
  final String helperName;

  const HelperReviewsScreen({
    super.key,
    required this.helperId,
    required this.helperName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(helperReviewsProvider(helperId));
    final breakdownAsync = ref.watch(helperRatingBreakdownProvider(helperId));

    return Scaffold(
      appBar: AppBar(title: Text('$helperName — Reviews')),
      body: reviewsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (reviews) {
          if (reviews.isEmpty) {
            return _buildEmptyState();
          }

          final avgRating = reviews.isEmpty
              ? 0.0
              : reviews.map((r) => r.rating).reduce((a, b) => a + b) /
                  reviews.length;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // ── Summary card ──────────────────────────────────────────
              _RatingSummaryCard(
                avgRating:    avgRating,
                totalReviews: reviews.length,
                breakdownAsync: breakdownAsync,
              ),

              const SizedBox(height: 24),

              // ── Most common tags ──────────────────────────────────────
              _TopTagsRow(reviews: reviews),

              const SizedBox(height: 24),

              // ── Individual reviews ────────────────────────────────────
              Text('All Reviews (${reviews.length})',
                style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              ...reviews.map((r) => _ReviewCard(review: r)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.star_border_rounded,
            size: 64, color: AppColors.starEmpty),
          const SizedBox(height: 16),
          const Text('No reviews yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'Be the first to leave a review\nafter booking this helper.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ─── Rating summary with bar breakdown ───────────────────────────────────

class _RatingSummaryCard extends StatelessWidget {
  final double avgRating;
  final int totalReviews;
  final AsyncValue<Map<String, int>> breakdownAsync;

  const _RatingSummaryCard({
    required this.avgRating,
    required this.totalReviews,
    required this.breakdownAsync,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lightBorder.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          // Big avg number
          Column(
            children: [
              Text(avgRating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w800,
                  color: AppColors.starFilled,
                  height: 1,
                )),
              const SizedBox(height: 6),
              RatingBarIndicator(
                rating: avgRating,
                itemSize: 16,
                itemBuilder: (_, __) =>
                    const Icon(Icons.star_rounded, color: AppColors.starFilled),
                unratedColor: AppColors.starEmpty,
              ),
              const SizedBox(height: 4),
              Text('$totalReviews reviews',
                style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 12)),
            ],
          ),

          const SizedBox(width: 24),
          const VerticalDivider(),
          const SizedBox(width: 16),

          // Bar chart breakdown
          Expanded(
            child: breakdownAsync.when(
              loading: () => const SizedBox(height: 80,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
              error: (_, __) => const SizedBox(),
              data: (breakdown) => Column(
                children: [5, 4, 3, 2, 1].map((star) {
                  final count = breakdown[star.toString()] ?? 0;
                  final fraction = totalReviews == 0 ? 0.0 : count / totalReviews;
                  return _BreakdownRow(
                    star: star, count: count, fraction: fraction);
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final int star;
  final int count;
  final double fraction;

  const _BreakdownRow({
    required this.star,
    required this.count,
    required this.fraction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text('$star',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(width: 4),
          const Icon(Icons.star_rounded, size: 12, color: AppColors.starFilled),
          const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value:           fraction,
                backgroundColor: AppColors.starEmpty,
                color:           AppColors.starFilled,
                minHeight:       7,
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 22,
            child: Text('$count',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

// ─── Most-used tags row ───────────────────────────────────────────────────

class _TopTagsRow extends StatelessWidget {
  final List<ReviewModel> reviews;
  const _TopTagsRow({required this.reviews});

  @override
  Widget build(BuildContext context) {
    // Count tag frequency
    final tagCount = <String, int>{};
    for (final r in reviews) {
      for (final t in r.tags) {
        tagCount[t] = (tagCount[t] ?? 0) + 1;
      }
    }
    if (tagCount.isEmpty) return const SizedBox();

    final sorted = tagCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Most mentioned',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: top.map((e) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(e.key,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  )),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('${e.value}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    )),
                ),
              ],
            ),
          )).toList(),
        ),
      ],
    );
  }
}

// ─── Individual review card ───────────────────────────────────────────────

class _ReviewCard extends StatelessWidget {
  final ReviewModel review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: avatar + name + time
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                backgroundImage: review.userPhoto != null
                    ? NetworkImage(review.userPhoto!) : null,
                child: review.userPhoto == null
                    ? Text(
                        review.userName[0].toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                    Text(timeago.format(review.createdAt),
                      style: const TextStyle(
                        color: AppColors.textHint, fontSize: 12)),
                  ],
                ),
              ),
              // Star badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.starFilled.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded,
                      color: AppColors.starFilled, size: 14),
                    const SizedBox(width: 3),
                    Text(review.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: AppColors.starFilled,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      )),
                  ],
                ),
              ),
            ],
          ),

          // Tags
          if (review.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: review.tags.map((t) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(t,
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  )),
              )).toList(),
            ),
          ],

          // Comment
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(review.comment,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              )),
          ],
        ],
      ),
    );
  }
}
