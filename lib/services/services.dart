// ═════════════════════════════════════════════════════════════════════
//  services.dart  — no payment logic
// ═════════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart' hide Query;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';

// ─── AUTH SERVICE ─────────────────────────────────────────────────────────

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db   = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
    String? cnic,
    String? cnicPhoto,
    String? characterCertificate,
    bool biometricVerified = false,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email, password: password,
    );
    await cred.user!.updateDisplayName(name);

    final user = UserModel(
      uid: cred.user!.uid, name: name, email: email,
      phone: phone, role: role, createdAt: DateTime.now(),
    );
    await _db.collection('users').doc(cred.user!.uid).set(user.toMap());

    if (role == UserRole.helper) {
      await _db.collection('helpers').doc(cred.user!.uid).set({
        'name': name, 'phone': phone, 'category': '',
        'skills': [], 'bio': '', 'rating': 0.0,
        'totalReviews': 0, 'completedJobs': 0,
        'ratePerHour': 0.0, 'status': 'available',
        'isVerified': biometricVerified, 'certPhotos': [],
        'cnic': cnic,
        'cnicPhoto': cnicPhoto,
        'characterCertificate': characterCertificate,
        'biometricVerified': biometricVerified,
        // Rating breakdown for 1–5 stars
        'ratingBreakdown': {'1': 0, '2': 0, '3': 0, '4': 0, '5': 0},
      });
    }
    return cred;
  }

  Future<UserCredential> loginWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  /// Password change karo (re-authenticate karke — security ke liye).
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        return 'No user signed in';
      }
      // Re-authenticate (Firebase security requirement)
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
      return null; // success
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        return 'Current password is incorrect';
      }
      if (e.code == 'weak-password') {
        return 'New password is too weak';
      }
      return e.message ?? 'Could not change password';
    } catch (e) {
      return 'Something went wrong. Try again.';
    }
  }

  /// Naam update karo (users ya helpers collection mein).
  Future<String?> updateName({
    required String newName,
    required bool isHelper,
  }) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return 'No user signed in';
      final collection = isHelper ? 'helpers' : 'users';
      // Dono jagah naam update (users always, helpers agar helper hai)
      await _db.collection('users').doc(uid).update({'name': newName});
      if (isHelper) {
        await _db.collection('helpers').doc(uid)
            .update({'name': newName});
      }
      return null;
    } catch (e) {
      return 'Could not update name. Try again.';
    }
  }


  /// Google Sign-In. New Google users become 'user' role by default.
  Future<UserModel?> signInWithGoogle() async {
    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return null; // user cancelled

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final cred = await _auth.signInWithCredential(credential);
    final fbUser = cred.user;
    if (fbUser == null) return null;

    final doc = await _db.collection('users').doc(fbUser.uid).get();
    if (doc.exists) {
      return UserModel.fromFirestore(doc);
    } else {
      final newUser = UserModel(
        uid: fbUser.uid,
        name: fbUser.displayName ?? 'User',
        email: fbUser.email ?? '',
        phone: fbUser.phoneNumber ?? '',
        role: UserRole.user,
        createdAt: DateTime.now(),
      );
      await _db.collection('users').doc(fbUser.uid).set(newUser.toMap());
      return newUser;
    }
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  /// Signup ke baad email verification link bhejo
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  /// Check karo email verified hai ya nahi
  bool get isEmailVerified =>
      _auth.currentUser?.emailVerified ?? false;

  /// Email verified refresh karo (user ne link click kiya to)
  Future<bool> refreshEmailVerification() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<UserModel?> getCurrentUserModel() async {
    final uid = currentUser?.uid;
    if (uid == null) return null;
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }
}

