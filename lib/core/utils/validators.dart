// ─────────────────────────────────────────────────────────────────────
//  validators.dart — saari form validation ek jagah (reusable)
// ─────────────────────────────────────────────────────────────────────

class Validators {
  Validators._();

  /// Naam: khali na ho, kam se kam 3 letter
  static String? name(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Please enter your name';
    if (v.length < 3) return 'Name must be at least 3 characters';
    return null;
  }

  /// Email: sahi format (something@something.com)
  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Please enter your email';
    final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!regex.hasMatch(v)) return 'Please enter a valid email';
    return null;
  }

  /// Phone: Pakistani format — 11 digits (03xxxxxxxxx) ya +92 ke saath
  static String? phone(String? value) {
    final v = (value ?? '').trim().replaceAll(' ', '').replaceAll('-', '');
    if (v.isEmpty) return 'Please enter your phone number';
    // 03xxxxxxxxx (11 digits) ya +923xxxxxxxxx
    final local = RegExp(r'^03[0-9]{9}$');
    final intl  = RegExp(r'^\+923[0-9]{9}$');
    if (!local.hasMatch(v) && !intl.hasMatch(v)) {
      return 'Enter a valid phone (e.g. 03001234567)';
    }
    return null;
  }

  /// CNIC: 13 digits (with ya without dashes)
  static String? cnic(String? value) {
    final v = (value ?? '').trim().replaceAll('-', '').replaceAll(' ', '');
    if (v.isEmpty) return 'Please enter your CNIC number';
    if (!RegExp(r'^[0-9]{13}$').hasMatch(v)) {
      return 'CNIC must be 13 digits';
    }
    return null;
  }

  /// Password: kam se kam 6 characters, at least 1 letter + 1 number
  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please enter a password';
    if (v.length < 6) return 'Password must be at least 6 characters';
    if (!RegExp(r'[a-zA-Z]').hasMatch(v)) {
      return 'Password must contain at least 1 letter';
    }
    if (!RegExp(r'[0-9]').hasMatch(v)) {
      return 'Password must contain at least 1 number';
    }
    return null;
  }

  /// Rate: number ho aur 0 se zyada
  static String? rate(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Please enter your rate';
    final num = double.tryParse(v);
    if (num == null) return 'Enter a valid number';
    if (num <= 0) return 'Rate must be greater than 0';
    if (num > 100000) return 'Rate seems too high';
    return null;
  }

  /// Generic required field
  static String? required(String? value, [String field = 'This field']) {
    if ((value ?? '').trim().isEmpty) return '$field is required';
    return null;
  }
}
