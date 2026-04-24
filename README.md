# CrisisLink

A real-time emergency response system built with Flutter and Firebase for hospitality venues. Guests can raise voice-based emergency alerts, which are analyzed by AI (Gemini) and dispatched to on-duty venue staff via push notifications.

## Getting Started

### Prerequisites

- Flutter SDK (3.x+)
- Firebase project with Firestore, Realtime Database, Cloud Functions, and FCM enabled
- Google Maps API key
- Gemini API key (for Cloud Functions)

### 🔒 Setting Up API Keys

This project uses **template files** to keep API keys out of version control. After cloning, follow these steps:

#### 1. Firebase Configuration (Flutter)

```bash
# Option A: Auto-generate (recommended)
flutterfire configure

# Option B: Manual setup
# Copy the template and fill in your Firebase credentials:
cp lib/firebase_options.dart.example lib/firebase_options.dart
```

#### 2. Google Services (Android)

```bash
# Download from Firebase Console > Project Settings > Your Android App
# Place the file at:
cp android/app/google-services.json.example android/app/google-services.json
# Then replace placeholder values with your actual config
```

#### 3. Google Maps API Key (Android)

Add your Maps API key to `android/local.properties`:

```properties
MAPS_API_KEY=your_google_maps_api_key_here
```

See `android/local.properties.example` for reference.

#### 4. Google Maps API Key (Web)

Edit `web/index.html` and replace `YOUR_MAPS_WEB_API_KEY` with your actual key:

```html
<meta name="google_maps_flutter_web_api_key" content="your_actual_key_here">
```

#### 5. Gemini API Key (Cloud Functions)

```bash
# Set the secret via Firebase CLI (already configured in code via defineSecret)
firebase functions:secrets:set GEMINI_API_KEY
```

### Running the App

```bash
flutter pub get
flutter run
```

### Deploying Cloud Functions

```bash
cd functions
npm install
firebase deploy --only functions
```

## Project Structure

```
lib/
├── core/           # Core utilities and shared code
├── guest/          # Guest-facing screens (alert reporting)
├── staff/          # Staff-facing screens (alert management, dashboard)
├── models/         # Data models (Staff, Alert, etc.)
├── services/       # Firebase services (Firestore, RTDB, FCM)
└── main.dart       # App entry point

functions/          # Firebase Cloud Functions (alert AI, notifications)
```

## Tech Stack

- **Frontend**: Flutter (Dart)
- **Backend**: Firebase (Firestore, Realtime Database, Cloud Functions)
- **AI**: Google Gemini 1.5 Flash (emergency analysis)
- **Maps**: Google Maps Flutter
- **Notifications**: Firebase Cloud Messaging (FCM)

## Learn More

- [Flutter Documentation](https://docs.flutter.dev/)
- [Firebase for Flutter](https://firebase.google.com/docs/flutter/setup)
- [FlutterFire CLI](https://firebase.flutter.dev/docs/cli/)
