import assert from "node:assert/strict";
import test from "node:test";
import {
  PERSONALIZATION_PRIOR_STRENGTH,
  updatePersonalization,
} from "../personalization";

const predicted = {balance: 3, aftertaste: 3, sweet: 3, acidity: 3, body: 3};

test("one detailed event is shrunk by the personalization prior", () => {
  const updated = updatePersonalization(
    undefined,
    predicted,
    {balance: 5, aftertaste: 1, sweet: 4, acidity: 2, body: 3},
    "up",
  );
  assert.equal(updated.feedbackCount, 1);
  assert.equal(updated.detailedFeedbackCount, 1);
  assert.equal(updated.acceptanceAlpha, 3);
  assert.equal(updated.acceptanceBeta, 2);
  assert.equal(updated.offset.balance, 2 / (PERSONALIZATION_PRIOR_STRENGTH + 1));
  assert.equal(updated.offset.aftertaste, -2 / (PERSONALIZATION_PRIOR_STRENGTH + 1));
});

test("quick-only feedback updates Beta posterior without changing taste offsets", () => {
  const updated = updatePersonalization(undefined, predicted, undefined, "down");
  assert.equal(updated.feedbackCount, 1);
  assert.equal(updated.detailedFeedbackCount, 0);
  assert.equal(updated.acceptanceAlpha, 2);
  assert.equal(updated.acceptanceBeta, 3);
  assert.deepEqual(Object.values(updated.offset), [0, 0, 0, 0, 0]);
});

test("later detailed events add prediction residuals without double-subtracting the offset", () => {
  const first = updatePersonalization(
    undefined,
    predicted,
    {balance: 5, aftertaste: 3, sweet: 3, acidity: 3, body: 3},
    "up",
  );
  const second = updatePersonalization(
    {...first},
    {balance: 3 + first.offset.balance, aftertaste: 3, sweet: 3, acidity: 3, body: 3},
    {balance: 5, aftertaste: 3, sweet: 3, acidity: 3, body: 3},
    "up",
  );
  assert.ok(Math.abs(second.offset.balance - 4 / (PERSONALIZATION_PRIOR_STRENGTH + 2)) < 1e-12);
});
