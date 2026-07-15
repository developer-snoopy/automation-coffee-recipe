# Copilot Instructions

## Repository state

This repository now contains the Flutter Web/Android/iOS client and Firebase
backend implementation. The original source of truth remains
`reference/Project_Description.pdf` (a 2022 GIST C&S Project final report:
"Automated Coffee-making Service for Personalized Coffee Preferences" by
Dongjae Kwon). Read it and the architecture documents before changing product
behavior.

## Project overview (from the reference PDF)

A personalized coffee-brewing recommendation service: users enter coffee bean specs and taste preferences in a mobile app, an AI model predicts brewing conditions, and users give feedback that flows back into the dataset.

### Data model
- **Input variables (5 taste preferences, five-point scale):** Balance, Aftertaste, Sweet, Acidity, Body
- **Predicted variables (3 brewing conditions):** amount of grinded bean, water temperature (80–95 °C), brew time
- Other brewing variables (drip type, extraction amount, grinding level) are held constant due to low correlation with taste feedback
- Dataset: self-collected brewing records (~230 rows × 15 attributes after preprocessing): coffee beans (6 attrs), brewing conditions (4 attrs), taste feedback (5 attrs)

### Model
- **Multivariate linear regression** (LSTM was evaluated and rejected — the data is time-independent): `Y = X1·w1 + … + X5·w5 + b`, trained per predicted variable
- Trained offline with TensorFlow in Python; parameters exported as checkpoint (`.ckpt`) files and applied on-device (the model is too heavy to train on mobile)

### Architecture (original implementation)
- **Android app** (min API 30) — UI for login, bean/preference input, recipe display, and feedback; imports the pretrained `.ckpt` parameters to compute recipes locally
- **Google Firebase (Cloud Firestore)** — user authentication, demographic data, preferences, and feedback (stored as hash maps, guarded by security rules)
- **Personal NAS server (ipTIME NAS2Dual)** — runs the Python/TensorFlow training code and stores AI model files; model updates were shipped by bundling new `.ckpt` files into app releases
- Feedback loop: App → Firestore → retrain on NAS → new `.ckpt` → app update (the automated retraining loop was never completed)

### Known limitations documented in the report
- Multivariate regression's effectiveness was never validated; loss remained relatively high
- Model updates require manually replacing the `.ckpt` result file
- Attribute labeling / richer correlation analysis was deferred as future work

## Planned direction

The project is being rebuilt as a **Flutter single codebase targeting Android, iOS, and Web** (replacing the original Android-only app). When implementing:
- Structure the app so platform-specific code is isolated; core logic (recipe computation, Firestore access, models) must be platform-agnostic Dart
- Implement inference in pure Dart rather than bundling TensorFlow — load exported model parameters (e.g., JSON) from the server/storage
- Keep the same data model and Firebase (Firestore + Auth) backend described above
- **Model approach is changing:** plain linear regression from taste preferences to brewing conditions (the original approach) is no longer recommended — see `reference/model_architecture.md` for why and what to build instead (forward model + on-device inverse search, per-user personalization, bandit-based recommendation policy). Bean characteristics must be an input to recipe prediction, not just taste preferences.
- **The model must update continuously from user input/feedback**, not just via periodic offline batch retraining — see `reference/model_architecture.md`'s two-tier update pipeline (immediate per-user personalization update + periodic shared-model retrain) before implementing the feedback loop.
- **UX flow, Firestore schema, and the end-to-end brew→feedback→model-update pipeline are designed in `reference/app_design.md`.** Read it before building screens or data models — it reorganizes the original linear Login→Input→Result→Feedback session flow (still the conceptual basis) into a reusable dashboard (saved beans, saved taste profiles, guided brew timer, tiered quick/detailed feedback) and defines the exact Firestore collections each screen reads/writes.

## Conventions

- Flutter SDK 3.32.5 is installed at `D:\tools\flutter`; prepend
  `D:\tools\flutter\bin` to `PATH` before Flutter or Dart commands.
- Validate the client with `flutter analyze` and `flutter test`.
- Build deployable targets with `flutter build web --release` and
  `flutter build appbundle --release` after supplying the Firebase define file
  and Android signing configuration described in `README.md`.
- Validate Cloud Functions from `functions\` with `npm test`.
- Keep reference materials in `reference/`.
