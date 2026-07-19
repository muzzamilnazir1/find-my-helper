import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/providers.dart';
import '../../../services/services.dart';
import '../../../models/models.dart';
import '../../../widgets/skeletons.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const Color kGreen = AppColors.primary;

  // User ki location (helpers ko distance se sort karne ke liye)
  double? _myLat;
  double? _myLng;

  @override
  void initState() {
    super.initState();
    _loadMyLocation();
  }

  Future<void> _loadMyLocation() async {
    try {
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      if (uid == null) return;
      // Pehle Firestore mein saved location dekho
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final data = doc.data();
      final loc = data?['location'];
      if (loc is GeoPoint) {
        setState(() {
          _myLat = loc.latitude;
          _myLng = loc.longitude;
        });
      }
    } catch (_) {
      // location na mile to koi baat nahi, rating se sort hoga
    }
  }

  static const _services = [
    {'icon': Icons.plumbing, 'name': 'Plumber'},
    {'icon': Icons.bolt, 'name': 'Electrician'},
    {'icon': Icons.cleaning_services, 'name': 'Cleaner'},
    {'icon': Icons.restaurant_rounded, 'name': 'Cook'},
    {'icon': Icons.brush, 'name': 'Painter'},
    {'icon': Icons.home_repair_service, 'name': 'Carpenter'},
    {'icon': Icons.ac_unit, 'name': 'AC Repair'},
    {'icon': Icons.park, 'name': 'Gardener'},
  ];

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authServiceProvider).currentUser?.uid;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: GestureDetector(
          onLongPress: () async {
            // 🤫 Secret: title ko der tak dabao = demo data menu
            final action = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Demo Data'),
                content: const Text(
                    'Har category mein 8 demo helpers (ratings, location, reviews ke saath) add karo. Yeh supervisor demo ke liye useful hai.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, 'cancel'),
                      child: const Text('Cancel')),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, 'clear'),
                      child: const Text('Clear All',
                          style: TextStyle(color: Colors.red))),
                  ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, 'add'),
                      child: const Text('Add Helpers')),
                ],
              ),
            );
            if (!mounted || action == null || action == 'cancel') return;

            // Loading dikhao
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(action == 'add'
                  ? 'Adding helpers... please wait'
                  : 'Clearing demo helpers...')),
            );

            if (action == 'add') {
              final added =
                  await SeedService().seedDemoHelpers(perCategory: 8);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$added helpers added across all categories!')),
                );
              }
            } else if (action == 'clear') {
              final deleted = await SeedService().clearDemoHelpers();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$deleted demo helpers removed')),
                );
              }
            }
          },
          child: const Text('FindMyHelper',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/map'),
            icon: const Icon(Icons.map_rounded),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================= LOCATION CARD =================
            Padding(
              padding: const EdgeInsets.all(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => context.push('/location'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border:
                        Border.all(color: kGreen.withValues(alpha: 0.18)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 44, width: 44,
                        decoration: BoxDecoration(
                          color: kGreen.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.location_on_rounded,
                            color: kGreen, size: 26),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Your Location',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                  fontWeight: FontWeight.w700,
                                )),
                            const SizedBox(height: 3),
                            // Real address from Firestore
                            uid == null
                                ? const Text('Set your location',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ))
                                : StreamBuilder<DocumentSnapshot>(
                                    stream: FirebaseFirestore.instance
                                        .collection('users')
                                        .doc(uid)
                                        .snapshots(),
                                    builder: (_, snap) {
                                      final data = snap.data?.data()
                                          as Map<String, dynamic>?;
                                      final addr = data?['address'] ??
                                          'Tap to set location';
                                      return Text(addr,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w900,
                                          ));
                                    },
                                  ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          size: 26, color: Colors.black38),
                    ],
                  ),
                ),
              ),
            ),

            // ================= AI ASSISTANT CARD =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => context.push('/ai-assistant'),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        kGreen.withValues(alpha: 0.95),
                        kGreen.withValues(alpha: 0.82),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 22,
                        offset: const Offset(0, 12),
                        color: kGreen.withValues(alpha: 0.25),
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 58, width: 58,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(Icons.smart_toy_rounded,
                            color: Colors.white, size: 32),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('AI Helper Assistant',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                )),
                            SizedBox(height: 6),
                            Text(
                              'Tell your problem & AI will suggest the best service/helper.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text('Try Now',
                            style: TextStyle(
                              color: kGreen,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            )),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ================= SERVICES SECTION =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Services',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w900)),
                  InkWell(
                    onTap: () => context.push('/services'),
                    child: const Text('See All',
                        style: TextStyle(
                          color: kGreen,
                          fontWeight: FontWeight.w900,
                        )),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _services.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, i) {
                  final s = _services[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () =>
                        context.push('/search?category=${s['name']}'),
                    child: Container(
                      decoration: BoxDecoration(
                        color: kGreen.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: kGreen.withValues(alpha: 0.22)),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(s['icon'] as IconData,
                              size: 30, color: kGreen),
                          const SizedBox(height: 8),
                          Text(s['name'] as String,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              )),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 14),

            // ================= NEARBY HELPERS (REAL DATA) =================
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('Nearby Helpers',
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 10),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('helpers')
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const ListSkeleton(count: 4);
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Center(
                      child: Text('No helpers registered yet.',
                          style: TextStyle(
                            color: Colors.black54,
                            fontWeight: FontWeight.w600,
                          )),
                    ),
                  );
                }

                // Saare helpers model mein convert karo
                var helpers =
                    docs.map((d) => HelperModel.fromFirestore(d)).toList();

                // Agar user ki location hai to distance nikaal kar
                // distance + rating se sort karo; warna sirf rating se
                if (_myLat != null && _myLng != null) {
                  helpers = helpers.map((h) {
                    if (h.location == null) return h;
                    final dist = Geolocator.distanceBetween(
                          _myLat!, _myLng!,
                          h.location!.latitude, h.location!.longitude,
                        ) / 1000;
                    return h.copyWith(distanceKm: dist);
                  }).toList();

                  helpers.sort((a, b) {
                    // Available upar
                    final aAv =
                        a.status == HelperStatus.available ? 0 : 1;
                    final bAv =
                        b.status == HelperStatus.available ? 0 : 1;
                    if (aAv != bAv) return aAv.compareTo(bAv);
                    // Distance bucket (2km) → phir rating
                    final aB = ((a.distanceKm ?? 999) / 2).floor();
                    final bB = ((b.distanceKm ?? 999) / 2).floor();
                    if (aB != bB) return aB.compareTo(bB);
                    return b.rating.compareTo(a.rating);
                  });
                } else {
                  // Location nahi → rating se sort (best pehle)
                  helpers.sort((a, b) {
                    final aAv =
                        a.status == HelperStatus.available ? 0 : 1;
                    final bAv =
                        b.status == HelperStatus.available ? 0 : 1;
                    if (aAv != bAv) return aAv.compareTo(bAv);
                    return b.rating.compareTo(a.rating);
                  });
                }

                // Top 6 dikhao
                final top = helpers.take(6).toList();
                return Column(
                  children:
                      top.map((h) => _HelperCard(helper: h)).toList(),
                );
              },
            ),

            const SizedBox(height: 18),
          ],
        ),
      ),

      // ================= 5-TAB BOTTOM NAV =================
      bottomNavigationBar: const UserBottomNav(currentIndex: 0),
    );
  }
}

