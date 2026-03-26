# ALS Study Companion — Patch Notes

## Changes applied (2026-03-22)

---

### 🔴 Critical fix 1 — Supabase credentials no longer hardcoded

**Files changed:**
- `mobile_app/lib/main.dart`
- `mobile_app/pubspec.yaml`

**What changed:**
- Removed `flutter_dotenv` and the `.env` asset entirely. Bundling a `.env` file as a Flutter asset ships it inside the APK — anyone who unzips the package can read it.
- Removed the hardcoded fallback URL and anon key from `main.dart`.
- Credentials are now injected at **compile time** via `--dart-define`, which embeds them in the binary without writing them to any accessible file.

**How to build going forward:**
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...

# Or for release:
flutter build apk \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
```

For CI/CD (GitHub Actions), store them as repository secrets and pass via:
```yaml
- run: flutter build apk
  env:
    SUPABASE_URL: ${{ secrets.SUPABASE_URL }}
    SUPABASE_ANON_KEY: ${{ secrets.SUPABASE_ANON_KEY }}
```
Then in the step: `--dart-define=SUPABASE_URL=$SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY`

---

### 🔴 Critical fix 2 — Teacher `employee_id` stored in correct column

**Files changed:**
- `mobile_app/lib/core/services/firebase_auth_service.dart`
- `mobile_app/lib/core/database/database_helper.dart` (migration v7)
- `shared_core/lib/src/constants/db_constants.dart` (version bump 6 → 7)
- `supabase/migrations/20260322_add_employee_id_to_users.sql` *(new)*

**What changed:**
- `registerTeacher()` now writes `employeeId` into a dedicated `employee_id` column instead of reusing `student_id_number`.
- SQLite migration v7 adds the `employee_id` column and back-fills + clears existing misrouted teacher rows.
- Supabase migration does the same for the cloud database.

**Action required:** Run the new Supabase migration against your hosted project:
```bash
supabase db push
```

---

### 🔴 Critical fix 3 — `print()` replaced with `debugPrint()` in auth flows

**Files changed:**
- `mobile_app/lib/core/services/firebase_auth_service.dart`

**What changed:**
- All `print()` calls replaced with `debugPrint()`. `debugPrint()` is a no-op in release builds, preventing UIDs and email addresses from appearing in Android logcat on production devices.
- Email addresses removed from log messages (previously logged as `"Starting registration for user@email.com"`).

---

### 🟡 Warning fix 4 — Migration v4 no longer silently swallows errors

**Files changed:**
- `mobile_app/lib/core/database/database_helper.dart`

**What changed:**
- The bare `catch(e) {}` around the `RENAME COLUMN` block now logs the failure with `debugPrint()` and re-throws, so the DB version number does not advance on a failed migration. Previously the app could run indefinitely with broken column names and no indication anything was wrong.

---

### 🟡 Warning fix 5 — Shared `GoogleSignIn` instance

**Files changed:**
- `mobile_app/lib/core/services/firebase_auth_service.dart`

**What changed:**
- `GoogleSignIn()` was being instantiated fresh on every `signInWithGoogle()` and `signOut()` call. A single `_googleSignIn` instance is now created at field initialisation and reused, ensuring sign-in/sign-out state is consistent across calls.

---

### 🔵 Quality fix 6 — Removed `dynamic` query casts in database service

**Files changed:**
- `backend_services/lib/src/supabase/supabase_database_service.dart`

**What changed:**
- `getLessons()`, `getAnnouncements()`, and `getUsers()` used `dynamic query` with unsafe `as PostgrestFilterBuilder` casts. Replaced with a conditional ternary that lets the type system track the correct builder type, eliminating the runtime `CastError` risk.

---

### 🔵 Quality fix 7 — Concurrent call guard on auth mutations

**Files changed:**
- `mobile_app/lib/shared/viewmodels/auth_viewmodel.dart`

**What changed:**
- `signIn()`, `registerStudent()`, and `registerTeacher()` now return early if `_isLoading` is already `true`. A rapid double-tap or programmatic double-call no longer fires two concurrent network requests.

---

### 🔵 Quality fix 8 — `_formatErrorMessage` uses `FirebaseAuthException.code`

**Files changed:**
- `mobile_app/lib/shared/viewmodels/auth_viewmodel.dart`

**What changed:**
- Error classification previously matched on substrings of `e.toString()`, which is fragile (SDK messages change, stack traces can interfere). The method now checks `is FirebaseAuthException` first and switches on `.code`, which is the stable API surface. Non-Firebase errors fall through to a generic message.

---

### 🗑️ Cleanup — Removed unused Drift dependencies

**Files changed:**
- `mobile_app/pubspec.yaml`

**What changed:**
- `drift`, `drift_flutter` (runtime), and `drift_dev` + `build_runner` (dev) removed. These were declared but never used — only `sqflite` is active. This reduces the dependency graph and eliminates dead build steps.
