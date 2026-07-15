import assert from "node:assert/strict";
import test from "node:test";
import {encodeFeatures, fnv1aNormalized, parseDateMillis} from "../featureEncoder";

test("FNV-1a encoder is normalized, canonical, and deterministic", () => {
  assert.equal(fnv1aNormalized(" WASHED "), fnv1aNormalized("washed"));
  assert.equal(fnv1aNormalized("washed"), 0.6843855045000988);
  assert.ok(fnv1aNormalized("natural") >= 0 && fnv1aNormalized("natural") <= 1);
});

test("feature encoder emits the documented eight normalized features", () => {
  const features = encodeFeatures({
    beanSnapshot: {
      roastLevel: "medium-dark",
      processingMethod: "washed",
      origin: "Colombia",
      variety: "Caturra",
      roastDate: "2026-01-01T00:00:00Z",
    },
    recipe: {grindAmount: 18, waterTemperature: 88, brewTime: 210},
    referenceDate: "2026-01-31T00:00:00Z",
  });
  assert.equal(features.length, 8);
  assert.deepEqual(features.slice(0, 1), [0.75]);
  assert.deepEqual(features.slice(4), [0.5, 0.5, 0.5, 1 / 3]);
});

test("date parser tolerates timestamp-like, ISO, seconds, and milliseconds", () => {
  const expected = Date.parse("2026-01-01T00:00:00Z");
  assert.equal(parseDateMillis({toMillis: () => expected}), expected);
  assert.equal(parseDateMillis("2026-01-01T00:00:00Z"), expected);
  assert.equal(parseDateMillis(expected / 1000), expected);
  assert.equal(parseDateMillis(expected), expected);
});
