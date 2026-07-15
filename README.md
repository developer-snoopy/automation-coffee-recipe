# BrewMate

BrewMate is a Flutter app for Web, Android, and iOS that recommends a pour-over
recipe from a saved coffee bean and a five-axis Taste Map. The app runs
forward-model inference and inverse recipe search on-device, records brew
feedback in Firestore, updates per-user personalization immediately, and
periodically retrains the shared Gaussian Process model with Cloud Functions.

## Implemented product flow

`Sign in → Dashboard → Bean + Taste Map → Recipe → Guided timer → Feedback`

- Responsive dashboard, bean library, reusable taste profiles, history, and
  account settings
- Pure Dart recipe search over safe dose, temperature, and brew-time ranges
- Local demo backend for development without Firebase credentials
- Firebase Auth and per-user Firestore data isolation for production
- Android/iOS local completion notifications and Web PWA output
- Immediate Bayesian personalization plus scheduled shared-model retraining

The product and model decisions are documented in
`reference/app_design.md` and `reference/model_architecture.md`.

## Toolchain

- Flutter 3.32.5 / Dart 3.8.1
- Android API 30 minimum
- iOS 15 minimum
- Node.js 20 for Firebase Functions

Run the local demo:

```powershell
$env:PATH = "D:\tools\flutter\bin;$env:PATH"
flutter run -d chrome --dart-define=COFFEE_DEMO_MODE=true
```

Without Firebase definitions, the app intentionally starts in local demo mode.

## Firebase production setup

1. Create a Firebase project and register Web, Android, and iOS apps.
2. Enable Email/Password, Google, and Apple in Firebase Authentication.
3. Copy `config\firebase.example.json` to `config\firebase.json` and replace
   every placeholder with the registered app values.
4. Copy `.firebaserc.example` to `.firebaserc` and set the project ID.
5. For iOS Google sign-in, copy
   `ios\Flutter\GoogleSignIn.xcconfig.example` to
   `ios\Flutter\GoogleSignIn.xcconfig` and set the reversed iOS OAuth client ID.
6. In Apple Developer and Firebase, enable Sign in with Apple for
   `com.developersnoopy.brewmate`.

Run against Firebase:

```powershell
flutter run -d chrome --dart-define-from-file=config\firebase.json
flutter run -d android --dart-define-from-file=config\firebase.json
```

`COFFEE_REQUIRE_FIREBASE=true` prevents an accidental production build from
falling back to local demo storage when Firebase settings are incomplete.
Validate the complete production configuration before building:

```powershell
dart run tool\validate_release_config.dart config\firebase.json
```

## Build and deploy

```powershell
flutter analyze
flutter test
dart run tool\validate_release_config.dart config\firebase.json
flutter build web --release --dart-define-from-file=config\firebase.json
flutter build appbundle --release --dart-define-from-file=config\firebase.json
npm --prefix functions ci
npm --prefix functions test
firebase deploy --only firestore,storage,functions,hosting
```

Android release signing requires a private upload key. Copy
`android\key.properties.example` to `android\key.properties`, set the key
values, and keep both the properties file and keystore uncommitted.

iOS builds and signing must run on macOS with Xcode. Open
`ios\Runner.xcworkspace`, select the production development team, and archive
the `Runner` target.

### GitHub Actions releases

Push the project to the repository's default branch before using the manual
release workflows. Configure approval protection on the three GitHub
environments and add the following values:

| Workflow | Environment | Required configuration |
| --- | --- | --- |
| `Deploy Firebase` | `production` | Variable `FIREBASE_PROJECT_ID`; secrets `FIREBASE_CONFIG_JSON`, `FIREBASE_SERVICE_ACCOUNT_JSON` |
| `Deploy Android` | `google-play` | Secrets `FIREBASE_CONFIG_JSON`, `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD`, `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` |
| `Deploy iOS` | `app-store-connect` | Secrets `FIREBASE_CONFIG_JSON`, `IOS_CERTIFICATE_BASE64`, `IOS_CERTIFICATE_PASSWORD`, `IOS_PROVISIONING_PROFILE_BASE64`, `IOS_GOOGLE_REVERSED_CLIENT_ID`, `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY_BASE64` |

`FIREBASE_CONFIG_JSON` is the exact contents of `config\firebase.json`; the
workflow validator rejects demo mode, placeholders, mismatched Firebase app
IDs, and an incorrect iOS URL scheme. Encode keystores, certificates,
provisioning profiles, and the App Store Connect `.p8` key as base64 before
storing them. Start Google Play releases on the `internal` track. A staged
rollout (`inProgress`) also requires a fraction strictly between `0` and `1`.

The scheduled global retraining Function requires a Firebase billing plan that
supports Cloud Scheduler. Firestore rules and indexes are deployed from
`firestore.rules` and `firestore.indexes.json`.

## Data locations

| Path | Purpose |
| --- | --- |
| `users/{uid}` | Account profile |
| `users/{uid}/beans/{beanId}` | Saved beans |
| `users/{uid}/tastePreferences/{profileId}` | Saved Taste Maps |
| `users/{uid}/brewRequests/{requestId}` | Recipe, timer, and feedback snapshot |
| `users/{uid}/personalization/current` | Immediate per-user posterior state |
| `models/global` | Current shared GP model |
| `models/global/versions/{version}` | Immutable published model versions |
