# UTS Campus Safety Reporter

A Flutter app that lets University of Technology Sarawak (UTS) students report campus safety and facility problems and follow each report until it is resolved. Campus safety staff review the reports and update their status in a Web Admin panel. Both parts share one Supabase backend.

On the phone, the app is installed under the short name **UTS Safety**.

Group 21 project for CSS3344 Mobile Application Development. It is a university prototype, not an emergency service.

| | Link |
| --- | --- |
| Student App (web version) | https://uts-safety.vercel.app |
| Web Admin | https://uts-safety-admin.vercel.app |

## Screenshots

**Student App:** sign in, Home and My Reports

![Student App sign-in page, Home and My Reports](docs/images/student-app.png)

**Offline notice, Android notification and report progress**

![Offline notice, Android notification and report progress with a staff note](docs/images/student-app-updates.png)

**Web Admin**

![Web Admin Overview page](docs/images/web-admin.png)

## Features

**Student App**

- Register and sign in with email and password; the session is saved on the phone
- Home dashboard and report list built with BLoC
- Report form with camera, gallery and video upload, and input checks
- Location by GPS or by placing a pin on a campus map
- Saved reports and offline drafts, sent when the connection returns
- Live in-app list and Android notifications when a status changes
- Anonymous Campus Feed with comments
- Report progress with a note from staff
- Profile photo, display name, password change and Dark Mode

**Web Admin**

- Overview with the number of reports in each status
- Search and filter reports, view photos and location
- Change a status and write a note for the student
- Review the Campus Feed and moderate comments
- Only accounts with the admin role can enter

## Built with

Flutter and Dart, `flutter_bloc`, Supabase (Auth, PostgreSQL, REST API, Storage, Realtime), `flutter_map` with OpenStreetMap, `geolocator`, `shared_preferences` and `flutter_local_notifications`. All versions are in `pubspec.lock`.

## Run the project

You need Flutter 3.47 or later (Dart 3.13.5 or later) and a Supabase project.

1. Clone the repository and install the packages:

   ```bash
   git clone https://github.com/desmondbcs24090043/uts-campus-safety-reporter.git
   cd uts-campus-safety-reporter
   flutter pub get
   ```

2. In the Supabase SQL Editor, run the seven files in `supabase/migrations` in number order.

3. Copy `env.example.json` to `env.json`. Enter your project URL and publishable key. Never use the secret key. `env.json` is ignored by Git.

4. Start the Student App or the Web Admin:

   ```bash
   # Student App
   flutter run --dart-define-from-file=env.json

   # Web Admin
   flutter run -d chrome -t lib/main_admin.dart --dart-define-from-file=env.json
   ```

5. Build the APK:

   ```bash
   flutter build apk --release --dart-define-from-file=env.json --no-tree-shake-icons
   ```

**Create a staff account:** register in the Student App first. Then enter that email address in `supabase/seed/make_admin.sql` and run the file in the SQL Editor. An admin cannot be created from the app.

## Tests

```bash
flutter test
```

The files in `supabase/tests` contain 79 more checks for the database access rules. Run them in the Supabase SQL Editor.

## Project structure

| Folder | Contents |
| --- | --- |
| `lib/main.dart`, `lib/main_admin.dart` | Entry points of the Student App and the Web Admin |
| `lib/data` | Data models and calls to Supabase |
| `lib/features` | Authentication, reports, account, offline support and live features |
| `lib/preview`, `lib/preview_integrated` | Student App screens and shared theme |
| `lib/admin` | Web Admin pages |
| `supabase/migrations` | SQL files that build the database step by step |
| `test`, `supabase/tests` | Flutter tests and SQL security tests |
| `docs` | API contract and integration notes |

## Security

- Row Level Security in PostgreSQL limits students to their own reports.
- Photos and videos are in private storage and are opened with links that expire.
- The Campus Feed never returns the reporter's identity or exact coordinates.
- Supabase keys are supplied through `env.json`, which is not stored in the repository.
