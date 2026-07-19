// ─── user_model.dart ──────────────────────────────────────────────────────

import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { user, helper, admin }

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String? photoUrl;
  final UserRole role;
  final String? address;
  final GeoPoint? location;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.photoUrl,
    required this.role,
    this.address,
    this.location,
    required this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid:       doc.id,
      name:      d['name'] ?? '',
      email:     d['email'] ?? '',
      phone:     d['phone'] ?? '',
      photoUrl:  d['photoUrl'],
      role:      d['role'] == 'helper'
          ? UserRole.helper
          : d['role'] == 'admin'
              ? UserRole.admin
              : UserRole.user,
      address:   d['address'],
      location:  d['location'] as GeoPoint?,
      createdAt: (d['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name':      name,
    'email':     email,
    'phone':     phone,
    'photoUrl':  photoUrl,
    'role':      role.name,
    'address':   address,
    'location':  location,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

// ─── helper_model.dart ────────────────────────────────────────────────────

enum HelperStatus { available, unavailable, busy }

class HelperModel {
  final String uid;
  final String name;
  final String phone;
  final String? photoUrl;
  final String category;
  final List<String> skills;
  final String bio;
  final double rating;
  final int totalReviews;
  final int completedJobs;
  final double ratePerHour;
  final HelperStatus status;
  final GeoPoint? location;
  final double? distanceKm;
  final bool isVerified;
  final List<String> certPhotos;
  final String? cnic;                 // CNIC number
  final String? cnicPhoto;            // base64 image
  final String? characterCertificate; // base64 image
  final bool biometricVerified;

  HelperModel({
    required this.uid,
    required this.name,
    required this.phone,
    this.photoUrl,
    required this.category,
    required this.skills,
    required this.bio,
    required this.rating,
    required this.totalReviews,
    required this.completedJobs,
    required this.ratePerHour,
    required this.status,
    this.location,
    this.distanceKm,
    required this.isVerified,
    this.certPhotos = const [],
    this.cnic,
    this.cnicPhoto,
    this.characterCertificate,
    this.biometricVerified = false,
  });

  factory HelperModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return HelperModel(
      uid:           doc.id,
      name:          d['name'] ?? '',
      phone:         d['phone'] ?? '',
      photoUrl:      d['photoUrl'],
      category:      d['category'] ?? '',
      skills:        List<String>.from(d['skills'] ?? []),
      bio:           d['bio'] ?? '',
      rating:        (d['rating'] ?? 0.0).toDouble(),
      totalReviews:  d['totalReviews'] ?? 0,
      completedJobs: d['completedJobs'] ?? 0,
      ratePerHour:   (d['ratePerHour'] ?? 0.0).toDouble(),
      status:        HelperStatus.values.firstWhere(
        (s) => s.name == d['status'], orElse: () => HelperStatus.unavailable),
      location:      d['location'] as GeoPoint?,
      isVerified:    d['isVerified'] ?? false,
      certPhotos:    List<String>.from(d['certPhotos'] ?? []),
      cnic:          d['cnic'],
      cnicPhoto:     d['cnicPhoto'],
      characterCertificate: d['characterCertificate'],
      biometricVerified: d['biometricVerified'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'name':          name,
    'phone':         phone,
    'photoUrl':      photoUrl,
    'category':      category,
    'skills':        skills,
    'bio':           bio,
    'rating':        rating,
    'totalReviews':  totalReviews,
    'completedJobs': completedJobs,
    'ratePerHour':   ratePerHour,
    'status':        status.name,
    'location':      location,
    'isVerified':    isVerified,
    'certPhotos':    certPhotos,
    'cnic':          cnic,
    'cnicPhoto':     cnicPhoto,
    'characterCertificate': characterCertificate,
    'biometricVerified': biometricVerified,
  };

  HelperModel copyWith({double? distanceKm}) => HelperModel(
        uid: uid, name: name, phone: phone, photoUrl: photoUrl,
        category: category, skills: skills, bio: bio, rating: rating,
        totalReviews: totalReviews, completedJobs: completedJobs,
        ratePerHour: ratePerHour, status: status, location: location,
        distanceKm: distanceKm ?? this.distanceKm,
        isVerified: isVerified, certPhotos: certPhotos,
        cnic: cnic, cnicPhoto: cnicPhoto,
        characterCertificate: characterCertificate,
        biometricVerified: biometricVerified,
      );
}

// ─── booking_model.dart ───────────────────────────────────────────────────
// Payment fields removed. A booking is either free or cash-based offline.

enum BookingStatus {
  pending, accepted, rejected, inProgress, completed, cancelled
}

class BookingModel {
  final String id;
  final String userId;
  final String userName;
  final String helperId;
  final String helperName;
  final String helperCategory;
  final String? helperPhotoUrl;
  final String description;
  final DateTime scheduledAt;
  final BookingStatus status;
  final String? address;
  final GeoPoint? userLocation;
  final DateTime createdAt;
  final String? cancelReason;
  final bool hasReview;          // tracks whether user already submitted a review

  BookingModel({
    required this.id,
    required this.userId,
    this.userName = '',
    required this.helperId,
    required this.helperName,
    required this.helperCategory,
    this.helperPhotoUrl,
    required this.description,
    required this.scheduledAt,
    required this.status,
    this.address,
    this.userLocation,
    required this.createdAt,
    this.cancelReason,
    this.hasReview = false,
  });

  factory BookingModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return BookingModel(
      id:              doc.id,
      userId:          d['userId'] ?? '',
      userName:        d['userName'] ?? '',
      helperId:        d['helperId'] ?? '',
      helperName:      d['helperName'] ?? '',
      helperCategory:  d['helperCategory'] ?? '',
      helperPhotoUrl:  d['helperPhotoUrl'],
      description:     d['description'] ?? '',
      scheduledAt:     (d['scheduledAt'] as Timestamp).toDate(),
      status:          BookingStatus.values.firstWhere(
        (s) => s.name == d['status'], orElse: () => BookingStatus.pending),
      address:         d['address'],
      userLocation:    d['userLocation'] as GeoPoint?,
      createdAt:       (d['createdAt'] as Timestamp).toDate(),
      cancelReason:    d['cancelReason'],
      hasReview:       d['hasReview'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId':         userId,
    'userName':       userName,
    'helperId':       helperId,
    'helperName':     helperName,
    'helperCategory': helperCategory,
    'helperPhotoUrl': helperPhotoUrl,
    'description':    description,
    'scheduledAt':    Timestamp.fromDate(scheduledAt),
    'status':         status.name,
    'address':        address,
    'userLocation':   userLocation,
    'createdAt':      Timestamp.fromDate(createdAt),
    'cancelReason':   cancelReason,
    'hasReview':      hasReview,
  };
}

// ─── review_model.dart ────────────────────────────────────────────────────

class ReviewModel {
  final String id;
  final String bookingId;
  final String userId;
  final String userName;
  final String? userPhoto;
  final String helperId;
  final double rating;           // 1.0 – 5.0
  final String comment;
  final List<String> tags;       // e.g. ['Punctual', 'Skilled', 'Polite']
  final DateTime createdAt;

  ReviewModel({
    required this.id,
    required this.bookingId,
    required this.userId,
    required this.userName,
    this.userPhoto,
    required this.helperId,
    required this.rating,
    required this.comment,
    this.tags = const [],
    required this.createdAt,
  });

  factory ReviewModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ReviewModel(
      id:         doc.id,
      bookingId:  d['bookingId'] ?? '',
      userId:     d['userId'] ?? '',
      userName:   d['userName'] ?? '',
      userPhoto:  d['userPhoto'],
      helperId:   d['helperId'] ?? '',
      rating:     (d['rating'] ?? 0.0).toDouble(),
      comment:    d['comment'] ?? '',
      tags:       List<String>.from(d['tags'] ?? []),
      createdAt:  (d['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'bookingId':  bookingId,
    'userId':     userId,
    'userName':   userName,
    'userPhoto':  userPhoto,
    'helperId':   helperId,
    'rating':     rating,
    'comment':    comment,
    'tags':       tags,
    'createdAt':  Timestamp.fromDate(createdAt),
  };
}

// ─── message_model.dart ───────────────────────────────────────────────────

enum MessageType { text, image, location }

class MessageModel {
  final String id;
  final String chatId;
  final String senderId;
  final String content;
  final MessageType type;
  final DateTime sentAt;
  final bool isRead;

  MessageModel({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.sentAt,
    required this.isRead,
  });

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return MessageModel(
      id:       doc.id,
      chatId:   d['chatId'] ?? '',
      senderId: d['senderId'] ?? '',
      content:  d['content'] ?? '',
      type:     MessageType.values.firstWhere(
        (t) => t.name == d['type'], orElse: () => MessageType.text),
      sentAt:   (d['sentAt'] as Timestamp).toDate(),
      isRead:   d['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'chatId':   chatId,
    'senderId': senderId,
    'content':  content,
    'type':     type.name,
    'sentAt':   Timestamp.fromDate(sentAt),
    'isRead':   isRead,
  };
}
