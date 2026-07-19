import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/providers.dart';

class UserLocationScreen extends ConsumerStatefulWidget {
  const UserLocationScreen({super.key});

  @override
  ConsumerState<UserLocationScreen> createState() =>
      _UserLocationScreenState();
}

class _UserLocationScreenState extends ConsumerState<UserLocationScreen> {
  static const Color kGreen = AppColors.primary;

  bool _loading = false;
  String? _address;
  double? _lat, _lng;

  void _msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _getLocation() async {
    setState(() => _loading = true);
    try {
      final pos =
          await ref.read(locationServiceProvider).getCurrentPosition();
      if (pos == null) {
        _msg('Could not get location. Check GPS & permission.');
        setState(() => _loading = false);
        return;
      }
      _lat = pos.latitude;
      _lng = pos.longitude;

      // Address nikalo coordinates se
      String addr = 'Location captured';
      try {
        final places =
            await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (places.isNotEmpty) {
          final p = places.first;
          addr = [p.subLocality, p.locality]
              .where((e) => e != null && e.isNotEmpty)
              .join(', ');
          if (addr.isEmpty) addr = p.administrativeArea ?? 'Your location';
        }
      } catch (_) {}

      setState(() => _address = addr);

      // Firestore mein user ki location save karo
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .update({
          'location': GeoPoint(_lat!, _lng!),
          'address': addr,
        });
      }
      _msg('Location saved ✔');
    } catch (e) {
      _msg('Could not get location. Check GPS & permission.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text('Your Location',
            style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Location icon circle
              Container(
                height: 130, width: 130,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.location_on_rounded,
                    size: 64, color: kGreen),
              ),
              const SizedBox(height: 30),

              const Text('Enable Your Location',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  )),
              const SizedBox(height: 10),
              const Text(
                'We use your location to find the best\nhelpers near you.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 26),

              // Current saved address card
              if (_address != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kGreen.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 42, width: 42,
                        decoration: BoxDecoration(
                          color: kGreen.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.check_circle_rounded,
                            color: kGreen),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Current Location',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                  fontWeight: FontWeight.w700,
                                )),
                            const SizedBox(height: 2),
                            Text(_address!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                )),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _getLocation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGreen,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _loading
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5,
                          ),
                        )
                      : const Icon(Icons.my_location_rounded,
                          color: Colors.white),
                  label: Text(
                    _loading ? 'Getting location...' : 'Use My Current Location',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              if (_address != null)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => context.pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: kGreen),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Continue',
                        style: TextStyle(
                          color: kGreen,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        )),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
