import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';

class AccountSettingsScreen extends ConsumerStatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  ConsumerState<AccountSettingsScreen> createState() =>
      _AccountSettingsScreenState();
}

class _AccountSettingsScreenState
    extends ConsumerState<AccountSettingsScreen> {
  static const Color kGreen = AppColors.primary;

  final _nameCtrl = TextEditingController();
  final _currentPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  bool _savingName = false;
  bool _savingPass = false;
  bool _nameLoaded = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  void _msg(String t) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(t)));

  Future<void> _saveName(bool isHelper) async {
    final name = _nameCtrl.text.trim();
    final err = Validators.name(name);
    if (err != null) {
      _msg(err);
      return;
    }
    setState(() => _savingName = true);
    final result = await ref
        .read(authServiceProvider)
        .updateName(newName: name, isHelper: isHelper);
    if (!mounted) return;
    setState(() => _savingName = false);
    _msg(result ?? 'Name updated ✔');
    if (result == null) {
      ref.invalidate(currentUserModelProvider);
    }
  }

  Future<void> _changePassword() async {
    final current = _currentPassCtrl.text;
    final newPass = _newPassCtrl.text;
    final confirm = _confirmPassCtrl.text;

    if (current.isEmpty) {
      _msg('Enter your current password');
      return;
    }
    final err = Validators.password(newPass);
    if (err != null) {
      _msg(err);
      return;
    }
    if (newPass != confirm) {
      _msg('New passwords do not match');
      return;
    }

    setState(() => _savingPass = true);
    final result = await ref.read(authServiceProvider).changePassword(
          currentPassword: current,
          newPassword: newPass,
        );
    if (!mounted) return;
    setState(() => _savingPass = false);
    if (result == null) {
      _msg('Password changed ✔');
      _currentPassCtrl.clear();
      _newPassCtrl.clear();
      _confirmPassCtrl.clear();
    } else {
      _msg(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).valueOrNull;
    final isHelper = user?.role == UserRole.helper;

    // Naam pre-fill (ek baar)
    if (!_nameLoaded && user != null) {
      _nameCtrl.text = user.name;
      _nameLoaded = true;
    }

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        title: const Text('Account Settings',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── UPDATE ACCOUNT ──
          _sectionCard(
            title: 'Update Account',
            icon: Icons.person_rounded,
            children: [
              _label('Full Name'),
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                decoration: _dec('Your name'),
              ),
              const SizedBox(height: 8),
              // Email (read-only)
              _label('Email'),
              const SizedBox(height: 8),
              TextField(
                enabled: false,
                decoration: _dec(user?.email ?? 'email@example.com'),
              ),
              const SizedBox(height: 16),
              _saveButton(
                label: 'Save Name',
                loading: _savingName,
                onTap: () => _saveName(isHelper),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── CHANGE PASSWORD ──
          _sectionCard(
            title: 'Change Password',
            icon: Icons.lock_rounded,
            children: [
              _label('Current Password'),
              const SizedBox(height: 8),
              TextField(
                controller: _currentPassCtrl,
                obscureText: true,
                decoration: _dec('Enter current password'),
              ),
              const SizedBox(height: 12),
              _label('New Password'),
              const SizedBox(height: 8),
              TextField(
                controller: _newPassCtrl,
                obscureText: true,
                decoration: _dec('At least 6 characters'),
              ),
              const SizedBox(height: 12),
              _label('Confirm New Password'),
              const SizedBox(height: 8),
              TextField(
                controller: _confirmPassCtrl,
                obscureText: true,
                decoration: _dec('Re-enter new password'),
              ),
              const SizedBox(height: 16),
              _saveButton(
                label: 'Change Password',
                loading: _savingPass,
                onTap: _changePassword,
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Note: Password change requires your current password for security.',
              style: TextStyle(
                color: Colors.black45,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helper widgets ──
  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 40, width: 40,
                decoration: BoxDecoration(
                  color: kGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: kGreen, size: 22),
              ),
              const SizedBox(width: 12),
              Text(title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _label(String t) => Text(t,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13));

  Widget _saveButton({
    required String label,
    required bool loading,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: kGreen,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: loading
            ? const SizedBox(
                height: 22, width: 22,
                child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2.5),
              )
            : Text(label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                )),
      ),
    );
  }

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.lightBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: Colors.black.withValues(alpha: 0.08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: Colors.black.withValues(alpha: 0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGreen),
        ),
      );
}
