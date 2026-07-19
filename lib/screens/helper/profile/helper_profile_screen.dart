import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/providers.dart';
import '../../../models/models.dart';
import '../dashboard/helper_dashboard_screen.dart' show HelperBottomNav;

const _categoryOptions = [
  'Plumber', 'Electrician', 'Carpenter', 'Painter', 'Cleaner',
  'Cook', 'Gardener', 'Mechanic', 'AC Repair', 'Handyman',
  'Mason', 'Locksmith', 'Pest Control', 'Mover',
];

const _allSkills = [
  'Pipe Repair', 'Fitting', 'Drainage', 'Tile Work',
  'Furniture', 'Wood Work', 'Painting', 'Welding',
  'Pakistani Cuisine', 'BBQ', 'Baking', 'Continental',
  'Lawn Care', 'Tree Trimming', 'Planting',
  'Engine Repair', 'Diagnostics', 'Tyre Change',
  'Wiring', 'Solar Installation', 'AC Repair',
];

class HelperProfileScreen extends ConsumerStatefulWidget {
  const HelperProfileScreen({super.key});

  @override
  ConsumerState<HelperProfileScreen> createState() =>
      _HelperProfileScreenState();
}

class _HelperProfileScreenState
    extends ConsumerState<HelperProfileScreen> {
  static const Color kGreen = AppColors.primary;

  final _bioCtrl  = TextEditingController();
  final _rateCtrl = TextEditingController();
  String _category = '';
  final Set<String> _selectedSkills = {};
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _bioCtrl.dispose();
    _rateCtrl.dispose();
    super.dispose();
  }

  void _fill(HelperModel h) {
    if (_loaded) return;
    _category = h.category;
    _bioCtrl.text = h.bio;
    _rateCtrl.text =
        h.ratePerHour > 0 ? h.ratePerHour.toStringAsFixed(0) : '';
    _selectedSkills.addAll(h.skills);
    _loaded = true;
  }

  Future<void> _save() async {
    if (_category.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your category')),
      );
      return;
    }
    final uid = ref.read(authServiceProvider).currentUser?.uid;
    if (uid == null) return;

    setState(() => _saving = true);
    try {
      await ref.read(firestoreServiceProvider).updateHelperProfile(
            helperId: uid,
            category: _category,
            bio: _bioCtrl.text.trim(),
            skills: _selectedSkills.toList(),
            ratePerHour:
                double.tryParse(_rateCtrl.text.trim()) ?? 0,
          );
      ref.invalidate(helperDetailProvider(uid));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved ✔')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).valueOrNull;
    final uid = ref.watch(authServiceProvider).currentUser?.uid;
    final helperAsync =
        uid == null ? null : ref.watch(helperDetailProvider(uid));
    final helper = helperAsync?.valueOrNull;
    if (helper != null) _fill(helper);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: CustomScrollView(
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
                  CircleAvatar(
                    radius: 46,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    child: Text(
                      (user?.name.isNotEmpty ?? false)
                          ? user!.name[0].toUpperCase()
                          : 'H',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(user?.name ?? 'Helper',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      )),
                  const SizedBox(height: 6),
                  // Rating + verified
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.star_rounded,
                          color: Colors.white, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '${helper?.rating.toStringAsFixed(1) ?? '0.0'} '
                        '(${helper?.totalReviews ?? 0} reviews)',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (helper?.isVerified ?? false) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.verified_rounded,
                                  color: Colors.white, size: 14),
                              SizedBox(width: 3),
                              Text('Verified',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  )),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ============ EDIT FORM ============
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Edit Your Profile',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),

                  // Category
                  _label('Service Category'),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.black.withValues(alpha: 0.08)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _category.isEmpty ? null : _category,
                        hint: const Text('Select category'),
                        items: _categoryOptions
                            .map((c) => DropdownMenuItem(
                                value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _category = v ?? ''),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Rate
                  _label('Rate per Hour (Rs)'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _rateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _dec('e.g. 500'),
                  ),

                  const SizedBox(height: 16),

                  // Bio
                  _label('About You (Bio)'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bioCtrl,
                    maxLines: 3,
                    decoration: _dec('Tell customers about your experience...'),
                  ),

                  const SizedBox(height: 16),

                  // Skills
                  _label('Your Skills'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _allSkills.map((s) {
                      final sel = _selectedSkills.contains(s);
                      return GestureDetector(
                        onTap: () => setState(() {
                          sel
                              ? _selectedSkills.remove(s)
                              : _selectedSkills.add(s);
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel ? kGreen : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: sel
                                  ? kGreen
                                  : Colors.black.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Text(s,
                              style: TextStyle(
                                color:
                                    sel ? Colors.white : Colors.black54,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              )),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kGreen,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              height: 22, width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5,
                              ),
                            )
                          : const Text('Save Profile',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              )),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Quick links
                  _MenuCard(
                    icon: Icons.my_location_rounded,
                    title: 'My Work Location',
                    subtitle: 'Update where you work',
                    onTap: () => context.push('/helper-location'),
                  ),
                  _MenuCard(
                    icon: Icons.star_rounded,
                    title: 'My Reviews',
                    subtitle: 'See what customers say',
                    onTap: () {
                      if (uid != null) {
                        context.push('/helper-reviews/$uid');
                      }
                    },
                  ),
                  _MenuCard(
                    icon: Icons.settings_rounded,
                    title: 'Account Settings',
                    subtitle: 'Update name & change password',
                    onTap: () => context.push('/account-settings'),
                  ),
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
      ),
      bottomNavigationBar: const HelperBottomNav(currentIndex: 3),
    );
  }

  Widget _label(String t) => Text(t,
      style: const TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: 13,
      ));

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: Colors.black.withValues(alpha: 0.08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: Colors.black.withValues(alpha: 0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kGreen),
        ),
      );
}

// import helper bottom nav from dashboard
// (HelperBottomNav is public there)

// ─── Menu card (local copy) ────────────────────────────────────────────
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
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: Colors.black26),
      ),
    );
  }
}
