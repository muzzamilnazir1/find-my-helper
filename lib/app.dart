import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/constants/app_colors.dart';
import 'providers/providers.dart';
import 'models/models.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/user_signup_screen.dart';
import 'screens/auth/helper_signup_screen.dart';
import 'screens/support/complaints_screen.dart';
import 'screens/settings/account_settings_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/admin_users_screen.dart';
import 'screens/admin/admin_helpers_screen.dart';
import 'screens/admin/admin_complaints_screen.dart';
import 'screens/admin/admin_bookings_screen.dart';
import 'screens/user/user_profile_view_screen.dart';
import 'screens/user/services/services_screen.dart';
import 'screens/user/location/user_location_screen.dart';
import 'screens/helper/location/helper_location_screen.dart';
import 'screens/user/home/home_screen.dart';
import 'screens/user/search/search_screen.dart';
import 'screens/user/search/helpers_map_screen.dart';
import 'screens/user/helper_detail/helper_detail_screen.dart';
import 'screens/user/booking/booking_screen.dart';
import 'screens/user/booking/booking_history_screen.dart';
import 'screens/user/booking/live_tracking_screen.dart';
import 'screens/user/ai_assistant/ai_assistant_screen.dart';
import 'screens/user/profile/user_profile_screen.dart';
import 'screens/helper/dashboard/helper_dashboard_screen.dart';
import 'screens/helper/availability/availability_screen.dart';
import 'screens/helper/jobs/job_requests_screen.dart';
import 'screens/helper/jobs/active_job_screen.dart';
import 'screens/helper/jobs/job_history_screen.dart';
import 'screens/helper/profile/helper_profile_screen.dart';
import 'screens/chat/chat_list_screen.dart';
import 'screens/chat/chat_room_screen.dart';
import 'screens/support/support_screen.dart';
import 'screens/user/reviews/submit_review_screen.dart';
import 'screens/user/reviews/helper_reviews_screen.dart';

