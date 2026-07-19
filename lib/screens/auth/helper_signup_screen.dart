import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';
import '../../core/utils/validators.dart';
import 'helper_terms_screen.dart';
import 'helper_biometric_screen.dart';

class HelperSignUpScreen extends ConsumerStatefulWidget {
  const HelperSignUpScreen({super.key});

  @override
  ConsumerState<HelperSignUpScreen> createState() =>
      _HelperSignUpScreenState();
}

class _HelperSignUpScreenState extends ConsumerState<HelperSignUpScreen> {
  static const Color kGreen = AppColors.primary;

  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cnicCtrl  = TextEditingController();
  final _passCtrl  = TextEditingController();

  bool _agreed  = false;
  bool _obscure = true;
  bool _loading = false;

  // Verification state
  bool _biometricDone = false;
  String? _certificateBase64;
  String? _certificateName;

  // Location
  double? _lat, _lng;
  String? _locationLabel;
  bool _gettingLocation = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _cnicCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  // ── Certificate upload (base64, no Storage needed) ──
  Future<void> _uploadCertificate() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,      // chhota rakhne ke liye
      imageQuality: 60,
    );
    if (picked == null) return;

    final bytes = await File(picked.path).readAsBytes();
    if (bytes.length > 700 * 1024) {
      _msg('Image too large. Please pick a smaller image.');
      return;
    }
    setState(() {
      _certificateBase64 = base64Encode(bytes);
      _certificateName = picked.name;
    });
    _msg('Certificate uploaded ✔');
  }

  // ── Location ──
  Future<void> _getLocation() async {
    setState(() => _gettingLocation = true);
    try {
      final pos =
          await ref.read(locationServiceProvider).getCurrentPosition();
      if (pos == null) {
        _msg('Could not get location. Turn on GPS & allow permission.');
        setState(() => _gettingLocation = false);
        return;
      }
      _lat = pos.latitude;
      _lng = pos.longitude;

      String label = 'Location captured';
      try {
        final places =
            await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (places.isNotEmpty) {
          final p = places.first;
          label = [p.subLocality, p.locality]
              .where((e) => e != null && e.isNotEmpty)
              .join(', ');
          if (label.isEmpty) label = p.administrativeArea ?? 'Your area';
        }
      } catch (_) {}

      setState(() => _locationLabel = label);
      _msg('Location captured ✔');
    } catch (e) {
      _msg('Could not get location. Turn on GPS & allow permission.');
    } finally {
      if (mounted) setState(() => _gettingLocation = false);
    }
  }

  // ── Biometric ──
  Future<void> _doBiometric() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const HelperBiometricScreen()),
    );
    if (ok == true) {
      setState(() => _biometricDone = true);
      _msg('Biometric verified ✔');
    }
  }

  Future<void> _signup() async {
    final name  = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final cnic  = _cnicCtrl.text.trim();
    final pass  = _passCtrl.text.trim();

    // Proper validation
    final nameErr  = Validators.name(name);
    final emailErr = Validators.email(email);
    final phoneErr = Validators.phone(phone);
    final cnicErr  = Validators.cnic(cnic);
    final passErr  = Validators.password(pass);

    if (nameErr != null)  { _msg(nameErr);  return; }
    if (emailErr != null) { _msg(emailErr); return; }
    if (phoneErr != null) { _msg(phoneErr); return; }
    if (cnicErr != null)  { _msg(cnicErr);  return; }
    if (passErr != null)  { _msg(passErr);  return; }
    if (!_biometricDone) {
      _msg('Please complete Biometric Verification');
      return;
    }
    if (_certificateBase64 == null) {
      _msg('Please upload your Character Certificate');
      return;
    }
    if (_lat == null || _lng == null) {
      _msg('Please set your location so customers can find you');
      return;
    }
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
            role: UserRole.helper,
            cnic: cnic,
            characterCertificate: _certificateBase64,
            biometricVerified: _biometricDone,
          );

      // Location bhi helper doc mein save karo
      final uid = ref.read(authServiceProvider).currentUser?.uid;
      if (uid != null && _lat != null && _lng != null) {
        await FirebaseFirestore.instance
            .collection('helpers')
            .doc(uid)
            .update({
          'location': GeoPoint(_lat!, _lng!),
          'address': _locationLabel ?? '',
        });
      }

      // Email verification link bhejo
      try {
        await ref.read(authServiceProvider).sendEmailVerification();
      } catch (_) {}
      if (mounted) {
        _msg('Verification email sent! Please verify your email.');
        context.go('/helper-dashboard');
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
              // Back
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
                        border:
                            Border.all(color: Colors.black.withValues(alpha: 0.06)),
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
                      child: const Icon(Icons.handyman_rounded,
                          color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Become a Helper',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              )),
                          SizedBox(height: 4),
                          Text('Register & start earning',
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
                    _input(_nameCtrl, 'Full Name', Icons.person_rounded,
                        TextInputType.name),
                    const SizedBox(height: 12),
                    _input(_emailCtrl, 'Email Address', Icons.email_rounded,
                        TextInputType.emailAddress),
                    const SizedBox(height: 12),
                    _input(_phoneCtrl, 'Phone Number', Icons.phone_rounded,
                        TextInputType.phone),
                    const SizedBox(height: 12),
                    _input(_cnicCtrl, 'CNIC Number (13 digits)',
                        Icons.badge_rounded, TextInputType.number),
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
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ============ BIOMETRIC BOX ============
              GestureDetector(
                onTap: _biometricDone ? null : _doBiometric,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      vertical: 14, horizontal: 16),
                  decoration: BoxDecoration(
                    color: _biometricDone
                        ? kGreen.withValues(alpha: 0.12)
                        : kGreen.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kGreen, width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _biometricDone
                            ? Icons.verified_rounded
                            : Icons.fingerprint,
                        color: kGreen, size: 28,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _biometricDone
                            ? 'Biometric Verified ✔'
                            : 'Biometric Verification',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: kGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // ============ CHARACTER CERTIFICATE BOX ============
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kGreen.withValues(alpha: 0.18)),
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
                    Row(
                      children: [
                        Container(
                          height: 44, width: 44,
                          decoration: BoxDecoration(
                            color: kGreen.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.description_rounded,
                              color: kGreen),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text('Character Certificate',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              )),
                        ),
                        if (_certificateBase64 != null)
                          const Icon(Icons.check_circle_rounded,
                              color: kGreen),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _certificateName == null
                          ? 'Upload your character certificate photo.'
                          : 'Uploaded: $_certificateName',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: kGreen),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding:
                              const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: _uploadCertificate,
                        icon: const Icon(Icons.upload_file_rounded,
                            color: kGreen),
                        label: Text(
                          _certificateBase64 != null
                              ? 'Upload Again'
                              : 'Upload Certificate',
                          style: const TextStyle(
                            color: kGreen,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ============ LOCATION BOX ============
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kGreen.withValues(alpha: 0.18)),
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
                    Row(
                      children: [
                        Container(
                          height: 44, width: 44,
                          decoration: BoxDecoration(
                            color: kGreen.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.location_on_rounded,
                              color: kGreen),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text('Your Location',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              )),
                        ),
                        if (_lat != null)
                          const Icon(Icons.check_circle_rounded,
                              color: kGreen),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _locationLabel == null
                          ? 'Customers will find you based on your location.'
                          : 'Location: $_locationLabel',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: kGreen),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding:
                              const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed:
                            _gettingLocation ? null : _getLocation,
                        icon: _gettingLocation
                            ? const SizedBox(
                                height: 18, width: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: kGreen),
                              )
                            : const Icon(Icons.my_location_rounded,
                                color: kGreen),
                        label: Text(
                          _lat != null
                              ? 'Update Location'
                              : 'Set My Location',
                          style: const TextStyle(
                            color: kGreen,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ============ Terms checkbox ============
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Checkbox(
                      value: _agreed,
                      activeColor: kGreen,
                      onChanged: (v) =>
                          setState(() => _agreed = v ?? false),
                    ),
                    const Text('I agree with ',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const HelperTermsScreen()),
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

              // ============ Sign up button ============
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
                      : const Text('Sign Up as Helper',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          )),
                ),
              ),

              const SizedBox(height: 16),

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

  Widget _input(TextEditingController c, String hint, IconData icon,
      TextInputType type) {
    return TextField(
      controller: c,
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
