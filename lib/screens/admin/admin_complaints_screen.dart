import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';

class AdminComplaintsScreen extends StatefulWidget {
  const AdminComplaintsScreen({super.key});
  @override
  State<AdminComplaintsScreen> createState() => _AdminComplaintsScreenState();
}

class _AdminComplaintsScreenState extends State<AdminComplaintsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.lightBg,
        appBar: AppBar(
          backgroundColor: const Color(0xFF1A1D21),
          foregroundColor: Colors.white,
          title: const Text('Complaints',
              style: TextStyle(fontWeight: FontWeight.w900)),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: Colors.white,
            tabs: [Tab(text: 'Pending'), Tab(text: 'Resolved')],
          ),
        ),
        body: Column(
          children: [
            // Search by ticket
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                onChanged: (v) => setState(() => _search = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search by ticket number...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true, fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _ComplaintList(status: 'pending', search: _search),
                  _ComplaintList(status: 'resolved', search: _search),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComplaintList extends StatelessWidget {
  final String status;
  final String search;
  const _ComplaintList({required this.status, required this.search});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('complaints')
          .where('status', isEqualTo: status)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        var complaints = snap.data?.docs ?? [];
        if (search.isNotEmpty) {
          complaints = complaints.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return (data['ticketNo'] ?? '').toString().toLowerCase().contains(search);
          }).toList();
        }
        if (complaints.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline, size: 60, color: AppColors.lightBorder),
                const SizedBox(height: 12),
                Text(status == 'pending' ? 'No pending complaints' : 'No resolved complaints',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: complaints.length,
          itemBuilder: (_, i) {
            final d = complaints[i].data() as Map<String, dynamic>;
            return _ComplaintCard(
              id: complaints[i].id,
              data: d,
              isPending: status == 'pending',
            );
          },
        );
      },
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;
  final bool isPending;
  const _ComplaintCard({required this.id, required this.data, required this.isPending});

  @override
  Widget build(BuildContext context) {
    final ticket = data['ticketNo'] ?? '';
    final category = data['category'] ?? '';
    final subject = data['subject'] ?? '';
    final detail = data['detail'] ?? '';
    final userId = data['userId'] ?? '';
    final response = data['adminResponse'] ?? '';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ticket + Status + Time
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isPending
                    ? Colors.orange.withValues(alpha: 0.15)
                    : AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8)),
              child: Text(isPending ? 'Pending' : 'Resolved',
                  style: TextStyle(
                    color: isPending ? Colors.orange : AppColors.primary,
                    fontWeight: FontWeight.w800, fontSize: 11)),
            ),
            const Spacer(),
            Text('Ticket: $ticket',
                style: const TextStyle(
                    color: AppColors.textHint, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
          if (createdAt != null) ...[
            const SizedBox(height: 4),
            Text(timeago.format(createdAt),
                style: const TextStyle(fontSize: 10, color: AppColors.textHint)),
          ],
          const SizedBox(height: 10),

          // Complainant details from Firestore
          _ComplainantDetails(userId: userId),

          const SizedBox(height: 10),
          if (category.toString().isNotEmpty)
            Text('Category: $category',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
          const SizedBox(height: 4),
          Text(subject.toString(),
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const SizedBox(height: 6),
          Text(detail.toString(),
              style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textSecondary)),

          // Admin response
          if (response.toString().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.admin_panel_settings, size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(response.toString(),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                ],
              ),
            ),
          ],

          // Actions (pending only)
          if (isPending) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _respond(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary)),
                  child: const Text('Respond', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _resolve(context),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  child: const Text('Resolve', style: TextStyle(fontSize: 12)),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  void _respond(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Respond to Complaint'),
        content: TextField(
          controller: ctrl, maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Type your response...', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              await FirebaseFirestore.instance.collection('complaints').doc(id).update({
                'adminResponse': ctrl.text.trim(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Response sent')));
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  void _resolve(BuildContext context) async {
    await FirebaseFirestore.instance.collection('complaints').doc(id).update({
      'status': 'resolved',
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complaint resolved')));
    }
  }
}

// Widget to show complainant details (fetches from Firestore)
class _ComplainantDetails extends StatelessWidget {
  final String userId;
  const _ComplainantDetails({required this.userId});

  @override
  Widget build(BuildContext context) {
    if (userId.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
      builder: (ctx, snap) {
        final d = snap.data?.data() as Map<String, dynamic>? ?? {};
        final name = d['name'] ?? 'Unknown';
        final phone = d['phone'] ?? '';
        final email = d['email'] ?? '';
        final location = d['address'] ?? '';
        final role = d['role'] ?? 'user';

        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Text(name.toString().isNotEmpty ? name.toString()[0].toUpperCase() : 'U',
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w900, fontSize: 13)),
                ),
                const SizedBox(width: 8),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name.toString(),
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                    Text('Role: $role',
                        style: const TextStyle(fontSize: 10, color: AppColors.textHint)),
                  ],
                )),
                if (phone.toString().isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.call_rounded, color: AppColors.primary, size: 20),
                    tooltip: 'Call',
                    onPressed: () async {
                      try { await launchUrl(Uri.parse('tel:$phone')); } catch (_) {}
                    },
                  ),
              ]),
              const SizedBox(height: 6),
              Wrap(spacing: 12, runSpacing: 4, children: [
                if (email.toString().isNotEmpty) _info(Icons.email_rounded, email.toString()),
                if (phone.toString().isNotEmpty) _info(Icons.phone_rounded, phone.toString()),
                if (location.toString().isNotEmpty) _info(Icons.location_on_rounded, location.toString()),
              ]),
            ],
          ),
        );
      },
    );
  }

  Widget _info(IconData ic, String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(ic, size: 11, color: AppColors.textHint),
      const SizedBox(width: 3),
      Text(t, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
    ],
  );
}
