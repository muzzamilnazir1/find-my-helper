import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/providers.dart';
import '../../../models/models.dart';
import '../../../services/services.dart';

class HelperDashboardScreen extends ConsumerStatefulWidget {
  const HelperDashboardScreen({super.key});

  @override
  ConsumerState<HelperDashboardScreen> createState() =>
      _HelperDashboardScreenState();
}

class _HelperDashboardScreenState
    extends ConsumerState<HelperDashboardScreen> {
  static const Color kGreen = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    final user     = ref.watch(currentUserModelProvider).valueOrNull;
    final uid      = ref.watch(authServiceProvider).currentUser?.uid;
    final helperAsync =
        uid == null ? null : ref.watch(helperDetailProvider(uid));
    final helper   = helperAsync?.valueOrNull;
    final bookings = ref.watch(helperBookingsProvider).valueOrNull ?? [];
    final pending  = bookings
        .where((b) => b.status == BookingStatus.pending)
        .toList();
    final active   = bookings
        .where((b) =>
            b.status == BookingStatus.accepted ||
            b.status == BookingStatus.inProgress)
        .toList();
    final completedCount = bookings
        .where((b) => b.status == BookingStatus.completed)
        .length;

    final isOnline = helper?.status == HelperStatus.available;
    final rating   = helper?.rating ?? 0.0;

    return Scaffold(
      backgroundColor: AppColors.lightBg,

      // ================= DRAWER (Sidebar) =================
      drawer: _HelperDrawer(
        name: user?.name ?? 'Helper',
        category: helper?.category ?? '',
        rating: rating,
      ),

      // ================= APP BAR =================
      appBar: AppBar(
        elevation: 0,
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        toolbarHeight: 70,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onLongPress: () async {
                // 🤫 Secret: naam long-press = demo jobs/chats menu
                final action = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Demo Data (Helper)'),
                    content: const Text(
                        '12 demo job requests + 6 demo chats add karo (apne dashboard ke liye). Demo ke liye useful.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, 'cancel'),
                          child: const Text('Cancel')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, 'clear'),
                          child: const Text('Clear',
                              style: TextStyle(color: Colors.red))),
                      ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, 'add'),
                          child: const Text('Add Demo')),
                    ],
                  ),
                );
                if (action == null || action == 'cancel') return;
                final uid = ref.read(authServiceProvider).currentUser?.uid;
                final hName = user?.name ?? 'Helper';
                if (uid == null) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please wait...')),
                );

                if (action == 'add') {
                  final helperDoc = ref.read(helperDetailProvider(uid)).valueOrNull;
                  final cat = helperDoc?.category ?? 'Plumber';
                  final jobs = await SeedService().seedDemoJobsForHelper(
                    helperId: uid, helperName: hName,
                    helperCategory: cat, count: 12,
                  );
                  await SeedService().seedDemoChatsForHelper(
                    helperId: uid, helperName: hName, count: 6,
                  );
                  ref.invalidate(helperBookingsProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$jobs jobs + 6 chats added!')),
                    );
                  }
                } else if (action == 'clear') {
                  final del = await SeedService().clearDemoJobsAndChats();
                  ref.invalidate(helperBookingsProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$del demo items removed')),
                    );
                  }
                }
              },
              child: Text(
                user?.name ?? 'Helper',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.star_rounded,
                    color: Colors.white, size: 18),
                const SizedBox(width: 4),
                Text(rating.toStringAsFixed(1),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 13)),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.circle,
                          size: 10,
                          color: isOnline
                              ? const Color(0xFFB9FFD9)
                              : const Color(0xFFFFC2C2)),
                      const SizedBox(width: 5),
                      Text(isOnline ? 'Online' : 'Offline',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Online/Offline switch (REAL - Firestore update)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Switch(
              value: isOnline,
              activeColor: Colors.white,
              activeTrackColor: Colors.white.withValues(alpha: 0.4),
              onChanged: (v) async {
                if (uid == null) return;
                await ref.read(firestoreServiceProvider).updateHelperStatus(
                      uid,
                      v ? HelperStatus.available
                        : HelperStatus.unavailable,
                    );
                ref.invalidate(helperDetailProvider(uid));
              },
            ),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(helperBookingsProvider);
          if (uid != null) ref.invalidate(helperDetailProvider(uid));
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ================= REVIEW GAUGE CARD =================
            _ReviewGaugeCard(
              rating: rating,
              completedJobs: completedCount,
              onTap: () {
                if (uid != null) context.push('/helper-reviews/$uid');
              },
            ),

            const SizedBox(height: 14),

            // ================= TODAY'S JOBS + ACTIVE (REAL) =================
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.inbox_rounded,
                    label: 'New Requests',
                    value: '${pending.length}',
                    onTap: () => context.push('/job-requests'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.work_rounded,
                    label: 'Active Jobs',
                    value: '${active.length}',
                    onTap: () => context.push('/job-history'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ================= INCOMING REQUESTS (REAL DATA) =================
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Incoming Requests',
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w900)),
                if (pending.isNotEmpty)
                  InkWell(
                    onTap: () => context.push('/job-requests'),
                    child: const Text('See All',
                        style: TextStyle(
                          color: kGreen,
                          fontWeight: FontWeight.w900,
                        )),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            if (pending.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Center(
                  child: Text(
                    'No new requests right now.\nStay online to receive jobs!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
            else
              ...pending.take(5).map((b) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _RequestCard(
                      name: b.userName.isNotEmpty
                          ? b.userName
                          : 'New Request',
                      service: b.helperCategory.isEmpty
                          ? (b.address ?? 'Lahore')
                          : b.helperCategory,
                      note: b.description,
                      onTap: () => context.push('/job-requests'),
                    ),
                  )),

            const SizedBox(height: 8),

            // ================= QUICK ACTIONS =================
            const Text('Quick Actions',
                style:
                    TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.0,
              children: [
                _QuickAction(
                  icon: Icons.event_available_rounded,
                  label: 'Availability',
                  onTap: () => context.push('/availability'),
                ),
                _QuickAction(
                  icon: Icons.my_location_rounded,
                  label: 'My Location',
                  onTap: () => context.push('/helper-location'),
                ),
                _QuickAction(
                  icon: Icons.history_rounded,
                  label: 'Job History',
                  onTap: () => context.push('/job-history'),
                ),
                _QuickAction(
                  icon: Icons.support_agent_rounded,
                  label: 'Complaints',
                  onTap: () => context.push('/complaints'),
                ),
              ],
            ),

            const SizedBox(height: 18),
          ],
        ),
      ),

      // ================= 4-TAB BOTTOM NAV =================
      bottomNavigationBar: const HelperBottomNav(currentIndex: 0),
    );
  }
}

