// ─────────────────────────────────────────────────────────────────────
//  app_constants.dart — app-wide constants (ek jagah)
// ─────────────────────────────────────────────────────────────────────

class AppConstants {
  AppConstants._();

  // App info
  static const String appName    = 'Find My Helper';
  static const String appTagline = 'Trusted helpers, one tap away';
  static const String supportEmail = 'support@findmyhelper.pk';

  // Firestore collection names (ek jagah — typo se bachne ke liye)
  static const String usersCollection        = 'users';
  static const String helpersCollection       = 'helpers';
  static const String bookingsCollection      = 'bookings';
  static const String reviewsCollection       = 'reviews';
  static const String chatsCollection         = 'chats';
  static const String messagesCollection      = 'messages';
  static const String complaintsCollection    = 'complaints';
  static const String notificationsCollection = 'notifications';

  // Search / location defaults
  static const double defaultRadiusKm = 10;
  static const double maxRadiusKm     = 50;

  // Lahore default coordinates (jab location na mile)
  static const double defaultLat = 31.5204;
  static const double defaultLng = 74.3587;

  // Service categories (poore app mein use hoti hain)
  static const List<String> serviceCategories = [
    'Plumber', 'Electrician', 'Carpenter', 'Painter', 'Cleaner',
    'Cook', 'Gardener', 'Mechanic', 'AC Repair', 'Handyman',
    'Mason', 'Locksmith', 'Pest Control', 'Mover',
  ];

  // Booking status labels
  static const Map<String, String> bookingStatusLabels = {
    'pending':    'Pending',
    'accepted':   'Accepted',
    'inProgress': 'In Progress',
    'completed':  'Completed',
    'cancelled':  'Cancelled',
    'rejected':   'Rejected',
  };

  // Validation limits
  static const int minPasswordLength = 6;
  static const int cnicLength        = 13;
  static const int maxCertSizeKB     = 700;
}
