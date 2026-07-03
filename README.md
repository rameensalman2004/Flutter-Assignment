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
- **Offline-first course data**: local caching via Hive, cache-fallback when the network is unavailable, and **optimistic UI updates** with automatic rollback (see Section 7)
- A **repository pattern** cleanly separating state management, network access, and local storage (see Section 7)
- Clean separation between **UI**, **validation logic**, **business logic (controllers)**, **API access (services)**, and **data-source arbitration (repository)**
- **Enums** for gender selection, authentication state, and request state
- A **reusable, testable `Validators` class**

## 2. Screens

| Screen | File | Description |
|---|---|---|
| Registration | `lib/screens/registration_screen.dart` | First name, last name, email, gender dropdown, password + confirm password with live validation. Submit is disabled until the whole form is valid. |
| Login | `lib/screens/login_screen.dart` | Email + password (with eye-icon toggle), "Remember Me" checkbox, navigates to Dashboard on success. |
| Dashboard | `lib/screens/dashboard_screen.dart` | Shows user name + avatar placeholder, dynamic subject list, entry point into the Courses (API) feature, logout button. |
| Detail | `lib/screens/detail_screen.dart` | Subject name, banner placeholder, description, and class schedule. |
| Courses | `lib/screens/courses_screen.dart` | Fetches and lists courses (network-first, cache-fallback). Search/filter bar, offline banner with last-synced time, skeleton loading state, error state with retry, empty state, pull-to-refresh, edit/delete (with confirmation and optimistic UI) per item, FAB to add. |
| Course Form | `lib/screens/course_form_screen.dart` | Single reusable form for both **Add** (POST) and **Edit** (PUT), pre-filled when editing. |

## 3. Architecture

```
lib/
├── main.dart                     # App entry point: Hive.initFlutter(), Provider setup, session-based initial route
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
│   ├── course_api_service.dart        # ALL REST API calls (GET/POST/PUT/DELETE) to JSONPlaceholder — HTTP only
│   └── course_local_datasource.dart   # ALL local storage (Hive) — the only class that knows about the cache
├── repositories/
│   └── course_repository.dart     # Decides API vs. local cache; the only bridge between state mgmt and data sources
├── controllers/
│   ├── auth_controller.dart       # Business logic: register / login / logout / session persistence
│   ├── subject_controller.dart    # Provides the subject list to the Dashboard
│   └── course_controller.dart     # State mgmt (Provider/ChangeNotifier): loading/success/error, search, optimistic CRUD
├── widgets/
│   ├── custom_text_field.dart     # Reusable validated text field
│   └── primary_button.dart        # Reusable button with loading/disabled states
└── screens/
    ├── registration_screen.dart
    ├── login_screen.dart
    ├── dashboard_screen.dart
    ├── detail_screen.dart
    ├── courses_screen.dart        # Course list, search, offline banner, skeleton loading, edit/delete
    └── course_form_screen.dart    # Shared Add/Edit form (CREATE + UPDATE)
```

**Data flow (repository pattern):**

```
UI (screens)
   │  reads state / calls methods
   ▼
CourseController (Provider / ChangeNotifier)  ── state management, optimistic updates
   │  calls
   ▼
CourseRepository                              ── decides: network or cache?
   │                       │
   ▼                       ▼
CourseApiService      CourseLocalDataSource   ── HTTP only          ── Hive only
(JSONPlaceholder)     (on-device cache)
```

**Design principles applied:**
- **Separation of concerns** — screens only build UI and call controller methods; controllers hold state/business logic; the repository is the only place that decides "network or cache"; the service and local-data-source layers each know about exactly one thing (HTTP, or Hive) and nothing else.
- **Repository pattern** — `CourseRepository` sits between `CourseController` and the two data sources (`CourseApiService`, `CourseLocalDataSource`), so the controller never has to know whether data came from the network or the cache.
- **State management** — `provider` (`ChangeNotifier`) is used for `AuthController`, `SubjectController`, and `CourseController`, injected via `MultiProvider` in `main.dart`. Local `setState` is only used for ephemeral, view-only UI state (e.g. obscuring a password field, a submit-button spinner flag) — never for actual course/user data, which always flows through a controller.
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
- **`lib/repositories/course_repository.dart`** sits between the controller and this service (and the local Hive cache) — see Section 7 for the full repository-pattern breakdown introduced in this extension.
- **`lib/controllers/course_controller.dart`** is a `ChangeNotifier` that calls the repository (never the service directly), exposes `courses`, `status` (`RequestStatus.idle/loading/success/error`), `errorMessage`, `isOffline`, and `lastSyncedAt`, and contains all CRUD business logic including optimistic updates.
- **`lib/screens/courses_screen.dart`** and **`lib/screens/course_form_screen.dart`** are UI-only: they read controller state and call controller methods (`fetchCourses`, `addCourse`, `updateCourse`, `deleteCourse`, `search`).

