# Student App — Flutter Multi-Screen Authentication App

**Student Name:** _[Your Full Name]_
**Student ID:** _[Your Student ID]_
**Course / Assignment:** Multi-Screen Flutter Application — User Authentication, Form Validation & Navigation

---

## 1. Project Overview

A complete multi-screen Flutter application demonstrating:

- User **registration** with real-time, secure password validation
- User **login** with a show/hide password toggle and "Remember Me" session persistence
- A **dashboard** showing user info and a dynamic list of subjects
- A **detail screen** with subject header, banner, description, and schedule
- Clean separation between **UI**, **validation logic**, and **business logic (controllers)**
- **Enums** for gender selection and authentication state
- A **reusable, testable `Validators` class**

## 2. Screens

| Screen | File | Description |
|---|---|---|
| Registration | `lib/screens/registration_screen.dart` | First name, last name, email, gender dropdown, password + confirm password with live validation. Submit is disabled until the whole form is valid. |
| Login | `lib/screens/login_screen.dart` | Email + password (with eye-icon toggle), "Remember Me" checkbox, navigates to Dashboard on success. |
| Dashboard | `lib/screens/dashboard_screen.dart` | Shows user name + avatar placeholder, dynamic subject list, logout button. |
| Detail | `lib/screens/detail_screen.dart` | Subject name, banner placeholder, description, and class schedule. |

## 3. Architecture

```
lib/
├── main.dart                     # App entry point, Provider setup, session-based initial route
├── enums/
│   ├── gender.dart                # Gender enum (+ display label extension)
│   └── auth_status.dart           # AuthStatus enum (auth state management)
├── utils/
│   └── validators.dart            # Reusable Validators class (email, password, empty-field, etc.)
├── models/
│   ├── user_model.dart            # UserModel (+ JSON serialization)
│   └── subject_model.dart         # SubjectModel
├── controllers/
│   ├── auth_controller.dart       # Business logic: register / login / logout / session persistence
│   └── subject_controller.dart    # Provides the subject list to the Dashboard
├── widgets/
│   ├── custom_text_field.dart     # Reusable validated text field
│   └── primary_button.dart        # Reusable button with loading/disabled states
└── screens/
    ├── registration_screen.dart
    ├── login_screen.dart
    ├── dashboard_screen.dart
    └── detail_screen.dart
```

**Design principles applied:**
- **Separation of concerns** — screens only build UI and call controller methods; all business/validation logic lives outside the widget tree.
- **State management** — `provider` (`ChangeNotifier`) is used for `AuthController` and `SubjectController`, injected via `MultiProvider` in `main.dart`.
- **Reusable components** — `CustomTextField` and `PrimaryButton` avoid duplicated UI code across screens.
- **Enums over magic strings** — `Gender` and `AuthStatus` model categorical data explicitly and type-safely.

## 4. Password Rules

Enforced by `Validators.validatePassword`:
- Minimum 6 characters
- At least 1 uppercase letter
- At least 1 special character
- Confirm password must match exactly

## 5. Session Persistence ("Remember Me")

`AuthController` stores registered users and, when "Remember Me" is checked at login, the user's email in `shared_preferences`. On app restart, `main.dart` calls `AuthController.tryRestoreSession()` before showing any screen — if a remembered session is found, the user is taken straight to the Dashboard; otherwise, they land on the Login screen.

> Note: This is a client-only demo (no backend server), so user records and sessions live in local device storage via `shared_preferences`. This satisfies the assignment's "basic level" persistence requirement.

## 6. Getting Started

### Prerequisites
- Flutter SDK (3.x or later) installed and on your PATH
- A configured emulator/simulator or physical device

### Run locally

```bash
# 1. Extract this project and move into it
cd student_app

# 2. Install dependencies
flutter pub get

# 3. Run the app
flutter run
```

### Run tests

```bash
flutter test
```

### Key dependencies (see `pubspec.yaml`)
- `provider` — state management / dependency injection for controllers
- `shared_preferences` — basic local session persistence
- `flutter_lints` — static analysis / code quality

## 7. Screenshots

> Add your screenshots to the `screenshots/` folder and reference them below.

| Registration | Login | Dashboard | Detail |
|---|---|---|---|
| ![Registration](screenshots/registration.png) | ![Login](screenshots/login.png) | ![Dashboard](screenshots/dashboard.png) | ![Detail](screenshots/detail.png) |

## 8. Notes for Reviewers

- All form fields validate in real time (`AutovalidateMode.onUserInteraction`) and the Registration screen's submit button is programmatically disabled until every field passes validation.
- Passwords are stored in local `shared_preferences` in plain text purely for this offline classroom demo — in a production app this would be handled by a secure backend/auth provider with hashed credentials, never stored client-side as-is.
