# EXPY – Expense Tracker + UPI Payment App

EXPY is a Flutter Android MVP that lets users scan static or dynamic UPI QR codes, pick an expense category before payment, initiate payments via installed UPI apps, and track balances, income, and transaction history with Firebase.

---

## Prerequisites

- **Flutter SDK** (`3.47.1` / Dart `3.13.1` or compatible stable release)
- **Android Studio / Android SDK** (Android device or emulator; physical Android device recommended for camera QR scanning and UPI apps)
- **Firebase project** (for Authentication, Cloud Firestore, and optional Storage for profile photos)
- **Node.js / npm** (optional, if deploying Firestore rules via `firebase-tools`)

Verify your environment:

```powershell
flutter --version
flutter doctor
```

---

## Execution Steps

### 1. Install Dependencies

Run from the project root (`d:\ExPy`):

```powershell
flutter pub get
```

### 2. Configure Firebase

> **Note:** EXPY does not bundle fake Firebase credentials. If Firebase is not configured yet, the app will launch cleanly onto the **Firebase Setup Required** screen.

1. Open the [Firebase Console](https://console.firebase.google.com/) and create a new project.
2. Enable the following services:
   - **Authentication** → Sign-in method → **Email/Password**
   - **Cloud Firestore** → Create database
   - **Firebase Storage** *(optional)* → Needed only for uploading profile images
3. Register an **Android app** with package name:
   ```text
   com.expy.expy
   ```
4. Connect the Flutter app using **either** option below:

   **Option A: FlutterFire CLI (Recommended)**
   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Then update `lib/firebase_bootstrap.dart` to pass `options: DefaultFirebaseOptions.currentPlatform` to `Firebase.initializeApp(...)`.

   **Option B: Manual `google-services.json`**
   - Download `google-services.json` from the Firebase Console and place it at:
     ```text
     android/app/google-services.json
     ```
   - Add the Google Services Gradle plugin (`com.google.gms.google-services`) to `android/settings.gradle.kts` (with `apply false`) and `android/app/build.gradle.kts`.

### 3. Deploy Firestore Security Rules

Deploy the included `firestore.rules` file so each user's data stays private and clients cannot self-mark transactions as `successful`:

```powershell
npx -y firebase-tools@latest login
npx -y firebase-tools@latest deploy --only firestore:rules
```

*(If `firebase.json` is not initialized yet, run `npx -y firebase-tools@latest init firestore` and point it to the existing `firestore.rules` file, or paste the contents of `firestore.rules` directly into Firebase Console → Firestore → Rules.)*

### 4. Run Static Analysis & Tests

```powershell
flutter analyze
flutter test
```

### 5. Run the App on Android

Connect an Android device (with USB debugging enabled) or start an emulator:

```powershell
flutter devices
flutter run
```

To build a debug APK:

```powershell
flutter build apk --debug
```

---

## Android Permissions & UPI Queries

Already configured in `android/app/src/main/AndroidManifest.xml`:

- `android.permission.CAMERA` — QR code scanning via `mobile_scanner`
- `android.permission.INTERNET` — Firebase Authentication, Firestore, and Storage
- `<queries>` declarations for `upi://pay` (`ACTION_VIEW`) and popular UPI apps (`Google Pay`, `PhonePe`, `Paytm`, `BHIM`, `Amazon Pay`) for Android 11+ package visibility

---

## Balance Formula

EXPY displays a **Tracked Balance** (not a live bank balance):

```text
Closing Balance = Opening Balance + Total Income − Total Verified Expenses
```

- **Pending** and **Failed** transactions are excluded from expense totals and closing balance.

---

## Important Payment Security Note

Client-side UPI intent callbacks are **not** authoritative proof of payment.

- EXPY never collects or stores a UPI PIN, bank password, or sensitive banking credentials.
- Each initiated payment is saved idempotently as `Pending` using its unique `paymentReference` (`EXPY-...`) as the Firestore document ID.
- Until an authorized PSP / acquirer backend is plugged into `lib/services/payment_verification_service.dart` (settling transactions via Firebase Admin SDK), initiated payments remain **Pending** and are excluded from expenses.

---

## Project Structure

```text
lib/
  main.dart
  app.dart
  firebase_bootstrap.dart
  core/        # Theme, colors, constants, formatters, validators, reusable widgets
  models/      # UserProfile, ExpenseCategory, TransactionRecord, IncomeRecord, UPI models
  services/    # Auth, Firestore, Storage, QR parser, Payment intent & verification, Preferences
  providers/   # ChangeNotifier state management (Auth, User, Category, Transaction, Income)
  features/    # authentication, dashboard, payment, categories, transactions, profile, income

android/app/src/main/
  AndroidManifest.xml
  kotlin/com/expy/expy/MainActivity.kt   # MethodChannel for UPI app discovery & launch

firestore.rules
test/
```

---

## Troubleshooting

- **App shows "Firebase Setup Required":** Verify `android/app/google-services.json` is in place and/or `flutterfire configure` has been completed, then rebuild (`flutter run`).
- **No UPI apps listed when paying:** Test on a physical Android device with Google Pay, PhonePe, Paytm, or BHIM installed (most emulators do not have UPI apps).
- **Camera permission denied on QR screen:** Grant Camera permission to EXPY in Android App Settings and reopen the scanner.
- **Profile photo upload fails:** Enable Firebase Storage in the Firebase Console and configure Storage security rules allowing authenticated users to write under `users/{uid}/profile.jpg`.
