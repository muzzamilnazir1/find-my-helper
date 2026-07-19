import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

// Real map using OpenStreetMap (flutter_map) — bilkul FREE, koi billing nahi.

class HelpersMapScreen extends ConsumerStatefulWidget {
  const HelpersMapScreen({super.key});

  @override
  ConsumerState<HelpersMapScreen> createState() =>
      _HelpersMapScreenState();
}

class _HelpersMapScreenState extends ConsumerState<HelpersMapScreen> {
  static const Color kGreen = AppColors.primary;

  final _mapCtrl = MapController();
  LatLng _center = const LatLng(31.5204, 74.3587); // Lahore default

  @override
  void initState() {
    super.initState();
    _loadUserLocation();
  }

  Future<void> _loadUserLocation() async {
    try {
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      if (uid != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        final loc = doc.data()?['location'];
        if (loc is GeoPoint) {
          setState(() => _center = LatLng(loc.latitude, loc.longitude));
          _mapCtrl.move(_center, 13);
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        title: const Text('Helpers Near You',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('helpers')
            .snapshots(),
        builder: (context, snap) {
          final helpers = (snap.data?.docs ?? [])
              .map((d) => HelperModel.fromFirestore(d))
              .where((h) => h.location != null)
              .toList();

          // Markers
          final markers = <Marker>[
            // User marker (green)
            Marker(
              point: _center,
              width: 44, height: 44,
              child: const Icon(Icons.my_location_rounded,
                  color: kGreen, size: 34),
            ),
            // Helper markers
            ...helpers.map((h) {
              final online = h.status == HelperStatus.available;
              return Marker(
                point: LatLng(
                    h.location!.latitude, h.location!.longitude),
                width: 60, height: 60,
                child: GestureDetector(
                  onTap: () => _showHelperSheet(context, h),
                  child: Column(
                    children: [
                      Icon(Icons.location_on_rounded,
                          color: online ? kGreen : Colors.orange,
                          size: 40),
                    ],
                  ),
                ),
              );
            }),
          ];

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapCtrl,
                options: MapOptions(
                  initialCenter: _center,
                  initialZoom: 13,
                ),
                children: [
                  // OpenStreetMap tiles (FREE)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.fyp',
                  ),
                  MarkerLayer(markers: markers),
                ],
              ),

              // Helper count chip
              Positioned(
                top: 12, left: 12, right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                        color: Colors.black.withValues(alpha: 0.10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.place_rounded, color: kGreen),
                      const SizedBox(width: 8),
                      Text('${helpers.length} helpers on map',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                          )),
                      const Spacer(),
                      InkWell(
                        onTap: () => context.pop(),
                        child: const Text('List View',
                            style: TextStyle(
                              color: kGreen,
                              fontWeight: FontWeight.w900,
                            )),
                      ),
                    ],
                  ),
                ),
              ),

              // Re-center button
              Positioned(
                bottom: 20, right: 16,
                child: FloatingActionButton(
                  backgroundColor: Colors.white,
                  onPressed: () => _mapCtrl.move(_center, 14),
                  child: const Icon(Icons.my_location_rounded,
                      color: kGreen),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Marker tap → helper ki quick info bottom sheet
  void _showHelperSheet(BuildContext context, HelperModel h) {
    final online = h.status == HelperStatus.available;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: kGreen.withValues(alpha: 0.15),
                  child: Text(
                    h.name.isNotEmpty ? h.name[0].toUpperCase() : 'H',
                    style: const TextStyle(
                      color: kGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(h.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          )),
                      Text(h.category.isEmpty ? 'Helper' : h.category,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontWeight: FontWeight.w600,
                          )),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              color: AppColors.starFilled, size: 16),
                          const SizedBox(width: 3),
                          Text('${h.rating.toStringAsFixed(1)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              )),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: online
                                  ? kGreen.withValues(alpha: 0.12)
                                  : Colors.grey.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              online ? 'Online' : 'Offline',
                              style: TextStyle(
                                color:
                                    online ? kGreen : Colors.black54,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Text('Rs ${h.ratePerHour.toStringAsFixed(0)}/hr',
                    style: const TextStyle(
                      color: kGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    )),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/helper/${h.uid}');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kGreen,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('View Profile & Book',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    )),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
