import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';

class _Slide {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  const _Slide(this.icon, this.title, this.subtitle, this.accent);
}

const _slides = [
  _Slide(
    Icons.location_on_rounded,
    'Find Helpers\nNear You',
    'Discover trusted plumbers, electricians, cooks and more — all within your neighbourhood.',
    AppColors.primary,
  ),
  _Slide(
    Icons.event_available_rounded,
    'Book in\nSeconds',
    'Pick a helper, choose your time, and confirm. Simple, fast, and reliable booking.',
    Color(0xFF0EA5E9),
  ),
  _Slide(
    Icons.verified_user_rounded,
    'Safe &\nVerified',
    'Every helper is ID-verified and rated by the community. Your safety comes first.',
    Color(0xFF7C3AED),
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _ctrl = PageController();
  int _page = 0;

  Future<void> _finish() async {
    // "Onboarding dekh li" save karo — taake dobara na aaye
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', true);

    if (!mounted) return;
    // Agar user pehle se logged-in hai to seedha dashboard, warna login
    final authUser = ref.read(authStateProvider).valueOrNull;
    if (authUser != null) {
      final userModel = await ref.read(authServiceProvider).getCurrentUserModel();
      if (!mounted) return;
      context.go(userModel?.role == UserRole.helper
          ? '/helper-dashboard'
          : '/home');
    } else {
      if (mounted) context.go('/login');
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _slides.length - 1;
    final slide = _slides[_page];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar — page counter + skip
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
              child: Row(
                children: [
                  Text(
                    '${_page + 1} / ${_slides.length}',
                    style: const TextStyle(
                      color: AppColors.textHint,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  if (!isLast)
                    TextButton(
                      onPressed: _finish,
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Pages
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _SlidePage(slide: _slides[i]),
              ),
            ),

            // Bottom section
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(
                children: [
                  // Animated dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) {
                      final active = _page == i;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOut,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? slide.accent : AppColors.lightBorder,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 32),

                  // Next / Get Started button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: isLast
                          ? _finish
                          : () => _ctrl.nextPage(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeInOut,
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: slide.accent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isLast ? 'Get Started' : 'Continue',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            isLast
                                ? Icons.arrow_forward_rounded
                                : Icons.chevron_right_rounded,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlidePage extends StatelessWidget {
  final _Slide slide;
  const _SlidePage({required this.slide});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustration — layered circles with icon
            SizedBox(
              width: 200,
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer soft ring
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: slide.accent.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                  ),
                  // Middle ring
                  Container(
                    width: 145,
                    height: 145,
                    decoration: BoxDecoration(
                      color: slide.accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                  ),
                  // Inner solid circle with icon
                  Container(
                    width: 95,
                    height: 95,
                    decoration: BoxDecoration(
                      color: slide.accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: slide.accent.withValues(alpha: 0.4),
                          blurRadius: 30,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Icon(slide.icon, color: Colors.white, size: 46),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),

            // Title
            Text(
              slide.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: -0.5,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            // Subtitle
            Text(
              slide.subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
