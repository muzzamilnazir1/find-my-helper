import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class UserTermsScreen extends StatelessWidget {
  const UserTermsScreen({super.key});

  static const _terms = [
    ('Account Responsibility',
        'You are responsible for keeping your account credentials safe. Any activity performed through your account is your responsibility.'),
    ('Accurate Information',
        'You agree to provide accurate name, phone number and location details so helpers can reach you without issues.'),
    ('Fair Usage',
        'Fake bookings, abusive messages, or misuse of the platform may result in suspension of your account.'),
    ('Payments',
        'All payments are settled directly between you and the helper in cash. Find My Helper does not process payments.'),
    ('Reviews',
        'Reviews must be honest and based on real experience. Offensive or fake reviews may be removed.'),
    ('Safety',
        'Always verify the helper\'s identity shown in the app before allowing them into your home.'),
    ('Data Privacy',
        'Your personal data (name, phone, location) is only shared with helpers you book, and is never sold to third parties.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text('Terms & Conditions',
            style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _terms.length,
        itemBuilder: (_, i) {
          final t = _terms[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
              boxShadow: [
                BoxShadow(
                  blurRadius: 14,
                  offset: const Offset(0, 8),
                  color: Colors.black.withValues(alpha: 0.04),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 34, width: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text('${i + 1}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w900,
                        )),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.$1,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          )),
                      const SizedBox(height: 4),
                      Text(t.$2,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                            height: 1.5,
                          )),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
