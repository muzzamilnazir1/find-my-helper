import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'firebase_options.dart';          // flutterfire configure se generate hoti hai
import 'services/services.dart';

// Background mein push notification aane par chalta hai (app band hone par bhi)
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Yahan background notification handle kar sakte ho agar zaroorat ho
}

Future<void> main() async {
  // Flutter engine ready hone tak wait karo, warna Firebase init crash karega
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialize
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Push notifications ka background handler register karo
  FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

  // Notification permission maango + FCM token save karo
  await NotificationService().init();

  // App ko sirf portrait (seedha) mode mein lock karo
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Status bar transparent banao
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(
    // ProviderScope Riverpod ke liye zaroori hai — pure app ko wrap karta hai
    const ProviderScope(
      child: FindMyHelperApp(),
    ),
  );
}
