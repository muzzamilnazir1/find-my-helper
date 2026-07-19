import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../../../widgets/rating_summary.dart';
import '../reviews/helper_reviews_screen.dart';

class HelperDetailScreen extends ConsumerWidget {
  final String helperId;
  const HelperDetailScreen({super.key, required this.helperId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final helperAsync = ref.watch(helperDetailProvider(helperId));

    return helperAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $e'))),
      data: (helper) {
        if (helper == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Helper not found')));
        }
        return _HelperDetailView(helper: helper);
      },
    );
  }
}

class _HelperDetailView extends ConsumerStatefulWidget {
  final HelperModel helper;
  const _HelperDetailView({required this.helper});

  @override
  ConsumerState<_HelperDetailView> createState() => _HelperDetailViewState();
}

class _HelperDetailViewState extends ConsumerState<_HelperDetailView>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Color get _statusColor => switch (widget.helper.status) {
    HelperStatus.available   => AppColors.available,
    HelperStatus.busy        => AppColors.busy,
    HelperStatus.unavailable => AppColors.unavailable,
  };

  String get _statusLabel => switch (widget.helper.status) {
    HelperStatus.available   => 'Available Now',
    HelperStatus.busy        => 'Busy',
    HelperStatus.unavailable => 'Offline',
  };

  @override
  Widget build(BuildContext context) {
    final h = widget.helper;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App bar / hero ─────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 46,
                          backgroundColor: Colors.white,
                          backgroundImage: h.photoUrl != null
                              ? NetworkImage(h.photoUrl!) : null,
                          child: h.photoUrl == null
                              ? Text(h.name[0],
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 36,
                                    fontWeight: FontWeight.w700))
                              : null,
                        ),
                        if (h.isVerified)
                          const Positioned(
                            right: 0, bottom: 0,
                            child: CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.white,
                              child: Icon(Icons.verified,
                                  color: AppColors.primary, size: 18),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(h.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      )),
                    Text(h.category,
                      style: const TextStyle(
                        color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
                onPressed: () => context.push(
                  '/chat/${h.uid}',
                  extra: {
                    'name': h.name,
                    'helperId': h.uid,
                    'isOtherHelper': true,
                  },
                ),
              ),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // ── Stats row ─────────────────────────────────────────
                  Row(
                    children: [
                      _Stat('${h.completedJobs}', 'Jobs Done',
                          Icons.check_circle_outline),
                      _StatDivider(),
                      _Stat(h.rating.toStringAsFixed(1), 'Rating',
                          Icons.star_rounded),
                      _StatDivider(),
                      _Stat('${h.totalReviews}', 'Reviews',
                          Icons.rate_review_outlined),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Status + rate ─────────────────────────────────────
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8, height: 8,
                              decoration: BoxDecoration(
                                color: _statusColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(_statusLabel,
                              style: TextStyle(
                                color: _statusColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              )),
                          ],
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Skills ────────────────────────────────────────────
                  if (h.skills.isNotEmpty) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: const Text('Skills',
                        style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8, runSpacing: 8,
                      children: h.skills.map((s) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(s,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          )),
                      )).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── About ─────────────────────────────────────────────
                  if (h.bio.isNotEmpty) ...[
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('About',
                        style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(h.bio,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.6,
                        )),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),

          // ── Tabs: About / Reviews ─────────────────────────────────────
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyTabBar(
              TabBar(
                controller: _tab,
                tabs: const [
                  Tab(text: 'Details'),
                  Tab(text: 'Reviews'),
                ],
              ),
            ),
          ),

          SliverFillRemaining(
            child: TabBarView(
              controller: _tab,
              children: [
                // Details tab
                _DetailsTab(helper: h),
                // Reviews tab — sirf list (poori screen nahi)
                _ReviewsTab(helperId: h.uid),
              ],
            ),
          ),
        ],
      ),

      // ── Bottom CTA ──────────────────────────────────────────────────────
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              // Call button
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: () => _callHelper(context, h.phone),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.call_rounded,
                      color: AppColors.primary, size: 20),
                  label: const Text('Call',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
                      )),
                ),
              ),
              const SizedBox(width: 12),
              // Book button
              Expanded(
                flex: 3,
                child: ElevatedButton.icon(
                  onPressed: h.status == HelperStatus.available
                      ? () => context.push('/book/${h.uid}', extra: h)
                      : null,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(h.status == HelperStatus.available
                      ? 'Book Now' : 'Unavailable'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Phone dialer kholo
  Future<void> _callHelper(BuildContext context, String phone) async {
    final uri = Uri.parse('tel:$phone');
    try {
      await launchUrl(uri);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Call $phone')),
        );
      }
    }
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  const _Stat(this.value, this.label, this.icon);

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(height: 4),
        Text(value,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        Text(label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      ],
    ),
  );
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 1, height: 40,
    color: AppColors.lightBorder,
  );
}

// ─── Reviews tab (simple list — poori screen nahi) ────────────────────
class _ReviewsTab extends ConsumerWidget {
  final String helperId;
  const _ReviewsTab({required this.helperId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(helperReviewsProvider(helperId));

    return reviewsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Could not load reviews.',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
      ),
      data: (reviews) {
        if (reviews.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.rate_review_outlined,
                      size: 50, color: AppColors.lightBorder),
                  SizedBox(height: 12),
                  Text('No reviews yet',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      )),
                  SizedBox(height: 4),
                  Text('Be the first to review this helper',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13)),
                ],
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: reviews.length,
          itemBuilder: (_, i) {
            final r = reviews[i];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.lightBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.12),
                        child: Text(
                          r.userName.isNotEmpty
                              ? r.userName[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          r.userName.isNotEmpty ? r.userName : 'Customer',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              color: AppColors.starFilled, size: 16),
                          const SizedBox(width: 2),
                          Text(r.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                  if (r.comment.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(r.comment,
                        style: const TextStyle(
                            fontSize: 13, height: 1.4)),
                  ],
                  if (r.tags.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6, runSpacing: 6,
                      children: r.tags
                          .map((t) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.10),
                                  borderRadius:
                                      BorderRadius.circular(20),
                                ),
                                child: Text(t,
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    )),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _DetailsTab extends StatelessWidget {
  final HelperModel helper;
  const _DetailsTab({required this.helper});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _DetailRow(Icons.work_outline, 'Category', helper.category),
        _DetailRow(Icons.phone_outlined, 'Phone', helper.phone),
        _DetailRow(Icons.check_circle_outline, 'Jobs Completed',
            '${helper.completedJobs} jobs'),
        if (helper.isVerified)
          _DetailRow(Icons.verified, 'Verification', 'ID Verified'),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
              style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12)),
            Text(value,
              style: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 14)),
          ],
        ),
      ],
    ),
  );
}

class _StickyTabBar extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _StickyTabBar(this.tabBar);

  @override
  Widget build(_, __, ___) => ColoredBox(
    color: Colors.white,
    child: tabBar,
  );

  @override double get minExtent => tabBar.preferredSize.height;
  @override double get maxExtent => tabBar.preferredSize.height;
  @override bool shouldRebuild(_) => false;
}
