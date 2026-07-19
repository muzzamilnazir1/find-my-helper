# 🔍 Find My Helper

**A mobile application that connects users with nearby skilled service providers.**

Built as a Final Year Project (FYP) using Flutter and Firebase.

---

## 📱 About

Find My Helper is a location-based mobile app that helps users find and hire nearby helpers and workers such as plumbers, electricians, cooks, carpenters, gardeners, and more. The app features separate portals for Users, Helpers, and Admins — all linked through a real-time Firebase backend.

---

## ✨ Key Features

### User Portal
- **AI-Powered Assistant** — Describe your problem, get instant guidance + nearby helper suggestions (Google Gemini API)
- **Location-Based Search** — Find nearby helpers sorted by distance, category, and rating
- **Real-Time Chat** — Direct messaging between users and helpers
- **Live Tracking** — Track helper's location on OpenStreetMap in real time
- **Booking System** — Book, track, complete, cancel, and review services
- **Rating & Reviews** — Rate helpers and read reviews from other customers
- **Complaint System** — Submit and track complaints with ticket numbers

### Helper Portal
- **Dashboard** — View stats, incoming requests, and manage availability
- **Job Management** — Accept/decline requests with 2 tabs (New Requests + Ongoing)
- **CNIC & Biometric Verification** — Secure identity verification with fingerprint animation
- **Profile Management** — Set category, skills, bio, work location (GPS or manual)
- **Customer Location** — View customer location on map + Open in Google Maps

### Admin Portal
- **Dashboard** — Live stats (users, helpers, bookings, complaints)
- **Manage Users** — View details, search, call, delete
- **Manage Helpers** — View details, verify, search, call, delete
- **Complaints Management** — Respond to complaints, resolve with Pending/Resolved tabs
- **All Bookings** — View all platform bookings with user and helper details

### Security Features
- Password strength validation (letter + number required)
- Firebase auto-lockout after multiple failed attempts
- Email verification link on signup
- Password reset via email
- Biometric fingerprint verification for helpers

---

## 🛠️ Technologies & Tools

| Category | Technology |
|----------|-----------|
| **Frontend** | Flutter (Dart) |
| **Backend** | Firebase (Cloud Firestore) |
| **Authentication** | Firebase Auth, Google Sign-In |
| **AI** | Google Gemini API |
| **Maps** | OpenStreetMap (flutter_map) |
| **Location** | Geolocator, Geocoding |
| **State Management** | Flutter Riverpod |
| **Routing** | GoRouter |
| **IDE** | Android Studio / VS Code |
| **Version Control** | Git & GitHub |

---

## 📦 Key Packages

```
flutter_map, latlong2, geolocator, geocoding,
cloud_firestore, firebase_auth, google_sign_in,
flutter_riverpod, go_router, url_launcher,
shared_preferences, timeago, flutter_rating_bar
```

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (3.x+)
- Android Studio or VS Code
- Firebase project setup
- Google Gemini API key

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/YOUR_USERNAME/find-my-helper.git
   cd find-my-helper
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Add your `google-services.json` in `android/app/`
   - Update Firebase configuration in the project

4. **Run the app**
   ```bash
   flutter run
   ```

5. **Build APK**
   ```bash
   flutter build apk --release
   ```

---

## 📂 Project Structure

```
lib/
├── core/
│   ├── constants/       # App colors, constants
│   └── utils/           # Validators
├── models/              # Data models (User, Helper, Booking, Review)
├── providers/           # Riverpod providers
├── services/            # Firebase, AI, Location, Chat services
├── screens/
│   ├── admin/           # Admin portal screens
│   ├── auth/            # Login, Signup, Biometric
│   ├── chat/            # Chat list & room
│   ├── helper/          # Helper portal screens
│   ├── onboarding/      # Onboarding screens
│   ├── settings/        # Account settings
│   ├── splash/          # Splash screen
│   ├── support/         # Complaints
│   └── user/            # User portal screens
└── widgets/             # Reusable widgets
```

---

## 📸 Screenshots

| Onboarding | User Home | AI Assistant |
|:---:|:---:|:---:|
| Login | Helper Dashboard | Job Requests |
| Live Tracking | Chat | Admin Panel |

---

## 👥 Team

| Name             | Role      | Registration No. |
|------------------|-----------|-------------------|
| M.Muzzamil Nazir | Developer | F2022105115 |

**Supervisor:** Fahad Ali

**Department:** Information Security

**University:** UMT

---

## 📋 Service Categories

Plumber • Electrician • Carpenter • Painter • Cleaner • Cook • Gardener • Mechanic • AC Repair • Handyman • Mason • Locksmith • Pest Control • Mover

---

## 📄 License

This project is developed as a Final Year Project for academic purposes.

---

*Built with ❤️ using Flutter & Firebase*
