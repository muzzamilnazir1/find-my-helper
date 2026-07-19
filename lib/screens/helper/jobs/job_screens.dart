// ═════════════════════════════════════════════════════════════════════
//  Job Requests, Active Job, Job History  — all in one file
// ═════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import '../../../services/services.dart';

// ─── Job Requests Screen ──────────────────────────────────────────────────

class JobRequestsScreen extends ConsumerWidget {
  const JobRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(helperBookingsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Job Requests',
              style: TextStyle(fontWeight: FontWeight.w900)),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelStyle: TextStyle(
                fontWeight: FontWeight.w900, fontSize: 14),
            unselectedLabelStyle: TextStyle(
                fontWeight: FontWeight.w700, fontSize: 14),
            tabs: [
              Tab(text: 'New Requests'),
              Tab(text: 'Ongoing'),
            ],
          ),
        ),
        body: bookingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (all) {
            final pending = all
                .where((b) => b.status == BookingStatus.pending)
                .toList();
            final ongoing = all
                .where((b) =>
                    b.status == BookingStatus.accepted ||
                    b.status == BookingStatus.inProgress)
                .toList();

            return TabBarView(
              children: [
                _jobList(pending, 'No new requests',
                    'New job requests will appear here'),
                _jobList(ongoing, 'No ongoing jobs',
                    'Accepted jobs will appear here'),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _jobList(List<BookingModel> jobs, String title, String sub) {
    if (jobs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inbox_outlined,
                size: 60, color: AppColors.lightBorder),
            const SizedBox(height: 16),
            Text(title,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(sub,
                style: const TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: jobs.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _RequestCard(booking: jobs[i]),
      ),
    );
  }
}

class _RequestCard extends ConsumerWidget {
  final BookingModel booking;
  const _RequestCard({required this.booking});

  bool get _isPending => booking.status == BookingStatus.pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            offset: const Offset(0, 6),
            color: Colors.black.withValues(alpha: 0.04),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User name + avatar (tap = customer profile)
                Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () => _openUserProfile(context),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.15),
                        child: Text(
                          booking.userName.isNotEmpty
                              ? booking.userName[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: () => _openUserProfile(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    booking.userName.isNotEmpty
                                        ? booking.userName
                                        : 'Customer',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right_rounded,
                                    size: 16,
                                    color: AppColors.textHint),
                              ],
                            ),
                            Text(
                              booking.address ?? 'Lahore',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Status chip (ongoing ke liye)
                    if (!_isPending)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.secondary
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          booking.status == BookingStatus.accepted
                              ? 'Accepted'
                              : 'Ongoing',
                          style: const TextStyle(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                // Category + time
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(booking.helperCategory,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        )),
                    ),
                    const Spacer(),
                    Text(timeago.format(booking.createdAt),
                      style: const TextStyle(
                        color: AppColors.textHint, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 12),
                // Problem description
                Text(booking.description,
                  style: const TextStyle(fontSize: 14, height: 1.4)),
                const SizedBox(height: 10),
                // Schedule
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded,
                        size: 15, color: AppColors.textHint),
                    const SizedBox(width: 6),
                    Text(
                      '${booking.scheduledAt.day}/${booking.scheduledAt.month} '
                      'at ${booking.scheduledAt.hour}:'
                      '${booking.scheduledAt.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Chat + Location row
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      context.push('/chat/${booking.userId}', extra: {
                        'name': booking.userName.isNotEmpty
                            ? booking.userName
                            : 'Customer',
                        'helperId': '',
                        'isOtherHelper': false,
                        'otherUserId': booking.userId,
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 16),
                    label: const Text('Chat'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openLocationMap(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: BorderSide(
                          color: AppColors.textSecondary
                              .withValues(alpha: 0.4)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    icon: const Icon(Icons.map_rounded, size: 16),
                    label: const Text('Map'),
                  ),
                ),
              ],
            ),
          ),

          // Accept/Decline (sirf pending ke liye) ya View (ongoing)
          Padding(
            padding: const EdgeInsets.all(14),
            child: _isPending
                ? Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => ref
                              .read(firestoreServiceProvider)
                              .updateBookingStatus(
                                  booking.id, BookingStatus.rejected),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                          ),
                          child: const Text('Decline'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            await ref
                                .read(firestoreServiceProvider)
                                .updateBookingStatus(
                                    booking.id, BookingStatus.accepted);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text(
                                  'Accepted! Check the Ongoing tab.')),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary),
                          child: const Text('Accept'),
                        ),
                      ),
                    ],
                  )
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          context.push('/active-job/${booking.id}'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary),
                      icon: const Icon(Icons.work_rounded, size: 18),
                      label: const Text('Open Job'),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // Customer ki profile kholo
  void _openUserProfile(BuildContext context) {
    final name = booking.userName.isNotEmpty
        ? booking.userName
        : 'Customer';
    context.push('/user-profile/${booking.userId}?name=$name');
  }

  // Location map bottom sheet (OpenStreetMap)
  void _openLocationMap(BuildContext context) async {
    GeoPoint? loc = booking.userLocation;
    
    // Agar booking mein location nahi to Firestore se user ki location try karo
    if (loc == null) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(booking.userId)
            .get();
        loc = userDoc.data()?['location'] as GeoPoint?;
      } catch (_) {}
    }

    if (loc == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Customer has not set their location yet')),
        );
      }
      return;
    }

    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.65,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.location_on_rounded,
                      color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      booking.userName.isNotEmpty
                          ? "${booking.userName}'s Location"
                          : 'Customer Location',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(loc!.latitude, loc.longitude),
                  initialZoom: 15,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.fyp',
                  ),
                  MarkerLayer(markers: [
                    Marker(
                      point: LatLng(loc.latitude, loc.longitude),
                      width: 50, height: 50,
                      child: const Icon(Icons.location_on_rounded,
                          color: AppColors.primary, size: 44),
                    ),
                  ]),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(booking.address ?? 'Lahore',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            // Open in Google Maps button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final url = 'https://www.google.com/maps/search/?api=1'
                        '&query=${loc!.latitude},${loc.longitude}';
                    try {
                      await launchUrl(Uri.parse(url),
                          mode: LaunchMode.externalApplication);
                    } catch (_) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                              content: Text('Could not open Google Maps')),
                        );
                      }
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded,
                      color: AppColors.primary, size: 18),
                  label: const Text('Open in Google Maps',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
                      )),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ActiveJobScreen extends ConsumerStatefulWidget {
  final String bookingId;
  const ActiveJobScreen({super.key, required this.bookingId});

  @override
  ConsumerState<ActiveJobScreen> createState() => _ActiveJobScreenState();
}

