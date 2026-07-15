import 'dart:convert';
import 'dart:math' as math;

import '../domain/models.dart';

class RecommendationEngine {
  const RecommendationEngine();

  Recommendation recommend({
    required CoffeeBean bean,
    required TasteVector target,
    required PersonalizationState personalization,
    GlobalModel? globalModel,
  }) {
    _Candidate? best;

    for (var dose = 14.0; dose <= 22; dose += 1) {
      for (var temperature = 82.0; temperature <= 94; temperature += 2) {
        for (var seconds = 150; seconds <= 270; seconds += 20) {
          final recipe = BrewRecipe(
            grindAmount: dose,
            waterTemperature: temperature,
            brewTime: seconds,
          );
          final prediction = _predict(bean, recipe, globalModel);
          final personalized = (prediction.taste + personalization.offset)
              .clamped();

          // A small, safe exploration bonus lets uncertain but still
          // reasonable recipes collect information without dominating taste.
          final baseExplorationWeight = personalization.feedbackCount < 5
              ? 0.025
              : 0.01;
          final satisfactionAdjustment = 1.5 - personalization.acceptanceRate;
          final explorationWeight =
              baseExplorationWeight * satisfactionAdjustment;
          final score =
              personalized.squaredDistanceTo(target) -
              explorationWeight * prediction.uncertainty;
          final candidate = _Candidate(
            recipe: recipe,
            taste: personalized,
            uncertainty: prediction.uncertainty,
            score: score,
          );
          if (best == null || candidate.score < best.score) best = candidate;
        }
      }
    }

    final selected = best!;
    return Recommendation(
      recipe: selected.recipe,
      predictedTaste: selected.taste,
      uncertainty: selected.uncertainty,
      modelVersion: globalModel?.isUsable ?? false
          ? globalModel!.version
          : 'fallback-v1',
    );
  }

  List<double> encodeFeatures(
    CoffeeBean bean,
    BrewRecipe recipe, {
    DateTime? at,
  }) {
    final roastAge = (at ?? DateTime.now())
        .difference(bean.roastDate)
        .inDays
        .clamp(0, 90);
    return [
      _roastLevel(bean.roastLevel),
      normalizedFnv1a(bean.processingMethod),
      normalizedFnv1a(bean.origin),
      normalizedFnv1a(bean.variety),
      _normalize(recipe.grindAmount, 12, 24),
      _normalize(recipe.waterTemperature, 80, 96),
      _normalize(recipe.brewTime.toDouble(), 120, 300),
      roastAge / 90,
    ];
  }

  double normalizedFnv1a(String value) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(value.trim().toLowerCase())) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash / 0xffffffff;
  }

  _Prediction _predict(CoffeeBean bean, BrewRecipe recipe, GlobalModel? model) {
    if (model != null && model.isUsable) {
      final features = encodeFeatures(bean, recipe);
      final kernel = model.features
          .map((training) => _rbf(features, training, model.lengthScale))
          .toList(growable: false);

      final normalizedOutput = List<double>.generate(5, (outputIndex) {
        var value = model.outputMean[outputIndex];
        for (var row = 0; row < kernel.length; row++) {
          value += kernel[row] * model.alpha[row][outputIndex];
        }
        return value.clamp(0.0, 1.0);
      });

      final solved = _forwardSubstitution(model.cholesky, kernel);
      final explainedVariance = solved.fold<double>(
        0,
        (total, value) => total + value * value,
      );
      final variance = (1 - explainedVariance).clamp(0.0, 1.0);
      return _Prediction(
        taste: _tasteFromNormalized(normalizedOutput),
        uncertainty: math.sqrt(variance),
      );
    }

    return _fallbackPrediction(bean, recipe);
  }

  _Prediction _fallbackPrediction(CoffeeBean bean, BrewRecipe recipe) {
    final roast = _roastLevel(bean.roastLevel);
    final dose = _normalize(recipe.grindAmount, 12, 24);
    final temperature = _normalize(recipe.waterTemperature, 80, 96);
    final duration = _normalize(recipe.brewTime.toDouble(), 120, 300);
    final beanCharacter =
        (normalizedFnv1a(bean.origin) - 0.5) * 0.16 +
        (normalizedFnv1a(bean.processingMethod) - 0.5) * 0.12;

    final extraction =
        (0.42 * temperature +
                0.34 * duration +
                0.24 * dose -
                0.11 * math.pow(duration - 0.68, 2) +
                beanCharacter)
            .clamp(0.0, 1.0);
    final sweet = (1 - (extraction - 0.60).abs() * 1.55 - roast * 0.10).clamp(
      0.0,
      1.0,
    );
    final acidity =
        (0.72 * (1 - roast) + 0.30 * (1 - extraction) + beanCharacter).clamp(
          0.0,
          1.0,
        );
    final body = (0.52 * dose + 0.34 * roast + 0.24 * extraction).clamp(
      0.0,
      1.0,
    );
    final aftertaste = (0.50 * extraction + 0.28 * sweet + 0.22 * body).clamp(
      0.0,
      1.0,
    );
    final balance =
        (1 - (acidity - body).abs() * 0.50 - (extraction - 0.58).abs() * 0.75)
            .clamp(0.0, 1.0);

    return _Prediction(
      taste: _tasteFromNormalized([balance, aftertaste, sweet, acidity, body]),
      uncertainty: 0.72,
    );
  }

  TasteVector _tasteFromNormalized(List<double> values) {
    double scale(double value) => 1 + value.clamp(0.0, 1.0) * 4;
    return TasteVector(
      balance: scale(values[0]),
      aftertaste: scale(values[1]),
      sweet: scale(values[2]),
      acidity: scale(values[3]),
      body: scale(values[4]),
    );
  }

  List<double> _forwardSubstitution(
    List<List<double>> lower,
    List<double> right,
  ) {
    final result = List<double>.filled(right.length, 0);
    for (var row = 0; row < right.length; row++) {
      var value = right[row];
      for (var column = 0; column < row; column++) {
        value -= lower[row][column] * result[column];
      }
      final diagonal = lower[row][row];
      result[row] = diagonal.abs() < 1e-12 ? 0 : value / diagonal;
    }
    return result;
  }

  double _rbf(List<double> left, List<double> right, double lengthScale) {
    var squaredDistance = 0.0;
    for (var index = 0; index < left.length; index++) {
      final difference = left[index] - right[index];
      squaredDistance += difference * difference;
    }
    return math.exp(-squaredDistance / (2 * lengthScale * lengthScale));
  }

  double _roastLevel(String value) {
    return switch (value.toLowerCase()) {
      'light' => 0,
      'medium-light' => 0.25,
      'medium' => 0.5,
      'medium-dark' => 0.75,
      'dark' => 1,
      _ => 0.5,
    };
  }

  double _normalize(double value, double minimum, double maximum) {
    return ((value - minimum) / (maximum - minimum)).clamp(0.0, 1.0);
  }
}

class _Prediction {
  const _Prediction({required this.taste, required this.uncertainty});

  final TasteVector taste;
  final double uncertainty;
}

class _Candidate {
  const _Candidate({
    required this.recipe,
    required this.taste,
    required this.uncertainty,
    required this.score,
  });

  final BrewRecipe recipe;
  final TasteVector taste;
  final double uncertainty;
  final double score;
}