// ─── Review Gauge Card (demo ka khaas feature) ─────────────────────────
class _ReviewGaugeCard extends StatelessWidget {
  final double rating;
  final int completedJobs;
  final VoidCallback onTap;

  static const Color kGreen = AppColors.primary;

  const _ReviewGaugeCard({
    required this.rating,
    required this.completedJobs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (rating / 5.0).clamp(0.0, 1.0);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              kGreen.withValues(alpha: 0.95),
              kGreen.withValues(alpha: 0.90),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              blurRadius: 20,
              offset: const Offset(0, 12),
              color: kGreen.withValues(alpha: 0.22),
            ),
          ],
        ),
        child: Row(
          children: [
            SizedBox(
              height: 76, width: 76,
              child: CustomPaint(
                painter: _GaugePainter(percent: percent),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          )),
                      const SizedBox(height: 2),
                      const Text('/ 5.0',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your Reviews',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      )),
                  const SizedBox(height: 4),
                  Text('Completed Jobs: $completedJobs',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      )),
                  const SizedBox(height: 4),
                  const Row(
                    children: [
                      Icon(Icons.verified_rounded,
                          color: Colors.white, size: 15),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text('Trusted profile',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            )),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double percent;
  _GaugePainter({required this.percent});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 6;

    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    final fgPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    const startAngle = 2.35619449;
    const sweepAngle = 4.71238898;

    canvas.drawArc(Rect.fromCircle(center: center, radius: radius),
        startAngle, sweepAngle, false, bgPaint);
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius),
        startAngle, sweepAngle * percent, false, fgPaint);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.percent != percent;
}

// ─── Stat card ──────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  static const Color kGreen = AppColors.primary;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
          boxShadow: [
            BoxShadow(
              blurRadius: 14,
              offset: const Offset(0, 8),
              color: Colors.black.withValues(alpha: 0.04),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 40, width: 40,
              decoration: BoxDecoration(
                color: kGreen.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: kGreen, size: 22),
            ),
            const SizedBox(height: 10),
            Text(value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                )),
            Text(label,
                style: const TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                )),
          ],
        ),
      ),
    );
  }
}

