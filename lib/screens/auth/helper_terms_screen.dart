import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class HelperTermsScreen extends StatelessWidget {
  const HelperTermsScreen({super.key});

  static const _terms = [
    ('Identity Verification',
        'You must provide a valid CNIC, complete biometric verification, and upload a genuine character certificate. Fake documents lead to permanent ban.'),
    ('Professional Conduct',
        'You agree to behave professionally with every customer. Harassment or misconduct results in immediate account termination.'),
    ('Service Quality',
        'You are expected to complete accepted jobs honestly and on time. Repeated cancellations may lower your visibility.'),
    ('Accurate Skills',
        'Only list skills you actually have. Misrepresenting your expertise puts customers at risk and violates these terms.'),
    ('Payments',
        'Payments are collected directly from customers in cash. Quote fair rates and do not demand extra after job completion.'),
    ('Ratings & Reviews',
        'Customers can rate your service. Attempting to manipulate ratings through fake accounts is prohibited.'),
    ('Location Sharing',
        'While on an active job, your live location may be shared with the customer for tracking and safety purposes.'),
    ('Legal Compliance',
        'You confirm you are legally allowed to work and that your character certificate is issued by a valid authority.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text('Helper Terms & Conditions',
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
