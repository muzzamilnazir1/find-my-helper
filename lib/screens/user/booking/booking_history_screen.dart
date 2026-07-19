import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/providers.dart';
import '../../../models/models.dart';
import '../home/home_screen.dart' show UserBottomNav;
import '../../../widgets/states.dart';

class BookingHistoryScreen extends ConsumerStatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  ConsumerState<BookingHistoryScreen> createState() =>
      _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends ConsumerState<BookingHistoryScreen>
    with SingleTickerProviderStateMixin {
  static const Color kGreen = AppColors.primary;
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(userBookingsProvider);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        title: const Text('My Bookings',
            style: TextStyle(fontWeight: FontWeight.w900)),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w900),
          tabs: const [
            Tab(text: 'Ongoing'),
            Tab(text: 'Pending'),
            Tab(text: 'Completed'),
          ],
        ),
      ),
      body: bookingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          message: 'Could not load your bookings. Check your internet.',
          onRetry: () => ref.invalidate(userBookingsProvider),
        ),
        data: (all) {
          final ongoing = all
              .where((b) =>
                  b.status == BookingStatus.accepted ||
                  b.status == BookingStatus.inProgress)
              .toList();
          final pending = all
              .where((b) => b.status == BookingStatus.pending)
              .toList();
          final completed = all
              .where((b) =>
                  b.status == BookingStatus.completed ||
                  b.status == BookingStatus.cancelled ||
                  b.status == BookingStatus.rejected)
              .toList();

          return TabBarView(
            controller: _tab,
            children: [
              _list(ongoing, 'No ongoing bookings'),
              _list(pending, 'No pending bookings'),
              _list(completed, 'No completed bookings'),
            ],
          );
        },
      ),
      bottomNavigationBar: const UserBottomNav(currentIndex: 1),
    );
  }

  Widget _list(List<BookingModel> items, String emptyMsg) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today_rounded,
                size: 60, color: Colors.black.withValues(alpha: 0.15)),
            const SizedBox(height: 12),
            Text(emptyMsg,
                style: const TextStyle(
                  color: Colors.black45,
                  fontWeight: FontWeight.w700,
                )),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (_, i) => _BookingCard(booking: items[i]),
    );
  }
}

class _BookingCard extends ConsumerWidget {
  final BookingModel booking;
  const _BookingCard({required this.booking});

  static const Color kGreen = AppColors.primary;

  (Color, String) _statusInfo() => switch (booking.status) {
        BookingStatus.pending    => (AppColors.warning, 'Pending'),
        BookingStatus.accepted   => (AppColors.info, 'Accepted'),
        BookingStatus.inProgress => (kGreen, 'In Progress'),
        BookingStatus.completed  => (kGreen, 'Completed'),
        BookingStatus.cancelled  => (AppColors.error, 'Cancelled'),
        BookingStatus.rejected   => (AppColors.error, 'Rejected'),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (statusColor, statusText) = _statusInfo();
    final dateStr =
        DateFormat('dd MMM, hh:mm a').format(booking.scheduledAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 10),
            color: Colors.black.withValues(alpha: 0.04),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: kGreen.withValues(alpha: 0.14),
                child: Text(
                  booking.helperName.isNotEmpty
                      ? booking.helperName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: kGreen,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(booking.helperName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        )),
                    const SizedBox(height: 2),
                    Text(booking.helperCategory,
                        style: const TextStyle(
                          color: kGreen,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        )),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    )),
              ),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              const Icon(Icons.schedule_rounded,
                  size: 16, color: Colors.black45),
              const SizedBox(width: 6),
              Text(dateStr,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  )),
            ],
          ),
          if (booking.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.notes_rounded,
                    size: 16, color: Colors.black45),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(booking.description,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      )),
                ),
              ],
            ),
          ],

          const SizedBox(height: 12),

          // Action buttons
          Row(
            children: [
              // Track (agar in progress)
              if (booking.status == BookingStatus.inProgress ||
                  booking.status == BookingStatus.accepted)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        context.push('/track/${booking.id}'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: kGreen),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    icon: const Icon(Icons.location_on_rounded,
                        size: 14, color: kGreen),
                    label: const Text('Track',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: kGreen,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        )),
                  ),
                ),
              // Chat button (seedha helper ki chat)
              if (booking.status != BookingStatus.cancelled &&
                  booking.status != BookingStatus.rejected) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/chat/${booking.helperId}',
                      extra: {
                        'name': booking.helperName,
                        'helperId': booking.helperId,
                        'isOtherHelper': true,
                      },
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                          color: Colors.black.withValues(alpha: 0.15)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    icon: const Icon(Icons.chat_bubble_rounded,
                        size: 14, color: Colors.black54),
                    label: const Text('Chat',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: Colors.black54,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        )),
                  ),
                ),
                const SizedBox(width: 8),
                // Helper profile button
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                        if (booking.helperId.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Helper ID not available')),
                          );
                          return;
                        }
                        context.push('/helper/${booking.helperId}');
                      },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                          color: Colors.black.withValues(alpha: 0.15)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    icon: const Icon(Icons.person_rounded,
                        size: 14, color: Colors.black54),
                    label: const Text('Profile',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: Colors.black54,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        )),
                  ),
                ),
              ],
            ],
          ),
          // ── Complete + Cancel (sirf ongoing bookings ke liye) ──
          if (booking.status == BookingStatus.accepted ||
              booking.status == BookingStatus.inProgress)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Cancel Booking?'),
                            content: const Text(
                                'Are you sure you want to cancel?'),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(ctx, false),
                                child: const Text('No'),
                              ),
                              ElevatedButton(
                                onPressed: () =>
                                    Navigator.pop(ctx, true),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.error),
                                child: const Text('Cancel Booking'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true && context.mounted) {
                          await ref
                              .read(firestoreServiceProvider)
                              .updateBookingStatus(
                                  booking.id, BookingStatus.cancelled);
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          )),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await ref
                            .read(firestoreServiceProvider)
                            .updateBookingStatus(
                                booking.id, BookingStatus.completed);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Booking completed! You can now rate the helper.')),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kGreen,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Complete',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          )),
                    ),
                  ),
                ],
              ),
            ),
          // ── Rate (agar completed aur review nahi kiya) ──
          if (booking.status == BookingStatus.completed &&
              !booking.hasReview)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () =>
                      context.push('/review', extra: booking),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGreen,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.star_rounded,
                      size: 16, color: Colors.white),
                  label: const Text('Rate & Review',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      )),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