// ─── FIRESTORE SERVICE ────────────────────────────────────────────────────

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // ── Helpers ──────────────────────────────────────────────────────────

  Stream<List<HelperModel>> streamNearbyHelpers({
    required String category,
    required GeoPoint center,
    double radiusKm = 10,
  }) {
    Query query = _db.collection('helpers');
    if (category.isNotEmpty) query = query.where('category', isEqualTo: category);

    return query.snapshots().map((snap) {
      // 1. Har helper ka distance nikalo aur model mein set karo
      final helpers = snap.docs.map((d) {
        final h = HelperModel.fromFirestore(d);
        if (h.location == null) return h;
        final distKm = Geolocator.distanceBetween(
              center.latitude, center.longitude,
              h.location!.latitude, h.location!.longitude,
            ) / 1000;
        return h.copyWith(distanceKm: distKm);
      }).toList();

      // 2. Radius ke andar wale filter karo (jinki location hai)
      final inRange = helpers
          .where((h) => h.distanceKm != null && h.distanceKm! <= radiusKm)
          .toList();

      // 3. SMART SORT: pehle available, phir distance + rating ka score
      //    Score = nearness (jitna qareeb utna behtar) + rating boost
      inRange.sort((a, b) {
        // Available helpers hamesha upar
        final aAvail = a.status == HelperStatus.available ? 0 : 1;
        final bAvail = b.status == HelperStatus.available ? 0 : 1;
        if (aAvail != bAvail) return aAvail.compareTo(bAvail);

        // Score: kam distance = achha, zyada rating = achha
        // (distance ko 2km buckets mein rakhte hain taake same-area
        //  helpers mein rating decide kare)
        final aBucket = (a.distanceKm! / 2).floor();
        final bBucket = (b.distanceKm! / 2).floor();
        if (aBucket != bBucket) return aBucket.compareTo(bBucket);

        // Same distance bucket → zyada rating pehle
        return b.rating.compareTo(a.rating);
      });

      return inRange;
    });
  }

  Future<HelperModel?> getHelper(String helperId) async {
    final doc = await _db.collection('helpers').doc(helperId).get();
    if (!doc.exists) return null;
    return HelperModel.fromFirestore(doc);
  }

  Future<void> updateHelperStatus(String helperId, HelperStatus status) =>
      _db.collection('helpers').doc(helperId).update({'status': status.name});

  Future<void> updateHelperLocation(String helperId, GeoPoint location) =>
      _db.collection('helpers').doc(helperId).update({'location': location});

  // Helper apni profile (category, skills, bio, rate) update karta hai
  Future<void> updateHelperProfile({
    required String helperId,
    required String category,
    required String bio,
    required List<String> skills,
    required double ratePerHour,
  }) =>
      _db.collection('helpers').doc(helperId).update({
        'category':    category,
        'bio':         bio,
        'skills':      skills,
        'ratePerHour': ratePerHour,
      });

  // ── Bookings ─────────────────────────────────────────────────────────
  // No payment fields

  Future<String> createBooking(BookingModel booking) async {
    final ref = await _db.collection('bookings').add(booking.toMap());
    return ref.id;
  }

  Stream<List<BookingModel>> streamUserBookings(String userId) =>
      _db.collection('bookings')
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((s) {
            final list =
                s.docs.map(BookingModel.fromFirestore).toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return list;
          });

  Stream<List<BookingModel>> streamHelperBookings(String helperId) =>
      _db.collection('bookings')
          .where('helperId', isEqualTo: helperId)
          .snapshots()
          .map((s) {
            final list =
                s.docs.map(BookingModel.fromFirestore).toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return list;
          });

  Future<void> updateBookingStatus(String bookingId, BookingStatus status) =>
      _db.collection('bookings').doc(bookingId).update({'status': status.name});

  // ── Reviews & Ratings ────────────────────────────────────────────────

  /// Submit a review. Uses a batch to:
  /// 1. Write the review document
  /// 2. Update the booking's hasReview flag
  /// 3. Update helper's ratingBreakdown counter
  /// Cloud Function recalculates the final avg rating.
  Future<void> submitReview(ReviewModel review) async {
    final batch = _db.batch();

    final reviewRef = _db.collection('reviews').doc();
    batch.set(reviewRef, review.toMap());

    // Mark booking as reviewed so user can't submit twice
    batch.update(
      _db.collection('bookings').doc(review.bookingId),
      {'hasReview': true},
    );

    // Increment the star bucket (Cloud Function will recalc avg)
    final starKey = review.rating.round().toString();
    batch.update(
      _db.collection('helpers').doc(review.helperId),
      {
        'totalReviews': FieldValue.increment(1),
        'completedJobs': FieldValue.increment(1),
        'ratingBreakdown.$starKey': FieldValue.increment(1),
      },
    );

    await batch.commit();
  }

  /// All reviews for a helper, newest first.
  /// (orderBy hata kar app mein sort karte hain — taake composite index
  ///  ki zaroorat na ho aur failed-precondition error na aaye.)
  Stream<List<ReviewModel>> streamHelperReviews(String helperId) =>
      _db.collection('reviews')
          .where('helperId', isEqualTo: helperId)
          .snapshots()
          .map((s) {
            final list =
                s.docs.map(ReviewModel.fromFirestore).toList();
            // App mein sort — newest first
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return list;
          });

  /// Has this user already reviewed this booking?
  Future<bool> hasUserReviewedBooking(String bookingId) async {
    final doc = await _db.collection('bookings').doc(bookingId).get();
    return (doc.data() as Map<String, dynamic>?)?['hasReview'] ?? false;
  }

  /// Rating breakdown map for a helper  { '1': n, '2': n, ... '5': n }
  Future<Map<String, int>> getHelperRatingBreakdown(String helperId) async {
    final doc = await _db.collection('helpers').doc(helperId).get();
    final raw = (doc.data() as Map<String, dynamic>?)?['ratingBreakdown'];
    if (raw == null) return {'1': 0, '2': 0, '3': 0, '4': 0, '5': 0};
    return raw.map<String, int>((k, v) => MapEntry(k.toString(), (v as num).toInt()));
  }
}

