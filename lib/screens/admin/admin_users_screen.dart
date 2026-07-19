import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1D21),
        foregroundColor: Colors.white,
        title: const Text('Manage Users',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search by name, email, phone...',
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
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('role', isEqualTo: 'user')
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var users = snap.data?.docs ?? [];
                if (_search.isNotEmpty) {
                  users = users.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final combined = '${data['name']} ${data['email']} ${data['phone']}'.toLowerCase();
                    return combined.contains(_search);
                  }).toList();
                }
                if (users.isEmpty) {
                  return const Center(child: Text('No users found'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: users.length,
                  itemBuilder: (_, i) {
                    final d = users[i].data() as Map<String, dynamic>;
                    return _UserCard(uid: users[i].id, data: d);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final String uid;
  final Map<String, dynamic> data;
  const _UserCard({required this.uid, required this.data});

  @override
  Widget build(BuildContext context) {
    final name = data['name'] ?? 'User';
    final email = data['email'] ?? '';
    final phone = data['phone'] ?? '';
    final address = data['address'] ?? '';
    final loc = data['location'];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.blue.withValues(alpha: 0.12),
              child: Text(
                name.toString().isNotEmpty ? name.toString()[0].toUpperCase() : 'U',
                style: const TextStyle(
                  color: Colors.blue, fontWeight: FontWeight.w900, fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name.toString(),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                if (email.toString().isNotEmpty)
                  Text(email.toString(),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            )),
          ]),
          const SizedBox(height: 10),

          // Details
          if (phone.toString().isNotEmpty)
            _detail(Icons.phone_rounded, 'Phone', phone.toString()),
          if (email.toString().isNotEmpty)
            _detail(Icons.email_rounded, 'Email', email.toString()),
          if (address.toString().isNotEmpty)
            _detail(Icons.location_on_rounded, 'Location', address.toString()),
          if (loc != null)
            _detail(Icons.map_rounded, 'Coordinates',
                '${(loc as GeoPoint).latitude.toStringAsFixed(3)}, ${loc.longitude.toStringAsFixed(3)}'),

          const SizedBox(height: 10),
          // Action buttons: Call + Delete
          Row(children: [
            if (phone.toString().isNotEmpty)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try { await launchUrl(Uri.parse('tel:$phone')); } catch (_) {}
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blue,
                    side: BorderSide(color: Colors.blue.withValues(alpha: 0.5))),
                  icon: const Icon(Icons.call_rounded, size: 14),
                  label: const Text('Call', style: TextStyle(fontSize: 11)),
                ),
              ),
            if (phone.toString().isNotEmpty) const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _confirmDelete(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: BorderSide(color: AppColors.error.withValues(alpha: 0.5))),
                icon: const Icon(Icons.delete_rounded, size: 14),
                label: const Text('Delete', style: TextStyle(fontSize: 11)),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _detail(IconData ic, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(children: [
      Icon(ic, size: 13, color: AppColors.textHint),
      const SizedBox(width: 6),
      Text('$label: ', style: const TextStyle(
          fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
      Flexible(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
    ]),
  );

  void _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete User?'),
        content: Text('Delete "${data['name']}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User deleted')));
      }
    }
  }
}
