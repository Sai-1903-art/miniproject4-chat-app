# Real-Time Chat Application (Flutter Week 04 Minor Project)

A real-time 1-on-1 messaging application built with **Flutter**, **Firebase Authentication**, **Cloud Firestore**, and **Provider** for state management, featuring a clean Material 3 UI with Light and Dark mode support.

---

## Project Overview

This project demonstrates end-to-end real-time mobile and web chat architecture in Flutter:
- Users can register and sign in securely using Firebase Authentication (Email/Password).
- Registered user profiles are stored in Cloud Firestore (`users/{uid}`) and streamed in real time to the dashboard.
- Users can search for other members by name or email and start deterministic 1-on-1 conversations (`chats/{sortedUidA_sortedUidB}`).
- Messages are synchronized instantaneously via Firestore snapshot streams, automatically grouped by date, formatted with `intl`, and auto-scrolled to the latest entry.
- Global theme state (Light/Dark mode) and current user profile state are managed reactively with `Provider`.

---

## Features Implemented

- **Authentication Flow (`AuthGate`, `LoginScreen`, `RegisterScreen`)**
  - Reactive `StreamBuilder` on `FirebaseAuth.authStateChanges()` for automatic session routing.
  - Form validation for display name, email format, minimum 6-character password, and password confirmation.
  - Loading indicators during async requests and user-friendly `FirebaseAuthException` error banners.
- **Chat Dashboard (`ChatDashboardScreen`)**
  - Real-time **Recent Chats** section displaying the last message preview (`You:` prefix for outgoing messages) and relative timestamp.
  - Real-time **All Users** directory excluding the signed-in user.
  - Live search bar filtering both recent chats and registered users by display name or email.
  - AppBar quick actions for Light/Dark theme toggle, Profile navigation, and Logout confirmation.
- **Real-Time 1-on-1 Messaging (`ChatScreen`)**
  - Deterministic chat room IDs (`[uidA, uidB]..sort()..join('_')`).
  - Atomic Firestore `WriteBatch` writes to `chats/{chatId}/messages` and `chats/{chatId}` metadata (`lastMessage`, `lastMessageTime`, `participants`).
  - Distinct high-contrast `MessageBubble` styling for sender vs. receiver, date separators (`Today`, `Yesterday`, full date), and auto-scroll on new messages.
- **Profile Management (`ProfileScreen`)**
  - Displays user initials avatar, name, email, and join date.
  - Editable display name and bio saved to both Firebase Auth and Cloud Firestore.
  - Integrated Dark Mode switch and Sign Out action.
- **Material 3 Theme Support**
  - High-contrast Light and Dark color schemes controlled via `AppStateProvider`.

---

## Technologies Used

| Category | Technology / Package |
| --- | --- |
| Framework | Flutter (Material 3) |
| Language | Dart |
| State Management | `provider` (`ChangeNotifierProvider` / `MultiProvider`) |
| Backend / Auth | `firebase_core`, `firebase_auth` |
| Real-Time Database | `cloud_firestore` |
| Date Formatting | `intl` |

---

## Project Structure

```text
lib/
├── main.dart
├── firebase_options.dart
├── models/
│   ├── message_model.dart
│   └── user_model.dart
├── providers/
│   └── app_state_provider.dart
├── screens/
│   ├── auth_gate.dart
│   ├── chat_dashboard_screen.dart
│   ├── chat_screen.dart
│   ├── login_screen.dart
│   ├── profile_screen.dart
│   └── register_screen.dart
├── services/
│   ├── auth_service.dart
│   └── chat_service.dart
├── utils/
│   ├── formatters.dart
│   └── validators.dart
└── widgets/
    ├── message_bubble.dart
    └── user_tile.dart
```

---

## Firebase Setup Instructions (`miniproject4-chat-app`)

1. **Firebase Project**
   - This app is configured for the Firebase project **`miniproject4-chat-app`** (Web platform).
   - Open the [Firebase Console](https://console.firebase.google.com/) and select **`miniproject4-chat-app`**.
2. **Enable Email/Password Authentication**
   - Navigate to **Build → Authentication → Sign-in method**.
   - Enable the **Email/Password** provider.
3. **Create Cloud Firestore Database**
   - Navigate to **Build → Firestore Database → Create database**.
   - Start in **Test mode** during local development (or apply the security rules below).
4. **FlutterFire Configuration (`lib/firebase_options.dart`)**
   - `lib/firebase_options.dart` is generated via FlutterFire CLI (`flutterfire configure`) for **`miniproject4-chat-app`** on Web.
   - If you ever need to add Android/iOS/Desktop targets or regenerate options:
     ```bash
     dart pub global activate flutterfire_cli
     firebase login
     flutterfire configure --project=miniproject4-chat-app
     ```
5. **Recommended Firestore Security Rules**
   ```javascript
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{userId} {
         allow read: if request.auth != null;
         allow write: if request.auth != null && request.auth.uid == userId;
       }
       match /chats/{chatId} {
         allow read, write: if request.auth != null
           && request.auth.uid in resource.data.participants
           || (request.auth != null && request.auth.uid in request.resource.data.participants);

         match /messages/{messageId} {
           allow read, write: if request.auth != null;
         }
       }
     }
   }
   ```

---

## Installation Steps

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd <project-directory>
   ```
2. **Install dependencies**
   ```bash
   flutter pub get
   ```
3. **Verify Firebase Configuration**
   - Confirm `lib/firebase_options.dart` contains your `miniproject4-chat-app` configuration (do not overwrite if already generated via `flutterfire configure`).
4. **Verify static analysis and unit tests**
   ```bash
   flutter analyze
   flutter test
   ```
5. **Run the application (Web)**
   ```bash
   flutter run -d chrome
   ```

---

## Screenshots

| Login Screen | Register Screen | Chat Dashboard |
| :---: | :---: | :---: |
| ![Login Screen Placeholder](docs/screenshots/login_placeholder.png) | ![Register Screen Placeholder](docs/screenshots/register_placeholder.png) | ![Chat Dashboard Placeholder](docs/screenshots/dashboard_placeholder.png) |

| Real-Time Chat Screen | Profile Screen | Dark Mode |
| :---: | :---: | :---: |
| ![Chat Screen Placeholder](docs/screenshots/chat_placeholder.png) | ![Profile Screen Placeholder](docs/screenshots/profile_placeholder.png) | ![Dark Mode Placeholder](docs/screenshots/dark_mode_placeholder.png) |

> *Replace the placeholder image paths above with captured screenshots in `docs/screenshots/`.*