// ─── LOCATION SERVICE ─────────────────────────────────────────────────────

class LocationService {
  final _rtdb = FirebaseDatabase.instance;

  Future<Position?> getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    return Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  Stream<Position> streamPosition() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    ),
  );

  Future<void> publishHelperLocation(String helperId, Position pos) =>
      _rtdb.ref('helperLocations/$helperId').set({
        'lat': pos.latitude,
        'lng': pos.longitude,
        'updatedAt': ServerValue.timestamp,
      });

  Stream<Map<String, dynamic>> streamHelperLiveLocation(String helperId) =>
      _rtdb.ref('helperLocations/$helperId').onValue.map((event) {
        final data = event.snapshot.value as Map?;
        return data?.cast<String, dynamic>() ?? {};
      });

  double distanceBetween(GeoPoint a, GeoPoint b) =>
      Geolocator.distanceBetween(
        a.latitude, a.longitude, b.latitude, b.longitude,
      ) / 1000;
}

// ─── CHAT SERVICE ─────────────────────────────────────────────────────────

class ChatService {
  final _db = FirebaseFirestore.instance;

  String _chatId(String uid1, String uid2) {
    final ids = [uid1, uid2]..sort();
    return ids.join('_');
  }

  Stream<List<MessageModel>> streamMessages(String chatId) =>
      _db.collection('chats').doc(chatId)
          .collection('messages')
          .orderBy('sentAt', descending: false)
          .snapshots()
          .map((s) => s.docs.map(MessageModel.fromFirestore).toList());

  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String content,
    String? senderName,
    String? receiverName,
    MessageType type = MessageType.text,
  }) async {
    final chatId = _chatId(senderId, receiverId);
    final message = MessageModel(
      id: '', chatId: chatId, senderId: senderId,
      content: content, type: type,
      sentAt: DateTime.now(), isRead: false,
    );
    final batch = _db.batch();
    final msgRef = _db.collection('chats').doc(chatId).collection('messages').doc();
    batch.set(msgRef, message.toMap());

    // Chat doc mein participants + naam dono save karo
    final chatData = <String, dynamic>{
      'participants': [senderId, receiverId],
      'lastMessage': content,
      'lastMessageAt': Timestamp.fromDate(DateTime.now()),
      'unreadCount': FieldValue.increment(1),
    };

    // Naam save karo (taake chat list mein dikhe)
    // Check karo — kaun helper hai, kaun user
    // Simple: dono ke naam save karo aur helper/user fields mein
    if (senderName != null && senderName.isNotEmpty) {
      chatData['senderName_$senderId'] = senderName;
    }
    if (receiverName != null && receiverName.isNotEmpty) {
      chatData['senderName_$receiverId'] = receiverName;
    }

    // Pehle se existing helperName/userName bhi set karo agar nahi hain
    // Yeh Firestore se users/helpers doc se naam nikaal kar karta hai
    try {
      final chatDoc = await _db.collection('chats').doc(chatId).get();
      if (!chatDoc.exists || chatDoc.data()?['helperName'] == null) {
        // Try to get names from users/helpers collection
        final senderDoc = await _db.collection('users').doc(senderId).get();
        final receiverDoc = await _db.collection('users').doc(receiverId).get();
        final senderHelperDoc = await _db.collection('helpers').doc(senderId).get();
        final receiverHelperDoc = await _db.collection('helpers').doc(receiverId).get();

        // Jo helper hai uska naam helperName mein, jo user hai uska userName mein
        if (receiverHelperDoc.exists) {
          chatData['helperId'] = receiverId;
          chatData['helperName'] = receiverHelperDoc.data()?['name'] ?? receiverName ?? 'Helper';
          chatData['userId'] = senderId;
          chatData['userName'] = senderDoc.data()?['name'] ?? senderName ?? 'User';
        } else if (senderHelperDoc.exists) {
          chatData['helperId'] = senderId;
          chatData['helperName'] = senderHelperDoc.data()?['name'] ?? senderName ?? 'Helper';
          chatData['userId'] = receiverId;
          chatData['userName'] = receiverDoc.data()?['name'] ?? receiverName ?? 'User';
        }
      }
    } catch (_) {
      // Agar naam fetch fail ho to koi baat nahi — basic data to save hoga
    }

    batch.set(
      _db.collection('chats').doc(chatId),
      chatData,
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  Future<void> markAsRead(String chatId) =>
      _db.collection('chats').doc(chatId).update({'unreadCount': 0});

  Stream<List<Map<String, dynamic>>> streamChatList(String userId) =>
      _db.collection('chats')
          .where('participants', arrayContains: userId)
          .snapshots()
          .map((s) {
            final list = s.docs
                .map((d) => {'id': d.id, ...d.data()})
                .toList();
            // App mein sort — latest message upar
            list.sort((a, b) {
              final at = a['lastMessageAt'];
              final bt = b['lastMessageAt'];
              if (at == null || bt == null) return 0;
              return (bt as Comparable).compareTo(at);
            });
            return list;
          });
}

// ─── NOTIFICATION SERVICE ─────────────────────────────────────────────────

class NotificationService {
  final _fcm = FirebaseMessaging.instance;
  final _db  = FirebaseFirestore.instance;

  Future<void> init() async {
    // Permission maango
    await _fcm.requestPermission(alert: true, badge: true, sound: true);

    // Token save karo
    final token = await _fcm.getToken();
    if (token != null) await _saveFcmToken(token);
    _fcm.onTokenRefresh.listen(_saveFcmToken);

    // Foreground mein notification aaye to (app khuli ho)
    FirebaseMessaging.onMessage.listen((message) {
      // Yahan foreground notification handle hoti hai
      // (local notification package se banner dikha sakte hain)
    });

    // App band/background se notification tap kar ke khule to
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      // Yahan specific screen par le ja sakte hain (deep link)
    });
  }

  Future<void> _saveFcmToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _db.collection('users').doc(uid).update({'fcmToken': token});
    } catch (_) {}
  }

  /// Helper ko notification bhejne ke liye — uska FCM token nikalo
  /// (Actual send Cloud Function ya server se hota hai; yahan token store hai)
  Future<String?> getUserFcmToken(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      return doc.data()?['fcmToken'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// In-app notification record — Firestore mein save (notification history)
  Future<void> createNotification({
    required String toUserId,
    required String title,
    required String body,
    String? type,
  }) async {
    try {
      await _db.collection('notifications').add({
        'toUserId': toUserId,
        'title': title,
        'body': body,
        'type': type ?? 'general',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}

// ─── AI ASSISTANT SERVICE (Gemini) ────────────────────────────────────────

class AiAssistantService {
  // ⚠️ Apni Gemini API key yahan daalo (Google AI Studio se)
  static const String _geminiApiKey = 'AQ.Ab8RN6IwpyMldioyFEs-Ags_nl8FPDpy9SXFzfyv77nhhzuMPA';

  // Gemini ka endpoint (free tier)
  static const String _geminiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3-flash-preview:generateContent';

  static const Map<String, String> _categoryGuides = {
    'plumber':     'Turn off the main water valve — it is usually near the water meter or under the kitchen sink. Avoid using taps until the plumber arrives.',
    'mechanic':    'Turn on hazard lights and move to a safe spot off the road. Apply the handbrake and place a reflective triangle if available.',
    'electrician': 'If there is sparking or burning smell, turn off the main circuit breaker. Do not touch exposed wires.',
    'carpenter':   'Clear the work area of furniture and valuables. Note the exact measurements needed so work can begin quickly.',
    'cook':        'Ensure the kitchen is clean and all ingredients are accessible. Check that gas connections are working.',
    'gardener':    'Mark the areas that need attention. Gather any tools you own that might be useful.',
  };

  static String getInstantTip(String category) =>
      _categoryGuides[category.toLowerCase()] ??
      'Your helper is on the way. Make the work area accessible and prepare a list of what needs to be done.';

  Future<String> askAssistant({
    required String userMessage,
    required String helperCategory,
    List<Map<String, String>> conversationHistory = const [],
  }) async {
    try {
      // System prompt - AI ko batata hai kaise jawab dena hai
      final systemPrompt =
          'You are the AI Home Helper Assistant inside "Find My Helper", a mobile app that connects '
          'users with local service professionals in Pakistan. '
          '\n\nAVAILABLE SERVICES: Plumber, Electrician, Carpenter, Painter, Cleaner, Cook, '
          'Gardener, Mechanic, AC Repair, Handyman, Mason, Locksmith, Pest Control, Mover. '
          '${helperCategory.isNotEmpty ? '\nThe user is currently looking at: $helperCategory. ' : ''}'
          '\n\nYOUR ROLE: You are a knowledgeable, friendly home-services expert. When a user '
          'describes any household problem, you MUST respond with ALL of these sections:'
          '\n\n1. UNDERSTAND THE PROBLEM: Briefly acknowledge what the user is facing. Show empathy.'
          '\n2. IMMEDIATE STEPS (What you can do RIGHT NOW): Give 3-5 practical, safe steps the user '
          'can take immediately before the helper arrives. Be specific — mention tools, switches, '
          'valves, etc. For example: "Turn off the main water valve (usually under the sink or '
          'near the water meter)" instead of just "turn off water".'
          '\n3. WHAT TO AVOID: Mention 1-2 things the user should NOT do (common mistakes).'
          '\n4. RECOMMENDED SERVICE: Clearly state which service category from the app they should '
          'book. Say it like: "I recommend booking a Plumber from this app to fix this properly."'
          '\n5. ESTIMATED URGENCY: Tell them if this is urgent (needs immediate attention), moderate '
          '(can wait a day), or low priority (schedule at convenience).'
          '\n\nRULES:'
          '\n- Reply in the SAME language the user writes in (English or Roman Urdu).'
          '\n- Give DETAILED, HELPFUL responses (200-300 words). Do NOT give short/vague answers.'
          '\n- Use simple, easy-to-understand language.'
          '\n- Be warm and reassuring — the user might be stressed about their problem.'
          '\n- Never invent prices or costs.'
          '\n- For DANGEROUS emergencies (fire, gas leak, electrical sparking, flooding): '
          'IMMEDIATELY tell them to ensure safety first (evacuate, turn off mains, call emergency).'
          '\n- If the user asks something unrelated to home services, politely guide them back: '
          '"I specialize in home service problems. Tell me about any issue at your home and I will '
          'help you solve it!"'
          '\n- If the user greets you, introduce yourself warmly and ask what home problem they need help with.'
          '\n- Always end with an encouraging note like "Don\'t worry, this is fixable!" or '
          '"A professional helper will sort this out quickly for you."'
          '\n\nIMPORTANT: At the very END of your response, on a new line, add a tag like this: '
          '[CATEGORY:Plumber] — replace "Plumber" with the most appropriate service category '
          'from the available list. This tag MUST match EXACTLY one of: Plumber, Electrician, '
          'Carpenter, Painter, Cleaner, Cook, Gardener, Mechanic, AC Repair, Handyman, Mason, '
          'Locksmith, Pest Control, Mover. If the problem does not match any category, use '
          '[CATEGORY:none]. This tag is used by the app to find nearby helpers automatically — '
          'the user will NOT see this tag.';

      // Conversation history ko Gemini format mein convert karo
      final contents = <Map<String, dynamic>>[];

      // Pehle message mein system prompt + user ka sawal mila do
      // (har model ke saath compatible)
      bool firstUserDone = false;

      for (final msg in conversationHistory) {
        final isUser = msg['role'] != 'assistant';
        var text = msg['content'] ?? '';
        if (isUser && !firstUserDone) {
          text = '$systemPrompt\n\nUser question: $text';
          firstUserDone = true;
        }
        contents.add({
          'role': isUser ? 'user' : 'model',
          'parts': [{'text': text}],
        });
      }

      // Naya user message add karo
      var newText = userMessage;
      if (!firstUserDone) {
        newText = '$systemPrompt\n\nUser question: $userMessage';
      }
      contents.add({
        'role': 'user',
        'parts': [{'text': newText}],
      });

      final response = await http.post(
        Uri.parse('$_geminiUrl?key=$_geminiApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': contents,
          'generationConfig': {
            'maxOutputTokens': 2048,
            'temperature': 0.8,
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        // Gemini ka jawab nikalo
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'];
        return text as String? ?? 'Sorry, I could not get a response.';
      } else if (response.statusCode == 429) {
        return 'Too many requests right now. Please wait a moment and try again.';
      } else if (response.statusCode == 400 || response.statusCode == 403) {
        return 'AI key problem. Please check your API key is correct.';
      } else {
        // Asli error detail dikhao
        try {
          final err = jsonDecode(response.body);
          final msg = err['error']?['message'] ?? 'Unknown error';
          return 'AI error: $msg';
        } catch (_) {
          return 'AI error (${response.statusCode}). Please try again.';
        }
      }
    } catch (e) {
      return 'AI assistant is temporarily unavailable. Check your internet connection.';
    }
  }
}

// ─── BIOMETRIC SERVICE ─────────────────────────────────────────────────────
// ⚙️ SWITCH: useRealBiometric = false → DEMO mode (har baar success)
//            useRealBiometric = true  → REAL fingerprint (local_auth package)
// Real mode ke liye: pubspec mein local_auth ho, aur MainActivity
// FlutterFragmentActivity ho. Abhi DEMO mode chalta hai.

class BiometricService {
  static const bool useRealBiometric = false;

  Future<bool> authenticate() async {
    if (!useRealBiometric) {
      // DEMO: 1.5 second "scan" phir success
      await Future.delayed(const Duration(milliseconds: 1500));
      return true;
    }
    // REAL: local_auth use karo (jab switch true ho to yeh uncomment karna)
    // final auth = LocalAuthentication();
    // final ok = await auth.canCheckBiometrics;
    // if (!ok) return false;
    // return auth.authenticate(
    //   localizedReason: 'Verify your identity to register as helper',
    //   options: const AuthenticationOptions(biometricOnly: true),
    // );
    return false;
  }
}

// ─── SEED SERVICE (Demo/fake data ke liye) ─────────────────────────────────
// Home screen par "FindMyHelper" title ko LONG-PRESS karne se chalta hai.
// 6 fake helpers (ratings ke saath) Firestore mein daal deta hai.

class SeedService {
  final _db = FirebaseFirestore.instance;

  // Har category ke skills
  static const Map<String, List<String>> _categorySkills = {
    'Plumber': ['Pipe Fitting', 'Leak Repair', 'Drainage', 'Bathroom Fitting'],
    'Electrician': ['House Wiring', 'AC Installation', 'UPS Repair', 'Solar'],
    'Carpenter': ['Furniture Repair', 'Door Fitting', 'Wardrobe', 'Wood Polish'],
    'Painter': ['Wall Painting', 'Distemper', 'Texture', 'Wood Painting'],
    'Cleaner': ['Home Cleaning', 'Sofa Cleaning', 'Kitchen Deep Clean', 'Windows'],
    'Cook': ['Pakistani Cuisine', 'BBQ', 'Dawat Cooking', 'Daily Meals'],
    'Gardener': ['Lawn Care', 'Tree Trimming', 'Planting', 'Landscaping'],
    'Mechanic': ['Engine Repair', 'Diagnostics', 'Tyre Change', 'Oil Change'],
    'AC Repair': ['AC Service', 'Gas Refill', 'Installation', 'Maintenance'],
    'Handyman': ['General Repair', 'Assembly', 'Mounting', 'Fixing'],
    'Mason': ['Brick Work', 'Plaster', 'Tiling', 'Concrete'],
    'Locksmith': ['Lock Repair', 'Key Making', 'Digital Locks', 'Safe Opening'],
    'Pest Control': ['Termite', 'Cockroach', 'Rodent', 'Fumigation'],
    'Mover': ['House Shifting', 'Office Moving', 'Packing', 'Loading'],
  };

  // Realistic Pakistani names
  static const List<String> _firstNames = [
    'Ali', 'Ahmad', 'Usman', 'Bilal', 'Hamza', 'Hassan', 'Hussain',
    'Kamran', 'Waqar', 'Imran', 'Adnan', 'Faisal', 'Zeeshan', 'Naveed',
    'Rizwan', 'Shahid', 'Tariq', 'Asif', 'Nadeem', 'Kashif', 'Saqib',
    'Fatima', 'Ayesha', 'Zainab', 'Sana', 'Hina', 'Maria', 'Sadia',
  ];
  static const List<String> _lastNames = [
    'Khan', 'Ahmed', 'Ali', 'Malik', 'Butt', 'Sheikh', 'Raza',
    'Hussain', 'Iqbal', 'Javed', 'Aslam', 'Bhatti', 'Chaudhry', 'Qureshi',
  ];

  // Lahore ke alag areas (lat, lng) — helpers inpe bikhre honge
  static const List<List<double>> _lahoreAreas = [
    [31.5204, 74.3587], // Center
    [31.5497, 74.3436], // Model Town
    [31.4697, 74.2728], // Johar Town
    [31.5820, 74.3294], // Shadman
    [31.5010, 74.3441], // Gulberg
    [31.4504, 74.2950], // DHA
    [31.5925, 74.3095], // Iqbal Town
    [31.5380, 74.3850], // Cantt
    [31.4820, 74.3200], // Faisal Town
    [31.6100, 74.3600], // Shalimar
  ];

  /// Har category ke liye `perCategory` helpers add karta hai.
  Future<int> seedDemoHelpers({int perCategory = 8}) async {
    final categories = _categorySkills.keys.toList();
    int added = 0;
    int seed = 1000;

    for (final category in categories) {
      final skills = _categorySkills[category]!;
      for (int i = 0; i < perCategory; i++) {
        seed++;
        final fname = _firstNames[seed % _firstNames.length];
        final lname = _lastNames[(seed ~/ 3) % _lastNames.length];
        final name = '$fname $lname';
        final phone = '+92 300 ${1000000 + seed}';

        // Check duplicate (phone se)
        final existing = await _db
            .collection('helpers')
            .where('phone', isEqualTo: phone)
            .limit(1)
            .get();
        if (existing.docs.isNotEmpty) continue;

        // Realistic values
        final rating = 3.8 + (seed % 13) / 10.0; // 3.8 - 5.0
        final totalReviews = 15 + (seed % 180);
        final completedJobs = totalReviews + (seed % 100);
        final rate = 300 + (seed % 8) * 50; // 300-700
        final area = _lahoreAreas[i % _lahoreAreas.length];
        // Thora random offset taake same jagah pe na hon
        final lat = area[0] + ((seed % 20) - 10) * 0.002;
        final lng = area[1] + ((seed % 15) - 7) * 0.002;
        final exp = 2 + (seed % 13); // 2-14 saal

        // Rating breakdown
        final five = (totalReviews * 0.6).round();
        final four = (totalReviews * 0.25).round();
        final three = (totalReviews * 0.1).round();
        final two = (totalReviews * 0.03).round();
        final one = totalReviews - five - four - three - two;

        await _db.collection('helpers').add({
          'name': name,
          'phone': phone,
          'category': category,
          'skills': skills,
          'bio': '$exp years of experience in $category work. '
              'Reliable, professional and available for quick service.',
          'rating': double.parse(rating.toStringAsFixed(1)),
          'totalReviews': totalReviews,
          'completedJobs': completedJobs,
          'ratePerHour': rate.toDouble(),
          'status': 'available',
          'isVerified': true,
          'certPhotos': [],
          'cnic': '35201${1000000 + seed}',
          'biometricVerified': true,
          'experienceYears': exp,
          'address': 'Lahore',
          'ratingBreakdown': {
            '1': one < 0 ? 0 : one, '2': two, '3': three,
            '4': four, '5': five,
          },
          'location': GeoPoint(lat, lng),
        });
        added++;
      }
    }
    return added;
  }

  /// Saare demo helpers delete karo (agar dobara fresh chahiye)
  Future<int> clearDemoHelpers() async {
    final snap = await _db
        .collection('helpers')
        .where('cnic', isGreaterThanOrEqualTo: '352011')
        .get();
    int deleted = 0;
    for (final doc in snap.docs) {
      await doc.reference.delete();
      deleted++;
    }
    return deleted;
  }

  // Demo users ke naam (jobs/chats mein dikhenge)
  static const List<String> _demoUserNames = [
    'Ahmed Raza', 'Sana Malik', 'Bilal Khan', 'Ayesha Noor',
    'Usman Ali', 'Fatima Sheikh', 'Kamran Butt', 'Hina Iqbal',
    'Zeeshan Ahmed', 'Maria Javed', 'Faisal Qureshi', 'Nadia Aslam',
    'Tariq Mahmood', 'Saba Chaudhry', 'Imran Bhatti',
  ];

  static const List<String> _demoProblems = [
    'Kitchen ka pipe leak ho raha hai, urgent chahiye',
    'Main switchboard mein spark aa raha hai',
    'Bedroom ki light theek karwani hai',
    'Bathroom ki tiles lag wani hain',
    'Ghar ki safai chahiye is weekend',
    'AC service karwana hai, cooling kam hai',
    'Almari ka darwaza toot gaya hai',
    'Deewar par paint karwana hai',
    'Lawn ki cutting aur cleaning chahiye',
    'Door lock kharab hai, badalna hai',
  ];

  /// Helper ke dashboard ke liye demo job requests banao.
  /// `helperId` = jis helper ko yeh requests milengi (usually current helper).
  Future<int> seedDemoJobsForHelper({
    required String helperId,
    required String helperName,
    required String helperCategory,
    int count = 12,
  }) async {
    int added = 0;
    final now = DateTime.now();
    for (int i = 0; i < count; i++) {
      final userName = _demoUserNames[i % _demoUserNames.length];
      final problem = _demoProblems[i % _demoProblems.length];
      // Kuch pending, kuch accepted, kuch completed
      final statuses = ['pending', 'pending', 'pending', 'accepted',
          'inProgress', 'completed'];
      final status = statuses[i % statuses.length];
      final area = _lahoreAreas[i % _lahoreAreas.length];

      await _db.collection('bookings').add({
        'userId': 'demo_user_$i',
        'userName': userName,
        'helperId': helperId,
        'helperName': helperName,
        'helperCategory': helperCategory,
        'description': problem,
        'scheduledAt': now.add(Duration(days: i % 5)),
        'status': status,
        'address': 'Lahore',
        'userLocation': GeoPoint(area[0], area[1]),
        'createdAt': now.subtract(Duration(hours: i * 3)),
        'hasReview': false,
        'isDemo': true,
      });
      added++;
    }
    return added;
  }

  /// Demo chats banao (helper ke saath user ki chat).
  Future<int> seedDemoChatsForHelper({
    required String helperId,
    required String helperName,
    int count = 6,
  }) async {
    int added = 0;
    final now = DateTime.now();
    for (int i = 0; i < count; i++) {
      final userName = _demoUserNames[i % _demoUserNames.length];
      final userId = 'demo_user_$i';
      final chatRef = _db.collection('chats').doc();

      await chatRef.set({
        'participants': [helperId, userId],
        'userId': userId,
        'userName': userName,
        'helperId': helperId,
        'helperName': helperName,
        'lastMessage': _demoProblems[i % _demoProblems.length],
        'lastMessageAt': now.subtract(Duration(hours: i * 2)),
        'unreadCount': i % 3,
        'isDemo': true,
      });

      // Kuch messages
      await chatRef.collection('messages').add({
        'senderId': userId,
        'senderName': userName,
        'text': _demoProblems[i % _demoProblems.length],
        'sentAt': now.subtract(Duration(hours: i * 2, minutes: 5)),
      });
      await chatRef.collection('messages').add({
        'senderId': helperId,
        'senderName': helperName,
        'text': 'Ji bilkul, main aa sakta hoon. Kab chahiye?',
        'sentAt': now.subtract(Duration(hours: i * 2, minutes: 3)),
      });
      added++;
    }
    return added;
  }

  /// Saara demo data (jobs + chats) clear karo
  Future<int> clearDemoJobsAndChats() async {
    int deleted = 0;
    final jobs = await _db.collection('bookings')
        .where('isDemo', isEqualTo: true).get();
    for (final d in jobs.docs) { await d.reference.delete(); deleted++; }
    final chats = await _db.collection('chats')
        .where('isDemo', isEqualTo: true).get();
    for (final d in chats.docs) { await d.reference.delete(); deleted++; }
    return deleted;
  }
}
