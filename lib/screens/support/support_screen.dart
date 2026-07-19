import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';

const _faqs = [
  _Faq('How do I book a helper?',
    'Go to Home, tap a category or search, pick a helper, then tap Book Now. Fill in the details and confirm.'),
  _Faq('Can I cancel a booking?',
    'Yes. Open the booking in My Bookings and tap Cancel. Note that cancelling after a helper accepts may affect your rating.'),
  _Faq('How does the AI assistant work?',
    'The AI assistant gives you practical guidance before your helper arrives — useful for emergencies or first-time situations.'),
  _Faq('Is my location shared with helpers?',
    'Your address is shared only when you create a booking. Live location sharing starts only when a job is in progress.'),
  _Faq('How do reviews work?',
    'After a job is marked complete, you can rate the helper and leave a written review. Reviews are public and help other users choose the right helper.'),
  _Faq('How do I become a helper?',
    'Register and select "Work as Helper". Complete your profile, set your category and skills, then toggle yourself as Available.'),
];

class _Faq {
  final String q;
  final String a;
  const _Faq(this.q, this.a);
}

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  int? _expanded;
  final _subjectCtrl = TextEditingController();
  final _msgCtrl     = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    _subjectCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Support'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: 'FAQ'),
            Tab(text: 'Contact Us'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [_buildFaq(), _buildContact()],
      ),
    );
  }

  Widget _buildFaq() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, color: AppColors.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Find answers to common questions below.',
                  style: TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ),

        ...List.generate(_faqs.length, (i) {
          final faq = _faqs[i];
          final isOpen = _expanded == i;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isOpen
                    ? AppColors.primary.withValues(alpha: 0.3)
                    : AppColors.lightBorder.withValues(alpha: 0.5)),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 4),
              title: Text(faq.q,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: isOpen ? AppColors.primary : AppColors.textPrimary,
                )),
              trailing: Icon(
                isOpen ? Icons.expand_less : Icons.expand_more,
                color: isOpen ? AppColors.primary : AppColors.textHint,
              ),
              onTap: () =>
                  setState(() => _expanded = isOpen ? null : i),
              subtitle: isOpen
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(faq.a,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.5,
                        )),
                    )
                  : null,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildContact() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Contact options
        _ContactOption(
          icon: Icons.email_outlined,
          label: 'Email Support',
          sub: 'support@findmyhelper.com',
          color: AppColors.primary,
          onTap: () => launchUrl(
              Uri.parse('mailto:support@findmyhelper.com')),
        ),
        _ContactOption(
          icon: Icons.phone_outlined,
          label: 'Call Us',
          sub: '+92 300 1234567',
          color: AppColors.secondary,
          onTap: () => launchUrl(Uri.parse('tel:+923001234567')),
        ),
        _ContactOption(
          icon: Icons.chat_bubble_outline,
          label: 'WhatsApp',
          sub: 'Chat with us on WhatsApp',
          color: const Color(0xFF25D366),
          onTap: () => launchUrl(
              Uri.parse('https://wa.me/923001234567')),
        ),

        const SizedBox(height: 28),
        const Text('Send a Message',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),

        TextField(
          controller: _subjectCtrl,
          decoration: const InputDecoration(
            hintText: 'Subject',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _msgCtrl,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Describe your issue in detail...',
          ),
        ),
        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _sending ? null : () async {
              if (_subjectCtrl.text.trim().isEmpty ||
                  _msgCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please fill in all fields')));
                return;
              }
              setState(() => _sending = true);
              await Future.delayed(const Duration(seconds: 1));
              setState(() => _sending = false);
              _subjectCtrl.clear();
              _msgCtrl.clear();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Message sent! We\'ll reply within 24 hrs.'),
                    backgroundColor: AppColors.success));
              }
            },
            icon: const Icon(Icons.send),
            label: _sending
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Send Message'),
          ),
        ),
      ],
    );
  }
}

class _ContactOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;

  const _ContactOption({
    required this.icon,
    required this.label,
    required this.sub,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: AppColors.lightBorder.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 14)),
                Text(sub,
                  style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
            const Spacer(),
            const Icon(Icons.chevron_right, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}
