# Model Architecture: Beyond Linear Regression

This document evaluates whether the original project's approach — a multivariate linear regression mapping 5 taste preferences directly to 3 brewing conditions (`Y = X1w1 + X2w2 + X3w3 + X4w4 + X5w5 + b`, see `.github/copilot-instructions.md`) — is an adequate model for the rebuilt app, and proposes alternatives. Findings draw on `recipe_reference.md`.

## Why plain linear regression is inadequate

1. **It cannot represent non-monotonic relationships that the literature documents as real.**
   - Lee, Smith & Arshad (2023) show extraction *decreases* below a critical grind size (channeling), not a straight line.
   - Morresi et al. (2020) found 24 h brew time scored *lower* than both 18 h and 30 h — a U-shaped, not linear, response.
   - A single linear term per input structurally cannot fit either pattern.

2. **It omits bean characteristics from the predicted-brewing-conditions input.** The original model only takes the 5 taste preferences as input. But the same taste target (e.g., balance 4, acidity 2) requires different grind/temperature/time depending on the bean (origin, roast, variety) — documented by Wang & Lim (2023), Cameron et al. (2020), Dippong et al. (2022), and Belgis et al. (2025). Ignoring bean features means the model cannot personalize per-bean, only per-preference.

3. **The problem is really an inverse problem, not a direct regression.** Causally, `(bean, brewing conditions) → taste outcome`. The original design instead regresses `taste preference → brewing conditions` directly, which is ill-posed: multiple brewing-condition combinations can plausibly produce a similar taste outcome, and the "correct" inverse depends on the bean, which isn't in the input. Directly regressing the inverse mapping bakes in an assumption (a single linear function exists from preference to conditions) that the forward-model literature contradicts.

4. **Simpler models underperform in comparable published work.** Bramantoro et al. (2025) found reinforcement learning clearly outperformed KNN, decision tree, and SVM for pour-over parameter optimization. Melewwe Thantrige (2023) found SVR outperformed Random Forest and Gradient Boosting for coffee quality prediction. Both suggest this class of problem benefits from non-linear or adaptive models over static linear regression.

## Core requirement: the model must update continuously, not just retrain in batches

The original project's feedback loop (App → Firestore → retrain on NAS → new `.ckpt` → manual app release) was a one-shot batch process that was "never completed" (see `.github/copilot-instructions.md`). For the rebuilt app, continuous updating from user input and feedback is a **design requirement, not a later enhancement**: every new preference/feedback event should be able to move the model, without waiting for a full offline retrain-and-redeploy cycle. This shapes which of the options below are chosen and how they're wired together — see the alternatives, then the concrete update pipeline.

## Proposed alternatives (in priority order)

### A. Forward model + inverse search (recommended starting point)
Train a forward model `g(bean_features, brewing_conditions) → predicted_taste_scores`, then at recommendation time search over the 3 continuous brewing variables (bounded to known physical ranges, e.g., 80–95 °C) to find the point that minimizes distance between predicted and target taste.

- **Surrogate model choice:** Gaussian Process Regression is a strong fit — sample-efficient on small datasets (~230 rows and growing), gives calibrated uncertainty, and naturally captures non-monotonic/non-linear responses without manual feature engineering. Gradient-boosted trees (e.g., a compact LightGBM/XGBoost model) are a simpler fallback with similar non-linearity benefits.
- **Continuous updating:** a GP posterior updates in closed form as each new `(bean, brewing_conditions, taste_outcome)` observation arrives — it does not need a full retrain from scratch, which makes it a natural fit for the continuous-update requirement. Tree ensembles don't update incrementally as cleanly, so if Option A uses trees instead of a GP, batch retraining (see pipeline below) is required to get new data in.
- **Inverse search:** because there are only 3 bounded continuous outputs, a coarse grid search or a few iterations of Bayesian Optimization is cheap enough to run on-device — no server round-trip needed.
- **Why this fits project constraints:** separates "what does brewing produce" (learnable, and informable by the extraction-science papers in `recipe_reference.md`, e.g. as engineered features like predicted extraction yield) from "what do I want" (a cheap search, not more training data). Both the surrogate (small GP/tree ensemble) and the search loop can be implemented in pure Dart, consistent with the on-device inference plan in `copilot-instructions.md`.