### State handling
`courses_screen.dart` renders different UI per `RequestStatus`:
- **loading** → skeleton placeholder cards
- **error** → error message + Retry button (only reached if there's no cached fallback — see Section 7)
- **success (empty)** → "No courses yet" or "No courses match your search" prompt
- **success (data)** → list with pull-to-refresh, search filtering, optimistic edit/delete actions, and an offline banner when applicable

Deleting a course shows a confirmation `AlertDialog` before calling the API.

### Important note on JSONPlaceholder's behavior
JSONPlaceholder is a **fake** API: it validates and echoes back requests but does **not** actually persist changes on its server. In practice this means:
- `POST /posts` always returns a fixed `id: 101`, no matter how many times you call it.
- Items you create are **never** returned by a later `GET /posts`.
- `PUT`/`DELETE` respond with success (`200`) but don't really change server-side data.

To make Create/Update/Delete behave correctly **within an app session** despite this, `CourseController` treats each successful API response as confirmation the request is valid, then updates its own local `courses` list accordingly (assigning newly created courses a locally-unique ID). This still exercises real HTTP requests against JSONPlaceholder for every operation — it just doesn't rely on the fake backend to be the source of truth afterward, since it isn't.

## 7. Offline Support, Repository Pattern & Optimistic UI

This section covers the second CRUD extension: **offline caching**, a **repository layer**, and **optimistic UI updates**.

### Tools and packages used

| Package | Purpose |
|---|---|
| [`hive`](https://pub.dev/packages/hive) | Lightweight, pure-Dart local key-value database used to cache course data on-device. No native SQL, no code generation required for this use case. |
| [`hive_flutter`](https://pub.dev/packages/hive_flutter) | Flutter glue for Hive — provides `Hive.initFlutter()`, which sets up the on-device storage directory automatically. |
| `provider` | Continued/upgraded state management (see below) — already used elsewhere in the app, kept for consistency rather than mixing state-management approaches. |
| `http` | Unchanged — still the only package doing network I/O, confined to `CourseApiService`. |

### Why Hive (vs. Sqflite / SharedPreferences)
Course data is a simple list of small JSON-like records with no relational structure, so a key-value store is a natural fit — Hive was chosen over Sqflite (which would add SQL/schema overhead this data doesn't need) and over `SharedPreferences` (already used elsewhere for simple session flags; the assignment brief itself suggests it only "for simple cases" — a growing, structured list of records is a better fit for Hive). No `TypeAdapter`/`build_runner` code generation was needed: courses are cached as plain `Map<String, dynamic>` (`CourseModel.toJson()`), which Hive stores natively.

### Repository pattern
```
UI → CourseController (state) → CourseRepository → CourseApiService (HTTP)
                                                  → CourseLocalDataSource (Hive)
```
- **`CourseApiService`** (`lib/services/course_api_service.dart`) — HTTP only. Unchanged from the previous assignment.
- **`CourseLocalDataSource`** (`lib/services/course_local_datasource.dart`) — Hive only. Reads/writes the cached course list and a `last_synced_at` timestamp.
- **`CourseRepository`** (`lib/repositories/course_repository.dart`) — the *only* class that decides whether to serve network or cached data. Neither the controller nor the UI make that call.

### Offline strategy: "network-first, cache-on-failure"
`CourseRepository.getCourses()`:
1. Always attempts the live API call first (so online users get the freshest data).
2. On success, the result is written to the Hive cache (this is what keeps the cache **"synchronized when internet is available"**) and returned with `isFromCache: false`.
3. On *any* failure (no connectivity, timeout, server error — the API call now has a 10s timeout so a genuinely offline device fails fast instead of hanging), it falls back to whatever was last cached, returned with `isFromCache: true`.
4. If the call fails **and** nothing has ever been cached (e.g. very first launch with no connectivity), the original error is rethrown so the UI can show a proper error state.

`CourseController` surfaces `isOffline` and `lastSyncedAt` from this result, and `courses_screen.dart` shows an amber "Showing cached data (last synced Xm ago)" banner whenever `isOffline` is true.

> **Scope note:** offline support in this implementation covers **reads** (the course list can always be viewed from cache when offline). Create/Update/Delete still require reaching the JSONPlaceholder API, since there is no real backend to queue writes against — optimistic UI (below) still makes those actions feel instant, with automatic rollback if the request can't complete (including because the device is offline).

### State management upgrade
The app continues to use **Provider** (`ChangeNotifier`) as its state-management approach, chosen for consistency with the rest of the app rather than introducing a second competing approach (Riverpod/Bloc) alongside it. What changed in this extension:
- `CourseController` no longer talks to `CourseApiService` directly — it only talks to `CourseRepository`, which is itself swappable (the controller takes `CourseRepository? repository` in its constructor, enabling the fake-repository unit tests in `test/course_controller_test.dart`).
- Added `isOffline`, `lastSyncedAt`, and `searchQuery` to the exposed state.
- Loading/success/error/empty states are all still handled explicitly via `RequestStatus`; the empty state now distinguishes "no courses at all" from "no courses match your search".
- Local `setState` remains, intentionally, for transient UI-only concerns (a text field's obscure/visible toggle, a submit button's in-flight spinner) — these aren't "data" the rest of the app needs to know about, so lifting them into `ChangeNotifier` would add indirection without benefit. All actual course/user data flows through a controller.

### Optimistic UI updates
`CourseController.updateCourse()` and `CourseController.deleteCourse()`:
1. Mutate the in-memory `_courses` list **immediately** and call `notifyListeners()` — the UI reflects the change before any network round-trip completes.
2. Send the actual request via the repository.
3. **On success:** persist the new list to the Hive cache and keep the change.
4. **On failure:** roll back — `updateCourse` restores the previous course value; `deleteCourse` re-inserts the removed course at its original index — then surfaces `errorMessage` and calls `notifyListeners()` again so the UI snaps back and shows a "Failed to delete course — restored" style message.

This keeps the UI responsive (no spinner-then-wait for every edit/delete) while guaranteeing the on-screen state always converges to what the server actually accepted.

### UX improvements included
- **Pull-to-refresh** on the course list (`RefreshIndicator`, unchanged from the previous assignment, now also re-syncs the Hive cache).
- **Search/filter** — a search field above the list filters the currently loaded courses by title/description in-memory (`CourseController.search()`), with distinct empty-state copy for "no courses yet" vs. "no courses match your search".
- **Offline banner** with a human-readable "last synced Xm/h/d ago" label.
- **Skeleton loading state** — the initial fetch shows placeholder card outlines instead of a bare spinner.

## 8. Getting Started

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
- `hive` / `hive_flutter` — offline local cache for course data
- `flutter_lints` — static analysis / code quality

## 9. Screenshots

> Add your screenshots to the `screenshots/` folder and reference them below.

| Registration | Login | Dashboard | Detail |
|---|---|---|---|
| ![Registration](screenshots/registration.png) | ![Login](screenshots/login.png) | ![Dashboard](screenshots/dashboard.png) | ![Detail](screenshots/detail.png) |

| Courses (List) | Add/Edit Course |
|---|---|
| ![Courses](screenshots/courses.png) | ![Course Form](screenshots/course_form.png) |

| Offline Banner / Cached Data | Search / Filter |
|---|---|
| ![Offline](screenshots/courses_offline.png) | ![Search](screenshots/courses_search.png) |

## 10. Branching / Submission Notes

**Current branch:** **`feature/offline-cache-and-state-manangement`** — created off `feature/course-api-integration`, which was itself created off `main`. Branch history:

```
main  ──────────────────────────────────────────────────────────────
  └─ feature/course-api-integration  (JSONPlaceholder CRUD)
       └─ feature/offline-cache-and-state-manangement  (Hive cache, repository pattern, optimistic UI)
```

To push this branch to your existing GitHub repo:

```bash
git checkout -b feature/offline-cache-and-state-manangement
git add .
git commit -m "Add offline cache, repository pattern, and optimistic UI updates"
git push -u origin feature/offline-cache-and-state-manangement
```

## 11. Notes for Reviewers

- All form fields validate in real time (`AutovalidateMode.onUserInteraction`) and the Registration screen's submit button is programmatically disabled until every field passes validation.
- Passwords are stored in local `shared_preferences` in plain text purely for this offline classroom demo — in a production app this would be handled by a secure backend/auth provider with hashed credentials, never stored client-side as-is.
- See Section 6 for the REST API integration details (endpoints, JSONPlaceholder's fake-persistence caveat).
- See Section 7 for the offline caching, repository pattern, state management, and optimistic UI implementation.
- To manually test offline behavior: load the Courses screen once while online (so data gets cached), then disable the device/emulator's network connection and reopen or pull-to-refresh the Courses screen — the amber "Showing cached data" banner should appear with the previously fetched courses still visible.
