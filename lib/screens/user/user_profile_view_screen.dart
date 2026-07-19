import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';

/// Customer (user) ki profile — helper is ko dekh sakta hai.
class UserProfileViewScreen extends StatelessWidget {
  final String userId;
  final String? userName;
  const UserProfileViewScreen({
    super.key,
    required this.userId,
    this.userName,
  });

  static const Color kGreen = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        title: const Text('Customer Profile',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snap.data?.data() as Map<String, dynamic>?;
          // Demo users ke liye fallback
          final name = data?['name'] as String? ??
              userName ??
              'Customer';
          final email = data?['email'] as String? ?? '';
          final phone = data?['phone'] as String? ?? '';
          final address = data?['address'] as String? ?? 'Lahore';
          final loc = data?['location'] as GeoPoint?;

          return ListView(
            children: [
              // ── Header ──
              Container(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 26),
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
                      bottom: Radius.circular(28)),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 42,
                      backgroundColor:
                          Colors.white.withValues(alpha: 0.25),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'C',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        )),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('Customer',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          )),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Contact info ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.lightBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Contact Information',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15)),
                      const SizedBox(height: 12),
                      if (phone.isNotEmpty)
                        _row(Icons.phone_rounded, 'Phone', phone),
                      if (email.isNotEmpty)
                        _row(Icons.email_rounded, 'Email', email),
                      _row(Icons.location_on_rounded, 'Address', address),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Location map ──
              if (loc != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    height: 200,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.lightBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter:
                            LatLng(loc.latitude, loc.longitude),
                        initialZoom: 14,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.fyp',
                        ),
                        MarkerLayer(markers: [
                          Marker(
                            point:
                                LatLng(loc.latitude, loc.longitude),
                            width: 44, height: 44,
                            child: const Icon(
                                Icons.location_on_rounded,
                                color: kGreen, size: 40),
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // ── Call button ──
              if (phone.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        try {
                          await launchUrl(Uri.parse('tel:$phone'));
                        } catch (_) {}
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.call_rounded,
                          color: Colors.white, size: 20),
                      label: const Text('Call Customer',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          )),
                    ),
                  ),
                ),

              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: kGreen),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                      color: AppColors.textHint,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    )),
                Text(value,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
