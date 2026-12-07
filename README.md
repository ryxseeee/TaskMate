# TaskMate — Cross-Platform Student Task & Deadline Management Application

TaskMate is a modern, cross-platform mobile application built with Flutter and Firebase, engineered specifically for college and university students to organize academic tasks, manage deadlines, attach lecture notes/rubrics, receive timely alerts, and track overall study progress—both online and offline.

---

## 📱 Features & Highlights

- **Branded Splash & Authentication**:
  - Email and password registration with input validation.
  - Show/hide password visibility toggle.
  - Password recovery reset emails.
  - User session persistence and auto-routing.

- **Dynamic Student Dashboard**:
  - Personalized student greeting & current academic date.
  - Visual completion progress circular gauge and linear indicator.
  - Real-time KPI summary cards: Total, Pending, Ongoing, Completed, and Overdue tasks.
  - Upcoming deadlines list with relative time spans ("Due tomorrow", "Overdue by 2d").
  - Recently added tasks feed.
  - One-tap quick task creation.

- **Complete Academic Task Management ("My Tasks")**:
  - Filter tasks by status: *All Tasks*, *Pending*, *Ongoing*, *Completed*, *Overdue*.
  - Sort by: *Due Date*, *Priority*, or *Recently Added*.
  - Real-time search by task title, course subject, or category.
  - Detailed task view with notes, attachments, and deadline metadata.
  - Quick status checkbox to mark tasks complete or return to ongoing.
  - Edit existing tasks and delete with safety confirmation.

- **Interactive Monthly Academic Calendar**:
  - Monthly calendar view powered by `table_calendar`.
  - Date event markers indicating days with pending or upcoming coursework.
  - Month navigation and date-selection drilldown.
  - One-tap task creation with selected calendar date pre-filled.

- **Local Deadline Reminders & Notifications**:
  - Schedule reminders: At deadline, 15m, 30m, 1h, 2h, 1 day, or 2 days prior.
  - Auto-reschedules when task due dates/times change.
  - Auto-cancels notification when tasks are completed or deleted.
  - System notification queue inspection and test alert trigger.

- **Cloud Storage Attachments**:
  - Upload images and documents (PDF, DOCX, TXT, images) up to 15MB.
  - Stored in Firebase Cloud Storage scoped under `users/{userId}/tasks/{taskId}/`.
  - Preview and open attachments locally.

- **Offline-First Synchronization**:
  - Cloud Firestore offline persistence enabled (`persistenceEnabled: true`).
  - Seamless local caching via `shared_preferences`.
  - In-app connectivity listener with non-intrusive offline status banner.
  - Automatic synchronization when network connectivity resumes.

- **Modern Student Design System**:
  - Light theme (Slate-50 background with Royal Blue `#2563EB` accent).
  - Dark theme (Deep Slate-900 background).
  - Rounded cards (16px radius), subtle shadows, distinct priority/status badges.

---

## 🛠️ Architecture & Project Structure

The project follows a clean, modular, and reactive Flutter architecture:

```
lib/
├── main.dart                     # App initialization, Firestore persistence, MultiProvider
├── firebase_options.dart         # FlutterFire configuration options
│
├── core/
│   ├── constants/
│   │   ├── app_colors.dart       # Modern color palette (light & dark)
│   │   └── app_constants.dart    # Categories, priorities, filters, reminder options
│   ├── theme/
│   │   └── app_theme.dart        # Material 3 Light & Dark ThemeData
│   ├── utils/
│   │   ├── date_utils.dart       # Overdue calculation engine, formatting
│   │   └── validators.dart       # Form validation logic
│   └── services/
│       └── local_storage.dart    # SharedPreferences offline cache
│
├── models/
│   ├── user_model.dart           # Student profile entity
│   ├── task_model.dart           # Academic task entity with dynamic overdue logic
│   └── attachment_model.dart     # Cloud storage attachment metadata
│
├── services/
│   ├── auth_service.dart         # Firebase Authentication & profile CRUD
│   ├── task_service.dart         # Firestore operations scoped to users/{uid}/tasks
│   ├── notification_service.dart # Local notifications & exact alarm scheduling
│   ├── storage_service.dart      # Firebase Cloud Storage upload/download
│   └── connectivity_service.dart # Real-time online/offline network monitor
│
├── providers/
│   ├── auth_provider.dart        # User session state
│   ├── task_provider.dart        # Real-time task collection, search, and KPI metrics
│   ├── theme_provider.dart       # Light/Dark mode state
│   └── connectivity_provider.dart# Network status state
│
├── screens/
│   ├── splash/splash_screen.dart
│   ├── auth/
│   │   ├── login_screen.dart
│   │   ├── register_screen.dart
│   │   └── forgot_password_screen.dart
│   ├── main_navigation_screen.dart # Persistent 5-tab IndexedStack
│   ├── dashboard/dashboard_screen.dart
│   ├── tasks/
│   │   ├── tasks_screen.dart
│   │   ├── task_detail_screen.dart
│   │   └── add_edit_task_screen.dart
│   ├── calendar/calendar_screen.dart
│   ├── notifications/notifications_screen.dart
│   └── profile/
│       ├── profile_screen.dart
│       └── edit_profile_screen.dart
│
└── widgets/
    ├── common/ (custom_button, custom_text_field, offline_banner, empty_state)
    ├── tasks/ (task_card, priority_badge, status_badge, category_badge)
    └── dashboard/ (stat_card, progress_indicator_card, upcoming_task_tile)
```

---

## 🔒 Security Rules

### 1. Cloud Firestore Rules (`firestore.rules`)
All documents are strictly scoped to the authenticated student UID:
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
      match /tasks/{taskId} {
        allow read, write: if request.auth != null && request.auth.uid == userId;
      }
    }
  }
}
```

### 2. Firebase Storage Rules (`storage.rules`)
Attachments are isolated to each student's personal directory and restricted to a 15MB limit:
```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /users/{userId}/tasks/{taskId}/{fileName} {
      allow read: if request.auth != null && request.auth.uid == userId;
      allow write: if request.auth != null 
                    && request.auth.uid == userId 
                    && request.resource.size < 15 * 1024 * 1024;
      allow delete: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

---

## 🚀 Getting Started & Firebase Setup

### Prerequisites
- Flutter SDK 3.13+ / 3.47+
- Dart SDK 3.13+
- Android Studio / VS Code with Flutter extension
- Firebase project created at [Firebase Console](https://console.firebase.google.com/)

### Step 1: Install Dependencies
```bash
flutter pub get
```

### Step 2: Configure Firebase
To connect the application to your own Firebase project:

1. Install the FlutterFire CLI:
   ```bash
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   ```

2. Run the configuration wizard in the project directory:
   ```bash
   flutterfire configure
   ```
   Select your Firebase project and enable **Android** and **iOS**. This automatically generates `lib/firebase_options.dart` and places `google-services.json` in `android/app/`.

3. Enable the following services in your Firebase Console:
   - **Authentication**: Enable Email/Password provider.
   - **Cloud Firestore**: Create database in production mode.
   - **Firebase Storage**: Create storage bucket.

4. Deploy the security rules:
   ```bash
   firebase deploy --only firestore:rules,storage
   ```

### Step 3: Run the Application
```bash
flutter run
```

---

## 🧪 Testing

Run automated unit and logic tests:
```bash
flutter test
```
All unit tests for overdue calculations, validation rules, date arithmetic, and status resolution pass with zero warnings.
