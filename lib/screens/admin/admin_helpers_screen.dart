import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';

class AdminHelpersScreen extends StatefulWidget {
  const AdminHelpersScreen({super.key});
  @override
  State<AdminHelpersScreen> createState() => _AdminHelpersScreenState();
}

class _AdminHelpersScreenState extends State<AdminHelpersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1D21),
        foregroundColor: Colors.white,
        title: const Text('Manage Helpers',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search by name, CNIC, category...',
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
              stream: FirebaseFirestore.instance.collection('helpers').snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var helpers = snap.data?.docs ?? [];
                if (_search.isNotEmpty) {
                  helpers = helpers.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final combined = '${data['name']} ${data['cnic']} ${data['category']} ${data['phone']}'.toLowerCase();
                    return combined.contains(_search);
                  }).toList();
                }
                if (helpers.isEmpty) {
                  return const Center(child: Text('No helpers found'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: helpers.length,
                  itemBuilder: (_, i) {
                    final d = helpers[i].data() as Map<String, dynamic>;
                    return _HelperCard(uid: helpers[i].id, data: d);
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

class _HelperCard extends StatelessWidget {
  final String uid;
  final Map<String, dynamic> data;
  const _HelperCard({required this.uid, required this.data});

  @override
  Widget build(BuildContext context) {
    final name = data['name'] ?? 'Helper';
    final category = data['category'] ?? '';
    final phone = data['phone'] ?? '';
    final email = data['email'] ?? '';
    final cnic = data['cnic'] ?? '';
    final rating = (data['rating'] ?? 0.0).toDouble();
    final reviews = data['totalReviews'] ?? 0;
    final verified = data['isVerified'] ?? false;
    final status = data['status'] ?? 'unavailable';
    final address = data['address'] ?? '';
    final hasCert = data['characterCertificate'] != null &&
        data['characterCertificate'].toString().isNotEmpty;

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
          // Header: avatar + name + status
          Row(children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              child: Text(
                name.toString().isNotEmpty ? name.toString()[0].toUpperCase() : 'H',
                style: const TextStyle(
                  color: AppColors.primary, fontWeight: FontWeight.w900, fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(child: Text(name.toString(),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15))),
                  if (verified == true) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.verified, color: AppColors.primary, size: 15)],
                ]),
                Text(category.toString().isEmpty ? 'No category' : category.toString(),
                    style: const TextStyle(
                      color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            )),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: status == 'available'
                    ? AppColors.available.withValues(alpha: 0.15)
                    : Colors.grey.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12)),
              child: Text(status == 'available' ? 'Online' : 'Offline',
                  style: TextStyle(
                    color: status == 'available' ? AppColors.available : Colors.grey,
                    fontWeight: FontWeight.w800, fontSize: 10)),
            ),
          ]),
          const SizedBox(height: 10),

          // All details
          _detail(Icons.star_rounded, 'Rating', '${rating.toStringAsFixed(1)} ($reviews reviews)'),
          if (email.toString().isNotEmpty) _detail(Icons.email_rounded, 'Email', email.toString()),
          if (phone.toString().isNotEmpty) _detail(Icons.phone_rounded, 'Phone', phone.toString()),
          if (cnic.toString().isNotEmpty) _detail(Icons.badge_rounded, 'CNIC', cnic.toString()),
          if (address.toString().isNotEmpty) _detail(Icons.location_on_rounded, 'Location', address.toString()),
          _detail(Icons.description_rounded, 'Certificate', hasCert ? 'Uploaded' : 'Not uploaded'),

          const SizedBox(height: 10),
          // Action buttons: Verify + Call + Message + Delete
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (verified != true)
              _actionBtn(context, Icons.verified_rounded, 'Verify',
                  AppColors.primary, () => _verify(context)),
            if (phone.toString().isNotEmpty)
              _actionBtn(context, Icons.call_rounded, 'Call',
                  Colors.blue, () async {
                try { await launchUrl(Uri.parse('tel:$phone')); } catch (_) {}
              }),
            _actionBtn(context, Icons.delete_rounded, 'Delete',
                AppColors.error, () => _confirmDelete(context)),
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

  Widget _actionBtn(BuildContext ctx, IconData ic, String label,
      Color color, VoidCallback onTap) => OutlinedButton.icon(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color.withValues(alpha: 0.5)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
    icon: Icon(ic, size: 14),
    label: Text(label, style: const TextStyle(fontSize: 11)),
  );

  void _verify(BuildContext context) async {
    await FirebaseFirestore.instance.collection('helpers').doc(uid).update({'isVerified': true});
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${data['name']} verified')));
    }
  }

  void _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Helper?'),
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
      await FirebaseFirestore.instance.collection('helpers').doc(uid).delete();
    }
  }
}
