# App Design: Usage Scenario, Data Model, and Update Pipeline

This document designs the WebApp + mobile app (single Flutter codebase, per `.github/copilot-instructions.md`) end to end: the user-facing flow, the Firestore data structures that back it, and the pipeline that turns every brew's outcome into a model update (per `reference/model_architecture.md`). It follows the original session flow documented in `reference/Project_Description.pdf` (Login → Bean Input → Preference Input → Result → Feedback) but reorganizes it around a reusable dashboard rather than a one-shot linear session, for usability.

## 1. Usage scenario

### 1.1 Why reorganize vs. the original PDF flow

The original app treated every visit as a fresh linear session (login → re-enter bean → re-enter preferences → get a recipe → give feedback once). That's costly to repeat and gives users no reason to return. The redesign keeps the same four underlying steps but makes beans and taste profiles **reusable library items**, adds a **dashboard** as the home surface, splits feedback into a **low-friction quick rating plus optional detailed rating**, and adds a **guided brew timer** so the output is an experience, not just three numbers.

### 1.2 Flow overview

```mermaid
flowchart TD
    A[Login / Sign up] --> B[Home Dashboard]
    B -->|New Brew| C[Select or Add Bean]
    C --> D[Set Taste Preference<br/>taste-map radar chart]
    D --> E[Recipe Result:<br/>grind / temp / time + confidence]
    B -->|Repeat a past brew| E
    E --> F[Guided Brew Timer]
    F --> H[Feedback:<br/>quick thumbs + optional detailed taste map]
    H --> B
    B -->|View past brews| I[History & Taste Trends]
```

### 1.3 Screens

1. **Login / Sign-up** — Firebase Auth (email/password, Google, Apple). The current profile stores only display name and email, matching the original's "minimal personal information" principle; demographic fields are deferred until a concrete purpose and consent flow exist.
2. **Home Dashboard** (new vs. original) — recent brews with one-tap "brew again," saved bean library, saved taste-preference profiles, and a prominent "New Brew" action. This is the biggest usability change: it turns the app from a single-use session flow into something with a reason to reopen.
3. **Select or Add Bean** — pick from a personal bean library (origin, variety, processing method, roast level, roast date) or add a new one. Saving beans once removes the original flow's requirement to re-enter bean specs every session.
4. **Set Taste Preference** — the five taste-map dimensions (Balance, Aftertaste, Sweet, Acidity, Body) as an interactive radar/spider chart instead of plain sliders or number entry, directly visualizing the "taste map" concept the original project already used, with saved profiles (e.g., "Morning", "Default") that can be started from and tweaked.
5. **Recipe Result** — recommended grind amount, water temperature, and brew time, plus (new) the model's predicted taste outcome and a confidence indicator derived from the forward model's uncertainty (see `model_architecture.md`): e.g., "high confidence" vs. "still learning your taste — try this and tell us how it goes." This directly surfaces the Gaussian Process's calibrated uncertainty as a trust-building UI element.
6. **Guided Brew Timer** (new) — turns the static recipe into a step timer (start, elapsed time, completion alert), rather than requiring the user to read three numbers and manage their own stopwatch.
7. **Feedback** — a single required tap (👍/👎) immediately after drinking, an "did you follow the recipe exactly?" toggle, and an optional expandable detailed taste-map rating for engaged users. Splitting quick vs. detailed feedback is deliberate: it maximizes the feedback response rate (which the continuous-update pipeline in §3 depends on) while still letting motivated users provide rich signal.
8. **History & Taste Trends** — past brews with their recipes and feedback, and simple trend visualization of the user's taste over time.

### 1.4 Web vs. mobile

Both platforms support the full flow from the same Flutter codebase and Firestore backend, so a user can start a brew request on one device and finish feedback on another. Platform-specific tuning:
- **Mobile**: the Guided Brew Timer uses local notifications so users can step away from the app during multi-minute brews; a bean-label photo/OCR capture is a plausible future mobile-only enhancement (not core scope now).
- **Web**: better suited to bulk bean-library management and a richer History & Trends view given more screen space.

## 2. Data model (Firestore)

Denormalize snapshots of bean and taste-preference values onto each brew request so that later edits or deletions of a saved bean/profile never change the historical record of what was actually recommended and brewed.