### B. Multi-output regularized regression / tree ensemble (incremental improvement)
If a full forward-model-and-search pipeline is too much for a first iteration: keep a direct `(taste preferences + bean features) → brewing conditions` mapping, but replace OLS with a multi-output Random Forest or Gradient Boosting Regressor, and add bean features to the input.

- Cheaper to implement than Option A, and still fixes issue #1 (bean features missing) and partially fixes #2 (non-linearity), but keeps the ill-posed direct-inverse framing (issue #3).
- Weaker fit for continuous updating: tree ensembles are batch-trained, so this option depends entirely on the periodic retraining half of the pipeline below, with no immediate per-event update.

### C. Hierarchical / per-user personalization layer (required from day one, not deferred)
Add a per-user adjustment on top of Option A: a global population-level model plus a small per-user bias/offset fit from that user's own feedback (partial pooling). This directly addresses cold start — new users get the population model; users with more feedback get progressively more personalized predictions.

- This is the layer that should absorb *immediate*, per-event updates (see pipeline below), since a per-user offset is cheap to update (closed-form Bayesian update or a running average) and gives users a sense that "the app learns from me" right away, even while the shared global model only updates periodically.

### D. Contextual bandit / online learning (part of the initial design, not a later phase)
Frame recipe recommendation as a contextual bandit: context = bean + target taste, action = brewing conditions, reward = user feedback score. Rather than treating this as a distant future upgrade, use it as the **recommendation policy from day one**, wrapped around the Option A surrogate: query the current GP posterior with an acquisition function (e.g., Expected Improvement, or Thompson Sampling) to pick the brewing conditions to suggest. Early on, with little data, this naturally falls back to mostly-exploration; as feedback accumulates it shifts toward mostly-exploitation of what is known to work.

- Because a consumer coffee app shouldn't intentionally serve bad-tasting exploratory recipes too often, bias the acquisition function toward exploitation (e.g., a low exploration weight, or only exploring within a safe neighborhood of already-reasonable recipes) rather than the more aggressive exploration typical of pure research RL settings.
- Empirically supported by Bramantoro et al. (2025), where an RL policy outperformed static ML baselines (KNN, decision tree, SVM) on pour-over parameter optimization.

## Continuous update pipeline

A two-tier update mechanism keeps the system responsive without the cost/instability of retraining everything after every single event:

1. **Immediate, per-user tier.** On each new feedback event (Firestore write), a Cloud Function updates that user's personalization offset (Option C) in Firestore with a cheap closed-form or few-step Bayesian update. This makes recommendations reflect a user's latest feedback right away, and — because it's stored in Firestore rather than only on-device — it stays consistent across whichever platform (Android/iOS/Web) the user opens next.
2. **Periodic, global tier.** New `(bean, brewing_conditions, taste_outcome)` observations are appended to the shared training set. A scheduled Cloud Function (e.g., nightly, or after every _N_ new samples across all users) retrains/updates the shared GP (or tree ensemble) forward model and publishes new parameters (JSON) to Cloud Storage/Firestore for clients to pull — this replaces the original project's manual ".ckpt bundled into an app release" step with an automatic pull, and avoids a full model recompute on every single event.
3. **Safeguards against instability.** Because feedback is noisy (a single bad rating shouldn't swing recommendations), apply appropriate prior/variance shrinkage in the Bayesian updates (more data → smaller updates) and validate a newly retrained global model (e.g., held-out error check) before publishing it to clients.

## Recommendation for this project

Adopt **Option A** (GP forward model + on-device inverse search) as the core, wrapped in **Option D**'s bandit-style acquisition policy from the start, with **Option C**'s per-user offset updated immediately on every feedback event and the shared global GP updated on the periodic schedule described above. This satisfies the continuous-updating requirement end-to-end — responsive personalization per event, stable shared-model improvement on a schedule — while remaining consistent with `copilot-instructions.md`'s planned direction of computing recipes on-device from exported model parameters and the existing Firebase-centric backend.