class _ActiveJobScreenState extends ConsumerState<ActiveJobScreen> {
  Timer? _locationTimer;

  @override
  void initState() {
    super.initState();
    // Screen khulte hi location publish shuru karo
    _publishNow();
    // Har 10 second baad location update karo (live tracking ke liye)
    _locationTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _publishNow(),
    );
  }

  Future<void> _publishNow() async {
    try {
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      if (uid == null) return;
      final pos =
          await ref.read(locationServiceProvider).getCurrentPosition();
      if (pos != null) {
        await ref
            .read(locationServiceProvider)
            .publishHelperLocation(uid, pos);
      }
    } catch (_) {
      // location na mile to koi baat nahi
    }
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(helperBookingsProvider);

    return bookingsAsync.when(
      loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
          appBar: AppBar(), body: Center(child: Text('$e'))),
      data: (bookings) {
        final booking = bookings.firstWhere((b) => b.id == widget.bookingId);
        return _ActiveJobView(booking: booking);
      },
    );
  }
}

class _ActiveJobView extends ConsumerWidget {
  final BookingModel booking;
  const _ActiveJobView({required this.booking});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Active Job')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Job card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: AppColors.secondary.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Current Job',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  )),
                const SizedBox(height: 8),
                Text(booking.description,
                  style: const TextStyle(
                    fontSize: 15, height: 1.5)),
                const SizedBox(height: 8),
                if (booking.address != null)
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: AppColors.error, size: 16),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(booking.address!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13))),
                    ],
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Checklist
          const Text('Job Checklist',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _ChecklistItem('Arrived at the location'),
          _ChecklistItem('Assessed the problem'),
          _ChecklistItem('Started work'),
          _ChecklistItem('Completed work'),
          _ChecklistItem('Cleaned up area'),

          const SizedBox(height: 24),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/chat/${booking.userId}'),
                  icon: const Icon(Icons.chat_bubble_outline, size: 16),
                  label: const Text('Chat User'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    ref.read(firestoreServiceProvider)
                        .updateBookingStatus(
                            booking.id, BookingStatus.completed);
                    context.go('/helper-dashboard');
                  },
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Mark Done'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChecklistItem extends StatefulWidget {
  final String label;
  const _ChecklistItem(this.label);

  @override
  State<_ChecklistItem> createState() => _ChecklistItemState();
}

class _ChecklistItemState extends State<_ChecklistItem> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: GestureDetector(
        onTap: () => setState(() => _done = !_done),
        child: Container(
          width: 24, height: 24,
          decoration: BoxDecoration(
            color: _done ? AppColors.secondary : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: _done ? AppColors.secondary : AppColors.lightBorder,
              width: 1.5,
            ),
          ),
          child: _done
              ? const Icon(Icons.check, color: Colors.white, size: 14)
              : null,
        ),
      ),
      title: Text(
        widget.label,
        style: TextStyle(
          decoration: _done ? TextDecoration.lineThrough : null,
          color: _done ? AppColors.textHint : AppColors.textPrimary,
        ),
      ),
    );
  }
}

// ─── Job History Screen ───────────────────────────────────────────────────

class JobHistoryScreen extends ConsumerWidget {
  const JobHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(helperBookingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Job History')),
      body: bookingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (bookings) {
          final completed = bookings
              .where((b) => b.status == BookingStatus.completed)
              .toList();

          if (completed.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 60, color: AppColors.lightBorder),
                  SizedBox(height: 12),
                  Text('No completed jobs yet',
                    style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
                ],
              ),
            );
          }

          // Summary header
          final totalJobs = completed.length;

          return Column(
            children: [
              // Stats banner
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, Color(0xFF1D4ED8)]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _HistoryStat('$totalJobs', 'Total Jobs'),
                  ],
                ),
              ),

              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: completed.length,
                  itemBuilder: (_, i) {
                    final b = completed[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppColors.lightBorder.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.check_circle,
                                color: AppColors.success, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b.helperCategory,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                                Text(b.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12)),
                              ],
                            ),
                          ),
                          Text(timeago.format(b.createdAt),
                            style: const TextStyle(
                              color: AppColors.textHint, fontSize: 11)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HistoryStat extends StatelessWidget {
  final String value;
  final String label;
  const _HistoryStat(this.value, this.label);

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(value,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w800)),
      Text(label,
        style: const TextStyle(
          color: Colors.white70, fontSize: 12)),
    ],
  );
}
