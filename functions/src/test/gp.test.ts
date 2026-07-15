import assert from "node:assert/strict";
import test from "node:test";
import {cholesky, fitGp, predictGp} from "../gp";

test("Cholesky factor reconstructs a positive definite matrix", () => {
  const matrix = [[4, 2], [2, 3]];
  const lower = cholesky(matrix);
  assert.ok(Math.abs(lower[0]![0]! ** 2 - 4) < 1e-12);
  assert.ok(Math.abs(lower[1]![0]! * lower[0]![0]! - 2) < 1e-12);
  assert.ok(Math.abs(lower[1]![0]! ** 2 + lower[1]![1]! ** 2 - 3) < 1e-12);
});

test("GP prediction interpolates smooth multi-output training data", () => {
  const model = fitGp(
    [[0], [0.5], [1]],
    [[0, 1], [0.5, 0.5], [1, 0]],
    0.4,
    1e-6,
  );
  const prediction = predictGp(model, [0.5]);
  assert.ok(Math.abs(prediction[0]! - 0.5) < 1e-4);
  assert.ok(Math.abs(prediction[1]! - 0.5) < 1e-4);
  assert.equal(model.choleskyFactor.length, 6);
});
