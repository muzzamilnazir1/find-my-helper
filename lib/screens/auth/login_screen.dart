import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../admin/admin_dashboard_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';
import '../../core/utils/validators.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static const Color kGreen = AppColors.primary;

  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();

  String _role = 'User'; // "User" / "Helper"
  bool _hidePass   = true;
  bool _rememberMe = true;
  bool _loading    = false;
  int _adminTaps   = 0; // 5 baar tap = admin login

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  // ── Hidden admin login (5 baar tap) ──
  void _onAdminTap() {
    _adminTaps++;
    if (_adminTaps >= 5) {
      _adminTaps = 0;
      _showAdminLogin();
    }
  }

  void _showAdminLogin() {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.admin_panel_settings_rounded,
                color: AppColors.primary),
            SizedBox(width: 8),
            Text('Admin Login',
                style: TextStyle(fontWeight: FontWeight.w900)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(
                labelText: 'Admin Email',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Admin Password',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _adminLogin(emailCtrl.text.trim(), passCtrl.text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A1D21),
            ),
            child: const Text('Login as Admin',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _adminLogin(String email, String pass) async {
    if (email.isEmpty || pass.isEmpty) {
      _msg('Enter admin email and password');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).loginWithEmail(email, pass);
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      if (uid == null) {
        _msg('Login failed');
        setState(() => _loading = false);
        return;
      }
      // Seedha Firestore se role check
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final role = doc.data()?['role'] as String? ?? '';
      if (role == 'admin') {
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
            (route) => false,
          );
        }
      } else {
        _msg('This is not an admin account');
        await ref.read(authServiceProvider).signOut();
        setState(() => _loading = false);
      }
    } catch (e) {
      _msg('Admin login failed. Check credentials.');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      _msg('Please enter email and password');
      return;
    }
    final emailErr = Validators.email(email);
    if (emailErr != null) {
      _msg(emailErr);
      return;
    }

    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).loginWithEmail(email, pass);
      
      // Seedha Firestore se role check (model bypass — bulletproof)
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      if (uid != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        final firestoreRole = userDoc.data()?['role'] as String? ?? 'user';
        
        if (firestoreRole == 'admin') {
          if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
            (route) => false,
          );
        }
          return;
        }
      }
      
      final userModel =
          await ref.read(authServiceProvider).getCurrentUserModel();
      if (!mounted) return;
      final isHelper = userModel?.role == UserRole.helper;
      if (_role == 'Helper' && !isHelper) {
        _msg('This account is a User account. Select "User" role.');
        await ref.read(authServiceProvider).signOut();
        setState(() => _loading = false);
        return;
      }
      if (_role == 'User' && isHelper) {
        _msg('This account is a Helper account. Select "Helper" role.');
        await ref.read(authServiceProvider).signOut();
        setState(() => _loading = false);
        return;
      }

      context.go(isHelper ? '/helper-dashboard' : '/home');
    } on FirebaseAuthException catch (e) {
      String msg;
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          msg = 'Invalid email or password. Please try again.';
          break;
        case 'user-not-found':
          msg = 'No account found with this email.';
          break;
        case 'too-many-requests':
          msg = 'Too many failed attempts. Account temporarily locked. Try again after 30 minutes.';
          break;
        case 'user-disabled':
          msg = 'This account has been disabled. Contact support.';
          break;
        case 'invalid-email':
          msg = 'Please enter a valid email address.';
          break;
        default:
          msg = 'Login failed. Please try again.';
      }
      _msg(msg);
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      _msg('Login failed. Please try again.');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() => _loading = true);
    try {
      final userModel =
          await ref.read(authServiceProvider).signInWithGoogle();
      if (!mounted) return;
      if (userModel == null) {
        setState(() => _loading = false);
        return;
      }
      context.go(userModel.role == UserRole.helper
          ? '/helper-dashboard'
          : '/home');
    } catch (e) {
      _msg('Google sign-in failed. Please try again.');
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Forgot password bottom sheet (demo style) ──
  void _openForgotSheet() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 18, right: 18, top: 18,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 44, width: 44,
                  decoration: BoxDecoration(
                    color: kGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.lock_reset_rounded, color: kGreen),
                ),
                const SizedBox(width: 12),
                const Text('Forgot Password',
                    style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w900,
                    )),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter your email. We will send you a reset link.',
              style: TextStyle(
                color: Colors.black54, fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'Email address',
                prefixIcon: const Icon(Icons.email_outlined),
                filled: true,
                fillColor: AppColors.lightBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () async {
                  final email = ctrl.text.trim();
                  if (email.isEmpty) return;
                  try {
                    await ref
                        .read(authServiceProvider)
                        .sendPasswordReset(email);
                    if (ctx.mounted) Navigator.pop(ctx);
                    _msg('Reset link sent! Check your email.');
                  } catch (_) {
                    _msg('Could not send reset link. Check the email.');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kGreen,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Send Reset Link',
                    style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w900,
                    )),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _goToSignup() {
    // Role ke hisaab se sahi signup par le jao
    if (_role == 'Helper') {
      context.push('/signup-helper');
    } else {
      context.push('/signup-user');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const SizedBox(height: 10),

              // =========== Gradient Header ===========
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      kGreen.withValues(alpha: 0.95),
                      kGreen.withValues(alpha: 0.75),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 22,
                      offset: const Offset(0, 12),
                      color: Colors.black.withValues(alpha: 0.10),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      height: 54, width: 54,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Icon(Icons.verified_user_rounded,
                          color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: _onAdminTap,
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Welcome Back',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                )),
                            SizedBox(height: 3),
                            Text('Login to continue',
                                style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w700,
                              )),
                        ],
                      ),
                    ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // =========== Login Card ===========
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                      color: Colors.black.withValues(alpha: 0.05),
                    )
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Role Select
                    const Text('Select Role',
                        style: TextStyle(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    _RoleSegment(
                      value: _role,
                      onChanged: (v) => setState(() => _role = v),
                    ),

                    const SizedBox(height: 14),

                    // Email
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        hintText: 'Email address',
                        prefixIcon:
                            const Icon(Icons.email_outlined, size: 22),
                        filled: true,
                        fillColor: AppColors.lightBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Password
                    TextField(
                      controller: _passCtrl,
                      obscureText: _hidePass,
                      decoration: InputDecoration(
                        hintText: 'Password',
                        prefixIcon:
                            const Icon(Icons.lock_outline, size: 22),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _hidePass = !_hidePass),
                          icon: Icon(_hidePass
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded),
                        ),
                        filled: true,
                        fillColor: AppColors.lightBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Remember me + Forgot
                    Row(
                      children: [
                        InkWell(
                          onTap: () =>
                              setState(() => _rememberMe = !_rememberMe),
                          borderRadius: BorderRadius.circular(10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                height: 24, width: 24,
                                child: Checkbox(
                                  value: _rememberMe,
                                  activeColor: kGreen,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  onChanged: (v) => setState(
                                      () => _rememberMe = v ?? true),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text('Remember me',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4),
                            minimumSize: Size.zero,
                            tapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: _openForgotSheet,
                          child: const Text('Forgot password?',
                              style: TextStyle(
                                color: kGreen,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              )),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // Login button
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kGreen,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                                height: 22, width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2.5,
                                ),
                              )
                            : const Text('Login',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                )),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ── OR divider ──
                    Row(
                      children: [
                        Expanded(
                          child: Divider(
                              color: Colors.black.withValues(alpha: 0.12)),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('OR',
                              style: TextStyle(
                                color: Colors.black38,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              )),
                        ),
                        Expanded(
                          child: Divider(
                              color: Colors.black.withValues(alpha: 0.12)),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ── Continue with Google ──
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: _loading ? null : _googleSignIn,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: Colors.black.withValues(alpha: 0.15)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              height: 24, width: 24,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              child: const Text('G',
                                  style: TextStyle(
                                    color: Color(0xFF4285F4),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17,
                                  )),
                            ),
                            const SizedBox(width: 10),
                            const Text('Continue with Google',
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                )),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Sign up link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Don't have an account? "),
                        GestureDetector(
                          onTap: _goToSignup,
                          child: const Text('Sign Up',
                              style: TextStyle(
                                color: kGreen,
                                fontWeight: FontWeight.w900,
                              )),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Role Segment (demo ka exact design) ───────────────────────────────
class _RoleSegment extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  static const Color kGreen = AppColors.primary;

  const _RoleSegment({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.lightBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _segBtn(
              selected: value == 'User',
              text: 'User',
              icon: Icons.person_rounded,
              onTap: () => onChanged('User'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _segBtn(
              selected: value == 'Helper',
              text: 'Helper',
              icon: Icons.handyman_rounded,
              onTap: () => onChanged('Helper'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segBtn({
    required bool selected,
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? kGreen.withValues(alpha: 0.30)
                : Colors.transparent,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                    color: Colors.black.withValues(alpha: 0.06),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 20, color: selected ? kGreen : Colors.black54),
            const SizedBox(width: 8),
            Text(text,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: selected ? kGreen : Colors.black54,
                )),
          ],
        ),
      ),
    );
  }
}