// ─── Helper Card (demo design, real data) ──────────────────────────────
class _HelperCard extends StatelessWidget {
  final HelperModel helper;
  const _HelperCard({required this.helper});

  static const Color kGreen = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    final online = helper.status == HelperStatus.available;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => context.push('/helper/${helper.uid}'),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: kGreen.withValues(alpha: 0.10)),
          boxShadow: [
            BoxShadow(
              blurRadius: 18,
              offset: const Offset(0, 10),
              color: Colors.black.withValues(alpha: 0.05),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar with online dot
            Stack(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: kGreen.withValues(alpha: 0.12),
                  child: Text(
                    helper.name.isNotEmpty
                        ? helper.name[0].toUpperCase()
                        : 'H',
                    style: const TextStyle(
                      color: kGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                ),
                Positioned(
                  right: 1, bottom: 1,
                  child: Container(
                    height: 13, width: 13,
                    decoration: BoxDecoration(
                      color: online
                          ? AppColors.available
                          : Colors.grey,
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
                  Text(helper.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      )),
                  const SizedBox(height: 2),
                  Text(
                    helper.category.isEmpty
                        ? 'Helper'
                        : helper.category,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.starFilled, size: 16),
                      const SizedBox(width: 3),
                      Text(
                        '${helper.rating.toStringAsFixed(1)} (${helper.totalReviews})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Rs ${helper.ratePerHour.toStringAsFixed(0)}/hr',
                  style: const TextStyle(
                    color: kGreen,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                if (helper.distanceKm != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.near_me_rounded,
                          size: 12, color: Colors.black45),
                      const SizedBox(width: 3),
                      Text(
                        '${helper.distanceKm!.toStringAsFixed(1)} km',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: online
                        ? kGreen.withValues(alpha: 0.12)
                        : Colors.grey.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    online ? 'Online' : 'Offline',
                    style: TextStyle(
                      color: online ? kGreen : Colors.black54,
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 5-Tab Bottom Nav (public — doosri screens bhi use karengi) ────────
class UserBottomNav extends StatelessWidget {
  final int currentIndex;
  const UserBottomNav({super.key, required this.currentIndex});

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
          case 0: context.go('/home'); break;
          case 1: context.push('/bookings'); break;
          case 2: context.push('/chats'); break;
          case 3: context.push('/complaints'); break;
          case 4: context.push('/profile'); break;
        }
      },
      items: const [
        BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded), label: 'Home'),
        BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_rounded), label: 'Bookings'),
        BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_rounded), label: 'Chat'),
        BottomNavigationBarItem(
            icon: Icon(Icons.support_agent_rounded), label: 'Complaints'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded), label: 'Profile'),
      ],
    );
  }
}