// ─── Router Provider ───────────────────────────────────────────────────────

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final isLoggedIn = authState.valueOrNull != null;
      final loc = state.matchedLocation;

      // Yeh saare public routes hain (login ke baghair khul sakte hain)
      final publicRoutes = [
        '/splash', '/onboarding', '/login', '/register',
        '/signup-user', '/signup-helper',
      ];
      final isPublic = publicRoutes.contains(loc);

      // Agar logged-in nahi aur public route bhi nahi → login
      // (onboarding sirf splash se ek baar aati hai, redirect se nahi)
      if (!isLoggedIn && !isPublic) {
        return '/login';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash',      builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding',  builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/login',       builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register',    builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/signup-user',   builder: (_, __) => const UserSignUpScreen()),
      GoRoute(path: '/signup-helper', builder: (_, __) => const HelperSignUpScreen()),
      GoRoute(path: '/complaints',    builder: (_, __) => const ComplaintsScreen()),
      GoRoute(path: '/account-settings', builder: (_, __) => const AccountSettingsScreen()),
      GoRoute(path: '/admin-dashboard', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(path: '/admin/users', builder: (_, __) => const AdminUsersScreen()),
      GoRoute(path: '/admin/helpers', builder: (_, __) => const AdminHelpersScreen()),
      GoRoute(path: '/admin/complaints', builder: (_, __) => const AdminComplaintsScreen()),
      GoRoute(path: '/admin/bookings', builder: (_, __) => const AdminBookingsScreen()),
      GoRoute(
        path: '/user-profile/:userId',
        builder: (_, state) => UserProfileViewScreen(
          userId: state.pathParameters['userId']!,
          userName: state.uri.queryParameters['name'],
        ),
      ),
      GoRoute(path: '/services',      builder: (_, __) => const ServicesScreen()),
      GoRoute(path: '/location',      builder: (_, __) => const UserLocationScreen()),

      // ── User routes ──────────────────────────────────────
      GoRoute(path: '/home',        builder: (_, __) => const HomeScreen()),
      GoRoute(
        path: '/search',
        builder: (_, state) => SearchScreen(
          initialCategory: state.uri.queryParameters['category'],
        ),
      ),
      GoRoute(path: '/map',         builder: (_, __) => const HelpersMapScreen()),
      GoRoute(
        path: '/helper/:id',
        builder: (_, state) =>
            HelperDetailScreen(helperId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/book/:helperId',
        builder: (_, state) =>
            BookingScreen(helperId: state.pathParameters['helperId']!),
      ),
      GoRoute(path: '/bookings',    builder: (_, __) => const BookingHistoryScreen()),
      GoRoute(
        path: '/track/:bookingId',
        builder: (_, state) =>
            LiveTrackingScreen(bookingId: state.pathParameters['bookingId']!),
      ),
      GoRoute(path: '/ai-assistant', builder: (_, __) => const AiAssistantScreen()),
      GoRoute(path: '/profile',      builder: (_, __) => const UserProfileScreen()),

      // ── Helper routes ─────────────────────────────────────
      GoRoute(path: '/helper-dashboard', builder: (_, __) => const HelperDashboardScreen()),
      GoRoute(path: '/availability',     builder: (_, __) => const AvailabilityScreen()),
      GoRoute(path: '/job-requests',     builder: (_, __) => const JobRequestsScreen()),
      GoRoute(
        path: '/active-job/:bookingId',
        builder: (_, state) =>
            ActiveJobScreen(bookingId: state.pathParameters['bookingId']!),
      ),
      GoRoute(path: '/job-history',       builder: (_, __) => const JobHistoryScreen()),
      GoRoute(path: '/helper-profile-edit', builder: (_, __) => const HelperProfileScreen()),
      GoRoute(path: '/helper-location',     builder: (_, __) => const HelperLocationScreen()),

      // ── Shared routes ─────────────────────────────────────
      GoRoute(path: '/chats',            builder: (_, __) => const ChatListScreen()),
      GoRoute(
        path: '/chat/:chatId',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return ChatRoomScreen(
            chatId: state.pathParameters['chatId']!,
            otherName: extra?['name'] as String?,
            helperId: extra?['helperId'] as String?,
            otherUserId: extra?['otherUserId'] as String?,
            isOtherHelper: extra?['isOtherHelper'] as bool? ?? true,
          );
        },
      ),
      GoRoute(
        path: '/review',
        builder: (_, state) {
          final booking = state.extra as BookingModel;
          return SubmitReviewScreen(booking: booking);
        },
      ),
      GoRoute(
        path: '/helper-reviews/:helperId',
        builder: (_, state) => HelperReviewsScreen(
          helperId:   state.pathParameters['helperId']!,
          helperName: state.uri.queryParameters['name'] ?? 'Helper',
        ),
      ),
      GoRoute(path: '/support', builder: (_, __) => const SupportScreen()),
    ],
  );
});

// ─── App Root ──────────────────────────────────────────────────────────────

class FindMyHelperApp extends ConsumerWidget {
  const FindMyHelperApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Find My Helper',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      routerConfig: router,
      // Global text scale FIX — phone ki font setting ignore kar ke
      // app hamesha ek chhote, controlled size par chalega.
      // Isse poore app mein overflow khatam ho jata hai.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            // Fixed 0.9x scale — phone chahe kuch bhi ho, app compact rahega
            textScaler: const TextScaler.linear(0.9),
          ),
          child: child!,
        );
      },
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: brightness,
      ),
      // fontFamily: 'Poppins',  // Font baad mein add karna ho to assets/fonts mein daal kar yeh uncomment karna
      scaffoldBackgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBarTheme: AppBarTheme(
        elevation: 0,
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        foregroundColor: isDark ? Colors.white : AppColors.textPrimary,
        centerTitle: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.darkSurface : const Color(0xFFF5F5F5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: isDark ? AppColors.darkSurface : Colors.white,
      ),
    );
  }
}
