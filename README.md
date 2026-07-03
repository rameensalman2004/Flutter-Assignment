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
- **Live REST API integration with full CRUD** for a Courses feature (see Section 6)
- Clean separation between **UI**, **validation logic**, **business logic (controllers)**, and **API access (services)**
- **Enums** for gender selection, authentication state, and request state
- A **reusable, testable `Validators` class**

## 2. Screens

| Screen | File | Description |
|---|---|---|
| Registration | `lib/screens/registration_screen.dart` | First name, last name, email, gender dropdown, password + confirm password with live validation. Submit is disabled until the whole form is valid. |
| Login | `lib/screens/login_screen.dart` | Email + password (with eye-icon toggle), "Remember Me" checkbox, navigates to Dashboard on success. |
| Dashboard | `lib/screens/dashboard_screen.dart` | Shows user name + avatar placeholder, dynamic subject list, entry point into the Courses (API) feature, logout button. |
| Detail | `lib/screens/detail_screen.dart` | Subject name, banner placeholder, description, and class schedule. |
| Courses | `lib/screens/courses_screen.dart` | Fetches and lists courses from the API. Loading, empty, and error states. Edit / delete actions per item, pull-to-refresh, FAB to add. |
| Course Form | `lib/screens/course_form_screen.dart` | Single reusable form for both **Add** (POST) and **Edit** (PUT), pre-filled when editing. |

## 3. Architecture

```
lib/
├── main.dart                     # App entry point, Provider setup, session-based initial route
├── enums/
│   ├── gender.dart                # Gender enum (+ display label extension)
│   ├── auth_status.dart           # AuthStatus enum (auth state management)
│   └── request_status.dart        # RequestStatus enum (idle/loading/success/error for API calls)
├── utils/
│   └── validators.dart            # Reusable Validators class (email, password, empty-field, etc.)
├── models/
│   ├── user_model.dart            # UserModel (+ JSON serialization)
│   ├── subject_model.dart         # SubjectModel
│   └── course_model.dart          # CourseModel (+ JSON mapping to JSONPlaceholder /posts fields)
├── services/
│   └── course_api_service.dart    # ALL REST API calls (GET/POST/PUT/DELETE) to JSONPlaceholder
├── controllers/
│   ├── auth_controller.dart       # Business logic: register / login / logout / session persistence
│   ├── subject_controller.dart    # Provides the subject list to the Dashboard
│   └── course_controller.dart     # CRUD state management for courses (loading/success/error)
├── widgets/
│   ├── custom_text_field.dart     # Reusable validated text field
│   └── primary_button.dart        # Reusable button with loading/disabled states
└── screens/
    ├── registration_screen.dart
    ├── login_screen.dart
    ├── dashboard_screen.dart
    ├── detail_screen.dart
    ├── courses_screen.dart        # Course list (READ) + delete (with confirmation) + entry to add/edit
    └── course_form_screen.dart    # Shared Add/Edit form (CREATE + UPDATE)
```

**Design principles applied:**
- **Separation of concerns** — screens only build UI and call controller methods; controllers hold business/state logic; the service layer is the only place that talks HTTP.
- **State management** — `provider` (`ChangeNotifier`) is used for `AuthController`, `SubjectController`, and `CourseController`, injected via `MultiProvider` in `main.dart`.
- **Reusable components** — `CustomTextField` and `PrimaryButton` avoid duplicated UI code across screens.
- **Enums over magic strings** — `Gender`, `AuthStatus`, and `RequestStatus` model categorical/state data explicitly and type-safely.

## 4. Password Rules

Enforced by `Validators.validatePassword`:
- Minimum 6 characters
- At least 1 uppercase letter
- At least 1 special character
- Confirm password must match exactly

## 5. Session Persistence ("Remember Me")

`AuthController` stores registered users and, when "Remember Me" is checked at login, the user's email in `shared_preferences`. On app restart, `main.dart` calls `AuthController.tryRestoreSession()` before showing any screen — if a remembered session is found, the user is taken straight to the Dashboard; otherwise, they land on the Login screen.

> Note: This is a client-only demo (no backend server), so user records and sessions live in local device storage via `shared_preferences`. This satisfies the assignment's "basic level" persistence requirement.

## 6. REST API Integration (Course CRUD)

