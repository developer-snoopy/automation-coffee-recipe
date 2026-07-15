import {FEATURE_NAMES} from "./constants";

export interface FeatureInput {
  beanSnapshot: Record<string, unknown>;
  recipe: Record<string, unknown>;
  referenceDate?: unknown;
}

const ROAST_LEVELS: Record<string, number> = {
  light: 0,
  "medium light": 0.25,
  "medium-light": 0.25,
  mediumlight: 0.25,
  medium: 0.5,
  "medium dark": 0.75,
  "medium-dark": 0.75,
  mediumdark: 0.75,
  dark: 1,
};

export const ENCODER_METADATA = {
  schemaVersion: 1,
  featureNames: [...FEATURE_NAMES],
  categoricalHash: "FNV-1a-32 over lowercase trimmed UTF-8, divided by 4294967295",
  numericRanges: {
    grindAmount: [12, 24],
    waterTemperature: [80, 96],
    brewTime: [120, 300],
    roastAgeDays: [0, 90],
  },
  roastLevelOrdinals: {
    light: 0,
    mediumLight: 0.25,
    medium: 0.5,
    mediumDark: 0.75,
    dark: 1,
  },
} as const;

export function fnv1aNormalized(value: unknown): number {
  const normalized = String(value ?? "").trim().toLowerCase();
  const bytes = new TextEncoder().encode(normalized);
  let hash = 0x811c9dc5;
  for (const byte of bytes) {
    hash ^= byte;
    hash = Math.imul(hash, 0x01000193) >>> 0;
  }
  return hash / 0xffffffff;
}

export function parseDateMillis(value: unknown): number | undefined {
  if (value == null) return undefined;
  if (typeof value === "object" && value !== null) {
    const candidate = value as {toMillis?: () => number; seconds?: unknown};
    if (typeof candidate.toMillis === "function") {
      const millis = candidate.toMillis();
      return Number.isFinite(millis) ? millis : undefined;
    }
    if (typeof candidate.seconds === "number") {
      return candidate.seconds * 1000;
    }
  }
  if (typeof value === "number") {
    if (!Number.isFinite(value)) return undefined;
    return Math.abs(value) < 1e12 ? value * 1000 : value;
  }
  if (typeof value === "string") {
    const millis = Date.parse(value);
    return Number.isFinite(millis) ? millis : undefined;
  }
  return undefined;
}

function finiteNumber(value: unknown, field: string): number {
  if (typeof value !== "number" || !Number.isFinite(value)) {
    throw new Error(`Missing or invalid numeric field: ${field}`);
  }
  return value;
}

function normalize(value: number, min: number, max: number): number {
  return Math.max(0, Math.min(1, (value - min) / (max - min)));
}

function roastOrdinal(value: unknown): number {
  if (typeof value === "number" && Number.isFinite(value)) {
    return Math.max(0, Math.min(1, value));
  }
  const key = String(value ?? "medium").trim().toLowerCase();
  return ROAST_LEVELS[key] ?? 0.5;
}

function roastAgeDays(bean: Record<string, unknown>, referenceDate: unknown): number {
  if (typeof bean.roastAgeDays === "number" && Number.isFinite(bean.roastAgeDays)) {
    return bean.roastAgeDays;
  }
  const roastedAt = parseDateMillis(bean.roastDate ?? bean.roastedAt);
  const reference = parseDateMillis(referenceDate);
  if (roastedAt === undefined || reference === undefined) return 0;
  return Math.max(0, (reference - roastedAt) / 86_400_000);
}

export function encodeFeatures(input: FeatureInput): number[] {
  const {beanSnapshot: bean, recipe} = input;
  return [
    roastOrdinal(bean.roastLevel ?? bean.roast),
    fnv1aNormalized(bean.processingMethod ?? bean.process),
    fnv1aNormalized(bean.origin),
    fnv1aNormalized(bean.variety),
    normalize(finiteNumber(recipe.grindAmount, "grindAmount"), 12, 24),
    normalize(finiteNumber(recipe.waterTemperature, "waterTemperature"), 80, 96),
    normalize(finiteNumber(recipe.brewTime, "brewTime"), 120, 300),
    normalize(roastAgeDays(bean, input.referenceDate), 0, 90),
  ];
}
