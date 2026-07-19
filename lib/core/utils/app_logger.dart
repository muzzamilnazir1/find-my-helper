import 'package:flutter/foundation.dart';

// ─────────────────────────────────────────────────────────────────────
//  app_logger.dart — errors aur events log karne ke liye (ek jagah)
//  Baad mein Firebase Crashlytics se jod sakte ho.
// ─────────────────────────────────────────────────────────────────────

class AppLogger {
  AppLogger._();

  /// Normal info log
  static void info(String message) {
    if (kDebugMode) {
      debugPrint('ℹ️  [INFO] $message');
    }
  }

  /// Warning log
  static void warn(String message) {
    if (kDebugMode) {
      debugPrint('⚠️  [WARN] $message');
    }
  }

  /// Error log — error object aur stack trace ke saath
  static void error(String message, [Object? err, StackTrace? stack]) {
    if (kDebugMode) {
      debugPrint('❌ [ERROR] $message');
      if (err != null) debugPrint('   → $err');
      if (stack != null) debugPrint('   → $stack');
    }
    // TODO: Production mein yahan Firebase Crashlytics ko report karo:
    // FirebaseCrashlytics.instance.recordError(err, stack, reason: message);
  }

  /// Kisi feature/action ka event track karo (analytics ke liye)
  static void event(String name, [Map<String, dynamic>? params]) {
    if (kDebugMode) {
      debugPrint('📊 [EVENT] $name ${params ?? ''}');
    }
    // TODO: Production mein Firebase Analytics ko event bhejo:
    // FirebaseAnalytics.instance.logEvent(name: name, parameters: params);
  }
}