| Collection path | Purpose | Key fields |
|---|---|---|
| `users/{uid}` | Account/profile | `displayName`, `email`, `createdAt`, `updatedAt` |
| `users/{uid}/beans/{beanId}` | Personal bean library | `name`, `origin`, `variety`, `processingMethod`, `roastLevel`, `roastDate`, `createdAt`, `updatedAt` |
| `users/{uid}/tastePreferences/{prefId}` | Saved taste-map profiles | `label`, `balance`, `aftertaste`, `sweet`, `acidity`, `body` (1–5 scale each), `isDefault`, `createdAt`, `updatedAt` |
| `users/{uid}/brewRequests/{requestId}` | One brew, end to end | `beanId`, `beanSnapshot`, `tastePreferenceSnapshot`, `status` (`recommended`\|`brewing`\|`completed`; `pending` is reserved), `modelVersion`, `recommendedRecipe` {`grindAmount`,`waterTemperature`,`brewTime`}, `predictedTaste` (5 dims), `predictionUncertainty`, `createdAt`, `recommendedAt`, `updatedAt` |
| — same doc, feedback fields | Written at the Feedback screen | `quickRating` (`up`\|`down`), `followedRecipeExactly` (bool), `actualRecipeUsed` (present only if `followedRecipeExactly` is false), `detailedTaste` (optional, 5 dims), `feedbackAt` |
| `models/global` | Shared forward model, published by the periodic update tier | `modelVersion`, `trainingPoints`, `alpha`, `choleskyFactor`, `outputMean`, `lengthScale`, `noise`, `sampleCount`, `validationRmse`, `trainedAt` |
| `models/global/versions/{version}` | Immutable archive of every published shared model | Same model payload as `models/global` |
| `users/{uid}/personalization/current` | Per-user offset, updated immediately per feedback event | `offset`, `feedbackCount`, `detailedFeedbackCount`, `acceptanceAlpha`, `acceptanceBeta`, `lastUpdatedAt` |

Notes:
- Keeping feedback as fields on the `brewRequests` doc (rather than a subcollection) is sufficient since each brew has one feedback moment; revisit only if the product later needs multiple feedback checkpoints per brew.
- The periodic global retrain (§3) reads training tuples via a Firestore **collection-group query** over `brewRequests` where `status == 'completed'`, rather than duplicating data into a separate top-level collection. If the dataset outgrows Firestore query patterns, exporting to BigQuery (via the Firestore → BigQuery extension) is the natural next step — not needed at current scale.
- Security rules: users read/write only the allowed documents in their own `users/{uid}/**` subtree; personalization and `models/global/**` are client-read-only and written only by Cloud Functions (Admin SDK bypasses rules).

## 3. Update pipeline (brew outcome → model update)

This wires the app's data writes into `model_architecture.md`'s two-tier continuous-update design.

```mermaid
sequenceDiagram
    participant App
    participant Firestore
    participant CF as Cloud Function (immediate)
    participant Sched as Cloud Function (scheduled)

    App->>App: pull models/global + users/{uid}/personalization/current
    App->>App: run GP forward model + inverse search on-device
    App->>Firestore: write brewRequests/{id} (snapshots + recommendation, status=recommended)
    App->>App: guided brew timer
    App->>Firestore: update brewRequests/{id} (feedback fields, status=completed)
    Firestore-->>CF: onDocumentUpdated trigger (feedback fields present)
    CF->>Firestore: update users/{uid}/personalization/current (closed-form Bayesian update)
    Note over Sched: runs nightly or after N new samples
    Sched->>Firestore: collection-group query completed brewRequests since last run
    Sched->>Sched: retrain/update shared GP, validate against held-out feedback
    Sched->>Firestore: publish models/global and immutable version snapshot
    App->>Firestore: refresh model parameters for a future recommendation
```

Step by step:
1. **Request and recommendation.** The app loads the current global model parameters and the user's personalization offset, runs the forward-model + inverse-search + bandit acquisition on-device (per `model_architecture.md`), and writes one complete `brewRequests` snapshot (`status: recommended`) with the bean, target taste, recipe, predicted taste, uncertainty, and `modelVersion`. Computing before the durable write avoids leaving incomplete request documents when a client closes mid-calculation.
2. **Brew.** The Guided Brew Timer walks the user through the recommended recipe.
3. **Feedback.** The user submits quick (and optionally detailed) feedback, plus whether they actually followed the recommended recipe. If not, `actualRecipeUsed` records what was really done — critical so the training pipeline never associates the *recommended* recipe with an outcome produced by a *different*, actual recipe. Doc moves to `status: completed`.
4. **Immediate tier.** The Firestore write triggers a Cloud Function that recomputes this user's personalization offset from the new feedback alone (cheap closed-form/Bayesian update) and writes it to `users/{uid}/personalization/current` — visible on whichever device/platform the user opens next.
5. **Periodic tier.** A scheduled Cloud Function collects all newly completed `brewRequests` (via collection-group query) since its last run, retrains/updates the shared GP forward model, validates it against recent held-out feedback, and — only if validation passes — publishes `models/global` plus an immutable version snapshot. This is the automated replacement for the original project's manual ".ckpt bundled into an app release" step.
6. **Sync.** Clients refresh `models/global` for future recommendations (currently cached for up to 15 minutes), without needing an app store release.

Edge cases handled by this design:
- **New users / cold start**: no `personalization/current` doc yet → recommendation uses the global model only.
- **Recipe deviation**: `followedRecipeExactly = false` redirects training to `actualRecipeUsed`, not the recommendation, so the shared model never learns from a mismatched (recipe, outcome) pair.
- **Noisy feedback**: the immediate per-user update and the periodic global retrain both apply prior/variance shrinkage (more history → smaller swings per new data point), and the scheduled job's validation check blocks publishing a global model that regresses on held-out data.
