import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/services.dart';
import '../models/models.dart';

// ─── Service Providers ────────────────────────────────────────────────────

final authServiceProvider      = Provider((_) => AuthService());
final firestoreServiceProvider = Provider((_) => FirestoreService());
final locationServiceProvider  = Provider((_) => LocationService());
final chatServiceProvider      = Provider((_) => ChatService());
final notificationServiceProvider = Provider((_) => NotificationService());

// ─── Auth ─────────────────────────────────────────────────────────────────

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentUserModelProvider = FutureProvider<UserModel?>((ref) async {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return null;
  return ref.read(authServiceProvider).getCurrentUserModel();
});

// ─── Helpers ──────────────────────────────────────────────────────────────

class HelperSearchParams {
  final String category;
  final double lat;
  final double lng;
  final double radiusKm;

  const HelperSearchParams({
    required this.category,
    required this.lat,
    required this.lng,
    this.radiusKm = 10,
  });
}

final helperSearchParamsProvider =
    StateProvider<HelperSearchParams?>((ref) => null);

final nearbyHelpersProvider = StreamProvider.autoDispose<List<HelperModel>>((ref) {
  final params = ref.watch(helperSearchParamsProvider);
  if (params == null) return const Stream.empty();

  return ref.read(firestoreServiceProvider).streamNearbyHelpers(
    category: params.category,
    center: GeoPoint(params.lat, params.lng),
    radiusKm: params.radiusKm,
  );
});

final helperDetailProvider =
    FutureProvider.autoDispose.family<HelperModel?, String>((ref, id) =>
        ref.read(firestoreServiceProvider).getHelper(id));

// ─── Bookings ─────────────────────────────────────────────────────────────

final userBookingsProvider = StreamProvider.autoDispose<List<BookingModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const Stream.empty();
  return ref.read(firestoreServiceProvider).streamUserBookings(user.uid);
});

final helperBookingsProvider = StreamProvider.autoDispose<List<BookingModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const Stream.empty();
  return ref.read(firestoreServiceProvider).streamHelperBookings(user.uid);
});

// Filter convenience providers
final pendingBookingsProvider = Provider.autoDispose<AsyncValue<List<BookingModel>>>((ref) {
  return ref.watch(helperBookingsProvider).whenData(
    (list) => list.where((b) => b.status == BookingStatus.pending).toList(),
  );
});

final activeBookingsProvider = Provider.autoDispose<AsyncValue<List<BookingModel>>>((ref) {
  return ref.watch(helperBookingsProvider).whenData(
    (list) => list.where((b) => b.status == BookingStatus.inProgress).toList(),
  );
});

// ─── Chat ─────────────────────────────────────────────────────────────────

final chatListProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const Stream.empty();
  return ref.read(chatServiceProvider).streamChatList(user.uid);
});

final chatMessagesProvider =
    StreamProvider.autoDispose.family<List<MessageModel>, String>((ref, chatId) {
  return ref.read(chatServiceProvider).streamMessages(chatId);
});

// ─── Live location ────────────────────────────────────────────────────────

final helperLiveLocationProvider =
    StreamProvider.autoDispose.family<Map<String, dynamic>, String>((ref, helperId) {
  return ref.read(locationServiceProvider).streamHelperLiveLocation(helperId);
});

// ─── AI Assistant conversation history ────────────────────────────────────

final aiConversationProvider =
    StateNotifierProvider.autoDispose<AiConversationNotifier, List<Map<String, String>>>(
  (ref) => AiConversationNotifier(),
);

class AiConversationNotifier extends StateNotifier<List<Map<String, String>>> {
  AiConversationNotifier() : super([]);

  void addMessage(String role, String content) {
    state = [...state, {'role': role, 'content': content}];
  }

  void clear() => state = [];
}

// ─── Reviews & Ratings ────────────────────────────────────────────────────

final helperReviewsProvider =
    StreamProvider.autoDispose.family<List<ReviewModel>, String>((ref, helperId) {
  return ref.read(firestoreServiceProvider).streamHelperReviews(helperId);
});

final helperRatingBreakdownProvider =
    FutureProvider.autoDispose.family<Map<String, int>, String>((ref, helperId) {
  return ref.read(firestoreServiceProvider).getHelperRatingBreakdown(helperId);
});
