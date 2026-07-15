import {randomUUID} from "node:crypto";
import {FieldValue, Firestore, Timestamp} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {ENCODER_METADATA, encodeFeatures, parseDateMillis} from "./featureEncoder";
import {fitGp, GpModel, predictGp, rmse} from "./gp";
import {TASTE_NAMES} from "./constants";

const MINIMUM_SAMPLES = 25;
const MAX_SAMPLES = 120;
const QUERY_LIMIT = 600;
const MAX_DOCUMENT_BYTES = 900_000;

interface Sample {
  features: number[];
  outputs: number[];
  feedbackMillis: number;
  path: string;
}

export interface RetrainResult {
  published: boolean;
  reason: "published" | "insufficient_samples" | "validation_failed";
  eligibleSampleCount: number;
  selectedSampleCount: number;
  validationRmse?: number;
  currentModelRmse?: number;
  modelVersion?: string;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function outputVector(value: unknown): number[] | undefined {
  if (!isRecord(value)) return undefined;
  const output = TASTE_NAMES.map((name) => value[name]);
  if (!output.every((item) => typeof item === "number" && Number.isFinite(item) && item >= 1 && item <= 5)) {
    return undefined;
  }
  return (output as number[]).map((item) => (item - 1) / 4);
}

function recipeFor(data: Record<string, unknown>): Record<string, unknown> | undefined {
  if (data.followedRecipeExactly === false && isRecord(data.actualRecipeUsed)) {
    return data.actualRecipeUsed;
  }
  return isRecord(data.recommendedRecipe) ? data.recommendedRecipe : undefined;
}

function sampleFromDocument(
  path: string,
  data: Record<string, unknown>,
  createMillis: number,
): Sample | undefined {
  if (!/^users\/[^/]+\/brewRequests\/[^/]+$/.test(path)) return undefined;
  const bean = data.beanSnapshot;
  const recipe = recipeFor(data);
  const outputs = outputVector(data.detailedTaste);
  if (!isRecord(bean) || !recipe || !outputs) return undefined;
  const feedbackMillis =
    parseDateMillis(data.feedbackAt) ??
    parseDateMillis(data.updatedAt) ??
    createMillis;
  try {
    return {
      features: encodeFeatures({beanSnapshot: bean, recipe, referenceDate: feedbackMillis}),
      outputs,
      feedbackMillis,
      path,
    };
  } catch (error) {
    logger.warn("Skipping malformed training sample", {
      documentPath: path,
      error: error instanceof Error ? error.message : String(error),
    });
    return undefined;
  }
}

function squaredDistance(a: number[], b: number[]): number {
  return a.reduce((sum, value, index) => {
    const difference = value - b[index]!;
    return sum + difference * difference;
  }, 0);
}

export function selectRepresentativeSamples(samples: Sample[], maximum = MAX_SAMPLES): Sample[] {
  const ordered = [...samples].sort(
    (a, b) => b.feedbackMillis - a.feedbackMillis || a.path.localeCompare(b.path),
  );
  if (ordered.length <= maximum) return ordered;

  const recentCount = Math.ceil(maximum / 2);
  const selected = ordered.slice(0, recentCount);
  const remaining = ordered.slice(recentCount);
  while (selected.length < maximum && remaining.length > 0) {
    let bestIndex = 0;
    let bestDistance = -1;
    for (let index = 0; index < remaining.length; index++) {
      const nearest = Math.min(
        ...selected.map((chosen) => squaredDistance(remaining[index]!.features, chosen.features)),
      );
      if (nearest > bestDistance) {
        bestDistance = nearest;
        bestIndex = index;
      }
    }
    selected.push(remaining.splice(bestIndex, 1)[0]!);
  }
  return selected.sort(
    (a, b) => b.feedbackMillis - a.feedbackMillis || a.path.localeCompare(b.path),
  );
}

function gpFromPublished(data: Record<string, unknown>): GpModel | undefined {
  const points = data.trainingPoints;
  const alpha = data.alpha;
  const outputMean = data.outputMean;
  if (
    data.schemaVersion !== 1 ||
    !Array.isArray(points) || !points.every((row) => Array.isArray(row) && row.length === 8) ||
    !Array.isArray(alpha) || alpha.length !== points.length ||
    !alpha.every((row) => Array.isArray(row) && row.length === 5) ||
    !Array.isArray(outputMean) || outputMean.length !== 5 ||
    typeof data.lengthScale !== "number" ||
    typeof data.noise !== "number"
  ) {
    return undefined;
  }
  return {
    trainingPoints: points as number[][],
    alpha: alpha as number[][],
    outputMean: outputMean as number[],
    choleskyFactor: Array.isArray(data.choleskyFactor) ? data.choleskyFactor as number[] : [],
    lengthScale: data.lengthScale,
    noiseVariance: data.noise,
    signalVariance: typeof data.signalVariance === "number" ? data.signalVariance : 1,
  };
}

function tuneModel(training: Sample[], validation: Sample[]): {
  model: GpModel;
  validationRmse: number;
} {
  const lengthScales = [0.2, 0.35, 0.5, 0.75];
  const noiseVariances = [0.0004, 0.0025, 0.01];
  let best: {model: GpModel; validationRmse: number} | undefined;
  for (const lengthScale of lengthScales) {
    for (const noise of noiseVariances) {
      const model = fitGp(
        training.map((sample) => sample.features),
        training.map((sample) => sample.outputs),
        lengthScale,
        noise,
      );
      const score = rmse(
        validation.map((sample) => predictGp(model, sample.features)),
        validation.map((sample) => sample.outputs),
      );
      if (!best || score < best.validationRmse) best = {model, validationRmse: score};
    }
  }
  return best!;
}

function buildPublishedModel(
  fitted: GpModel,
  version: string,
  samples: Sample[],
  validationCount: number,
  validationRmse: number,
  currentModelRmse: number | undefined,
): Record<string, unknown> {
  return {
    schemaVersion: 1,
    modelType: "sparse_gaussian_process",
    modelVersion: version,
    trainedAt: FieldValue.serverTimestamp(),
    encoder: ENCODER_METADATA,
    inputDimension: 8,
    outputDimension: 5,
    outputNames: [...TASTE_NAMES],
    tasteNormalization: {minimum: 1, maximum: 5},
    kernelType: "rbf",
    lengthScale: fitted.lengthScale,
    noise: fitted.noiseVariance,
    signalVariance: fitted.signalVariance,
    trainingPoints: fitted.trainingPoints,
    alpha: fitted.alpha,
    outputMean: fitted.outputMean,
    choleskyFactor: fitted.choleskyFactor,
    choleskyStorage: "packed_lower_row_major",
    sampleCount: samples.length,
    validationCount,
    validationRmse,
    ...(currentModelRmse === undefined ? {} : {previousModelValidationRmse: currentModelRmse}),
    trainingWindow: {
      newestFeedbackAt: Timestamp.fromMillis(Math.max(...samples.map((sample) => sample.feedbackMillis))),
      oldestFeedbackAt: Timestamp.fromMillis(Math.min(...samples.map((sample) => sample.feedbackMillis))),
    },
  };
}

export async function retrainGlobalModel(db: Firestore): Promise<RetrainResult> {
  const querySnapshot = await db
    .collectionGroup("brewRequests")
    .where("status", "==", "completed")
    .orderBy("feedbackAt", "desc")
    .limit(QUERY_LIMIT)
    .get();

  const eligible = querySnapshot.docs
    .map((document) =>
      sampleFromDocument(
        document.ref.path,
        document.data(),
        document.createTime.toMillis(),
      ),
    )
    .filter((sample): sample is Sample => sample !== undefined);

  if (eligible.length < MINIMUM_SAMPLES) {
    logger.warn("Global GP retraining skipped: insufficient detailed feedback", {
      eligibleSampleCount: eligible.length,
      minimumSampleCount: MINIMUM_SAMPLES,
      queriedDocumentCount: querySnapshot.size,
    });
    return {
      published: false,
      reason: "insufficient_samples",
      eligibleSampleCount: eligible.length,
      selectedSampleCount: 0,
    };
  }

  const selected = selectRepresentativeSamples(eligible);
  const validationCount = Math.max(5, Math.ceil(selected.length * 0.2));
  const validation = selected.slice(0, validationCount);
  const training = selected.slice(validationCount);
  const candidate = tuneModel(training, validation);

  const currentSnapshot = await db.doc("models/global").get();
  const currentModel = currentSnapshot.exists ? gpFromPublished(currentSnapshot.data()!) : undefined;
  const currentModelRmse = currentModel ?
    rmse(
      validation.map((sample) => predictGp(currentModel, sample.features)),
      validation.map((sample) => sample.outputs),
    ) :
    undefined;

  const passesAbsoluteGate = candidate.validationRmse <= 0.35;
  const passesRegressionGate =
    currentModelRmse === undefined || candidate.validationRmse <= currentModelRmse * 1.05;
  if (!passesAbsoluteGate || !passesRegressionGate) {
    logger.warn("Global GP candidate rejected by validation gate", {
      validationRmse: candidate.validationRmse,
      currentModelRmse,
      absoluteRmseLimit: 0.35,
      maximumRegressionRatio: 1.05,
      selectedSampleCount: selected.length,
    });
    return {
      published: false,
      reason: "validation_failed",
      eligibleSampleCount: eligible.length,
      selectedSampleCount: selected.length,
      validationRmse: candidate.validationRmse,
      ...(currentModelRmse === undefined ? {} : {currentModelRmse}),
    };
  }

  const finalModel = fitGp(
    selected.map((sample) => sample.features),
    selected.map((sample) => sample.outputs),
    candidate.model.lengthScale,
    candidate.model.noiseVariance,
  );
  const version =
    `v-${new Date().toISOString().replace(/[-:.TZ]/g, "")}-${randomUUID().slice(0, 8)}`;
  const published = buildPublishedModel(
    finalModel,
    version,
    selected,
    validationCount,
    candidate.validationRmse,
    currentModelRmse,
  );
  const approximateBytes = Buffer.byteLength(JSON.stringify(published), "utf8");
  if (approximateBytes > MAX_DOCUMENT_BYTES) {
    throw new Error(`Serialized model is too large (${approximateBytes} bytes)`);
  }

  const batch = db.batch();
  batch.create(db.doc(`models/global/versions/${version}`), published);
  batch.set(db.doc("models/global"), published);
  await batch.commit();

  logger.info("Published global sparse GP model", {
    modelVersion: version,
    eligibleSampleCount: eligible.length,
    selectedSampleCount: selected.length,
    validationRmse: candidate.validationRmse,
    currentModelRmse,
    approximateBytes,
  });
  return {
    published: true,
    reason: "published",
    eligibleSampleCount: eligible.length,
    selectedSampleCount: selected.length,
    validationRmse: candidate.validationRmse,
    ...(currentModelRmse === undefined ? {} : {currentModelRmse}),
    modelVersion: version,
  };
}
