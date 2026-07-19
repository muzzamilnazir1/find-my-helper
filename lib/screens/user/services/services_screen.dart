import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  static const Color kGreen = AppColors.primary;

  final _searchCtrl = TextEditingController();
  String _query = '';

  static const Map<String, List<Map<String, dynamic>>> _sections = {
    'Home Repair': [
      {'icon': Icons.plumbing, 'name': 'Plumber'},
      {'icon': Icons.bolt, 'name': 'Electrician'},
      {'icon': Icons.home_repair_service, 'name': 'Carpenter'},
      {'icon': Icons.brush, 'name': 'Painter'},
      {'icon': Icons.handyman_rounded, 'name': 'Handyman'},
      {'icon': Icons.construction_rounded, 'name': 'Mason'},
      {'icon': Icons.door_front_door_rounded, 'name': 'Locksmith'},
    ],
    'Appliances': [
      {'icon': Icons.ac_unit, 'name': 'AC Repair'},
      {'icon': Icons.local_laundry_service_rounded, 'name': 'Washing Machine'},
      {'icon': Icons.kitchen_rounded, 'name': 'Refrigerator Repair'},
      {'icon': Icons.microwave_rounded, 'name': 'Microwave Repair'},
      {'icon': Icons.tv_rounded, 'name': 'TV Repair'},
    ],
    'Cleaning & Outdoor': [
      {'icon': Icons.cleaning_services, 'name': 'Home Cleaning'},
      {'icon': Icons.chair_alt_rounded, 'name': 'Sofa Cleaning'},
      {'icon': Icons.window_rounded, 'name': 'Glass Cleaning'},
      {'icon': Icons.bug_report_rounded, 'name': 'Pest Control'},
      {'icon': Icons.park, 'name': 'Gardener'},
    ],
    'Personal & More': [
      {'icon': Icons.content_cut_rounded, 'name': 'Salon at Home'},
      {'icon': Icons.spa_rounded, 'name': 'Massage'},
      {'icon': Icons.face_retouching_natural_rounded, 'name': 'Makeup Artist'},
      {'icon': Icons.restaurant_rounded, 'name': 'Cook'},
      {'icon': Icons.car_repair_rounded, 'name': 'Mechanic'},
      {'icon': Icons.local_shipping_rounded, 'name': 'Mover'},
    ],
  };

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text('All Services',
            style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Search bar
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
              boxShadow: [
                BoxShadow(
                  blurRadius: 14,
                  offset: const Offset(0, 8),
                  color: Colors.black.withValues(alpha: 0.04),
                ),
              ],
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search a service...',
                prefixIcon: Icon(Icons.search_rounded),
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Sections
          for (final entry in _sections.entries) ...[
            if (_filtered(entry.value).isNotEmpty) ...[
              Text(entry.key,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  )),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.95,
                ),
                itemCount: _filtered(entry.value).length,
                itemBuilder: (_, i) {
                  final s = _filtered(entry.value)[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      // Search screen par is category ke helpers dikhaao
                      context.push('/search?category=${s['name']}');
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: Colors.black.withValues(alpha: 0.05)),
                        boxShadow: [
                          BoxShadow(
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                            color: Colors.black.withValues(alpha: 0.04),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            height: 46, width: 46,
                            decoration: BoxDecoration(
                              color: kGreen.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(s['icon'] as IconData,
                                color: kGreen, size: 24),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6),
                            child: Text(
                              s['name'] as String,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ],
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> list) {
    if (_query.isEmpty) return list;
    return list
        .where((s) =>
            (s['name'] as String).toLowerCase().contains(_query))
        .toList();
  }
}
