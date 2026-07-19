import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/providers.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  static const Color kGreen = AppColors.primary;
  static const Color kDark = Color(0xFF1A1D21);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: CustomScrollView(
        slivers: [
          // ── Header ──
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A1D21), Color(0xFF2D3436)],
                ),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 44, width: 44,
                        decoration: BoxDecoration(
                          color: kGreen,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.admin_panel_settings_rounded,
                            color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Admin Panel',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                )),
                            Text('FindMyHelper Management',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontWeight: FontWeight.w600,
                                )),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout_rounded,
                            color: Colors.white70),
                        onPressed: () async {
                          await ref.read(authServiceProvider).signOut();
                          if (context.mounted) context.go('/login');
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Stats ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Overview',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                          child: _StatCard(
                              collection: 'users',
                              label: 'Users',
                              icon: Icons.people_rounded,
                              color: Colors.blue)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _StatCard(
                              collection: 'helpers',
                              label: 'Helpers',
                              icon: Icons.engineering_rounded,
                              color: kGreen)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                          child: _StatCard(
                              collection: 'bookings',
                              label: 'Bookings',
                              icon: Icons.calendar_month_rounded,
                              color: Colors.orange)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _StatCard(
                              collection: 'complaints',
                              label: 'Complaints',
                              icon: Icons.report_rounded,
                              color: Colors.red)),
                    ],
                  ),

                  const SizedBox(height: 24),
                  const Text('Management',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),

                  _MenuTile(
                    icon: Icons.people_rounded,
                    title: 'Manage Users',
                    subtitle: 'View, search & delete user accounts',
                    color: Colors.blue,
                    onTap: () => context.push('/admin/users'),
                  ),
                  _MenuTile(
                    icon: Icons.engineering_rounded,
                    title: 'Manage Helpers',
                    subtitle: 'View, verify & delete helper accounts',
                    color: kGreen,
                    onTap: () => context.push('/admin/helpers'),
                  ),
                  _MenuTile(
                    icon: Icons.report_rounded,
                    title: 'Complaints',
                    subtitle: 'View & resolve customer complaints',
                    color: Colors.red,
                    onTap: () => context.push('/admin/complaints'),
                  ),
                  _MenuTile(
                    icon: Icons.calendar_month_rounded,
                    title: 'All Bookings',
                    subtitle: 'View all bookings across the platform',
                    color: Colors.orange,
                    onTap: () => context.push('/admin/bookings'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Live count card ──
class _StatCard extends StatelessWidget {
  final String collection;
  final String label;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.collection,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snap) {
        final count = snap.data?.docs.length ?? 0;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.lightBorder),
          ),
          child: Row(
            children: [
              Container(
                height: 38, width: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$count',
                        style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w900)),
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          height: 44, width: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle:
            Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: AppColors.textHint),
      ),
    );
  }
}