// ─── Request Card (real booking data) ──────────────────────────────────
class _RequestCard extends StatelessWidget {
  final String name;
  final String service;
  final String note;
  final VoidCallback onTap;

  static const Color kGreen = AppColors.primary;

  const _RequestCard({
    required this.name,
    required this.service,
    required this.note,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              blurRadius: 16,
              offset: const Offset(0, 10),
              color: Colors.black.withValues(alpha: 0.05),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: kGreen.withValues(alpha: 0.15),
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: kGreen,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      )),
                  const SizedBox(height: 2),
                  Text(service,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      )),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        )),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: kGreen,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('View',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  )),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Quick action tile ──────────────────────────────────────────────────
class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  static const Color kGreen = AppColors.primary;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 42, width: 42,
              decoration: BoxDecoration(
                color: kGreen.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: kGreen, size: 22),
            ),
            const SizedBox(height: 8),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                )),
          ],
        ),
      ),
    );
  }
}

// ─── Drawer / Sidebar (demo jaisa) ──────────────────────────────────────
class _HelperDrawer extends ConsumerWidget {
  final String name;
  final String category;
  final double rating;

  static const Color kGreen = AppColors.primary;

  const _HelperDrawer({
    required this.name,
    required this.category,
    required this.rating,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.gradientStart, AppColors.gradientEnd],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'H',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 24,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      )),
                  Text(
                    category.isEmpty ? 'Helper' : category,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            _drawerTile(context, Icons.dashboard_rounded, 'Dashboard',
                'Back to home screen', () => Navigator.pop(context)),
            _drawerTile(context, Icons.receipt_long_rounded, 'My Jobs',
                'Ongoing & completed jobs', () {
              Navigator.pop(context);
              context.push('/job-history');
            }),
            _drawerTile(context, Icons.event_available_rounded,
                'Availability', 'Set your working hours', () {
              Navigator.pop(context);
              context.push('/availability');
            }),
            _drawerTile(context, Icons.person_rounded, 'My Profile',
                'Edit skills, rate & bio', () {
              Navigator.pop(context);
              context.push('/helper-profile-edit');
            }),
            _drawerTile(context, Icons.support_agent_rounded, 'Complaints',
                'Report an issue', () {
              Navigator.pop(context);
              context.push('/complaints');
            }),

            const Spacer(),
            const Divider(),

            // Logout
            ListTile(
              leading: Container(
                height: 40, width: 40,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.logout_rounded,
                    color: AppColors.error, size: 22),
              ),
              title: const Text('Logout',
                  style: TextStyle(fontWeight: FontWeight.w900)),
              subtitle: const Text('Sign out from account',
                  style: TextStyle(fontSize: 12)),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Log Out'),
                    content:
                        const Text('Are you sure you want to log out?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.error),
                        child: const Text('Log Out'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ref.read(authServiceProvider).signOut();
                  if (context.mounted) context.go('/login');
                }
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _drawerTile(BuildContext context, IconData icon, String title,
      String subtitle, VoidCallback onTap) {
    return ListTile(
      leading: Container(
        height: 40, width: 40,
        decoration: BoxDecoration(
          color: kGreen.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: kGreen, size: 22),
      ),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      onTap: onTap,
    );
  }
}

// ─── Helper Bottom Nav (4 tabs — public, doosri screens use karengi) ───
class HelperBottomNav extends StatelessWidget {
  final int currentIndex;
  const HelperBottomNav({super.key, required this.currentIndex});

  static const Color kGreen = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: kGreen,
      unselectedItemColor: Colors.black45,
      showUnselectedLabels: true,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w900),
      onTap: (i) {
        if (i == currentIndex) return;
        switch (i) {
          case 0: context.go('/helper-dashboard'); break;
          case 1: context.push('/job-requests'); break;
          case 2: context.push('/chats'); break;
          case 3: context.push('/helper-profile-edit'); break;
        }
      },
      items: const [
        BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded), label: 'Home'),
        BottomNavigationBarItem(
            icon: Icon(Icons.work_rounded), label: 'Jobs'),
        BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_rounded), label: 'Chat'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded), label: 'Profile'),
      ],
    );
  }
}
