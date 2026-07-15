export interface GpModel {
  trainingPoints: number[][];
  alpha: number[][];
  outputMean: number[];
  choleskyFactor: number[];
  lengthScale: number;
  noiseVariance: number;
  signalVariance: number;
}

function assertRectangular(matrix: number[][]): void {
  if (matrix.length === 0 || matrix[0]?.length === 0) {
    throw new Error("Matrix must not be empty");
  }
  const width = matrix[0]!.length;
  if (!matrix.every((row) => row.length === width && row.every(Number.isFinite))) {
    throw new Error("Matrix must be rectangular and finite");
  }
}

export function rbfKernel(
  a: number[],
  b: number[],
  lengthScale: number,
  signalVariance = 1,
): number {
  if (a.length !== b.length || lengthScale <= 0) throw new Error("Invalid RBF inputs");
  let distanceSquared = 0;
  for (let i = 0; i < a.length; i++) {
    const difference = a[i]! - b[i]!;
    distanceSquared += difference * difference;
  }
  return signalVariance * Math.exp(-distanceSquared / (2 * lengthScale * lengthScale));
}

export function cholesky(matrix: number[][]): number[][] {
  assertRectangular(matrix);
  const n = matrix.length;
  if (matrix[0]!.length !== n) throw new Error("Cholesky requires a square matrix");
  const lower = Array.from({length: n}, () => Array<number>(n).fill(0));
  for (let i = 0; i < n; i++) {
    for (let j = 0; j <= i; j++) {
      let sum = matrix[i]![j]!;
      for (let k = 0; k < j; k++) sum -= lower[i]![k]! * lower[j]![k]!;
      if (i === j) {
        if (sum <= 0 || !Number.isFinite(sum)) {
          throw new Error("Matrix is not positive definite");
        }
        lower[i]![j] = Math.sqrt(sum);
      } else {
        lower[i]![j] = sum / lower[j]![j]!;
      }
    }
  }
  return lower;
}

function solveLower(lower: number[][], values: number[]): number[] {
  const result = Array<number>(lower.length).fill(0);
  for (let i = 0; i < lower.length; i++) {
    let value = values[i]!;
    for (let j = 0; j < i; j++) value -= lower[i]![j]! * result[j]!;
    result[i] = value / lower[i]![i]!;
  }
  return result;
}

function solveUpperFromLower(lower: number[][], values: number[]): number[] {
  const result = Array<number>(lower.length).fill(0);
  for (let i = lower.length - 1; i >= 0; i--) {
    let value = values[i]!;
    for (let j = i + 1; j < lower.length; j++) value -= lower[j]![i]! * result[j]!;
    result[i] = value / lower[i]![i]!;
  }
  return result;
}

export function fitGp(
  inputs: number[][],
  outputs: number[][],
  lengthScale: number,
  noiseVariance: number,
  signalVariance = 1,
): GpModel {
  assertRectangular(inputs);
  assertRectangular(outputs);
  if (inputs.length !== outputs.length || lengthScale <= 0 || noiseVariance <= 0) {
    throw new Error("Invalid GP training data or hyperparameters");
  }
  const outputMean = outputs[0]!.map((_, column) =>
    outputs.reduce((sum, row) => sum + row[column]!, 0) / outputs.length,
  );
  const kernel = inputs.map((input, row) =>
    inputs.map((other, column) =>
      rbfKernel(input, other, lengthScale, signalVariance) +
        (row === column ? noiseVariance + 1e-8 : 0),
    ),
  );
  const lower = cholesky(kernel);
  const alpha = inputs.map(() => Array<number>(outputMean.length).fill(0));
  for (let output = 0; output < outputMean.length; output++) {
    const centered = outputs.map((row) => row[output]! - outputMean[output]!);
    const solved = solveUpperFromLower(lower, solveLower(lower, centered));
    solved.forEach((value, row) => {
      alpha[row]![output] = value;
    });
  }
  const choleskyFactor: number[] = [];
  for (let row = 0; row < lower.length; row++) {
    for (let column = 0; column <= row; column++) {
      choleskyFactor.push(lower[row]![column]!);
    }
  }
  return {
    trainingPoints: inputs.map((row) => [...row]),
    alpha,
    outputMean,
    choleskyFactor,
    lengthScale,
    noiseVariance,
    signalVariance,
  };
}

export function predictGp(model: GpModel, input: number[]): number[] {
  if (model.trainingPoints.length !== model.alpha.length) {
    throw new Error("Invalid GP model dimensions");
  }
  const result = [...model.outputMean];
  for (let row = 0; row < model.trainingPoints.length; row++) {
    const weight = rbfKernel(
      model.trainingPoints[row]!,
      input,
      model.lengthScale,
      model.signalVariance,
    );
    for (let output = 0; output < result.length; output++) {
      result[output]! += weight * model.alpha[row]![output]!;
    }
  }
  return result;
}

export function rmse(predictions: number[][], actual: number[][]): number {
  if (predictions.length === 0 || predictions.length !== actual.length) {
    throw new Error("Invalid RMSE inputs");
  }
  let squaredError = 0;
  let count = 0;
  for (let row = 0; row < predictions.length; row++) {
    if (predictions[row]!.length !== actual[row]!.length) throw new Error("RMSE shape mismatch");
    for (let column = 0; column < predictions[row]!.length; column++) {
      const error = predictions[row]![column]! - actual[row]![column]!;
      squaredError += error * error;
      count++;
    }
  }
  return Math.sqrt(squaredError / count);
}
