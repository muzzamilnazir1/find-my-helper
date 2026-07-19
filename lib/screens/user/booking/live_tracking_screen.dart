import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

// Real live tracking using OpenStreetMap (flutter_map) — FREE.

class LiveTrackingScreen extends ConsumerStatefulWidget {
  final String bookingId;
  const LiveTrackingScreen({super.key, required this.bookingId});

  @override
  ConsumerState<LiveTrackingScreen> createState() =>
      _LiveTrackingScreenState();
}

class _LiveTrackingScreenState
    extends ConsumerState<LiveTrackingScreen> {
  static const Color kGreen = AppColors.primary;
  final _mapCtrl = MapController();

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(userBookingsProvider);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        title: const Text('Track Helper',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: bookingsAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (bookings) {
          BookingModel? booking;
          for (final b in bookings) {
            if (b.id == widget.bookingId) {
              booking = b;
              break;
            }
          }
          if (booking == null) {
            return const Center(child: Text('Booking not found.'));
          }
          return _buildTracking(booking);
        },
      ),
    );
  }

  Widget _buildTracking(BookingModel booking) {
    final userLoc = booking.userLocation;
    final center = userLoc != null
        ? LatLng(userLoc.latitude, userLoc.longitude)
        : const LatLng(31.5204, 74.3587);

    return Column(
      children: [
        // ===== MAP with live helper location =====
        Expanded(
          child: StreamBuilder<Map<String, dynamic>>(
            stream: ref
                .read(locationServiceProvider)
                .streamHelperLiveLocation(booking.helperId),
            builder: (context, snap) {
              final live = snap.data ?? {};
              final hLat = (live['lat'] as num?)?.toDouble();
              final hLng = (live['lng'] as num?)?.toDouble();

              final markers = <Marker>[
                // User marker (green)
                Marker(
                  point: center,
                  width: 44, height: 44,
                  child: const Icon(Icons.my_location_rounded,
                      color: kGreen, size: 32),
                ),
              ];

              // Helper marker (live)
              if (hLat != null && hLng != null) {
                final hPoint = LatLng(hLat, hLng);
                markers.add(Marker(
                  point: hPoint,
                  width: 50, height: 50,
                  child: const Icon(Icons.location_on_rounded,
                      color: Colors.blue, size: 44),
                ));
                // Camera helper par le jao
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _mapCtrl.move(hPoint, 15);
                });
              }

              return FlutterMap(
                mapController: _mapCtrl,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 14,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.fyp',
                  ),
                  MarkerLayer(markers: markers),
                ],
              );
            },
          ),
        ),

        // ===== Helper info + status bottom card =====
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: kGreen.withValues(alpha: 0.15),
                    child: Text(
                      booking.helperName.isNotEmpty
                          ? booking.helperName[0].toUpperCase()
                          : 'H',
                      style: const TextStyle(
                        color: kGreen,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(booking.helperName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            )),
                        Text(booking.helperCategory,
                            style: const TextStyle(
                              color: kGreen,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            )),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => context.push(
                      '/chat/${booking.helperId}',
                      extra: {
                        'name': booking.helperName,
                        'helperId': booking.helperId,
                        'isOtherHelper': true,
                      },
                    ),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 46, width: 46,
                      decoration: BoxDecoration(
                        color: kGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.chat_bubble_rounded,
                          color: Colors.white, size: 22),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _statusColor(booking.status)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_statusIcon(booking.status),
                        color: _statusColor(booking.status), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      _statusText(booking.status),
                      style: TextStyle(
                        color: _statusColor(booking.status),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _statusColor(BookingStatus s) => switch (s) {
        BookingStatus.pending    => AppColors.warning,
        BookingStatus.accepted   => AppColors.info,
        BookingStatus.inProgress => kGreen,
        BookingStatus.completed  => kGreen,
        _                        => AppColors.error,
      };

  IconData _statusIcon(BookingStatus s) => switch (s) {
        BookingStatus.pending    => Icons.hourglass_top_rounded,
        BookingStatus.accepted   => Icons.check_circle_rounded,
        BookingStatus.inProgress => Icons.directions_run_rounded,
        BookingStatus.completed  => Icons.done_all_rounded,
        _                        => Icons.cancel_rounded,
      };

  String _statusText(BookingStatus s) => switch (s) {
        BookingStatus.pending    => 'Waiting for helper to accept',
        BookingStatus.accepted   => 'Helper accepted — on the way',
        BookingStatus.inProgress => 'Helper is working',
        BookingStatus.completed  => 'Job completed',
        BookingStatus.cancelled  => 'Booking cancelled',
        BookingStatus.rejected   => 'Booking rejected',
      };
}
