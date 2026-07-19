import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../../../services/services.dart';
import '../../../widgets/rating_summary.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String? initialCategory;
  const SearchScreen({super.key, this.initialCategory});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCategory = '';
  double _maxDistance = 10;
  double _minRating = 0;

  static const _categories = [
    'All', 'Plumber', 'Carpenter', 'Cook', 'Gardener',
    'Mechanic', 'Electrician', 'Cleaner', 'Painter', 'Nurse',
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory ?? '';
    _triggerSearch();
  }

  void _triggerSearch() async {
    final loc = await ref.read(locationServiceProvider).getCurrentPosition();
    if (!mounted) return;
    ref.read(helperSearchParamsProvider.notifier).state = HelperSearchParams(
      category:  _selectedCategory == 'All' ? '' : _selectedCategory,
      lat:       loc?.latitude  ?? 31.5204,  // Lahore fallback
      lng:       loc?.longitude ?? 74.3587,
      radiusKm:  _maxDistance,
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final helpersAsync = ref.watch(nearbyHelpersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Helpers'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Map view',
            onPressed: () => context.push('/map'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar + filter
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search by name or skill...',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => _showFilterSheet(context),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.tune, color: Colors.white, size: 22),
                  ),
                ),
              ],
            ),
          ),

          // Category chips
          SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _categories.length,
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final active = cat == 'All'
                    ? _selectedCategory.isEmpty
                    : _selectedCategory == cat;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCategory = cat == 'All' ? '' : cat;
                    });
                    _triggerSearch();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: active ? AppColors.primary : AppColors.lightBorder),
                    ),
                    child: Center(
                      child: Text(cat,
                        style: TextStyle(
                          color: active ? Colors.white : AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        )),
                    ),
                  ),
                );
              },
            ),
          ),

          // Results
          Expanded(
            child: helpersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (helpers) {
                // Client-side text filter
                final query = _searchCtrl.text.toLowerCase();
                final filtered = query.isEmpty
                    ? helpers
                    : helpers.where((h) =>
                        h.name.toLowerCase().contains(query) ||
                        h.category.toLowerCase().contains(query) ||
                        h.skills.any((s) => s.toLowerCase().contains(query)),
                      ).toList();

                // Rating filter
                final ratingFiltered = _minRating == 0
                    ? filtered
                    : filtered.where((h) => h.rating >= _minRating).toList();

                if (ratingFiltered.isEmpty) {
                  return _buildEmpty();
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: ratingFiltered.length,
                  itemBuilder: (_, i) =>
                      _HelperCard(helper: ratingFiltered[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.search_off, size: 60, color: AppColors.lightBorder),
        const SizedBox(height: 16),
        const Text('No helpers found',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text('Try a different category or increase the search radius.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary)),
      ],
    ),
  );

  void _showFilterSheet(BuildContext context) {
    double tempDist   = _maxDistance;
    double tempRating = _minRating;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Filters',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      setModal(() { tempDist = 10; tempRating = 0; });
                    },
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Text('Max distance: ${tempDist.round()} km',
                style: const TextStyle(fontWeight: FontWeight.w600)),
              Slider(
                value: tempDist,
                min: 1, max: 50,
                divisions: 49,
                activeColor: AppColors.primary,
                onChanged: (v) => setModal(() => tempDist = v),
              ),

              const SizedBox(height: 8),
              Text('Minimum rating: ${tempRating == 0 ? 'Any' : '${tempRating.toStringAsFixed(1)}★'}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
              Slider(
                value: tempRating,
                min: 0, max: 5,
                divisions: 10,
                activeColor: AppColors.starFilled,
                onChanged: (v) => setModal(() => tempRating = v),
              ),

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _maxDistance = tempDist;
                      _minRating   = tempRating;
                    });
                    _triggerSearch();
                    Navigator.pop(ctx);
                  },
                  child: const Text('Apply Filters'),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _HelperCard extends StatelessWidget {
  final HelperModel helper;
  const _HelperCard({required this.helper});

  Color get _statusColor => switch (helper.status) {
    HelperStatus.available   => AppColors.available,
    HelperStatus.busy        => AppColors.busy,
    HelperStatus.unavailable => AppColors.unavailable,
  };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/helper/${helper.uid}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.lightBorder.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.userTint,
                  backgroundImage: helper.photoUrl != null
                      ? NetworkImage(helper.photoUrl!) : null,
                  child: helper.photoUrl == null
                      ? Text(helper.name[0].toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ))
                      : null,
                ),
                // Status dot
                Positioned(
                  right: 0, bottom: 0,
                  child: Container(
                    width: 14, height: 14,
                    decoration: BoxDecoration(
                      color: _statusColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(helper.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                      if (helper.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified,
                            color: AppColors.primary, size: 15),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(helper.category,
                    style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12)),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Flexible(
                        child: RatingSummary(
                          rating:       helper.rating,
                          totalReviews: helper.totalReviews,
                          starSize: 11,
                          fontSize: 10,
                        ),
                      ),
                      if (helper.distanceKm != null) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.location_on,
                            color: AppColors.textHint, size: 11),
                        Text(
                          '${helper.distanceKm!.toStringAsFixed(1)}km',
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  // Skills chips (compact)
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: helper.skills.take(2).map((s) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(s,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary, fontSize: 10,
                          fontWeight: FontWeight.w500)),
                    )).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
