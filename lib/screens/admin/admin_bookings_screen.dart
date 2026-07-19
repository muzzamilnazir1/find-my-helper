import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../core/constants/app_colors.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});
  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1D21),
        foregroundColor: Colors.white,
        title: const Text('All Bookings',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search by user or helper name...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('bookings').snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var bookings = snap.data?.docs ?? [];
                // Sort newest first
                bookings.sort((a, b) {
                  final aT = (a.data() as Map)['createdAt'] as Timestamp?;
                  final bT = (b.data() as Map)['createdAt'] as Timestamp?;
                  if (aT == null || bT == null) return 0;
                  return bT.compareTo(aT);
                });
                // Filter
                if (_search.isNotEmpty) {
                  bookings = bookings.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final combined = '${data['userName'] ?? ''} ${data['helperName'] ?? ''} ${data['helperCategory'] ?? ''}'.toLowerCase();
                    return combined.contains(_search);
                  }).toList();
                }
                if (bookings.isEmpty) {
                  return const Center(child: Text('No bookings found'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: bookings.length,
                  itemBuilder: (_, i) => _BookingCard(
                    data: bookings[i].data() as Map<String, dynamic>),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _BookingCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final userName = data['userName'] ?? 'User';
    final helperName = data['helperName'] ?? 'Helper';
    final category = data['helperCategory'] ?? '';
    final status = data['status'] ?? 'pending';
    final desc = data['description'] ?? '';
    final address = data['address'] ?? '';
    final userId = data['userId'] ?? '';
    final helperId = data['helperId'] ?? '';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

    final statusColor = switch (status) {
      'pending' => Colors.orange,
      'accepted' => Colors.blue,
      'inProgress' => AppColors.primary,
      'completed' => AppColors.primary,
      _ => AppColors.error,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status + time
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12)),
                child: Text(status, style: TextStyle(
                  color: statusColor, fontWeight: FontWeight.w800, fontSize: 11)),
              ),
              const Spacer(),
              Text(timeago.format(createdAt),
                  style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
            ],
          ),
          const SizedBox(height: 10),
          // User info
          _PersonRow(
            label: 'Customer',
            uid: userId,
            name: userName,
            icon: Icons.person_rounded,
            color: Colors.blue,
          ),
          const SizedBox(height: 8),
          // Helper info
          _PersonRow(
            label: 'Helper ($category)',
            uid: helperId,
            name: helperName,
            icon: Icons.engineering_rounded,
            color: AppColors.primary,
            isHelper: true,
          ),
          if (desc.toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(desc.toString(),
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
          if (address.toString().isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.location_on_rounded, size: 12, color: AppColors.textHint),
              const SizedBox(width: 4),
              Flexible(child: Text(address.toString(),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.textHint))),
            ]),
          ],
        ],
      ),
    );
  }
}

// Fetches user/helper details from Firestore
class _PersonRow extends StatelessWidget {
  final String label, uid, name;
  final IconData icon;
  final Color color;
  final bool isHelper;
  const _PersonRow({
    required this.label, required this.uid, required this.name,
    required this.icon, required this.color, this.isHelper = false});

  @override
  Widget build(BuildContext context) {
    final collection = isHelper ? 'helpers' : 'users';
    return FutureBuilder<DocumentSnapshot>(
      future: uid.isNotEmpty && !uid.startsWith('demo')
          ? FirebaseFirestore.instance.collection(collection).doc(uid).get()
          : null,
      builder: (ctx, snap) {
        final d = snap.data?.data() as Map<String, dynamic>? ?? {};
        final email = d['email'] ?? '';
        final phone = d['phone'] ?? '';
        final cnic = isHelper ? (d['cnic'] ?? '') : '';
        final loc = d['address'] ?? '';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(
                  color: color, fontWeight: FontWeight.w800, fontSize: 11)),
            ]),
            const SizedBox(height: 2),
            Text(name, style: const TextStyle(
                fontWeight: FontWeight.w900, fontSize: 14)),
            Wrap(spacing: 12, runSpacing: 2, children: [
              if (email.toString().isNotEmpty)
                _chip(Icons.email_rounded, email.toString()),
              if (phone.toString().isNotEmpty)
                _chip(Icons.phone_rounded, phone.toString()),
              if (loc.toString().isNotEmpty)
                _chip(Icons.location_on_rounded, loc.toString()),
              if (cnic.toString().isNotEmpty)
                _chip(Icons.badge_rounded, cnic.toString()),
            ]),
          ],
        );
      },
    );
  }

  Widget _chip(IconData ic, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(ic, size: 11, color: AppColors.textHint),
      const SizedBox(width: 3),
      Text(text, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
    ],
  );
}
