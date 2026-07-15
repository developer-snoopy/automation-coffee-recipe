import {TASTE_NAMES, TasteName} from "./constants";

export interface PersonalizationState {
  offset: Record<TasteName, number>;
  feedbackCount: number;
  detailedFeedbackCount: number;
  acceptanceAlpha: number;
  acceptanceBeta: number;
}

export const PERSONALIZATION_PRIOR_STRENGTH = 5;
const ACCEPTANCE_PRIOR = 2;

function finiteOr(value: unknown, fallback: number): number {
  return typeof value === "number" && Number.isFinite(value) ? value : fallback;
}

export function readPersonalization(data: Record<string, unknown> | undefined): PersonalizationState {
  const rawOffset = data?.offset;
  const offsetData =
    typeof rawOffset === "object" && rawOffset !== null ?
      rawOffset as Record<string, unknown> :
      {};
  return {
    offset: Object.fromEntries(
      TASTE_NAMES.map((name) => [name, finiteOr(offsetData[name], 0)]),
    ) as Record<TasteName, number>,
    feedbackCount: Math.max(0, Math.floor(finiteOr(data?.feedbackCount, 0))),
    detailedFeedbackCount: Math.max(0, Math.floor(finiteOr(data?.detailedFeedbackCount, 0))),
    acceptanceAlpha: Math.max(ACCEPTANCE_PRIOR, finiteOr(data?.acceptanceAlpha, ACCEPTANCE_PRIOR)),
    acceptanceBeta: Math.max(ACCEPTANCE_PRIOR, finiteOr(data?.acceptanceBeta, ACCEPTANCE_PRIOR)),
  };
}

function tasteMap(value: unknown): Record<string, unknown> | undefined {
  return typeof value === "object" && value !== null ? value as Record<string, unknown> : undefined;
}

export function updatePersonalization(
  currentData: Record<string, unknown> | undefined,
  predictedTaste: unknown,
  detailedTaste: unknown,
  quickRating: "up" | "down",
): PersonalizationState {
  const current = readPersonalization(currentData);
  const predicted = tasteMap(predictedTaste);
  const detailed = tasteMap(detailedTaste);
  const next: PersonalizationState = {
    ...current,
    offset: {...current.offset},
    feedbackCount: current.feedbackCount + 1,
    acceptanceAlpha: current.acceptanceAlpha + (quickRating === "up" ? 1 : 0),
    acceptanceBeta: current.acceptanceBeta + (quickRating === "down" ? 1 : 0),
  };

  if (predicted && detailed) {
    const residuals = TASTE_NAMES.map((name) => {
      const prediction = predicted[name];
      const observation = detailed[name];
      if (
        typeof prediction !== "number" || !Number.isFinite(prediction) ||
        typeof observation !== "number" || !Number.isFinite(observation)
      ) {
        return undefined;
      }
      return Math.max(-4, Math.min(4, observation - prediction));
    });
    if (residuals.every((value) => value !== undefined)) {
      const oldWeight = PERSONALIZATION_PRIOR_STRENGTH + current.detailedFeedbackCount;
      TASTE_NAMES.forEach((name, index) => {
        const posterior = current.offset[name] + residuals[index]! / (oldWeight + 1);
        next.offset[name] = Math.max(-1.5, Math.min(1.5, posterior));
      });
      next.detailedFeedbackCount = current.detailedFeedbackCount + 1;
    }
  }
  return next;
}
