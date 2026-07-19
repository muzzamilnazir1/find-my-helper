import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/providers.dart';
import '../../../models/models.dart';
import '../home/home_screen.dart' show UserBottomNav;

class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key});

  static const Color kGreen = AppColors.primary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserModelProvider);
    final bookings = ref.watch(userBookingsProvider).valueOrNull ?? [];
    final completedCount = bookings
        .where((b) => b.status == BookingStatus.completed)
        .length;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (user) {
          if (user == null) return const SizedBox();
          return CustomScrollView(
            slivers: [
              // ============ GRADIENT HEADER ============
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 50, 20, 24),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.gradientStart,
                        AppColors.gradientEnd,
                      ],
                    ),
                    borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(30)),
                  ),
                  child: Column(
                    children: [
                      // Avatar
                      CircleAvatar(
                        radius: 46,
                        backgroundColor: Colors.white.withValues(alpha: 0.25),
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(user.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          )),
                      const SizedBox(height: 4),
                      Text(user.email,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          )),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('Customer Account',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            )),
                      ),
                    ],
                  ),
                ),
              ),

              // ============ STATS ROW ============
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatBox(
                          icon: Icons.calendar_month_rounded,
                          value: '${bookings.length}',
                          label: 'Total Bookings',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatBox(
                          icon: Icons.check_circle_rounded,
                          value: '$completedCount',
                          label: 'Completed',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ============ MENU ============
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      // My Location — real address Firestore se
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(user.uid)
                            .snapshots(),
                        builder: (context, snap) {
                          final data = snap.data?.data()
                              as Map<String, dynamic>?;
                          final addr = data?['address'] as String?;
                          return _MenuCard(
                            icon: Icons.location_on_rounded,
                            title: 'My Location',
                            subtitle: (addr != null && addr.isNotEmpty)
                                ? addr
                                : 'Set your default address',
                            onTap: () => context.push('/location'),
                          );
                        },
                      ),
                      _MenuCard(
                        icon: Icons.calendar_month_rounded,
                        title: 'My Bookings',
                        subtitle: 'View all your bookings',
                        onTap: () => context.push('/bookings'),
                      ),
                      _MenuCard(
                        icon: Icons.chat_bubble_rounded,
                        title: 'Messages',
                        subtitle: 'Chat with helpers',
                        onTap: () => context.push('/chats'),
                      ),
                      _MenuCard(
                        icon: Icons.support_agent_rounded,
                        title: 'Complaints',
                        subtitle: 'Report an issue',
                        onTap: () => context.push('/complaints'),
                      ),
                      _MenuCard(
                        icon: Icons.smart_toy_rounded,
                        title: 'AI Assistant',
                        subtitle: 'Get help & suggestions',
                        onTap: () => context.push('/ai-assistant'),
                      ),
                      _MenuCard(
                        icon: Icons.settings_rounded,
                        title: 'Account Settings',
                        subtitle: 'Update name & change password',
                        onTap: () => context.push('/account-settings'),
                      ),

                      const SizedBox(height: 8),

                      // Logout
                      _MenuCard(
                        icon: Icons.logout_rounded,
                        title: 'Logout',
                        subtitle: 'Sign out from account',
                        danger: true,
                        onTap: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Log Out'),
                              content: const Text(
                                  'Are you sure you want to log out?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(ctx, false),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () =>
                                      Navigator.pop(ctx, true),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.error),
                                  child: const Text('Log Out'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await ref
                                .read(authServiceProvider)
                                .signOut();
                            if (context.mounted) context.go('/login');
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const UserBottomNav(currentIndex: 4),
    );
  }
}

// ─── Stat box ─────────────────────────────────────────────────────────
class _StatBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  static const Color kGreen = AppColors.primary;

  const _StatBox({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
        children: [
          Container(
            height: 44, width: 44,
            decoration: BoxDecoration(
              color: kGreen.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: kGreen, size: 24),
          ),
          const SizedBox(height: 10),
          Text(value,
              style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w900,
              )),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black54,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              )),
        ],
      ),
    );
  }
}

// ─── Menu card ────────────────────────────────────────────────────────
class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  static const Color kGreen = AppColors.primary;

  const _MenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.error : kGreen;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          height: 44, width: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: danger ? AppColors.error : Colors.black87,
            )),
        subtitle: Text(subtitle,
            style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: Colors.black26),
      ),
    );
  }
}
