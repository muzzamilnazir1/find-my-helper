import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/providers.dart';

class HelperLocationScreen extends ConsumerStatefulWidget {
  const HelperLocationScreen({super.key});

  @override
  ConsumerState<HelperLocationScreen> createState() =>
      _HelperLocationScreenState();
}

class _HelperLocationScreenState
    extends ConsumerState<HelperLocationScreen> {
  static const Color kGreen = AppColors.primary;

  bool _loading = false;
  String? _address;

  void _msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _updateLocation() async {
    setState(() => _loading = true);
    try {
      final pos =
          await ref.read(locationServiceProvider).getCurrentPosition();
      if (pos == null) {
        _msg('Could not get location. Turn on GPS & allow permission.');
        setState(() => _loading = false);
        return;
      }

      String addr = 'Location captured';
      try {
        final places =
            await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (places.isNotEmpty) {
          final p = places.first;
          addr = [p.subLocality, p.locality]
              .where((e) => e != null && e.isNotEmpty)
              .join(', ');
          if (addr.isEmpty) addr = p.administrativeArea ?? 'Your area';
        }
      } catch (_) {}

      setState(() => _address = addr);

      final uid = ref.read(authServiceProvider).currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('helpers')
            .doc(uid)
            .update({
          'location': GeoPoint(pos.latitude, pos.longitude),
          'address': addr,
        });
      }
      _msg('Location updated ✔ Customers can now find you here.');
    } catch (e) {
      _msg('Could not get location. Turn on GPS & allow permission.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Manual: helper apni marzi se area chune
  Future<void> _saveManualLocation(String area, double lat, double lng) async {
    setState(() {
      _loading = true;
      _address = area;
    });
    try {
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('helpers')
            .doc(uid)
            .update({
          'location': GeoPoint(lat, lng),
          'address': area,
        });
      }
      _msg('Location set to $area ✔');
    } catch (e) {
      _msg('Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Lahore ke areas (manual selection ke liye)
  static const Map<String, List<double>> _lahoreAreas = {
    'Model Town': [31.4849, 74.3200],
    'Johar Town': [31.4697, 74.2728],
    'DHA': [31.4704, 74.4098],
    'Gulberg': [31.5010, 74.3441],
    'Iqbal Town': [31.5100, 74.2950],
    'Faisal Town': [31.4820, 74.3200],
    'Garden Town': [31.4920, 74.3080],
    'Cantt': [31.5380, 74.3850],
    'Township': [31.4550, 74.3180],
    'Wapda Town': [31.4300, 74.2600],
    'Bahria Town': [31.3680, 74.1830],
    'Shadman': [31.5420, 74.3294],
  };

  void _openAreaPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Choose Your Area',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900)),
          ),
          ..._lahoreAreas.entries.map((e) => ListTile(
                leading: const Icon(Icons.location_on_rounded,
                    color: kGreen),
                title: Text(e.key,
                    style:
                        const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  _saveManualLocation(
                      e.key, e.value[0], e.value[1]);
                },
              )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authServiceProvider).currentUser?.uid;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text('My Location',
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
              Container(
                height: 130, width: 130,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.location_on_rounded,
                    size: 64, color: kGreen),
              ),
              const SizedBox(height: 30),

              const Text('Set Your Work Location',
                  style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w900,
                  )),
              const SizedBox(height: 10),
              const Text(
                'Customers nearby will see you in their\nsearch based on this location.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 20),

              // Currently saved location (live)
              if (uid != null)
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('helpers')
                      .doc(uid)
                      .snapshots(),
                  builder: (_, snap) {
                    final data =
                        snap.data?.data() as Map<String, dynamic>?;
                    final saved = _address ?? data?['address'];
                    if (saved == null || (saved as String).isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: kGreen.withValues(alpha: 0.2)),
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
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                const Text('Current Work Location',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.black54,
                                      fontWeight: FontWeight.w700,
                                    )),
                                const SizedBox(height: 2),
                                Text(saved,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    )),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _updateLocation,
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
                    _loading ? 'Updating...' : 'Use My Current Location',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Manual area selection
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : _openAreaPicker,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: kGreen),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.map_rounded, color: kGreen),
                  label: const Text(
                    'Choose Area Manually',
                    style: TextStyle(
                      color: kGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