### API used
**[JSONPlaceholder](https://jsonplaceholder.typicode.com)** — a free fake REST API for testing/prototyping.

### Documentation followed
Official guide: **https://jsonplaceholder.typicode.com/guide**

Since JSONPlaceholder has no dedicated "courses" resource, the `/posts` endpoint is used as the backing resource, with fields mapped as:

| JSONPlaceholder field | Used as |
|---|---|
| `title` | Course title |
| `body` | Course description |
| `id` | Course ID |
| `userId` | Kept to satisfy the API's expected payload shape |

### Endpoints used

| Operation | HTTP Method | Endpoint | Used by |
|---|---|---|---|
| Read (list) | `GET` | `/posts?_limit=10` | `CourseApiService.fetchCourses()` |
| Create | `POST` | `/posts` | `CourseApiService.createCourse()` |
| Update | `PUT` | `/posts/:id` | `CourseApiService.updateCourse()` |
| Delete | `DELETE` | `/posts/:id` | `CourseApiService.deleteCourse()` |

### Architecture
- **`lib/services/course_api_service.dart`** is the *only* file that knows about URLs, HTTP verbs, status codes, or JSON encode/decode — it owns all API access, using the `http` package.
- **`lib/controllers/course_controller.dart`** is a `ChangeNotifier` that calls the service, exposes `courses`, `status` (`RequestStatus.idle/loading/success/error`), and `errorMessage`, and contains all CRUD business logic. Screens never call the service directly.
- **`lib/screens/courses_screen.dart`** and **`lib/screens/course_form_screen.dart`** are UI-only: they read controller state and call controller methods (`fetchCourses`, `addCourse`, `updateCourse`, `deleteCourse`).

### State handling
`courses_screen.dart` renders different UI per `RequestStatus`:
- **loading** → centered spinner
- **error** → error message + Retry button
- **success (empty)** → "No courses yet" prompt
- **success (data)** → list with pull-to-refresh, edit and delete actions

Deleting a course shows a confirmation `AlertDialog` before calling the API.

### Important note on JSONPlaceholder's behavior
JSONPlaceholder is a **fake** API: it validates and echoes back requests but does **not** actually persist changes on its server. In practice this means:
- `POST /posts` always returns a fixed `id: 101`, no matter how many times you call it.
- Items you create are **never** returned by a later `GET /posts`.
- `PUT`/`DELETE` respond with success (`200`) but don't really change server-side data.

To make Create/Update/Delete behave correctly **within an app session** despite this, `CourseController` treats each successful API response as confirmation the request is valid, then updates its own local `courses` list accordingly (assigning newly created courses a locally-unique ID). This still exercises real HTTP requests against JSONPlaceholder for every operation — it just doesn't rely on the fake backend to be the source of truth afterward, since it isn't.

## 7. Getting Started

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
- `http` — REST API calls to JSONPlaceholder
- `flutter_lints` — static analysis / code quality

## 8. Screenshots

> Add your screenshots to the `screenshots/` folder and reference them below.

| Registration | Login | Dashboard | Detail |
|---|---|---|---|
| ![Registration](screenshots/registration.png) | ![Login](screenshots/login.png) | ![Dashboard](screenshots/dashboard.png) | ![Detail](screenshots/detail.png) |

| Courses (List) | Add/Edit Course |
|---|---|
| ![Courses](screenshots/courses.png) | ![Course Form](screenshots/course_form.png) |

## 9. Branching / Submission Notes

This CRUD/API extension was developed on the branch **`feature/course-api-integration`**, created off the branch containing the original authentication/navigation app. To push it to your existing GitHub repo:

```bash
git checkout -b feature/course-api-integration
git add .
git commit -m "Integrate JSONPlaceholder REST API with full course CRUD"
git push -u origin feature/course-api-integration
```

## 10. Notes for Reviewers

- All form fields validate in real time (`AutovalidateMode.onUserInteraction`) and the Registration screen's submit button is programmatically disabled until every field passes validation.
- Passwords are stored in local `shared_preferences` in plain text purely for this offline classroom demo — in a production app this would be handled by a secure backend/auth provider with hashed credentials, never stored client-side as-is.
- See Section 6 for a detailed explanation of the REST API integration, endpoints used, and how the app handles JSONPlaceholder's "fake" (non-persisting) backend behavior.
