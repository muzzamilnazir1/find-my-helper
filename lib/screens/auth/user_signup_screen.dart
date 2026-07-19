import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';
import '../../core/utils/validators.dart';
import 'user_terms_screen.dart';

class UserSignUpScreen extends ConsumerStatefulWidget {
  const UserSignUpScreen({super.key});

  @override
  ConsumerState<UserSignUpScreen> createState() => _UserSignUpScreenState();
}

class _UserSignUpScreenState extends ConsumerState<UserSignUpScreen> {
  static const Color kGreen = AppColors.primary;

  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();

  bool _agreed  = false;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _signup() async {
    final name  = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final pass  = _passCtrl.text.trim();

    // Proper validation (email format, phone format waghaira)
    final nameErr  = Validators.name(name);
    final emailErr = Validators.email(email);
    final phoneErr = Validators.phone(phone);
    final passErr  = Validators.password(pass);

    if (nameErr != null)  { _msg(nameErr);  return; }
    if (emailErr != null) { _msg(emailErr); return; }
    if (phoneErr != null) { _msg(phoneErr); return; }
    if (passErr != null)  { _msg(passErr);  return; }
    if (!_agreed) {
      _msg('Please agree to Terms & Conditions first');
      return;
    }

    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).registerWithEmail(
            name: name,
            email: email,
            password: pass,
            phone: phone,
            role: UserRole.user,
          );
      // Email verification link bhejo
      try {
        await ref.read(authServiceProvider).sendEmailVerification();
      } catch (_) {}
      if (mounted) {
        _msg('Verification email sent! Please verify your email.');
        context.go('/home');
      }
    } catch (e) {
      _msg('Signup failed: ${e.toString().split('] ').last}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Back button row
              Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => context.pop(),
                    child: Container(
                      height: 42, width: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, size: 22),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ============ Gradient Header ============
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      kGreen.withValues(alpha: 0.95),
                      kGreen.withValues(alpha: 0.85),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 22,
                      offset: const Offset(0, 12),
                      color: kGreen.withValues(alpha: 0.22),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      height: 54, width: 54,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.person_add_rounded,
                          color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Create Account',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              )),
                          SizedBox(height: 4),
                          Text('Sign up as a User',
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ============ Form Card ============
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                      color: Colors.black.withValues(alpha: 0.04),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    _Input(
                      controller: _nameCtrl,
                      hint: 'Full Name',
                      icon: Icons.person_rounded,
                      type: TextInputType.name,
                    ),
                    const SizedBox(height: 12),
                    _Input(
                      controller: _emailCtrl,
                      hint: 'Email Address',
                      icon: Icons.email_rounded,
                      type: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    _Input(
                      controller: _phoneCtrl,
                      hint: 'Phone Number',
                      icon: Icons.phone_rounded,
                      type: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        hintText: 'Password',
                        prefixIcon: const Icon(Icons.lock_rounded),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded),
                        ),
                        filled: true,
                        fillColor: AppColors.lightBg,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Terms checkbox
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _agreed = !_agreed),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _agreed,
                            activeColor: kGreen,
                            onChanged: (v) =>
                                setState(() => _agreed = v ?? false),
                          ),
                          const Text('I agree with ',
                              style: TextStyle(
                                color: Colors.black87,
                                fontWeight: FontWeight.w600,
                              )),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const UserTermsScreen()),
                            ),
                            child: const Text('Terms & Conditions',
                                style: TextStyle(
                                  color: kGreen,
                                  fontWeight: FontWeight.w900,
                                )),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Sign up button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _signup,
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
                            : const Text('Sign Up',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                )),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Login link
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already have an account? ',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  GestureDetector(
                    onTap: () => context.go('/login'),
                    child: const Text('Login',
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
      ),
    );
  }
}

// Reusable input (demo style)
class _Input extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType type;

  const _Input({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: type,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: AppColors.lightBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
