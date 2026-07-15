export const TASTE_NAMES = [
  "balance",
  "aftertaste",
  "sweet",
  "acidity",
  "body",
] as const;

export type TasteName = (typeof TASTE_NAMES)[number];

export const FEATURE_NAMES = [
  "roastLevel",
  "processingMethodHash",
  "originHash",
  "varietyHash",
  "grindAmount",
  "waterTemperature",
  "brewTime",
  "roastAge",
] as const;
